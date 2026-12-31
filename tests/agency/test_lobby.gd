extends RoomTest
## The tall lobby of the agency, with the stairs and the gallery (MP1-A, MP2-A).

const GALLERY_HEIGHT := 3.0
const STAIRS_FOOT := Vector3(-5.3, 0.0, 5.4)


func _walk(yaw: float, count: int) -> void:
	player.look_rotation = Vector3(0.0, yaw, 0.0)
	await hold_action("move_forward", count)


func test_climbs_the_stairs_and_walks_around_the_gallery() -> void:
	put_player(STAIRS_FOOT)
	await ticks(5)
	await _walk(0.0, 145)
	assert_almost_eq(player.position.y, GALLERY_HEIGHT, 0.1)
	assert_lt(player.position.z, -3.0)
	put_player(Vector3(-5.0, GALLERY_HEIGHT + 0.05, -5.2))
	await _walk(-PI / 2.0, 140)
	assert_gt(player.position.x, 4.5, "crossed to the other side")
	await _walk(PI, 90)
	assert_almost_eq(player.position.y, GALLERY_HEIGHT, 0.1, "the railing holds")
	assert_true(player.is_standing())


func test_comes_down_the_stairs_on_the_feet() -> void:
	put_player(Vector3(-5.3, GALLERY_HEIGHT + 0.05, -0.5))
	await ticks(10)
	var airborne := 0
	player.look_rotation = Vector3(0.0, PI, 0.0)
	Input.action_press("move_forward")
	for i in 85:
		await ticks(1)
		airborne += int(not player.is_on_floor())
	Input.action_release("move_forward")
	await ticks(10)
	assert_almost_eq(player.position.y, 0.0, 0.05)
	assert_lt(airborne, 5, "never jumps from step to step")
	assert_true(player.is_standing())


func test_falling_from_the_gallery_knocks_down() -> void:
	put_player(Vector3(-2.8, GALLERY_HEIGHT + 0.05, 0.5))
	await ticks(60)
	assert_false(player.is_standing())


func test_nothing_goes_through_the_glass() -> void:
	var ball := get_prop("Ball")
	put_prop(ball, Vector3(0.0, 1.5, 4.5))
	await ticks(1)
	ball.linear_velocity = Vector3(0.0, 2.0, 9.0)
	await ticks(90)
	assert_lt(ball.global_position.z, 6.1)


func test_a_body_rests_on_the_gallery() -> void:
	put_player(Vector3(4.8, GALLERY_HEIGHT + 0.05, -2.0))
	await ticks(20)
	fall.fall()
	await ticks(50)
	var chest := fall.get_pose()
	assert_gt(chest.size(), 0)
	assert_gt(player.position.y, GALLERY_HEIGHT - 0.3)
