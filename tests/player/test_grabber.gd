extends RoomTest
## Grabbing, carrying and throwing props.

## How far the middle of a hand is from the surface it touches.
const HAND_RADIUS := 0.1


func _grab_top_crate() -> RigidBody3D:
	var crate := get_prop("CrateD")
	await ticks(60)
	put_player(Vector3(-2.32, 0.0, 0.0))
	await ticks(30)
	await aim_and_grab(crate)
	return crate


func _get_gap(hand_path: String, prop: RigidBody3D) -> float:
	var hand: Node3D = body.get_node(hand_path)
	var distance := hand.global_position.distance_to(prop.global_position)
	return distance - grabber.held_radius - HAND_RADIUS


func test_carries_a_crate_through_a_half_turn() -> void:
	var crate := await _grab_top_crate()
	assert_eq(grabber.held, crate)
	var from := player.look_rotation.y
	for i in 60:
		player.look_rotation = Vector3(0.0, from + PI * (i + 1) / 60.0, 0.0)
		await ticks(1)
	await ticks(180)
	assert_eq(grabber.held, crate)
	var hold_position := grabber.global_transform * Grabber.HOLD_POINT
	assert_lt(hold_position.distance_to(crate.to_global(grabber.grab_point)), 0.1)
	assert_gt(crate.global_position.distance_to(head.global_position), 1.0, "crates stay far")


func test_throws_a_crate_and_it_becomes_solid_again() -> void:
	var crate := get_prop("CrateD")
	await pick_up(crate)
	player.look_rotation = Vector3.ZERO
	await ticks(90)
	var from := crate.global_position
	grabber.throw()
	await ticks(2)
	assert_gt(crate.linear_velocity.length(), 7.0)
	await ticks(90)
	assert_gt(crate.global_position.distance_to(from), 2.0)
	assert_eq(player.get_collision_exceptions().size(), 0)


func test_the_heavy_crate_can_be_grabbed_but_not_lifted() -> void:
	var crate := get_prop("HeavyCrate")
	await ticks(60)
	put_player(crate.position * Vector3(1.0, 0.0, 1.0) + Vector3(0.0, 0.0, 1.5))
	await ticks(20)
	await aim_and_grab(crate)
	assert_eq(grabber.held, crate)
	player.look_rotation = Vector3(0.6, 0.0, 0.0)
	await ticks(90)
	assert_lt(crate.position.y, 0.75)


func test_nobody_flies_by_jumping_on_a_held_prop(
	prop_name: String = use_parameters(["SodaCan", "Ball"])
) -> void:
	var prop := get_prop(prop_name)
	await pick_up(prop)
	assert_eq(grabber.held, prop)
	player.look_rotation = Vector3(-1.4, 0.0, 0.0)
	var highest := 0.0
	Input.action_press("jump")
	for i in 120:
		await ticks(1)
		highest = maxf(highest, player.position.y)
	Input.action_release("jump")
	assert_lt(highest, 1.2)


func test_the_can_stands_in_the_right_hand() -> void:
	var can := get_prop("SodaCan")
	await pick_up(can, LANE, Basis(Vector3.RIGHT, 1.2))
	player.look_rotation = Vector3.ZERO
	await ticks(120)
	assert_eq(grabber.held, can)
	assert_almost_eq(_get_gap("Torso/RightArm/Hand", can), 0.0, 0.06)
	assert_gt(_get_gap("Torso/LeftArm/Hand", can), 0.2, "the left arm is free")
	assert_lt(get_tilt(can), 3.0)


func test_the_ball_is_held_between_the_two_hands() -> void:
	var ball := get_prop("Ball")
	await pick_up(ball)
	player.look_rotation = Vector3.ZERO
	await ticks(120)
	assert_eq(grabber.held, ball)
	assert_almost_eq(_get_gap("Torso/RightArm/Hand", ball), 0.0, 0.06)
	assert_almost_eq(_get_gap("Torso/LeftArm/Hand", ball), 0.0, 0.06)


func test_light_props_stay_in_the_hands_while_moving_and_fly_when_thrown(
	prop_name: String = use_parameters(["SodaCan", "Ball"])
) -> void:
	var prop := get_prop(prop_name)
	# The way back is a curve of more than 4 m to the east, which ends before the doors.
	await pick_up(prop, Vector3(0.0, 0.0, 3.0))
	player.look_rotation = Vector3.ZERO
	await ticks(120)
	var closest := INF
	Input.action_press("move_back")
	for i in 90:
		player.look_rotation = Vector3(sin(i / 12.0), i / 30.0, 0.0)
		await ticks(1)
		closest = minf(closest, prop.global_position.distance_to(head.global_position))
	Input.action_release("move_back")
	assert_eq(grabber.held, prop)
	assert_gt(closest, 0.2, "never inside the head")
	player.look_rotation = Vector3.ZERO
	await ticks(60)
	grabber.throw()
	await ticks(3)
	assert_lt(prop.linear_velocity.z, -7.0)
	await ticks(150)
	assert_eq(player.get_collision_exceptions().size(), 0, "solid again")
	assert_eq(fall.state, PlayerFall.State.STANDING)
	assert_inside_room(prop)
