extends RoomTest
## Two rooms in the same process, each in a world of its own, talking through a real
## connection: one is the host and the other is the guest.

const PORT := 7799

## The room of [RoomTest] is not used here.
var host_room: Node3D
var guest_room: Node3D
var host: RoomSync
var guest: RoomSync
var host_player: Player
var guest_player: Player


func before_each() -> void:
	get_tree().root.size = SCREEN_SIZE
	host_room = _add_room("HostSide")
	guest_room = _add_room("GuestSide")
	host = host_room.get_node("RoomSync")
	guest = guest_room.get_node("RoomSync")
	host_player = host_room.get_node("Player")
	guest_player = guest_room.get_node("Player")
	await ticks(60)


func after_each() -> void:
	super()
	for side: String in ["HostSide", "GuestSide"]:
		var path := get_node(side).get_path()
		var api := get_tree().get_multiplayer(path)
		api.multiplayer_peer.close()
		get_tree().set_multiplayer(null, path)


func _add_room(side_name: String) -> Node3D:
	var side := SubViewport.new()
	side.name = side_name
	side.own_world_3d = true
	add_child_autofree(side)
	get_tree().set_multiplayer(MultiplayerAPI.create_default_interface(), side.get_path())
	var new_room: Node3D = ROOM.instantiate()
	side.add_child(new_room)
	return new_room


func _connect_both(lag := 0) -> void:
	host.outbox.lag = lag
	guest.outbox.lag = lag
	host.names[RoomSync.HOST_ID] = "Ana"
	guest.player_name = "  Bia\n"
	var server := ENetMultiplayerPeer.new()
	assert_eq(server.create_server(PORT), OK)
	host.multiplayer.multiplayer_peer = server
	guest.multiplayer.connected_to_server.connect(guest.enter)
	var client := ENetMultiplayerPeer.new()
	assert_eq(client.create_client("127.0.0.1", PORT), OK)
	guest.multiplayer.multiplayer_peer = client
	for i in 2000:
		if not host.remotes.is_empty() and not guest.remotes.is_empty():
			break
		# The connection takes real time, and here the game runs faster than that.
		OS.delay_msec(1)
		await ticks(1)
	assert_eq(host.remotes.size(), 1)
	assert_eq(guest.remotes.size(), 1)
	await _play(60)


## Lets the game go on slowly enough for the messages to arrive in the right tick.
func _play(count: int) -> void:
	for i in count:
		OS.delay_msec(1)
		await ticks(1)


func _get_guest_on_host() -> Player:
	return host.remotes.values()[0]


func _get_host_on_guest() -> Player:
	return guest.remotes[RoomSync.HOST_ID]


func _prop(in_room: Node3D, prop_name: String) -> RigidBody3D:
	return in_room.get_node("Props/" + prop_name)


func _look_at(who: Player, target: Vector3) -> void:
	var direction := (target - who.head.global_position).normalized()
	who.look_rotation = Vector3(asin(direction.y), atan2(-direction.x, -direction.z), 0.0)


func _grab(who: Player, in_room: Node3D, prop_name: String) -> void:
	_look_at(who, _prop(in_room, prop_name).global_position)
	await _play(20)
	(who.get_node("%Grabber") as Grabber).grab()
	assert_eq((who.get_node("%Grabber") as Grabber).held, _prop(in_room, prop_name))


func test_each_one_sees_the_other_in_the_right_place() -> void:
	await _connect_both()
	assert_almost_eq(guest_player.position.x, RoomSync.SPOTS[1].x, 0.01, "a spot of its own")
	guest_player.position = Vector3(4.0, 0.0, 2.0)
	guest_player.look_rotation = Vector3(0.3, 1.0, 0.0)
	host_player.position = Vector3(-4.0, 0.0, 4.0)
	await _play(40)
	assert_lt(_get_guest_on_host().position.distance_to(guest_player.position), 0.05)
	assert_almost_eq(_get_guest_on_host().look_rotation, Vector3(0.3, 1.0, 0.0), Vector3.ONE * 0.01)
	assert_lt(_get_host_on_guest().position.distance_to(host_player.position), 0.05)


func test_everyone_knows_the_names() -> void:
	await _connect_both()
	for side: RoomSync in [host, guest]:
		assert_eq(side.names.values(), ["Ana", "Bia"])


func test_the_view_stays_with_the_own_player() -> void:
	await _connect_both()
	for in_room: Node3D in [host_room, guest_room]:
		var camera := in_room.get_viewport().get_camera_3d()
		assert_eq(camera, in_room.get_node("Player/Head/Camera"))


