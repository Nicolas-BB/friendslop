extends RoomTest
## The face that reacts to what happens (H3-A, I2 to I4).

const CALM := Face.Mood.CALM

var face: Face
var reactions: FaceReactions


func before_each() -> void:
	super()
	face = player.face
	reactions = player.get_node("FaceReactions")
	put_player(LANE)
	await ticks(30)


func _get_drawing(piece: String) -> Texture2D:
	var mesh: MeshInstance3D = face.get_node(piece)
	return (mesh.material_override as StandardMaterial3D).albedo_texture


func test_the_eyes_are_crossed_only_while_fallen() -> void:
	assert_eq(face.mood, CALM)
	press("fall")
	await ticks(2)
	assert_eq(face.mood, Face.Mood.DIZZY)
	assert_eq(_get_drawing("LeftEye"), Face.EYE_DIZZY)
	assert_eq(_get_drawing("Mouth"), Face.MOUTH_DIZZY)
	await ticks(80)
	press("fall")
	await ticks(40)
	assert_eq(face.mood, CALM)
	assert_eq(_get_drawing("LeftEye"), Face.EYE_OPEN)


func test_panics_when_falling_from_high_up_but_not_in_a_jump() -> void:
	press("jump")
	Input.action_press("jump")
	await ticks(2)
	Input.action_release("jump")
	assert_false(player.is_on_floor())
	for i in 60:
		await ticks(1)
		assert_ne(face.mood, Face.Mood.PANIC)
	player.position.y = 2.4
	player.velocity.y = -5.0
	await ticks(3)
	assert_eq(face.mood, Face.Mood.PANIC)


func test_a_ball_scares_for_a_second_without_knocking_down() -> void:
	var ball := get_prop("Ball")
	put_prop(ball, LANE + Vector3(0.0, 1.0, -2.0))
	ball.linear_velocity = Vector3(0.0, 1.0, 9.0)
	await ticks(15)
	assert_true(player.is_standing())
	assert_eq(face.mood, Face.Mood.SCARED)
	assert_eq(_get_drawing("Mouth"), Face.MOUTH_SCARED)
	await ticks(65)
	assert_eq(face.mood, CALM)


## Any farther, and it would slip from the hands.
func _hold(prop_name: String) -> void:
	var prop := get_prop(prop_name)
	put_prop(prop, LANE + Vector3(0.0, 0.6, -1.3))
	grabber.hold(prop, Vector3.ZERO)
	await ticks(2)


func test_only_the_heavy_crate_takes_effort() -> void:
	var expected := {"CrateD": CALM, "HeavyCrate": Face.Mood.EFFORT}
	for prop_name: String in expected:
		await _hold(prop_name)
		assert_eq(face.mood, expected[prop_name], prop_name)
		grabber.release()
		put_prop(get_prop(prop_name), Vector3(0.0, 1.0, 0.0))


func test_closes_the_eyes_to_drink() -> void:
	await _hold("SodaCan")
	Input.action_press("drink")
	await ticks(2)
	assert_eq(face.mood, Face.Mood.HAPPY)
	assert_eq(_get_drawing("RightEye"), Face.EYE_HAPPY)


func test_blinks_now_and_then() -> void:
	var eye: MeshInstance3D = face.get_node("LeftEye")
	var blinks := 0
	var flattest := 1.0
	var was_blinking := false
	for i in 60 * 11:
		await ticks(1)
		if face.is_blinking and not was_blinking:
			blinks += 1
		was_blinking = face.is_blinking
		flattest = minf(flattest, eye.basis.get_scale().y)
	assert_between(blinks, 2, 6)
	assert_lt(flattest, 0.25)


func test_the_pieces_stay_on_the_skin() -> void:
	face.set_physics_process(false)
	for mood: int in Face.Mood.values():
		face.mood = mood as Face.Mood
		face.gaze = Vector2(9.0, -9.0)
		face._move_to(face._looks[mood], 1.0, 1.0)
		for piece: MeshInstance3D in face.get_children():
			var middle := piece.transform * piece.get_aabb().get_center()
			# A little inside the head, because the drawing bends with it.
			assert_between(middle.length(), 0.3, 0.345, "%s in mood %d" % [piece.name, mood])
			assert_lt(middle.z, -0.15, "%s in mood %d" % [piece.name, mood])


func test_the_replay_shows_the_face_of_each_moment() -> void:
	var mouth := face.get_node("Mouth")
	var clip := Clip.new()
	for mood: Face.Mood in [Face.Mood.CALM, Face.Mood.PANIC]:
		face.mood = mood
		face._move_to(face._looks[mood], 1.0, 1.0)
		clip.add_frame(Transform3D.IDENTITY, get_tree().get_nodes_in_group(Clip.RECORDED_GROUP))
	var stage: ClipStage = player.get_node("ClipViewer/Screen/Viewport/Stage")
	stage.load_clip(clip, null)
	var copy: MeshInstance3D = stage._copies[mouth.get_path()].get_child(0)
	assert_eq((copy.material_override as StandardMaterial3D).albedo_texture, Face.MOUTH_CALM)
	stage.show_time(1.0 / 60.0)
	assert_eq((copy.material_override as StandardMaterial3D).albedo_texture, Face.MOUTH_PANIC)
