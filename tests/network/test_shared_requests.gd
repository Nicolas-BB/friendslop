extends TwoRoomsTest
## The same requests on every PC (NV5-A), and the one that needs a friend.

const NEIGHBORHOOD := preload("res://game/missions/neighborhood/neighborhood.tscn")
const CARRY_IN_PARK := 6
const TORSO := 0
const IN_PARK := Vector3(32.0, 0.1, 4.0)


func _add_room(side_name: String) -> Node3D:
	var side := SubViewport.new()
	side.name = side_name
	side.own_world_3d = true
	add_child_autofree(side)
	get_tree().set_multiplayer(MultiplayerAPI.create_default_interface(), side.get_path())
	var new_room: Node3D = NEIGHBORHOOD.instantiate()
	side.add_child(new_room)
	return new_room


func test_the_guest_hears_the_requests_of_the_host() -> void:
	var of_host: ClientRequests = host_room.get_node("ClientRequests")
	var of_guest: ClientRequests = guest_room.get_node("ClientRequests")
	of_guest.drawn = []
	await connect_both(3)
	assert_eq(of_host.drawn.size(), 3)
	assert_eq(of_guest.drawn, of_host.drawn)
	var clues: Label = guest_room.get_node("RequestPaper/Paper/Texts/Clues")
	assert_eq(clues.text, of_host.get_text())
	assert_eq(guest_room.get_node("EditingComputer").briefing, of_host.get_text())


func test_carrying_a_fallen_friend_in_the_park() -> void:
	await connect_both()
	host_player.position = IN_PARK + Vector3(4.0, 0.0, 0.0)
	guest_player.position = IN_PARK
	guest_player.look_rotation = Vector3(0.0, PI / 2.0, 0.0)
	await play(20)
	(guest_player.get_node("Fall") as PlayerFall).fall()
	await play(150)
	assert_false(await _is_carried(), "only fallen, with the friend beside")
	var part := (get_guest_on_host().get_node("Fall") as PlayerFall).get_part(TORSO)
	var shape: Node3D = part.get_node("Shape")
	host_player.position = shape.global_position * Vector3(1.0, 0.0, 1.0) + Vector3(1.2, 0.1, 0.0)
	await play(15)
	var way := (shape.global_position - host_player.head.global_position).normalized()
	host_player.look_rotation = Vector3(asin(way.y), atan2(-way.x, -way.z), 0.0)
	await play(2)
	(host_player.get_node("%Grabber") as Grabber).grab()
	host_player.look_rotation.x = 0.2
	await play(60)
	assert_true(await _is_carried())


## As the host films it, and as the guest gets the clip.
func _is_carried() -> bool:
	var clip := Clip.new()
	var at := host_player.position
	var lens := Transform3D(Basis.IDENTITY, at + Vector3(0.0, 1.5, 6.0)).looking_at(at)
	for i in 80:
		await play(1)
		clip.add_frame(lens, host_room)
	var request := ClientRequest.get_all()[CARRY_IN_PARK]
	var is_shown := RequestJudge.new(clip, host_room).is_shown(request)
	var copy := Clip.from_bytes(clip.to_bytes())
	assert_eq(RequestJudge.new(copy, guest_room).is_shown(request), is_shown)
	return is_shown
