extends TwoRoomsTest
## The same camcorder on the two PCs (FR3 to FR7).

const SPOT := Vector3(3.5, 0.0, 3.0)
const TRIPOD := CameraOperator.Action.TRIPOD

var on_host: Camcorder
var on_guest: Camcorder
var host_operator: CameraOperator
var guest_operator: CameraOperator


func before_each() -> void:
	await super()
	on_host = get_prop_in(host_room, "Camcorder")
	on_guest = get_prop_in(guest_room, "Camcorder")
	host_operator = host_player.get_node("CameraOperator")
	guest_operator = guest_player.get_node("CameraOperator")


## The two players side by side, with the open tripod ahead.
func _stand_by_the_tripod(lag := 0) -> void:
	await connect_both(lag)
	guest_player.position = SPOT
	host_player.position = SPOT + Vector3(-0.9, 0.0, 0.0)
	on_host.open_at(SPOT + Vector3(-0.4, 1.0, -1.4), Vector3.ZERO)
	await play(40)
	for who: Player in [guest_player, host_player]:
		var direction := (on_host.global_position - who.head.global_position).normalized()
		who.look_rotation = Vector3(asin(direction.y), atan2(-direction.x, -direction.z), 0.0)
	await play(20 + lag * 2)


func _record_as_guest(count: int) -> void:
	on_host.recorder.press(true)
	await play(count)
	guest_operator.press_record()
	await play(90)


func test_the_guest_opens_and_closes_the_tripod() -> void:
	await _stand_by_the_tripod()
	assert_true(on_guest.is_open)
	guest_operator.toggle_tripod()
	await play(20)
	assert_false(on_host.is_open)
	assert_false(on_guest.is_open)


func test_the_guest_puts_the_tripod_from_the_hands_on_the_floor() -> void:
	await connect_both()
	guest_player.position = SPOT
	put_prop(on_host, SPOT + Vector3(0.0, 0.4, -1.35))
	await play(60)
	var eyes := guest_player.head.global_position
	var direction := (on_guest.global_position - eyes).normalized()
	guest_player.look_rotation = Vector3(asin(direction.y), atan2(-direction.x, -direction.z), 0.0)
	await play(20)
	var hands: Grabber = guest_player.get_node("%Grabber")
	hands.grab()
	assert_eq(hands.held, on_guest)
	guest_player.look_rotation = Vector3.ZERO
	await play(60)
	guest_operator.toggle_tripod()
	await play(30)
	assert_true(on_guest.is_open)
	assert_null(hands.held)
	assert_lt(get_tilt(on_guest), 5.0)


func test_the_guest_records_and_both_have_the_same_clip(lag: int = use_parameters([0, 6])) -> void:
	await _stand_by_the_tripod(lag)
	guest_operator.press_record()
	await play(20 + lag * 2)
	assert_eq(on_guest.recorder.state, Recorder.State.COUNTDOWN)
	assert_string_starts_with(on_guest.recorder.get_status_text(), "Grava em")
	await play(220)
	assert_eq(on_guest.recorder.state, Recorder.State.RECORDING)
	assert_string_starts_with(on_guest.recorder.get_status_text(), "● GRAVANDO")
	(host_room.get_node("RoomSounds") as RoomSounds).play(SoundBank.Sound.DUCK, SPOT, 0.5, 1.0)
	guest_operator.press_record()
	await play(120 + lag * 2)
	assert_eq(on_host.recorder.clips.size(), 1)
	assert_eq(on_guest.recorder.clips.size(), 1)
	var clip := on_host.recorder.clips[0]
	var copy := on_guest.recorder.clips[0]
	assert_eq(copy.to_bytes(), clip.to_bytes())
	assert_eq(copy.sounds.filter(_is_duck).size(), 1)


func _is_duck(note: Clip.SoundNote) -> bool:
	return note.sound == SoundBank.Sound.DUCK


func test_the_clip_shows_each_player_in_the_right_place_with_their_clothes() -> void:
	host_player.wear(Outfit.new(2, 0))
	guest_player.wear(Outfit.new(5, 4).change(&"glasses", 3).change(&"back", 1))
	var backpack := _count_meshes(guest_player.get_node("Body/Torso/Worn/BackBackpack"))
	await _stand_by_the_tripod()
	await _record_as_guest(40)
	# The clip keeps the clothes of that time.
	guest_player.wear(Outfit.new(7, 3))
	await play(20)
	for player_there: Player in [host_player, guest_player]:
		var in_room := player_there.get_parent()
		var stage: ClipStage = player_there.get_node("ClipViewer/Screen/Viewport/Stage")
		var recorder_there: Recorder = in_room.get_node("Props/Camcorder").recorder
		stage.load_clip(recorder_there.clips[0], in_room)
		stage.show_time(0.5)
		_check_body(stage, host_player, 2)
		_check_body(stage, guest_player, 5)
		# The ball of the head and the four pieces of the pixel glasses.
		var head: Node3D = stage._copies[NodePath(ClipStage.HEAD_KEY % guest_player.id)]
		assert_eq(_count_meshes(head), 5)
		var with_backpack := _count_meshes(_get_torso(stage, guest_player))
		assert_eq(with_backpack - _count_meshes(_get_torso(stage, host_player)), backpack)


