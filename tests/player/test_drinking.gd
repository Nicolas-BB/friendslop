extends RoomTest
## The gesture of drinking the can (M3-A).

var can: SodaCan
var body_head: Node3D
var arm: Node3D
var hand: Node3D


func before_each() -> void:
	super()
	can = get_prop("SodaCan")
	body_head = body.get_node("Torso/HeadBall")
	arm = body.get_node("Torso/RightArm")
	hand = arm.get_node("Hand")


func _hold_can() -> void:
	await pick_up(can, Vector3(3.0, 0.0, 1.0))
	player.look_rotation = Vector3.ZERO
	await ticks(90)


func test_nothing_happens_with_no_can() -> void:
	await hold_action("drink", 20)
	assert_false(grabber.is_drinking())


func test_the_can_is_tipped_at_the_mouth() -> void:
	await _hold_can()
	assert_eq(grabber.held, can)
	Input.action_press("drink")
	var fastest := 0.0
	for i in 90:
		await ticks(1)
		fastest = maxf(fastest, can.linear_velocity.length())
	var mouth := body_head.global_transform * Vector3(0.0, 0.24, -0.34)
	var top := can.global_transform * Vector3(0.0, 0.1, 0.0)
	assert_lt(top.distance_to(mouth), 0.06)
	assert_gt(get_tilt(can), 90.0)
	assert_lt(hand.global_position.distance_to(can.global_position), 0.17)
	assert_lt(fastest, 9.0, "no violent pull")


func test_the_can_follows_the_mouth_while_walking() -> void:
	await _hold_can()
	Input.action_press("drink")
	await ticks(90)
	Input.action_press("move_back")
	var worst := 0.0
	for i in 60:
		player.look_rotation = Vector3(sin(i / 10.0) * 0.4, i / 40.0, 0.0)
		await ticks(1)
		var mouth := body_head.global_transform * SodaCan.MOUTH_POINT
		worst = maxf(worst, can.global_position.distance_to(mouth))
	assert_lt(worst, 0.2)
	assert_eq(grabber.held, can)


func test_the_can_goes_back_to_the_hand_after_drinking() -> void:
	await _hold_can()
	await hold_action("drink", 60)
	await ticks(90)
	var hold_position := grabber.global_transform * Grabber.ONE_HAND_POINT
	assert_lt(can.global_position.distance_to(hold_position), 0.05)
	assert_lt(hand.global_position.distance_to(can.global_position), 0.2)


func test_falling_drops_the_can_and_leaves_the_arm_normal() -> void:
	await _hold_can()
	Input.action_press("drink")
	await ticks(60)
	fall.fall()
	await ticks(90)
	assert_null(grabber.held)
	assert_false(grabber.is_drinking())
	assert_almost_eq(arm.global_basis.y.length(), 1.0, 0.01, "the fallen arm is not stretched")
	Input.action_release("drink")
	fall.rise()
	await ticks(90)
	assert_almost_eq(arm.scale, Vector3.ONE, Vector3.ONE * 0.001)
