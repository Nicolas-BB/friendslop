extends RoomTest
## The voices in a clip and the microphone (VZ2 to VZ4). No test opens the real microphone.

const RATE := Microphone.RATE

var stage: ClipStage
var microphone: FakeMicrophone
var icon: CanvasLayer


func before_each() -> void:
	super()
	microphone = FakeMicrophone.new()
	microphone.said = 1000
	Session.settings.uses_microphone = true
	stage = player.get_node("ClipViewer/Screen/Viewport/Stage")
	var voice_sync: VoiceSync = room.get_node("VoiceSync")
	voice_sync.microphone = microphone
	icon = voice_sync.get_node("Icon")
	put_player(LANE)
	await ticks(30)


func after_each() -> void:
	Session.settings.uses_microphone = true
	super()


func _get_seconds(voice: Clip.Voice) -> float:
	return voice.samples.size() / 2.0 / RATE


func test_the_microphone_is_on_only_while_recording() -> void:
	assert_false(microphone.is_open)
	recorder.press(false)
	await ticks(30)
	assert_false(microphone.is_open, "not in the countdown")
	recorder.press(false)
	recorder.press(true)
	await ticks(5)
	assert_true(microphone.is_open)
	assert_true(icon.visible)
	recorder.press(true)
	await ticks(2)
	assert_false(microphone.is_open)
	assert_false(icon.visible)


func test_the_voice_goes_in_the_clip_with_its_length() -> void:
	await record(60)
	var voice := recorder.clips[0].voices[player.id]
	assert_eq(voice.samples.decode_s16(voice.samples.size() / 2), 1000)
	var end := voice.frame / 60.0 + _get_seconds(voice)
	assert_almost_eq(end, recorder.clips[0].get_length(), 0.06)
	var copy := Clip.from_bytes(recorder.clips[0].to_bytes())
	assert_eq(copy.voices[player.id].samples, voice.samples)
	assert_eq(copy.voices[player.id].frame, voice.frame)


func test_turned_off_it_hears_nothing() -> void:
	Session.settings.uses_microphone = false
	recorder.press(true)
	await ticks(30)
	assert_false(microphone.is_open)
	assert_false(icon.visible)
	await ticks(10)
	recorder.press(true)
	assert_true(recorder.clips[0].voices.is_empty())


func test_turning_it_off_for_a_moment_leaves_silence_there() -> void:
	recorder.press(true)
	await ticks(30)
	Session.settings.uses_microphone = false
	await ticks(60)
	assert_false(microphone.is_open)
	Session.settings.uses_microphone = true
	await ticks(30)
	recorder.press(true)
	var voice := recorder.clips[0].voices[player.id]
	assert_almost_eq(_get_seconds(voice), 2.0, 0.08)
	assert_eq(voice.samples.decode_s16(RATE / 4 * 2), 1000)
	assert_eq(voice.samples.decode_s16(RATE * 2), 0)
	assert_eq(voice.samples.decode_s16(int(RATE * 1.8) * 2), 1000)


func test_the_voice_comes_from_the_head_at_the_right_moment() -> void:
	var clip := Clip.new()
	for i in 60:
		clip.add_frame(Transform3D.IDENTITY, room)
	clip.add_voice(player.id, FakeMicrophone.make_samples(500, RATE / 2), true, 0)
	clip.voices[player.id].frame = 15
	stage.load_clip(clip, room)
	var voice := stage._voices[player.id]
	var real_head: Node3D = body.get_node("Torso/HeadBall")
	assert_almost_eq(voice.global_position, real_head.global_position, Vector3.ONE * 0.05)
	stage.advance(0.1)
	assert_false(voice.playing)
	stage.advance(0.4)
	assert_true(voice.playing)
	stage.show_time(0.5)
	assert_false(voice.playing, "in silence when jumping")
	stage.advance(0.55)
	assert_true(voice.playing)
	stage.advance(0.9)
	assert_false(voice.playing, "it is over")
	stage.advance(0.3)
	assert_true(voice.playing, "the clip started again")
	stage.volume = 0.5
	assert_almost_eq(voice.volume_db, -6.0, 0.1, "it changes while it plays")
	assert_eq(voice.max_db, voice.volume_db)
	stage.stop_voices()
	assert_false(voice.playing)


