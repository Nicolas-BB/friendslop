class_name RoomSync
extends Node
## Plays the same room on several PCs. The host decides where the props are (R1-A), and each
## PC decides where its own player is.
##
## On every physics tick each PC tells the host about its player, and the host tells
## everyone about the props and all the players. Grabbing and letting go are asked to the
## host in messages that never get lost.
##
## [Session] makes the connection. When the room of who joins is ready, it says hello with
## the name and the outfit of its player, and the host tells everyone who is in the room. It
## tells again when someone changes clothes.

## Host only: the player of another PC is in the room.
signal joined(id: int)

const PLAYER := preload("res://game/player/player.tscn")
const HOST_ID := 1
## Where each player starts, by order of arrival.
const SPOTS: Array[Vector3] = [
	Vector3(0.0, 0.0, 3.0), Vector3(1.5, 0.0, 3.0), Vector3(-1.5, 0.0, 3.0), Vector3(3.0, 0.0, 3.0)
]
## How many numbers tell where a prop or a part of a body is: 3 of position and 3 of rotation.
## Each one goes in 2 bytes, or a room full of props would not fit in a single message.
const NUMBERS_PER_PLACE := 6
const BYTES_PER_PLACE := NUMBERS_PER_PLACE * 2
const MAX_NUMBER := 32767
## The ones of the rotation leave one bit free, and are never bigger than this.
const MAX_HALF_NUMBER := 16383
const MAX_TURN_PART := sqrt(0.5)
## Positions go in steps of 2 mm, so nothing can be farther than 65 m from the middle.
const POSITION_SCALE := 500.0
const BODY_PARTS := 6
const NOTHING := -1
const NOBODY := 0
## A player who moves more than this in one tick, in meters, did not walk there. The fastest
## fall in the room moves about 0.2.
const MAX_STEP := 0.5
## The mood of the face goes in the flags, after the first five.
const MOOD_SHIFT := 5
const MOOD_MASK := 7
## And after it, how open the mouth of who talks is, from 0 to this.
const VOICE_SHIFT := 8
const MAX_VOICE := 15
## The one ENet uses, in milliseconds.
const THROTTLE_INTERVAL := 5000

## The name of the player of this PC.
var player_name := PlayerSettings.clean_name(Session.settings.player_name)
## Everyone in the room, this PC included, by the network id of each PC.
var names: Dictionary[int, String] = {}
## The players of the other PCs, by the same id.
var remotes: Dictionary[int, Player] = {}
var outbox := LaggedOutbox.new()
var _tick := 0
## Host only: what each PC said about its player, and the number of the grab it is in.
var _said: Dictionary[int, SnapshotBuffer] = {}
var _grabs: Dictionary[int, int] = {}
## Host only: which PC is in each of the [constant SPOTS].
var _spots: Dictionary[int, int] = {}
## The other PCs only: what the host said about the room, and the number of the last grab.
var _room := SnapshotBuffer.new()
var _last_grab := 0

@onready var _player: Player = owner.get_node("Player")
@onready var _props: Array[Node] = owner.get_node("Props").get_children()
@onready var _sounds: RoomSounds = owner.get_node("RoomSounds")
@onready var _ahead := PropsAhead.new(_props)


func _ready() -> void:
	# Before the bodies and the springs, which use what is set here.
	process_physics_priority = -10
	outbox.lag = Session.lag
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.server_disconnected.connect(stop)
	_player.get_node("%Grabber").grabbed.connect(_on_grabbed)
	_player.get_node("%Grabber").let_go.connect(_on_let_go)
	_player.wear(Session.settings.outfit)
	_player.outfit_changed.connect(_on_outfit_changed)
	_sounds.shared.connect(_on_sound_shared)
	if multiplayer.is_server():
		names[HOST_ID] = player_name
		_spots[0] = HOST_ID
		if Session.travel.came_by_car:
			_put_player(_get_spot(0), _get_spot_turn())
	else:
		enter()


## The other PCs only: from here on the props obey the host, and the player asks for a place.
func enter() -> void:
	names.clear()
	_player.id = multiplayer.get_unique_id()
	for prop: RigidBody3D in _props:
		prop.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		prop.freeze = true
	_player.door_touched.connect(_ahead.touch)
	_hear_hello.rpc_id(HOST_ID, player_name, _player.outfit.to_bytes())


