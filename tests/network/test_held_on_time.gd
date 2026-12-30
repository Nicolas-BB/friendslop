extends TwoRoomsTest
## The held prop follows the player with almost no delay, on the host and on the guest.

## 50 ms of network each way, in physics ticks.
const LAG := 3
## In radians per second: a calm turn.
const TURN_SPEED := 3.0
const PLACE := Vector3(3.0, 0.0, 3.0)


func _hold(who: Player, in_room: Node3D, prop_name: String) -> RigidBody3D:
	who.position = PLACE
	put_prop(get_prop_in(host_room, prop_name), PLACE + Vector3(0.0, 0.4, -1.35))
	await play(70)
	var prop := get_prop_in(in_room, prop_name)
	await _aim_at(who, prop)
	_get_hands(who).grab()
	assert_eq(_get_hands(who).held, prop)
	who.look_rotation = Vector3.ZERO
	await play(90)
	return prop


func _aim_at(who: Player, prop: Node3D) -> void:
	var direction := (prop.global_position - who.head.global_position).normalized()
	who.look_rotation = Vector3(asin(direction.y), atan2(-direction.x, -direction.z), 0.0)
	await play(20)


func _get_hands(who: Player) -> Grabber:
	return who.get_node("%Grabber")


## To which side of the player the prop is.
func _get_side(who: Player, prop: Node3D) -> float:
	var direction := prop.global_position - who.head.global_position
	return atan2(-direction.x, -direction.z)


## How late the prop is in a steady turn, in seconds.
func _measure_delay(who: Player, prop: RigidBody3D) -> float:
	var rest := _get_side(who, prop)
	var late := 0.0
	for i in 60:
		who.look_rotation.y = i * TURN_SPEED / 60.0
		await play(1)
		if i >= 40:
			var side := _get_side(who, prop)
			late += angle_difference(side, who.look_rotation.y + rest) / 20.0
	return late / TURN_SPEED


func test_the_held_prop_is_almost_never_late(
	case: Array = use_parameters(
		[["host", "Ball"], ["host", "CrateA"], ["guest", "Ball"], ["guest", "CrateA"]]
	)
) -> void:
	await connect_both(LAG)
	var is_host: bool = case[0] == "host"
	var who := host_player if is_host else guest_player
	var other := guest_player if is_host else host_player
	other.position = Vector3(-3.0, 0.0, -1.5)
	var prop := await _hold(who, host_room if is_host else guest_room, case[1])
	assert_between(await _measure_delay(who, prop), 0.02, 0.08)
	await play(30)
	var side := _get_side(who, prop)
	await play(30)
	assert_almost_eq(_get_side(who, prop), side, 0.03, "it stops soon")


func test_what_the_guest_throws_flies_at_once_and_ends_where_the_host_says(
	prop_name: String = use_parameters(["Ball", "CrateA"])
) -> void:
	await connect_both(LAG)
	host_player.position = Vector3(-3.0, 0.0, -1.5)
	var seen := await _hold(guest_player, guest_room, prop_name)
	var from := seen.global_position
	_get_hands(guest_player).throw()
	await play(6)
	assert_gt(seen.global_position.distance_to(from), 0.5, "no wait for the host")
	var last := seen.global_position
	var biggest_step := 0.0
	for i in 200:
		await play(1)
		biggest_step = maxf(biggest_step, seen.global_position.distance_to(last))
		last = seen.global_position
	assert_lt(biggest_step, 0.3, "it never jumps to another place")
	assert_true(seen.freeze, "the host moves it again")
	# The ball rolls for a while, and what the guest sees of it is always a little late.
	await play(200)
	var real := get_prop_in(host_room, prop_name)
	assert_lt(seen.global_position.distance_to(real.global_position), 0.1)


func test_a_prop_let_go_by_the_guest_is_given_back_to_the_host() -> void:
	await connect_both(LAG)
	host_player.position = Vector3(-3.0, 0.0, -1.5)
	var seen := await _hold(guest_player, guest_room, "CrateA")
	assert_false(seen.freeze)
	_get_hands(guest_player).release()
	await play(150)
	assert_true(seen.freeze)
	var real := get_prop_in(host_room, "CrateA")
	assert_lt(seen.global_position.distance_to(real.global_position), 0.01)


func test_a_prop_held_by_both_is_moved_only_by_the_host() -> void:
	await connect_both(LAG)
	host_player.position = PLACE + Vector3(0.0, 0.0, -2.7)
	var seen := await _hold(guest_player, guest_room, "CrateA")
	var real := get_prop_in(host_room, "CrateA")
	await _aim_at(host_player, real)
	_get_hands(host_player).grab()
	assert_eq(_get_hands(host_player).held, real)
	await play(60)
	assert_true(seen.freeze)
	var fastest := 0.0
	for i in 60:
		await play(1)
		fastest = maxf(fastest, real.linear_velocity.length())
	assert_lt(fastest, 0.3, "the two do not shake it")
	assert_lt(seen.global_position.distance_to(real.global_position), 0.05)
	_get_hands(host_player).release()
	await play(30)
	assert_false(seen.freeze, "only the guest holds it again")
	assert_eq(_get_hands(guest_player).held, seen)