func _count_meshes(part: Node) -> int:
	return part.find_children("*", "MeshInstance3D", true, false).size()


func _get_torso(stage: ClipStage, who: Player) -> Node3D:
	return stage._copies[NodePath("Player%d/Body/Torso" % who.id)]


func _check_body(stage: ClipStage, who: Player, color: int) -> void:
	var torso := _get_torso(stage, who)
	var there := Vector2(torso.global_position.x, torso.global_position.z)
	assert_lt(there.distance_to(Vector2(who.position.x, who.position.z)), 0.1)
	var colors: Array[Color] = []
	for mesh: MeshInstance3D in torso.find_children("*", "MeshInstance3D", true, false):
		if mesh.material_override != null:
			colors.append((mesh.material_override as StandardMaterial3D).albedo_color)
	assert_has(colors, Outfit.COLORS[color])


func test_who_left_is_still_in_the_clip() -> void:
	await _stand_by_the_tripod()
	var guest_id := guest_player.id
	on_host.recorder.press(true)
	await play(40)
	await leave_as_guest()
	await play(40)
	on_host.recorder.press(true)
	var stage: ClipStage = host_player.get_node("ClipViewer/Screen/Viewport/Stage")
	stage.load_clip(on_host.recorder.clips[0], host_room)
	var torso: Node3D = stage._copies[NodePath("Player%d/Body/Torso" % guest_id)]
	stage.show_time(0.3)
	assert_true(torso.visible)
	stage.show_time(on_host.recorder.clips[0].get_length())
	assert_false(torso.visible, "not after leaving")


func test_who_arrives_later_gets_the_old_clips() -> void:
	for i in 2:
		on_host.recorder.press(true)
		await play(40)
		on_host.recorder.press(true)
	await connect_both()
	await play(120)
	assert_eq(on_guest.recorder.clips.size(), 2)
	assert_eq(on_guest.recorder.clips[1].to_bytes(), on_host.recorder.clips[1].to_bytes())


func test_one_looks_through_the_lens_at_a_time(lag: int = use_parameters([0, 6])) -> void:
	await _stand_by_the_tripod(lag)
	guest_operator.start_viewing()
	assert_eq(guest_room.get_viewport().get_camera_3d(), on_guest.lens)
	await play(20 + lag * 2)
	host_operator.start_viewing()
	assert_null(host_operator.viewing)
	var status: Label = host_player.get_node("Interface/CameraStatus")
	assert_string_ends_with(status.text, "Bia está olhando pela câmera")
	guest_operator.frame(Vector2(200.0, 0.0))
	var turned := on_guest.pan_tilt.rotation.y
	assert_lt(turned, -0.2)
	await play(20 + lag * 2)
	assert_almost_eq(on_host.pan_tilt.rotation.y, turned, 0.001)
	assert_almost_eq(on_guest.pan_tilt.rotation.y, turned, 0.001)
	guest_operator.stop_viewing()
	await play(20 + lag * 2)
	host_operator.start_viewing()
	assert_eq(host_operator.viewing, on_host)


func test_when_both_press_together_only_one_stays() -> void:
	await _stand_by_the_tripod(6)
	guest_operator.start_viewing()
	host_operator.start_viewing()
	await play(40)
	assert_eq(host_operator.viewing, on_host)
	assert_null(guest_operator.viewing)
	assert_eq(on_host.viewer, RoomSync.HOST_ID)


func test_who_leaves_frees_the_lens() -> void:
	await _stand_by_the_tripod()
	guest_operator.start_viewing()
	await play(20)
	assert_eq(on_host.viewer, guest_player.id)
	await leave_as_guest()
	assert_eq(on_host.viewer, Camcorder.NOBODY)


func test_erasing_is_for_everyone() -> void:
	await _stand_by_the_tripod()
	await _record_as_guest(40)
	await _record_as_guest(40)
	var viewer: ClipViewer = guest_player.get_node("ClipViewer")
	guest_operator.watch_clips()
	assert_true(viewer.is_open())
	assert_false((host_player.get_node("ClipViewer") as ClipViewer).is_open(), "only here")
	var kept := on_host.recorder.clips[0].id
	viewer._erase()
	viewer._erase()
	await play(30)
	assert_eq(on_host.recorder.clips.map(_get_id), [kept])
	assert_eq(on_guest.recorder.clips.map(_get_id), [kept])
	assert_true(viewer.is_open(), "goes on with the other one")
	# Now the host erases what the guest is watching.
	on_host.recorder.erase(on_host.recorder.clips[0])
	await play(30)
	assert_false(viewer.is_open())


func _get_id(clip: Clip) -> int:
	return clip.id


func test_what_is_not_a_clip_is_refused() -> void:
	for bytes: PackedByteArray in [PackedByteArray(), PackedByteArray([255, 255, 255, 255, 1])]:
		assert_null(Clip.from_bytes(bytes))
