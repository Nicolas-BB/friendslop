extends RoomTest
## The camcorder in the hands and on the tripod (C1 to C3).


func _aim_offset() -> float:
	return rad_to_deg((-camcorder.global_basis.z).angle_to(-head.global_basis.z))


func _open_tripod_ahead() -> void:
	await pick_up(camcorder)
	player.look_rotation = Vector3(-0.15, 0.0, 0.0)
	await ticks(60)
	press("toggle_tripod")


func _get_view() -> Camera3D:
	return get_viewport().get_camera_3d()


func test_starts_resting_on_the_floor() -> void:
	await ticks(60)
	assert_lt(camcorder.linear_velocity.length(), 0.05)
	assert_between(camcorder.position.y, 0.05, 0.4)


func test_points_where_the_player_looks_a_bit_late() -> void:
	await pick_up(camcorder)
	assert_eq(grabber.held, camcorder)
	player.look_rotation = Vector3(0.2, 0.7, 0.0)
	await ticks(150)
	assert_lt(_aim_offset(), 2.0)
	var hold: Transform3D = camcorder.get_hold_transform(grabber.global_transform)
	assert_lt(camcorder.global_position.distance_to(hold.origin), 0.03)
	player.look_rotation = Vector3(0.0, 0.2, 0.0)
	await ticks(3)
	assert_gt(_aim_offset(), 5.0, "late when turning")
	var fastest := 0.0
	for i in 60:
		await ticks(1)
		fastest = maxf(fastest, camcorder.angular_velocity.length())
	assert_lt(fastest, 12.0)


func test_looks_through_the_lens_in_the_hands_and_still_walks() -> void:
	await pick_up(camcorder)
	await ticks(30)
	press("look_through_camera")
	assert_eq(_get_view(), camcorder.lens)
	assert_false(operator.is_framing())
	assert_true(player.can_act())
	press("look_through_camera")
	assert_eq(_get_view().name, &"Camera")


func test_the_tripod_stands_still() -> void:
	await _open_tripod_ahead()
	assert_true(camcorder.is_open)
	assert_null(grabber.held)
	assert_eq(player.get_collision_exceptions().size(), 0, "solid at once")
	var placed := camcorder.global_position
	await ticks(240)
	assert_lt(get_tilt(camcorder), 1.5)
	assert_lt(camcorder.global_position.distance_to(placed), 0.03)
	assert_almost_eq(camcorder.lens.global_position.y, 1.13, 0.08)


func test_framing_turns_only_the_camera_and_ends_with_a_fall() -> void:
	await _open_tripod_ahead()
	await ticks(60)
	aim(camcorder.global_position)
	await ticks(2)
	press("look_through_camera")
	assert_true(operator.is_framing())
	assert_eq(_get_view(), camcorder.lens)
	var look := player.look_rotation
	var pan := camcorder.pan_tilt.rotation.y
	operator.frame(Vector2(200.0, 0.0))
	assert_lt(camcorder.pan_tilt.rotation.y, pan - 0.2)
	assert_eq(player.look_rotation, look)
	var from := player.position
	await hold_action("move_forward", 20)
	assert_lt(player.position.distance_to(from), 0.01, "the player waits")
	press("fall")
	await ticks(3)
	assert_null(operator.viewing)
	assert_eq(_get_view().name, &"Camera")


func test_a_crate_knocks_the_tripod_over() -> void:
	await _open_tripod_ahead()
	await ticks(60)
	var crate := get_prop("CrateD")
	put_prop(crate, camcorder.global_position + Vector3(1.8, 0.0, 0.0))
	crate.linear_velocity = Vector3(-7.0, 1.0, 0.0)
	await ticks(120)
	assert_gt(get_tilt(camcorder), 45.0)
	assert_true(camcorder.is_open)
	assert_between(camcorder.global_position.y, 0.0, 1.0)


func test_the_key_opens_and_closes_it_on_the_floor() -> void:
	put_player(LANE)
	put_prop(camcorder, LANE + Vector3(0.0, 0.4, -1.5))
	await ticks(90)
	aim(camcorder.global_position)
	await ticks(2)
	press("toggle_tripod")
	await ticks(60)
	assert_true(camcorder.is_open)
	assert_lt(get_tilt(camcorder), 1.5)
	aim(camcorder.global_position)
	await ticks(2)
	press("toggle_tripod")
	await ticks(40)
	assert_false(camcorder.is_open)


func test_the_open_tripod_is_carried_upright() -> void:
	await _open_tripod_ahead()
	await ticks(60)
	await aim_and_grab(camcorder)
	assert_eq(grabber.held, camcorder)
	player.look_rotation = Vector3(0.0, 1.2, 0.0)
	await ticks(90)
	await hold_action("move_forward", 30)
	await ticks(40)
	assert_eq(grabber.held, camcorder)
	assert_lt(get_tilt(camcorder), 5.0)
	grabber.release()
	await ticks(180)
	assert_lt(get_tilt(camcorder), 2.0, "stands when put down")


func test_the_tripod_does_not_open_inside_a_wall() -> void:
	await pick_up(camcorder, Vector3(3.5, 0.0, -4.4))
	await hold_action("move_forward", 40)
	player.look_rotation = Vector3.ZERO
	await ticks(60)
	press("toggle_tripod")
	assert_false(camcorder.is_open)
	assert_eq(grabber.held, camcorder)
	grabber.throw()
	await ticks(120)
	assert_inside_room(camcorder)
