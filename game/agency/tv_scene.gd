class_name TvScene
extends Node3D
## Everyone on the sofa of the lobby, watching on the TV the commercial they have just sent
## (FI1-A, EN6-A). The camera goes up to the TV, the commercial takes the whole screen, and at
## the end they are seen from the front, while the client answers.
##
## The ones on the sofa are dolls. The real players wait in the lobby, hidden.

enum Step { OFF, SOFA, APPROACH, WATCHING, REACTION, ANSWER }

## In seconds.
const SOFA_TIME := 2.5
const APPROACH_TIME := 1.8
const REACTION_TIME := 1.6
## Four of them fill the sofa, with the heads almost touching.
const SEAT_GAP := 0.56
const LEGS := Vector3(80, 10, 0)
const ARMS := Vector3(35, 0, 12)
const SWAY := deg_to_rad(2.0)
const SWAY_SPEED := 1.7
const BLINK_TIME := 0.12
const BLINK_EVERY := 3.1
## By the number of stars, from 1 to 5.
const MOODS: Array[Face.Mood] = [
	Face.Mood.PANIC, Face.Mood.SCARED, Face.Mood.CALM, Face.Mood.HAPPY, Face.Mood.HAPPY
]

var step := Step.OFF
var _time := 0.0
var _premiere: Premiere
var _mood := Face.Mood.CALM
## By the network id.
var _dolls: Dictionary[int, Node3D] = {}
var _screen_material := StandardMaterial3D.new()

@onready var _camera: Camera3D = $Camera
@onready var _wide: Marker3D = $Wide
@onready var _close: Marker3D = $Close
@onready var _front: Marker3D = $Front
@onready var _seats: Node3D = $Seats
@onready var _tv: Node3D = $Tv
@onready var _interface: CanvasLayer = $Interface
@onready var _picture: TextureRect = $Interface/Picture
@onready var _tip: Control = $Interface/Tip
@onready var _player: Player = owner.get_node("Player")
@onready var _room_sync: RoomSync = owner.get_node("RoomSync")
@onready var _message: ClientMessage = owner.get_node("ClientMessage")


func _ready() -> void:
	visible = false
	_interface.visible = false
	_message.closed.connect(_leave)
	if Session.travel.premiere != null and Session.travel.verdict != null:
		_start()


func _process(delta: float) -> void:
	if step == Step.OFF:
		return
	_show_everyone()
	# Nobody sees it yet.
	if Session.travel.is_covering():
		return
	_time += delta
	match step:
		Step.SOFA:
			if _time >= SOFA_TIME:
				_go_to(Step.APPROACH)
		Step.APPROACH:
			var weight := smoothstep(0.0, 1.0, _time / APPROACH_TIME)
			_camera.transform = _wide.transform.interpolate_with(_close.transform, weight)
			if _time >= APPROACH_TIME:
				_watch()
		Step.REACTION:
			if _time >= REACTION_TIME:
				_go_to(Step.ANSWER)


## Comes after the player in the tree, so it gets the keys first.
func _unhandled_input(event: InputEvent) -> void:
	if step == Step.OFF or step == Step.ANSWER:
		return
	get_viewport().set_input_as_handled()
	# Only here: the others go on watching.
	if event.is_action_pressed("ui_cancel") and step != Step.REACTION:
		_react()


func _exit_tree() -> void:
	# The host may close the room in the middle, and the next one needs the 3D again.
	if step == Step.WATCHING:
		get_viewport().disable_3d = false


## The client waits for the end of it.
func is_busy() -> bool:
	return step != Step.OFF and step != Step.ANSWER


func _start() -> void:
	_premiere = Session.travel.premiere
	_mood = MOODS[Session.travel.verdict.get_stars() - 1]
	_premiere.finished.connect(_react)
	_premiere.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_screen_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_screen_material.albedo_texture = _premiere.get_texture()
	($Tv/Screen as MeshInstance3D).material_override = _screen_material
	_picture.texture = _premiere.get_texture()
	visible = true
	_interface.visible = true
	_picture.visible = false
	_player.is_in_menu = true
	_camera.transform = _wide.transform
	_camera.make_current()
	_go_to(Step.SOFA)


func _go_to(new_step: Step) -> void:
	step = new_step
	_time = 0.0


func _watch() -> void:
	_go_to(Step.WATCHING)
	_picture.visible = true
	# It is all covered by the commercial.
	get_viewport().disable_3d = true
	_premiere.play()


func _react() -> void:
	get_viewport().disable_3d = false
	_picture.visible = false
	_tip.visible = false
	_tv.visible = false
	_drop_premiere()
	_camera.transform = _front.transform
	for id in _dolls:
		_get_face(_dolls[id]).mood = _mood
	_go_to(Step.REACTION)


## The looks of the three scenes are not small.
func _drop_premiere() -> void:
	_picture.texture = null
	_screen_material.albedo_texture = null
	_premiere.stop()
	Session.travel.carry(null)
	_premiere = null


## The client was read, and the player is free in the lobby (EN7-A).
func _leave() -> void:
	if step == Step.OFF:
		return
	step = Step.OFF
	visible = false
	_interface.visible = false
	for id: int in _dolls.keys():
		_remove_doll(id)
	for player in _get_players():
		player.get_node("Body").visible = true
	_player.get_node("Interface").visible = true
	var view: OutsideView = _player.get_node("Head/OutsideView")
	view.show_view(view.view)


func _get_players() -> Array[Player]:
	var players: Array[Player] = [_player]
	players.append_array(_room_sync.remotes.values())
	return players


## Who takes longer to say hello sits down later, and who leaves the match gets up.
func _show_everyone() -> void:
	_player.get_node("Interface").visible = false
	var ids: Array[int] = []
	for player in _get_players():
		player.get_node("Body").visible = false
		ids.append(player.id)
		if not _dolls.has(player.id):
			_add_doll(player)
	for id: int in _dolls.keys():
		if id not in ids:
			_remove_doll(id)
	# The same seats on every PC.
	ids.sort()
	var time := Time.get_ticks_msec() / 1000.0
	for i in ids.size():
		var doll := _dolls[ids[i]]
		doll.position.x = (i - (ids.size() - 1) / 2.0) * SEAT_GAP
		var sway := sin(time * SWAY_SPEED + i * 1.9) * SWAY
		(doll.get_node("Torso") as Node3D).rotation.z = sway
		(doll.get_node("Torso/HeadBall") as Node3D).rotation.z = -sway * 2.0
		_get_face(doll).is_blinking = fmod(time + i * 0.7, BLINK_EVERY) < BLINK_TIME


func _add_doll(player: Player) -> void:
	var doll := Doll.make()
	_seats.add_child(doll)
	player.outfit.dress(doll)
	for side: String in ["Left", "Right"]:
		var mirror := Vector3(1, 1, 1) if side == "Left" else Vector3(1, -1, -1)
		(doll.get_node(side + "Leg") as Node3D).rotation_degrees = LEGS * mirror
		(doll.get_node("Torso/%sArm" % side) as Node3D).rotation_degrees = ARMS * mirror
	_get_face(doll).mood = _mood if step >= Step.REACTION else Face.Mood.CALM
	player.outfit_changed.connect(_dress_again.bind(player))
	_dolls[player.id] = doll


## The clothes of a friend arrive after the friend.
func _dress_again(player: Player) -> void:
	if _dolls.has(player.id):
		player.outfit.dress(_dolls[player.id])


func _remove_doll(id: int) -> void:
	_dolls[id].queue_free()
	_dolls.erase(id)


func _get_face(doll: Node3D) -> Face:
	return doll.get_node("Torso/HeadBall/Face")
