extends TwoRoomsTest
## Everyone has to confirm before the commercial goes to the client (FI2-A, EN2-A).

const NEIGHBORHOOD := preload("res://game/missions/neighborhood/neighborhood.tscn")

var on_host: ClientDelivery
var on_guest: ClientDelivery
var departures := 0


func before_each() -> void:
	await super()
	on_host = host_room.get_node("ClientDelivery")
	on_guest = guest_room.get_node("ClientDelivery")
	departures = 0
	on_host.depart = func(_to: int, _work: RoomWork, _verdict: ClientVerdict) -> void:
		departures += 1


func _add_room(side_name: String) -> Node3D:
	var side := SubViewport.new()
	side.name = side_name
	side.own_world_3d = true
	add_child_autofree(side)
	get_tree().set_multiplayer(MultiplayerAPI.create_default_interface(), side.get_path())
	var new_room: Node3D = NEIGHBORHOOD.instantiate()
	side.add_child(new_room)
	return new_room


func _connect_with_scenes(lag := 0) -> void:
	var recorder_there := (get_prop_in(host_room, "Camcorder") as Camcorder).recorder
	recorder_there.press(true)
	await play(40)
	recorder_there.press(true)
	for i in 3:
		(host_room.get_node("EditingComputer") as EditingComputer).choose(
			i, recorder_there.clips[0]
		)
	await connect_both(lag)
	await play(60)


func test_leaves_only_with_the_answer_of_both(lag: int = use_parameters([0, 3])) -> void:
	await _connect_with_scenes(lag)
	on_guest.ask()
	await play(15)
	assert_true(on_host.is_asking)
	assert_true(on_guest.is_asking)
	on_guest.answer(true)
	await play(15)
	assert_true(on_guest.has_confirmed())
	assert_eq(on_host.votes.size(), 1)
	assert_eq(departures, 0)
	on_host.answer(true)
	await play(5)
	assert_eq(departures, 1)


func test_one_refusal_cancels_for_both() -> void:
	await _connect_with_scenes()
	on_host.ask()
	on_host.answer(true)
	await play(15)
	on_guest.answer(false)
	await play(15)
	assert_false(on_host.is_asking)
	assert_false(on_guest.is_asking)
	var panel: DeliveryPanel = guest_room.get_node("DeliveryPanel")
	assert_eq(panel._text.text, "Bia recusou.")
	assert_eq(departures, 0)


func test_does_not_wait_for_who_left() -> void:
	await _connect_with_scenes()
	on_host.ask()
	on_host.answer(true)
	await play(10)
	assert_eq(departures, 0)
	await leave_as_guest()
	await play(5)
	assert_eq(departures, 1)