func test_the_host_moves_the_props_of_everyone() -> void:
	await _connect_both()
	_prop(host_room, "Ball").linear_velocity = Vector3(2.0, 3.0, 2.0)
	await _play(200)
	for prop: Node3D in host_room.get_node("Props").get_children():
		var copy: Node3D = guest_room.get_node("Props").get_node(NodePath(prop.name))
		# The ball still rolls, and the copies are a little in the past.
		assert_lt(copy.global_position.distance_to(prop.global_position), 0.15, str(prop.name))


func test_the_guest_carries_and_throws_a_prop() -> void:
	await _connect_both()
	guest_player.position = Vector3(2.0, 0.0, 0.4)
	await _play(20)
	await _grab(guest_player, guest_room, "Ball")
	guest_player.look_rotation = Vector3(0.0, PI / 2.0, 0.0)
	await _play(120)
	var ball := _prop(host_room, "Ball")
	assert_gt(ball.global_position.y, 0.7, "the host sees it in the hands")
	assert_eq((_get_guest_on_host().get_node("%Grabber") as Grabber).held, ball)
	(guest_player.get_node("%Grabber") as Grabber).throw()
	await _play(6)
	assert_lt(ball.linear_velocity.x, -5.0)
	assert_null((_get_guest_on_host().get_node("%Grabber") as Grabber).held)


func test_the_guest_pushes_the_heavy_crate() -> void:
	await _connect_both()
	host_player.position = Vector3(4.0, 0.0, 4.0)
	host_player.set_physics_process(false)
	guest_player.position = Vector3(0.0, 0.0, 1.0)
	var from := _prop(host_room, "HeavyCrate").global_position.z
	Input.action_press("move_forward")
	await _play(150)
	Input.action_release("move_forward")
	assert_lt(_prop(host_room, "HeavyCrate").global_position.z, from - 0.1)


func test_two_players_pull_the_same_crate(lag: int = use_parameters([0, 6])) -> void:
	await _connect_both(lag)
	# One at each side of the crate, which must stay between them while both pull.
	host_player.position = Vector3(1.6, 0.0, -1.5)
	guest_player.position = Vector3(-1.6, 0.0, -1.5)
	await _play(30)
	await _grab(host_player, host_room, "HeavyCrate")
	await _grab(guest_player, guest_room, "HeavyCrate")
	await _play(60)
	var crate := _prop(host_room, "HeavyCrate")
	assert_eq(crate.get_meta(Grabber.HOLDERS_META), 2)
	assert_eq(crate.angular_damp, Grabber.HELD_ANGULAR_DAMP)
	# Walks away with the crate: only the guest pulls it now.
	(host_player.get_node("%Grabber") as Grabber).release()
	assert_eq(crate.angular_damp, Grabber.HELD_ANGULAR_DAMP, "the other one still holds it")
	var from := crate.global_position.x
	for i in 60:
		guest_player.position.x -= 0.02
		await _play(1)
	await _play(60)
	assert_lt(crate.global_position.x, from - 0.4)
	assert_eq((guest_player.get_node("%Grabber") as Grabber).held, _prop(guest_room, "HeavyCrate"))
	(guest_player.get_node("%Grabber") as Grabber).release()
	await _play(30)
	assert_ne(crate.angular_damp, Grabber.HELD_ANGULAR_DAMP, "nobody holds it")


func test_a_prop_that_slips_away_leaves_the_hands_of_the_guest() -> void:
	await _connect_both()
	guest_player.position = Vector3(2.0, 0.0, 0.4)
	await _play(20)
	await _grab(guest_player, guest_room, "Ball")
	await _play(20)
	_prop(host_room, "Ball").global_position = Vector3(-4.0, 1.0, 4.0)
	await _play(30)
	assert_null((guest_player.get_node("%Grabber") as Grabber).held)


func test_who_leaves_disappears_and_drops_the_prop() -> void:
	await _connect_both()
	guest_player.position = Vector3(2.0, 0.0, 0.4)
	await _play(20)
	await _grab(guest_player, guest_room, "Ball")
	await _play(20)
	guest.stop()
	guest_player.set_physics_process(false)
	guest.multiplayer.multiplayer_peer.close()
	guest.multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	for i in 300:
		if host.remotes.is_empty():
			break
		await _play(1)
	assert_eq(host.remotes.size(), 0)
	assert_eq(_prop(host_room, "Ball").get_meta(Grabber.HOLDERS_META), 0)
	assert_false(host_player.has_company)
	assert_eq(host.names.values(), ["Ana"])