## The connection is over, and nothing else can be sent.
func stop() -> void:
	outbox.clear()
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	outbox.step()
	if remotes.is_empty():
		return
	_tick += 1
	if multiplayer.is_server():
		for id in remotes:
			_move_remote_on_host(id, delta)
		var props := _read_props()
		var players := _read_players()
		for id in remotes:
			send(id, _hear_room.rpc_id.bind(id, _tick, props, players))
	else:
		_show_room(delta)
		var message := [
			_tick,
			_player.position,
			_player.look_rotation,
			_player.velocity,
			_player.push_velocity,
			_get_flags(_player),
			_write_places(_get_fall(_player).get_pose()),
			_player.face.gaze,
		]
		send(HOST_ID, _hear_player.rpc_id.bindv([HOST_ID] + message))


## With lag, whoever should receive it may be gone when the time comes.
func send(id: int, message: Callable, in_order := false) -> void:
	outbox.post(_send_now.bind(id, message), in_order)


func _send_now(id: int, message: Callable) -> void:
	if id in multiplayer.get_peers():
		message.call()


func _get_flags(player: Player) -> int:
	var is_flying := _get_fall(player).is_flying
	var flags := int(player.is_grounded()) | int(player.is_pressing_drink()) << 1
	flags |= int(is_flying) << 2 | int(player.face.is_blinking) << 3
	flags |= int(player.is_typing()) << 4
	flags |= roundi(player.face.voice * MAX_VOICE) << VOICE_SHIFT
	return flags | player.face.mood << MOOD_SHIFT


func _set_flags(player: Player, flags: int) -> void:
	player.remote_on_floor = flags & 1
	player.remote_drinks = flags & 2
	_get_fall(player).is_flying = flags & 4
	player.face.is_blinking = flags & 8
	player.remote_types = flags & 16
	var mood := flags >> MOOD_SHIFT & MOOD_MASK
	player.face.mood = mini(mood, Face.Mood.size() - 1) as Face.Mood
	player.face.voice = (flags >> VOICE_SHIFT & MAX_VOICE) / float(MAX_VOICE)


#region Host


func _move_remote_on_host(id: int, delta: float) -> void:
	var said := _said[id]
	if not said.step():
		return
	var player := remotes[id]
	_show_player(player, said.from, said.to, said.weight)
	player.push_velocity = said.to[4]
	player.push_ahead(delta)
	# The prop slipped from the hands here: the PC of the player has to know.
	if _grabs.has(id) and _get_grabber(player).held == null:
		send(id, _hear_slip.rpc_id.bind(id, _grabs[id]), true)
		_grabs.erase(id)


@rpc("any_peer", "call_remote", "reliable")
func _hear_hello(new_name: String, outfit: PackedByteArray) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or names.has(id) or names.size() >= Session.MAX_PLAYERS:
		return
	names[id] = PlayerSettings.clean_name(new_name)
	_send_everything_to(id)
	var spot := 0
	while _spots.has(spot):
		spot += 1
	_spots[spot] = id
	_said[id] = SnapshotBuffer.new()
	var remote := _add_remote(id)
	remote.position = _get_spot(spot)
	remote.wear(Outfit.from_bytes(outfit))
	_hear_spot.rpc_id(id, _get_spot(spot), _get_spot_turn())
	_tell_people()
	joined.emit(id)


## After a trip the players get out of the car.
func _get_spot(spot: int) -> Vector3:
	return Car.find_in(owner).get_arrival_spot(spot) if Session.travel.came_by_car else SPOTS[spot]


func _get_spot_turn() -> float:
	return Car.find_in(owner).get_arrival_turn() if Session.travel.came_by_car else 0.0


## When the answers take a little longer to come, ENet throws away some of the fast messages
## before sending them, and sounds go missing with nothing wrong in the connection. With no
## deceleration it never does. The other side gets the same setting by itself.
func _send_everything_to(id: int) -> void:
	var connection := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if connection != null:
		connection.get_peer(id).throttle_configure(
			THROTTLE_INTERVAL, ENetPacketPeer.PACKET_THROTTLE_SCALE, 0
		)


@rpc("any_peer", "call_remote", "reliable")
func _hear_outfit(outfit: PackedByteArray) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or not remotes.has(id):
		return
	remotes[id].wear(Outfit.from_bytes(outfit))
	_tell_people()


