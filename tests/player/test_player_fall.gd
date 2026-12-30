extends RoomTest
## The fall as a rag doll: what causes it, how it looks and getting up (T4-C, Q1 to Q4).

const STANDING := PlayerFall.State.STANDING
const FALLEN := PlayerFall.State.FALLEN
const RISING := PlayerFall.State.RISING


func before_each() -> void:
	super()
	put_player(LANE)
	await ticks(60)


func test_the_key_knocks_down_into_a_rag_doll_that_holds_together() -> void:
	press("fall")
	assert_eq(fall.state, FALLEN)
	var fastest := 0.0
	var lowest := INF
	var widest_neck := 0.0
	for i in 50:
		await ticks(1)
		for part in fall._ragdoll.parts:
			fastest = maxf(fastest, part.linear_velocity.length())
			lowest = minf(lowest, part.global_position.y)
		var neck := fall._ragdoll.parts[0].global_transform * Vector3(0.0, 0.42, 0.0)
		var gap := neck.distance_to(fall._ragdoll.parts[1].global_position)
		widest_neck = maxf(widest_neck, gap)
	assert_lt(fastest, 8.0, "does not explode")
	assert_gt(lowest, -0.05, "does not sink in the floor")
	assert_lt(widest_neck, 0.06)


func test_the_view_rolls_with_the_head_until_the_body_rests() -> void:
	press("fall")
	await ticks(120)
	assert_between(head.global_position.y, 0.2, 0.8)
	assert_gt(get_tilt(head), 40.0)
	var body_head: Node3D = body.get_node("Torso/HeadBall")
	var ragdoll_head := fall._ragdoll.parts[1].global_position
	assert_lt(body_head.global_position.distance_to(ragdoll_head), 0.05)
	await ticks(180)
	for part in fall._ragdoll.parts:
		assert_lt(part.linear_velocity.length(), 0.1, "%s rests" % part.name)


func test_gets_up_with_the_key_only_after_a_second() -> void:
	press("fall")
	await ticks(50)
	press("fall")
	assert_eq(fall.state, FALLEN, "too early")
	await ticks(70)
	press("fall")
	assert_eq(fall.state, RISING)
	await ticks(34)
	assert_eq(fall.state, STANDING)
	assert_almost_eq(head.position.y, 1.3, 0.001)
	assert_lt(get_tilt(head), 0.6)
	assert_true(player.is_on_floor())
	await ticks(150)
	assert_lt(body.position.length(), 0.01, "the body is back in place")
	assert_lt((body.get_node("Torso") as Node3D).rotation.length(), 0.02)
	assert_eq(room.find_children("Ragdoll*", "", false, false).size(), 0)


func test_walks_after_getting_up() -> void:
	press("fall")
	await ticks(90)
	press("fall")
	await ticks(60)
	var from := player.position
	await hold_action("move_back", 20)
	assert_gt(player.position.distance_to(from), 0.5)


func test_falling_while_running_slides_ahead() -> void:
	await hold_action("move_forward", 25)
	var from := player.position.z
	press("fall")
	await ticks(90)
	assert_gt(from - fall._ragdoll.parts[0].global_position.z, 0.5)


func test_falling_drops_the_held_prop() -> void:
	var crate := get_prop("CrateD")
	await pick_up(crate)
	assert_eq(grabber.held, crate)
	press("fall")
	assert_null(grabber.held)


func test_only_a_hard_hit_knocks_down(
	params: Array = use_parameters(
		[
			["CrateD", Vector3(0.0, 2.0, 9.0), FALLEN],
			["CrateD", Vector3(0.0, 3.0, 3.0), STANDING],
			["Ball", Vector3(0.0, 2.0, 9.0), STANDING],
			["SodaCan", Vector3(0.0, 2.0, 9.0), STANDING],
		]
	)
) -> void:
	var prop := get_prop(params[0])
	put_prop(prop, LANE + Vector3(0.0, 0.9, -3.0))
	prop.linear_velocity = params[1]
	await ticks(45)
	assert_eq(fall.state, params[2], "%s at %s" % [params[0], params[1]])


func test_only_a_high_drop_knocks_down(
	params: Array = use_parameters([[1.9, STANDING], [2.4, FALLEN]])
) -> void:
	player.position.y = params[0]
	await ticks(60)
	assert_eq(fall.state, params[1], "drop from %.1f m" % params[0])


func test_falls_against_the_walls_stay_inside_the_room() -> void:
	for i in 12:
		var angle := TAU * i / 12.0
		var corner := Vector3(signf(cos(angle)), 0.0, signf(sin(angle + 0.1)))
		put_player(corner * 5.6)
		await ticks(60)
		player.look_rotation = Vector3(0.0, angle, 0.0)
		player.velocity = Vector3(4.5, 3.0, 0.0).rotated(Vector3.UP, angle)
		press("fall")
		await ticks(80)
		press("fall")
		await ticks(50)
		var at := player.position
		assert_eq(fall.state, STANDING, "fall %d" % i)
		assert_lt(maxf(absf(at.x), absf(at.z)), 5.75, "fall %d" % i)
		assert_between(at.y, -0.05, 1.5, "fall %d" % i)
