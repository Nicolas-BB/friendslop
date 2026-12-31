extends TwoRoomsTest
## The doors are the same on every PC, and open with no wait for who pushes them.

## 50 ms of network each way, in physics ticks.
const LAG := 3
const WAY := Vector3(4.6, 0.0, -3.0)
const DOOR := "LoungeDoorA"


func _get_door(in_room: Node3D) -> Door:
	return in_room.get_node("Props/" + DOOR)


## Both players read the same keys, so the other one waits far away, against a wall.
func _walk_through(who: Player, other: Player, count: int) -> void:
	other.position = Vector3(-3.0, 0.0, 5.5)
	other.look_rotation.y = PI
	who.position = WAY
	who.look_rotation.y = -PI / 2.0
	await play(30)
	await _go(count)


func _go(count: int) -> void:
	Input.action_press("move_forward")
	await play(count)
	Input.action_release("move_forward")


func test_the_doors_open_and_close_on_both(who: String = use_parameters(["host", "guest"])) -> void:
	await connect_both(LAG)
	var is_host := who == "host"
	var walker := host_player if is_host else guest_player
	await _walk_through(walker, guest_player if is_host else host_player, 40)
	assert_gt(absf(_get_door(host_room).get_angle()), deg_to_rad(20.0), "open on the host")
	assert_gt(absf(_get_door(guest_room).get_angle()), deg_to_rad(20.0), "open on the guest")
	await _go(40)
	assert_gt(walker.position.x, 7.5)
	await play(400)
	assert_almost_eq(_get_door(host_room).get_angle(), 0.0, 0.05)
	assert_almost_eq(_get_door(guest_room).get_angle(), 0.0, 0.05)
	assert_true(_get_door(guest_room).freeze, "a copy again")
	assert_true(walker.is_standing())


func test_the_door_does_not_hold_back_the_guest() -> void:
	await connect_both(LAG)
	await _walk_through(guest_player, host_player, 1)
	var stopped := 0
	Input.action_press("move_forward")
	for i in 60:
		var before := guest_player.position.x
		await play(1)
		if i > 15 and guest_player.position.x - before < 0.01:
			stopped += 1
	Input.action_release("move_forward")
	assert_gt(guest_player.position.x, 7.5)
	# Waiting for the host would take twice the lag, and some more.
	assert_lt(stopped, LAG + 1, "only the moment of the touch")


func test_a_slam_knocks_down_the_guest() -> void:
	await connect_both(LAG)
	guest_player.position = Vector3(6.95, 0.0, -3.3)
	await play(40)
	var door := _get_door(host_room)
	door.slam(door.global_position, Vector3.RIGHT)
	await play(30)
	assert_false(guest_player.is_standing())