func _tell_people() -> void:
	var outfits := {HOST_ID: _player.outfit.to_bytes()}
	for id in remotes:
		outfits[id] = remotes[id].outfit.to_bytes()
	for id in remotes:
		send(id, _hear_people.rpc_id.bind(id, names.duplicate(), outfits), true)


func _on_peer_disconnected(id: int) -> void:
	# The other PCs hear about it from the host, in the new list of people.
	if not multiplayer.is_server() or not remotes.has(id):
		return
	_remove_remote(id)
	names.erase(id)
	_said.erase(id)
	_grabs.erase(id)
	_spots.erase(_spots.find_key(id))
	_tell_people()


func _on_sound_shared(
	sound: SoundBank.Sound, at: Vector3, strength: float, pitch: float, maker: Player
) -> void:
	for id in remotes:
		if remotes[id] != maker:
			send(id, _hear_sound.rpc_id.bind(id, sound, at, strength, pitch))


func _read_props() -> PackedByteArray:
	var places: Array[Transform3D] = []
	for prop: RigidBody3D in _props:
		places.append(prop.global_transform)
	return _write_places(places)


func _read_players() -> Dictionary:
	var players := {HOST_ID: _read_player(_player)}
	for id in remotes:
		players[id] = _read_player(remotes[id])
	return players


func _read_player(player: Player) -> Array:
	var held := _describe_held(_get_grabber(player))
	var look := player.look_rotation
	var pose := _write_places(_get_fall(player).get_pose())
	var gaze := player.face.gaze
	return [player.position, look, player.velocity, _get_flags(player), held, pose, gaze]


@rpc("any_peer", "call_remote", "unreliable")
func _hear_player(
	tick: int,
	at: Vector3,
	look: Vector3,
	velocity: Vector3,
	push: Vector3,
	flags: int,
	pose: PackedByteArray,
	gaze: Vector2
) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or not _said.has(id):
		return
	if pose.is_empty() or pose.size() == BODY_PARTS * BYTES_PER_PLACE:
		_said[id].add(tick, [at, look, velocity, flags, push, pose, gaze])


@rpc("any_peer", "call_remote", "reliable")
func _hear_grab(grab: int, whose: int, index: int, point: Vector3) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or not remotes.has(id) or whose == id:
		return
	_show_held(_get_grabber(remotes[id]), [whose, index, point])
	# When the friend is already up, nothing is held, and the next tick tells that it slipped.
	_grabs[id] = grab


@rpc("any_peer", "call_remote", "reliable")
func _hear_let_go(grab: int, throw_direction: Vector3) -> void:
	var id := multiplayer.get_remote_sender_id()
	# An old grab: the prop had already slipped here.
	if not multiplayer.is_server() or _grabs.get(id, NOTHING) != grab:
		return
	_grabs.erase(id)
	var grabber := _get_grabber(remotes[id])
	if throw_direction.is_zero_approx():
		grabber.release()
	else:
		grabber.throw_to(throw_direction.normalized())


#endregion
#region Other PCs


func _show_room(delta: float) -> void:
	if not _room.step():
		return
	_show_props(delta)
	for id in remotes:
		# Who just arrived may still be missing in what the host said.
		if not _room.from[1].has(id) or not _room.to[1].has(id):
			continue
		var from: Array = _room.from[1][id]
		_show_player(remotes[id], from, _room.to[1][id], _room.weight)
		_show_held(_get_grabber(remotes[id]), from[4])


func _show_props(delta: float) -> void:
	var held_on_host := NOTHING
	var taken: Array[int] = []
	var players: Dictionary = _room.from[1]
	for id: int in players:
		var held: Array = players[id][4]
		if held[0] != NOBODY:
			continue
		if id == multiplayer.get_unique_id():
			held_on_host = held[1]
		else:
			taken.append(held[1])
	var places := _read_places(_room.from[0], _room.to[0], _room.weight)
	var in_hands := _props.find(_get_grabber(_player).held)
	_ahead.show(places, in_hands, held_on_host, taken, delta)


@rpc("authority", "call_remote", "unreliable")
func _hear_room(tick: int, props: PackedByteArray, players: Dictionary) -> void:
	_room.add(tick, [props, players])


## A lost sound is better than a late one.
@rpc("authority", "call_remote", "unreliable")
func _hear_sound(sound: int, at: Vector3, strength: float, pitch: float) -> void:
	if sound in SoundBank.Sound.values():
		_sounds.play(sound as SoundBank.Sound, at, strength, clampf(pitch, 0.1, 4.0))


