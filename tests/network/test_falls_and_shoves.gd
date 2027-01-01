extends TwoRoomsTest
## The falls seen from the other PC, and the players bumping into each other (B1-A, W2-A).


func test_everyone_sees_the_fall_and_the_rise(
	params: Array = use_parameters([[true, 0], [false, 0], [true, 6], [false, 6]])
) -> void:
	await connect_both(params[1])
	var who := host_player if params[0] else guest_player
	var copy := get_host_on_guest() if params[0] else get_guest_on_host()
	_get_fall(who).fall()
	await play(150)
	assert_false(copy.is_standing())
	var parts := (who.get_node("Body") as BodySway).get_parts()
	var copy_parts := (copy.get_node("Body") as BodySway).get_parts()
	for i in parts.size():
		var gap := parts[i].global_position.distance_to(copy_parts[i].global_position)
		assert_lt(gap, 0.05, str(parts[i].name))
	_get_fall(who).rise()
	await play(90)
	assert_true(copy.is_standing())
	assert_lt(copy.position.distance_to(who.position), 0.05)
	assert_lt((copy.get_node("Body") as Node3D).position.length(), 0.05)
	for in_room: Node3D in [host_room, guest_room]:
		assert_eq(_count_ragdolls(in_room), 0)


func test_a_crate_thrown_at_the_guest_knocks_them_down() -> void:
	await connect_both()
	guest_player.position = Vector3(4.0, 0.0, 3.0)
	await play(30)
	var crate := get_prop_in(host_room, "CrateD")
	crate.global_position = Vector3(1.5, 0.9, 3.0)
	crate.linear_velocity = Vector3(9.0, 2.0, 0.0)
	await play(45)
	assert_false(guest_player.is_standing())
	assert_true(host_player.is_standing())


func test_throwing_the_body_at_someone_knocks_them_down(
	params: Array = use_parameters([[true, 0], [false, 0], [true, 6], [false, 6]])
) -> void:
	await connect_both(params[1])
	var runner := host_player if params[0] else guest_player
	var victim := guest_player if params[0] else host_player
	await _walk_into(runner, victim, 2.8, 20)
	assert_true(victim.is_standing(), "not there yet")
	_get_fall(runner).fall()
	var fastest := 0.0
	for i in 90:
		await play(1)
		for in_room: Node3D in [host_room, guest_room]:
			for ragdoll: Ragdoll in _get_ragdolls(in_room):
				for part in ragdoll.parts:
					fastest = maxf(fastest, part.linear_velocity.length())
	assert_false(victim.is_standing())
	assert_lt(fastest, 12.0, "the bodies do not explode")


func test_toppling_over_next_to_someone_does_not_knock_them_down() -> void:
	await connect_both()
	await _walk_into(guest_player, host_player, 0.9, 0)
	_get_fall(guest_player).fall()
	await play(90)
	assert_true(host_player.is_standing())


func test_a_fallen_body_does_not_go_through_someone() -> void:
	await connect_both()
	await _walk_into(guest_player, host_player, 2.8, 20)
	# Stays up, to be sure that the body stops at them.
	host_player.others.clear()
	_get_fall(guest_player).fall()
	await play(90)
	for part in _get_fall(guest_player).get_pose():
		assert_gt(part.origin.x, host_player.position.x)


func test_walking_against_a_body_on_the_floor_pushes_it(
	params: Array = use_parameters([[true, 0], [false, 0], [true, 6], [false, 6]])
) -> void:
	await connect_both(params[1])
	var walker := host_player if params[0] else guest_player
	var fallen := guest_player if params[0] else host_player
	await _walk_into(walker, fallen, 4.5, 0)
	# Falls along the way of the walker.
	fallen.look_rotation = walker.look_rotation
	_get_fall(fallen).fall()
	await play(150)
	assert_false(_get_fall(fallen).is_flying, "landed")
	var from := _get_fall(fallen).get_pose()[0].origin
	var fastest := 0.0
	Input.action_press("move_forward")
	for i in 115:
		await play(1)
		fastest = maxf(fastest, fallen.velocity.length())
	Input.action_release("move_forward")
	assert_true(walker.is_standing())
	var to := _get_fall(fallen).get_pose()[0].origin
	assert_gt(to.distance_to(from), 1.0, "goes along")
	# On the PC of who fell, where the push happens. With lag, the real walker is ahead.
	var pusher := get_host_on_guest() if params[0] else get_guest_on_host()
	assert_lt(to.x, pusher.position.x + 0.8, "the walker does not leave it behind")
	assert_lt(fastest, 9.0, "is not thrown away")


