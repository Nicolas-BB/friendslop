extends RoomTest
## Recording the clips (P4, T1, C4, C5).

const IDLE := Recorder.State.IDLE
const COUNTDOWN := Recorder.State.COUNTDOWN
const RECORDING := Recorder.State.RECORDING

var status: Label
var light: StandardMaterial3D


func before_each() -> void:
	super()
	status = player.get_node("Interface/CameraStatus")
	light = (camcorder.get_node("PanTilt/RecordLight") as MeshInstance3D).material_override


func _open_tripod_and_aim() -> void:
	put_player(LANE)
	camcorder.open_at(LANE + Vector3(0.0, 1.0, -1.4), Vector3.ZERO)
	await ticks(30)
	aim(camcorder.global_position)
	await ticks(3)


func test_the_key_does_nothing_away_from_the_camera() -> void:
	put_player(LANE)
	put_prop(camcorder, LANE + Vector3(0.0, 0.4, -1.4))
	player.look_rotation = Vector3(0.0, PI, 0.0)
	await ticks(60)
	press("record")
	assert_eq(recorder.state, IDLE)
	assert_false(status.visible)
	aim(camcorder.global_position)
	await ticks(3)
	assert_true(status.visible)
	assert_eq(status.text, "Trechos: 0 de 6")


func test_records_at_once_in_the_hands_and_the_key_stops() -> void:
	await pick_up(camcorder)
	press("record")
	assert_eq(recorder.state, RECORDING)
	assert_true(light.emission_enabled)
	await ticks(120)
	assert_string_starts_with(status.text, "● GRAVANDO")
	press("record")
	assert_eq(recorder.state, IDLE)
	assert_false(light.emission_enabled)
	assert_eq(recorder.clips.size(), 1)
	assert_almost_eq(recorder.clips[0].get_length(), 2.0, 0.05)


func test_a_slip_of_the_key_is_thrown_away() -> void:
	await record(10)
	assert_eq(recorder.clips.size(), 0)


func test_the_countdown_blinks_for_three_seconds() -> void:
	await _open_tripod_and_aim()
	press("record")
	var blinks := 0
	var was_lit := false
	var waited := 0
	while recorder.state == COUNTDOWN and waited < 300:
		await ticks(1)
		waited += 1
		if waited == 60:
			assert_eq(status.text, "Grava em 2")
		if light.emission_enabled and not was_lit:
			blinks += 1
		was_lit = light.emission_enabled
	assert_almost_eq(waited, 180, 2)
	assert_gt(blinks, 4)
	assert_eq(recorder.state, RECORDING)


func test_the_key_cancels_the_countdown() -> void:
	await _open_tripod_and_aim()
	press("record")
	await ticks(60)
	press("record")
	assert_eq(recorder.state, IDLE)
	assert_eq(recorder.clips.size(), 0)


func test_a_full_take_keeps_everything_that_happened() -> void:
	await _open_tripod_and_aim()
	put_player(LANE + Vector3(0.0, 0.0, -3.0))
	await ticks(30)
	var body_head: Node3D = body.get_node("Torso/HeadBall")
	var crate := get_prop("CrateD")
	recorder.press(true)
	await hold_action("move_right", 40)
	press("fall")
	await ticks(160)
	put_prop(crate, camcorder.global_position + Vector3(-1.8, 0.0, 0.0))
	crate.linear_velocity = Vector3(7.0, 1.0, 0.0)
	for i in 500:
		await ticks(1)
		if recorder.state != RECORDING:
			break
	assert_eq(recorder.clips.size(), 1, "stops alone")
	var clip := recorder.clips[0]
	assert_almost_eq(clip.get_length(), 10.0, 0.03)

	var recorded := get_tree().get_nodes_in_group(Clip.RECORDED_GROUP)
	assert_eq(clip.tracks.size(), recorded.size())
	for path: NodePath in clip.tracks:
		assert_eq(clip.tracks[path].transforms.size(), clip.lens.size(), str(path))
		assert_eq(clip.tracks[path].visibility.size(), clip.lens.size(), str(path))

	var head_track: Array = Array(clip.tracks[Clip.get_key(body_head, room)].transforms)
	var lowest: float = head_track.map(func(at: Transform3D) -> float: return at.origin.y).min()
	assert_gt(head_track[5].origin.y, 0.75)
	assert_lt(lowest, 0.6, "the fall is in the clip")
	assert_lt(head_track[-1].origin.distance_to(body_head.global_position), 0.02)
	var tilt := rad_to_deg(clip.lens[-1].basis.y.angle_to(Vector3.UP))
	assert_gt(tilt, 40.0, "the lens falls with the tripod")


func test_keeps_six_clips_at_most() -> void:
	for i in 7:
		await record(40)
	assert_eq(recorder.clips.size(), 6)
	assert_eq(recorder.state, IDLE)
	assert_string_starts_with(recorder.get_status_text(), "Memória cheia")