@rpc("authority", "call_remote", "reliable")
func _hear_slip(grab: int) -> void:
	if grab == _last_grab:
		_get_grabber(_player).release()


## A prop hit the player of this PC.
@rpc("authority", "call_remote", "reliable")
func _hear_knock() -> void:
	_get_fall(_player).fall()


## A prop hit the player of this PC, but not enough to knock them down.
@rpc("authority", "call_remote", "reliable")
func _hear_startle() -> void:
	(_player.get_node("FaceReactions") as FaceReactions).get_scared()


## Someone threw the fallen player of this PC.
@rpc("authority", "call_remote", "reliable")
func _hear_thrown(direction: Vector3) -> void:
	_get_fall(_player).be_thrown(direction)


@rpc("authority", "call_remote", "reliable")
func _hear_people(new_names: Dictionary, outfits: Dictionary) -> void:
	names.assign(new_names)
	for id in names:
		if id != multiplayer.get_unique_id() and not remotes.has(id):
			_add_remote(id)
	for id: int in remotes.keys():
		if not names.has(id):
			_remove_remote(id)
	for id in remotes:
		remotes[id].wear(Outfit.from_bytes(outfits[id]))


@rpc("authority", "call_remote", "reliable")
func _hear_spot(at: Vector3, turn: float) -> void:
	_put_player(at, turn)


func _on_grabbed(_prop: RigidBody3D, point: Vector3) -> void:
	if multiplayer.is_server():
		return
	_last_grab += 1
	var held := _describe_held(_get_grabber(_player))
	send(HOST_ID, _hear_grab.rpc_id.bind(HOST_ID, _last_grab, held[0], held[1], point), true)


func _on_let_go(throw_direction: Vector3) -> void:
	if not multiplayer.is_server():
		send(HOST_ID, _hear_let_go.rpc_id.bind(HOST_ID, _last_grab, throw_direction), true)


#endregion


func _put_player(at: Vector3, turn: float) -> void:
	_player.position = at
	_player.look_rotation = Vector3(0.0, turn, 0.0)
	_player.reset_physics_interpolation()


func _on_outfit_changed() -> void:
	if multiplayer.is_server():
		_tell_people()
	else:
		send(HOST_ID, _hear_outfit.rpc_id.bind(HOST_ID, _player.outfit.to_bytes()), true)


func _show_player(player: Player, from: Array, to: Array, weight: float) -> void:
	var last_position := player.position
	player.position = from[0].lerp(to[0], weight)
	var turn: float = lerp_angle(from[1].y, to[1].y, weight)
	player.look_rotation = Vector3(lerpf(from[1].x, to[1].x, weight), turn, 0.0)
	player.velocity = from[2].lerp(to[2], weight)
	_set_flags(player, from[3])
	player.face.gaze = from[6]
	var pose: PackedByteArray = from[5]
	if pose.is_empty():
		_get_fall(player).show_standing()
	else:
		# Getting up, there is no next pose to go to.
		var next: PackedByteArray = to[5] if not to[5].is_empty() else pose
		_get_fall(player).show_fallen(_read_places(pose, next, weight))
	# Who gets up may be far from where they fell. The physics would take the change of place
	# for a very fast move, and throw the props in the way.
	var has_jumped := player.position.distance_to(last_position) > MAX_STEP
	var collision: CollisionShape3D = player.get_node("Collision")
	collision.disabled = has_jumped or not player.is_standing() or player.is_riding


## What a player holds, in a way that every PC understands: whose body it is, or
## [constant NOBODY] for a prop, which part or prop, and the grabbed point.
func _describe_held(grabber: Grabber) -> Array:
	if grabber.held == null:
		return [NOBODY, NOTHING, Vector3.ZERO]
	var body := grabber.get_held_body()
	if body == null:
		return [NOBODY, _props.find(grabber.held), grabber.grab_point]
	var id: int = multiplayer.get_unique_id()
	for other_id in remotes:
		if _get_fall(remotes[other_id]) == body.fall:
			id = other_id
	return [id, body.parts.find(grabber.held), grabber.grab_point]


func _find_held(held: Array) -> RigidBody3D:
	var whose: int = held[0]
	var index: int = held[1]
	if whose == NOBODY:
		return _props[index] if index >= 0 and index < _props.size() else null
	if whose == multiplayer.get_unique_id():
		return _get_fall(_player).get_part(index)
	return _get_fall(remotes[whose]).get_part(index) if remotes.has(whose) else null


