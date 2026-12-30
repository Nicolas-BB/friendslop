extends RoomTest
## Walking, jumping and pushing props.


func test_the_room_starts_at_rest() -> void:
	await ticks(90)
	assert_true(player.is_on_floor())
	assert_almost_eq(player.position.y, 0.0, 0.05)
	assert_almost_eq(get_prop("SodaCan").position.y, 1.0, 0.03, "can on the heavy crate")
	assert_almost_eq(get_prop("CrateD").position.y, 1.25, 0.05, "top of the crate stack")


func test_jumps_and_lands_standing() -> void:
	await ticks(30)
	await hold_action("jump", 2)
	var peak := 0.0
	for i in 70:
		await ticks(1)
		peak = maxf(peak, player.position.y)
	assert_gt(peak, 0.7)
	assert_true(player.is_on_floor())
	assert_eq(fall.state, PlayerFall.State.STANDING)


func test_walks_into_the_heavy_crate_and_pushes_it() -> void:
	await ticks(60)
	var crate := get_prop("HeavyCrate")
	var from := crate.position.z
	await hold_action("move_forward", 150)
	assert_lt(crate.position.z, from - 0.1)
	assert_eq(fall.state, PlayerFall.State.STANDING, "pushing does not knock down")


func test_hands_wobble_while_walking_but_stay_near() -> void:
	await ticks(60)
	var hand: Node3D = player.get_node("Head/Camera/Hands/LeftHand")
	var low := hand.position
	var high := hand.position
	Input.action_press("move_forward")
	for i in 150:
		await ticks(1)
		low = low.min(hand.position)
		high = high.max(hand.position)
	assert_between((high - low).length(), 0.03, 0.6)


func test_light_props_thrown_at_the_player_never_fling_them() -> void:
	# A room for each throw would be slow: the player and the prop go back to their places.
	for prop_name: String in ["SodaCan", "Ball"]:
		var prop := get_prop(prop_name)
		for angle_index in 6:
			for height: float in [0.15, 0.5, 0.9, 1.4]:
				put_player(LANE)
				put_prop(prop, Vector3(-4.0, 0.3, 4.0))
				await ticks(10)
				var direction := Vector3.FORWARD.rotated(Vector3.UP, TAU * angle_index / 6.0)
				put_prop(prop, LANE - direction * 1.8 + Vector3.UP * height)
				prop.linear_velocity = direction * 9.0 + Vector3.UP * 0.8
				var highest := 0.0
				for i in 90:
					await ticks(1)
					highest = maxf(highest, player.position.y)
				var throw := "%s, angle %d, height %.2f" % [prop_name, angle_index, height]
				assert_lt(player.position.distance_to(LANE), 0.3, throw)
				assert_lt(highest, 0.3, throw)
				assert_eq(fall.state, PlayerFall.State.STANDING, throw)