func test_a_body_on_the_floor_never_knocks_down() -> void:
	await connect_both()
	await _walk_into(guest_player, host_player, 1.5, 0)
	_get_fall(guest_player).fall()
	await play(150)
	# Even when something makes it slide fast against someone.
	for part in _get_fall(guest_player)._ragdoll.parts:
		part.linear_velocity = Vector3(-6.0, 0.0, 0.0)
	await play(40)
	assert_true(host_player.is_standing())


func test_jumping_on_someone_knocks_them_down(lag: int = use_parameters([0, 6])) -> void:
	await connect_both(lag)
	await _walk_into(guest_player, host_player, 2.8, 12, false)
	Input.action_press("jump")
	await play(2)
	Input.action_release("jump")
	await play(45)
	Input.action_release("move_forward")
	assert_false(host_player.is_standing())
	assert_true(guest_player.is_standing())


func test_walking_against_someone_only_pushes(
	params: Array = use_parameters([[0.75, 0], [0.75, 6], [2.5, 0], [2.5, 6]])
) -> void:
	await connect_both(params[1])
	await _walk_into(guest_player, host_player, params[0], 90)
	assert_true(host_player.is_standing())
	assert_true(guest_player.is_standing())
	assert_lt(host_player.position.x, -1.3, "pushed away")
	assert_gt(guest_player.position.x, host_player.position.x, "does not go through")


func test_running_into_someone_knocks_both_down(
	params: Array = use_parameters([[true, 0], [false, 0], [true, 6], [false, 6]])
) -> void:
	await connect_both(params[1])
	var runner := host_player if params[0] else guest_player
	var victim := guest_player if params[0] else host_player
	Input.action_press("run")
	await _walk_into(runner, victim, 3.5, 40)
	Input.action_release("run")
	await play(20)
	assert_false(runner.is_standing())
	assert_false(victim.is_standing())


func test_who_is_pushed_and_caught_again_stays_up() -> void:
	await connect_both()
	await _walk_into(guest_player, host_player, 0.75, 10)
	# With lag, who pushes falls behind and comes back fast.
	var copy := get_guest_on_host()
	host.set_physics_process(false)
	host_player.velocity = Vector3.ZERO
	copy.position = host_player.position + Vector3(0.85, 0.0, 0.0)
	copy.velocity = Vector3(-Player.WALK_SPEED, 0.0, 0.0)
	copy.remote_on_floor = false
	await ticks(1)
	assert_true(host_player.is_standing())
	# The same speed from farther away is an arrival.
	copy.position = host_player.position + Vector3(1.2, 0.0, 0.0)
	await ticks(1)
	copy.position = host_player.position + Vector3(0.85, 0.0, 0.0)
	await ticks(1)
	assert_false(host_player.is_standing())


func test_two_players_in_the_same_place_move_apart() -> void:
	await connect_both()
	host_player.position = Vector3(0.0, 0.0, 3.0)
	guest_player.position = Vector3(0.0, 0.0, 3.0)
	await play(120)
	assert_gt(host_player.position.distance_to(guest_player.position), 0.5)


func test_who_leaves_while_fallen_leaves_no_rag_doll() -> void:
	await connect_both()
	_get_fall(guest_player).fall()
	await play(30)
	assert_false(get_guest_on_host().is_standing())
	assert_eq(_count_ragdolls(host_room), 1)
	await leave_as_guest()
	assert_eq(_count_ragdolls(host_room), 0)


func _get_fall(who: Player) -> PlayerFall:
	return who.get_node("Fall")


func _count_ragdolls(in_room: Node3D) -> int:
	return _get_ragdolls(in_room).size()


func _get_ragdolls(in_room: Node3D) -> Array[Node]:
	return in_room.get_children().filter(func(node: Node) -> bool: return node is Ragdoll)


## The victim waits at the left of the runner, with the menu open to ignore the keys, which
## both rooms hear.
func _walk_into(runner: Player, victim: Player, distance: float, count: int, stops := true) -> void:
	victim.is_in_menu = true
	victim.position = Vector3(-1.0, 0.0, 3.0)
	runner.position = victim.position + Vector3(distance, 0.0, 0.0)
	runner.look_rotation = Vector3(0.0, PI / 2.0, 0.0)
	await play(30)
	Input.action_press("move_forward")
	await play(count)
	if stops:
		Input.action_release("move_forward")
