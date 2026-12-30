class_name TwoRoomsTest
extends RoomTest
## Two rooms in the same process, each in a world of its own, talking through a real
## connection: one is the host and the other is the guest.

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


func connect_both(lag := 0) -> void:
	host.outbox.lag = lag
	guest.outbox.lag = lag
	host.names[RoomSync.HOST_ID] = "Ana"
	guest.player_name = "  Bia\n"
	var server := ENetMultiplayerPeer.new()
	# Any free port, so the test files can run at the same time.
	assert_eq(server.create_server(0), OK)
	host.multiplayer.multiplayer_peer = server
	guest.multiplayer.connected_to_server.connect(guest.enter)
	var client := ENetMultiplayerPeer.new()
	assert_eq(client.create_client("127.0.0.1", server.host.get_local_port()), OK)
	guest.multiplayer.multiplayer_peer = client
	for i in 2000:
		if not host.remotes.is_empty() and not guest.remotes.is_empty():
			break
		# The connection takes real time, and here the game runs faster than that.
		OS.delay_msec(1)
		await ticks(1)
	assert_eq(host.remotes.size(), 1)
	assert_eq(guest.remotes.size(), 1)
	await play(60)


## Lets the game go on slowly enough for the messages to arrive in the right tick.
func play(count: int) -> void:
	for i in count:
		OS.delay_msec(1)
		await ticks(1)


func leave_as_guest() -> void:
	guest.stop()
	guest_player.set_physics_process(false)
	guest.multiplayer.multiplayer_peer.close()
	guest.multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	for i in 300:
		if host.remotes.is_empty():
			break
		await play(1)
	await play(2)


func get_guest_on_host() -> Player:
	return host.remotes.values()[0]


func get_host_on_guest() -> Player:
	return guest.remotes[RoomSync.HOST_ID]


func get_prop_in(in_room: Node3D, prop_name: String) -> RigidBody3D:
	return in_room.get_node("Props/" + prop_name)


func _add_room(side_name: String) -> Node3D:
	var side := SubViewport.new()
	side.name = side_name
	side.own_world_3d = true
	add_child_autofree(side)
	get_tree().set_multiplayer(MultiplayerAPI.create_default_interface(), side.get_path())
	var new_room: Node3D = ROOM.instantiate()
	side.add_child(new_room)
	return new_room
