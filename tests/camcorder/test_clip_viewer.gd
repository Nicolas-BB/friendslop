extends RoomTest
## Watching the clips again on the camcorder (V1 to V3).

const SPOT := Vector3(1.5, 0.0, 3.0)

var viewer: ClipViewer
var stage: ClipStage


func before_each() -> void:
	super()
	viewer = player.get_node("ClipViewer")
	stage = viewer.get_node("Screen/Viewport/Stage")
	put_player(SPOT)
	camcorder.open_at(Vector3(1.5, 1.0, 1.8), Vector3(-0.05, 0.0, 0.0))
	await ticks(30)
	await _aim_at_camera()


func _aim_at_camera() -> void:
	aim(camcorder.global_position)
	await ticks(3)


func test_does_not_open_with_no_clips_or_in_the_countdown() -> void:
	await key(KEY_R)
	assert_false(viewer.is_open())
	await key(KEY_E)
	assert_eq(recorder.state, Recorder.State.COUNTDOWN)
	await key(KEY_R)
	assert_false(viewer.is_open())


func test_opens_the_newest_clip_and_the_player_waits() -> void:
	await record(40)
	await record(40)
	await key(KEY_R)
	assert_true(viewer.is_open())
	assert_eq(viewer._index, 1)
	assert_false(player.can_act())
	await key(KEY_A)
	assert_eq(viewer._index, 0)
	var from := player.position
	await hold_action("move_left", 10)
	assert_lt(player.position.distance_to(from), 0.001)
	await key(KEY_R)
	assert_false(viewer.is_open())
	assert_true(player.can_act())
	assert_false(get_tree().root.disable_3d)


func test_the_stage_acts_the_scene_again() -> void:
	var ball := get_prop("Ball")
	var body_head: Node3D = body.get_node("Torso/HeadBall")
	put_player(Vector3(1.5, 0.0, -1.2))
	recorder.press(true)
	await ticks(60)
	var frame: int = recorder._current.lens.size() - 1
	var head_then := body_head.global_transform
	var ball_then := ball.global_transform
	ball.linear_velocity = Vector3(0.0, 5.0, 0.0)
	fall.fall()
	await ticks(120)
	recorder.press(true)
	fall.rise()
	await ticks(60)
	put_player(SPOT)
	await ticks(20)
	await _aim_at_camera()
	var camera_now := camcorder.global_position
	await key(KEY_R)
	viewer.set_process(false)
	stage.show_time(frame / 60.0)
	var head_copy: Node3D = stage._copies[Clip.get_key(body_head, room)]
	var ball_copy: Node3D = stage._copies[Clip.get_key(ball, room)]
	assert_true(head_copy.global_transform.is_equal_approx(head_then))
	assert_lt(ball_copy.global_position.distance_to(ball_then.origin), 0.02)
	assert_true(stage._camera.global_transform.is_equal_approx(recorder.clips[0].lens[frame]))
	assert_true(stage._camera.is_current())
	assert_ne(stage.get_world_3d(), player.get_world_3d(), "a world of its own")
	assert_lt(camcorder.global_position.distance_to(camera_now), 0.01, "the room is untouched")


## What can be seen or gives light inside [param nodes], as "class at position".
func _list_looks(nodes: Array) -> Array[String]:
	var looks: Array[String] = []
	for node: Node in nodes:
		for part: Node in [node] + node.find_children("*", "VisualInstance3D", true, false):
			if part is VisualInstance3D:
				var place: Vector3 = part.global_position.snappedf(0.01) + Vector3.ZERO
				looks.append("%s at %s" % [part.get_class(), place])
	looks.sort()
	return looks


func test_the_stage_shows_everything_the_room_has() -> void:
	await record(40)
	await key(KEY_R)
	var room_looks := _list_looks(get_tree().get_nodes_in_group(ClipStage.SCENERY_GROUP))
	assert_eq(_list_looks(stage._scenery), room_looks)
	var texts: Array[String] = []
	for copy in stage._scenery:
		for label: Label3D in copy.find_children("*", "Label3D", true, false):
			texts.append(label.text)
	for text: String in ["VISUAL", "BORA\nEDITAR!"]:
		assert_has(texts, text)


func test_the_clip_repeats() -> void:
	await record(40)
	await key(KEY_R)
	await ticks(120)
	assert_true(viewer.is_open())
	assert_lt(viewer._time, recorder.clips[0].get_length())


func test_erasing_asks_first_and_changing_the_clip_cancels() -> void:
	await record(40)
	await record(40)
	await key(KEY_R)
	await key(KEY_X)
	assert_eq(recorder.clips.size(), 2, "asks first")
	assert_true(viewer._question.visible)
	await key(KEY_D)
	assert_false(viewer._question.visible)
	await key(KEY_A)
	await key(KEY_X)
	assert_eq(recorder.clips.size(), 2, "changing the clip cancels")
	await key(KEY_X)
	assert_eq(recorder.clips.size(), 1)
	assert_true(viewer.is_open())
	await key(KEY_X)
	await key(KEY_X)
	assert_eq(recorder.clips.size(), 0)
	assert_false(viewer.is_open(), "closes with no clips left")
	await ticks(5)
	var needed := 1 + stage._scenery.size() + stage._copies.size()
	assert_eq(stage.get_child_count(), needed, "only the camera and one copy of each thing")


func test_being_knocked_down_closes_it() -> void:
	await record(40)
	await key(KEY_R)
	assert_true(viewer.is_open())
	fall.fall()
	await ticks(3)
	assert_false(viewer.is_open())
