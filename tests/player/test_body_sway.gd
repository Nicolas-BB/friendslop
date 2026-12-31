extends RoomTest
## The wobble of the visible body (F1-A) and the views from outside.

var torso: Node3D
## The least and the greatest rotation seen by [method _watch].
var low: Vector3
var high: Vector3


func before_each() -> void:
	super()
	torso = body.get_node("Torso")
	# The longest stretch with no furniture on the way.
	put_player(Vector3(2.9, 0.0, 4.6))
	await ticks(180)


func _watch(node: Node3D, count: int) -> void:
	low = Vector3.INF
	high = -Vector3.INF
	for i in count:
		await ticks(1)
		low = low.min(node.rotation)
		high = high.max(node.rotation)


func test_stands_still_when_resting() -> void:
	await _watch(torso, 60)
	assert_lt((high - low).length(), 0.01)
	assert_almost_eq(body.global_position.y, 0.0, 0.01)


func test_the_top_is_late_when_starting_and_braking() -> void:
	Input.action_press("move_forward")
	await _watch(torso, 12)
	assert_gt(high.x, 0.05, "stays behind when starting")
	await _watch(body.get_node("LeftLeg"), 60)
	assert_gt(high.x - low.x, 0.8, "legs swing")
	await _watch(torso, 30)
	assert_lt((high.x + low.x) / 2.0, -0.02, "leans forward at full speed")
	Input.action_release("move_forward")
	await _watch(torso, 20)
	assert_lt(low.x, -0.15, "goes ahead when braking")
	await ticks(200)
	await _watch(torso, 30)
	assert_lt((high - low).length(), 0.02, "the wobble dies")


func test_the_arms_swing_when_walking_sideways() -> void:
	Input.action_press("move_right")
	await _watch(torso.get_node("RightArm"), 60)
	assert_gt((high - low).length(), 0.05)


func test_stretches_and_squashes_in_a_jump() -> void:
	await hold_action("jump", 2)
	var arm: Node3D = torso.get_node("RightArm")
	var shortest := 1.0
	var tallest := 1.0
	var arm_highest := 0.0
	for i in 100:
		await ticks(1)
		shortest = minf(shortest, body.scale.y)
		tallest = maxf(tallest, body.scale.y)
		arm_highest = maxf(arm_highest, arm.rotation.z)
	assert_gt(tallest, 1.03)
	assert_between(shortest, 0.69, 0.97)
	assert_gt(arm_highest, 1.2, "the arms rise in the air")


func test_follows_two_full_turns_by_the_short_way() -> void:
	var worst := 0.0
	for i in 120:
		player.look_rotation = Vector3(0.0, wrapf(TAU * (i + 1) / 60.0, -PI, PI), 0.0)
		await ticks(1)
		var late := absf(angle_difference(body.rotation.y, player.look_rotation.y))
		worst = maxf(worst, late)
	assert_lt(worst, 1.6)
	await ticks(90)
	assert_almost_eq(angle_difference(body.rotation.y, player.look_rotation.y), 0.0, 0.02)


func test_the_eyes_look_where_the_player_looks() -> void:
	var eye: MeshInstance3D = torso.get_node("HeadBall/Face/LeftEye")
	var middle := eye.to_global(eye.get_aabb().get_center())
	assert_lt(head.to_local(middle).z, -0.2)


func test_the_view_key_goes_through_the_views_and_back() -> void:
	var cameras: Array[String] = []
	for i in 3:
		press("toggle_view")
		await ticks(5)
		cameras.append(str(get_viewport().get_camera_3d().name))
	assert_eq(cameras, ["OutsideCamera", "OutsideCamera", "Camera"] as Array[String])
