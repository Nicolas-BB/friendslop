extends TwoRoomsTest
## The faces seen from the other PC (I3, I4-A).


func test_everyone_sees_the_same_mood(
	params: Array = use_parameters([[true, 0], [false, 0], [true, 6], [false, 6]])
) -> void:
	await connect_both(params[1])
	var who := host_player if params[0] else guest_player
	var copy := get_host_on_guest() if params[0] else get_guest_on_host()
	(who.get_node("FaceReactions") as FaceReactions).get_scared()
	await play(25)
	assert_eq(copy.face.mood, Face.Mood.SCARED)
	(who.get_node("Fall") as PlayerFall).fall()
	await play(25)
	assert_eq(copy.face.mood, Face.Mood.DIZZY)


func test_the_eyes_follow_who_is_near_and_ahead() -> void:
	await connect_both()
	host_player.position = Vector3(3.5, 0.0, 3.0)
	guest_player.position = Vector3(2.5, 0.0, 1.0)
	await play(40)
	var gaze := host_player.face.gaze
	assert_gt(gaze.x, 0.2, "to the left")
	assert_almost_eq(get_host_on_guest().face.gaze, gaze, Vector2.ONE * 0.05)
	assert_eq(guest_player.face.gaze, Vector2.ZERO, "the host is behind the guest")
	var eye: Node3D = host_player.face.get_node("LeftEye")
	assert_gt(-eye.basis.z.x, -sin(Face.EYE_PLACE.x) - 0.3, "slides on the head")
	guest_player.position = Vector3(2.5, 0.0, -2.0)
	await play(40)
	assert_eq(host_player.face.gaze, Vector2.ZERO, "too far")


func test_bumping_into_a_friend_scares_both(lag: int = use_parameters([0, 6])) -> void:
	await connect_both(lag)
	guest_player.is_in_menu = true
	guest_player.position = Vector3(-1.0, 0.0, 3.0)
	host_player.position = Vector3(1.5, 0.0, 3.0)
	host_player.look_rotation = Vector3(0.0, PI / 2.0, 0.0)
	await play(30)
	assert_eq(guest_player.face.mood, Face.Mood.CALM)
	Input.action_press("move_forward")
	var scared := {}
	for i in 60:
		await play(1)
		for who: Player in [host_player, guest_player]:
			if who.face.mood == Face.Mood.SCARED:
				scared[who] = true
	Input.action_release("move_forward")
	assert_eq(scared.size(), 2)
	assert_true(guest_player.is_standing())


func test_a_ball_thrown_at_the_guest_scares_them() -> void:
	await connect_both()
	guest_player.position = Vector3(4.0, 0.0, 3.0)
	await play(30)
	var ball := get_prop_in(host_room, "Ball")
	ball.global_position = Vector3(2.0, 1.0, 3.0)
	ball.linear_velocity = Vector3(9.0, 1.0, 0.0)
	await play(25)
	assert_eq(guest_player.face.mood, Face.Mood.SCARED)
	assert_true(guest_player.is_standing())
