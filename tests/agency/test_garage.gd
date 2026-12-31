extends RoomTest
## The big garage with the open gate and the parked car (GA1-A to GA3-A).

const EAST := -PI / 2.0
## The inner face of the invisible barrier in the open gate.
const BARRIER := 16.65
const CAR := Vector3(11.9, 0.0, 5.2)
const PLATFORM_HEIGHT := 0.06


func _walk(from: Vector3, yaw: float, count: int) -> void:
	put_player(from)
	player.look_rotation = Vector3(0.0, yaw, 0.0)
	await ticks(5)
	await hold_action("move_forward", count)


func test_nobody_walks_out_through_the_open_gate() -> void:
	await _walk(Vector3(14.6, 0.0, 4.5), EAST, 120)
	assert_between(player.position.x, 15.8, BARRIER)
	assert_almost_eq(player.position.y, 0.0, 0.05)


func test_nothing_flies_out_through_the_open_gate() -> void:
	var ball := get_prop("Ball")
	put_prop(ball, Vector3(14.6, 1.5, 5.5))
	await ticks(1)
	ball.linear_velocity = Vector3(12.0, 3.0, 0.0)
	var farthest := 0.0
	for i in 90:
		await ticks(1)
		farthest = maxf(farthest, ball.global_position.x)
	assert_gt(farthest, 16.0, "reached the gate")
	assert_lt(farthest, BARRIER)


func test_steps_on_the_platform_and_stops_at_the_car() -> void:
	# Straight at the side of the car, which is parked at an angle.
	var side: Vector3 = room.get_node("Agency/Garage/Car").global_basis.x
	await _walk(CAR + side * 3.2, atan2(side.x, side.z), 90)
	assert_almost_eq(player.position.y, PLATFORM_HEIGHT, 0.03)
	var distance := (player.position - CAR).slide(Vector3.UP).length()
	assert_between(distance, 0.8, 1.6)
	assert_true(player.is_standing())


func test_a_thrown_cone_flies() -> void:
	var cone := get_prop("ConeA")
	await pick_up(cone)
	assert_eq(grabber.held, cone)
	player.look_rotation.x = 0.0
	await ticks(60)
	grabber.throw()
	await ticks(5)
	assert_gt(cone.linear_velocity.length(), 4.0)