func test_what_is_heard_becomes_a_lighter_voice(
	rate: float = use_parameters([44100.0, 48000.0, 16000.0])
) -> void:
	var real := Microphone.new()
	var samples := PackedByteArray()
	# A second of a low note, in pieces of any size, and only on one side.
	var pieces := 50
	var size := int(rate / pieces)
	for piece in pieces:
		var heard := PackedVector2Array()
		for i in size:
			heard.append(Vector2(sin((piece * size + i) / rate * TAU * 200.0), 0.0))
		samples.append_array(real.convert_frames(heard, rate))
	assert_almost_eq(samples.size() / 2.0, float(RATE), 20.0)
	var crossings := 0
	var loudest := 0
	for i in range(1, samples.size() / 2):
		var value := samples.decode_s16(i * 2)
		loudest = maxi(loudest, absi(value))
		if (value >= 0) != (samples.decode_s16(i * 2 - 2) >= 0):
			crossings += 1
	assert_almost_eq(crossings, 400, 4, "the same note")
	assert_between(loudest, 15500, 16400)


func _get_mouth() -> Texture2D:
	var mouth: MeshInstance3D = player.face.get_node("Mouth")
	return (mouth.material_override as StandardMaterial3D).albedo_texture


func _get_mouth_height() -> float:
	return (player.face.get_node("Mouth") as Node3D).basis.get_scale().y


func test_the_mouth_opens_more_with_a_louder_voice() -> void:
	microphone.said = 0
	recorder.press(true)
	await ticks(20)
	assert_eq(_get_mouth(), Face.MOUTH_CALM, "in silence")
	microphone.said = 800
	await ticks(20)
	assert_eq(_get_mouth(), Face.MOUTH_TALK)
	var quiet := _get_mouth_height()
	microphone.said = 8000
	await ticks(20)
	assert_gt(_get_mouth_height(), quiet + 0.4)
	recorder.press(true)
	await ticks(30)
	assert_eq(_get_mouth(), Face.MOUTH_CALM, "the microphone is off")


func test_who_talks_keeps_the_eyes_of_the_mood() -> void:
	microphone.said = 8000
	recorder.press(true)
	fall.fall()
	await ticks(20)
	assert_eq(_get_mouth(), Face.MOUTH_TALK)
	var eye: MeshInstance3D = player.face.get_node("LeftEye")
	assert_eq((eye.material_override as StandardMaterial3D).albedo_texture, Face.EYE_DIZZY)
	recorder.press(true)


func test_the_mouth_moves_in_the_clip_too() -> void:
	microphone.said = 0
	recorder.press(true)
	await ticks(30)
	microphone.said = 8000
	await ticks(30)
	recorder.press(true)
	var key := Clip.get_key(player.face.get_node("Mouth"), room)
	var track := recorder.clips[0].tracks[key]
	assert_eq(track.drawings[20], Face.DRAWINGS.find(Face.MOUTH_CALM))
	assert_eq(track.drawings[55], Face.DRAWINGS.find(Face.MOUTH_TALK))
	assert_gt(track.transforms[55].basis.get_scale().y, 1.0)


func test_loudness_goes_from_the_noise_of_the_room_to_a_shout() -> void:
	assert_eq(Microphone.get_loudness(PackedByteArray()), 0.0)
	assert_eq(Microphone.get_loudness(FakeMicrophone.make_samples(0, 200)), 0.0)
	assert_eq(Microphone.get_loudness(FakeMicrophone.make_samples(150, 200)), 0.0)
	assert_between(Microphone.get_loudness(FakeMicrophone.make_samples(1500, 200)), 0.4, 0.7)
	assert_eq(Microphone.get_loudness(FakeMicrophone.make_samples(12000, 200)), 1.0)


func test_the_menu_turns_the_voice_off_and_remembers() -> void:
	var menu: PauseMenu = room.get_node("PauseMenu")
	var kept := Session.settings
	var path := "user://test_voice.cfg"
	Session.settings = PlayerSettings.new(path)
	menu.open()
	assert_true(menu._options._voice.button_pressed, "on at first")
	await ticks(2)
	await click(menu._options._voice)
	assert_false(Session.settings.uses_microphone)
	assert_false(PlayerSettings.new(path).uses_microphone)
	menu.close()
	Session.settings = kept
	DirAccess.remove_absolute(path)