## Puts in the hands of a remote player what [method _describe_held] told. Only the PC that
## moves the real thing pulls it. On the others, it is for the pose of the arms.
func _show_held(grabber: Grabber, held: Array) -> void:
	var body := _find_held(held)
	if grabber.held != body:
		grabber.release()
		if body != null:
			grabber.hold(body, held[2])


func _write_places(places: Array[Transform3D]) -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(places.size() * BYTES_PER_PLACE)
	for i in places.size():
		var start := i * BYTES_PER_PLACE
		var at := places[i].origin * POSITION_SCALE
		for axis in 3:
			var number := clampi(roundi(at[axis]), -MAX_NUMBER, MAX_NUMBER)
			bytes.encode_s16(start + axis * 2, number)
		_write_turn(bytes, start + 6, places[i].basis.get_rotation_quaternion())
	return bytes


## The four numbers of a rotation always make a length of 1, so the biggest one is left out
## and found again from the other three. Which one it was goes in the last bit of two of them.
func _write_turn(bytes: PackedByteArray, start: int, rotation: Quaternion) -> void:
	var turn := Vector4(rotation.x, rotation.y, rotation.z, rotation.w)
	var biggest := 0
	for i in range(1, 4):
		if absf(turn[i]) > absf(turn[biggest]):
			biggest = i
	# The opposite numbers are the same rotation.
	if turn[biggest] < 0.0:
		turn = -turn
	var hints: Array[int] = [biggest & 1, biggest >> 1, 0]
	for i in 3:
		var part := turn[(biggest + 1 + i) % 4] / MAX_TURN_PART
		var number := clampi(roundi(part * MAX_HALF_NUMBER), -MAX_HALF_NUMBER, MAX_HALF_NUMBER)
		bytes.encode_s16(start + i * 2, number * 2 + hints[i])


## The places between two messages.
func _read_places(from: PackedByteArray, to: PackedByteArray, weight: float) -> Array[Transform3D]:
	var places: Array[Transform3D] = []
	for i in range(0, from.size(), BYTES_PER_PLACE):
		places.append(_read_place(from, i).interpolate_with(_read_place(to, i), weight))
	return places


func _read_place(bytes: PackedByteArray, start: int) -> Transform3D:
	var at := Vector3.ZERO
	for axis in 3:
		at[axis] = bytes.decode_s16(start + axis * 2) / POSITION_SCALE
	return Transform3D(Basis(_read_turn(bytes, start + 6)), at)


func _read_turn(bytes: PackedByteArray, start: int) -> Quaternion:
	var biggest := (bytes[start] & 1) | (bytes[start + 2] & 1) << 1
	var turn := Vector4.ZERO
	var left := 1.0
	for i in 3:
		var part := (bytes.decode_s16(start + i * 2) >> 1) * MAX_TURN_PART / MAX_HALF_NUMBER
		turn[(biggest + 1 + i) % 4] = part
		left -= part * part
	# A message made wrong on purpose could leave nothing for it.
	turn[biggest] = sqrt(maxf(left, 0.01))
	turn = turn.normalized()
	return Quaternion(turn.x, turn.y, turn.z, turn.w)


func _get_grabber(player: Player) -> Grabber:
	return player.get_node("%Grabber")


func _get_fall(player: Player) -> PlayerFall:
	return player.get_node("Fall")


func _add_remote(id: int) -> Player:
	var remote: Player = PLAYER.instantiate()
	remote.name = "Player%d" % id
	remote.is_local = false
	remote.id = id
	# Or it would take the screen when it enters.
	(remote.get_node("Head/Camera") as Camera3D).current = false
	owner.add_child(remote)
	remotes[id] = remote
	_player.others = remotes.values()
	if multiplayer.is_server():
		_get_fall(remote).knocked.connect(
			func() -> void: send(id, _hear_knock.rpc_id.bind(id), true)
		)
		_get_fall(remote).startled.connect(
			func() -> void: send(id, _hear_startle.rpc_id.bind(id), true)
		)
		_get_fall(remote).thrown.connect(
			func(direction: Vector3) -> void:
				send(id, _hear_thrown.rpc_id.bind(id, direction), true)
		)
	return remote


func _remove_remote(id: int) -> void:
	_get_grabber(remotes[id]).release()
	remotes[id].queue_free()
	remotes.erase(id)
	_player.others = remotes.values()
