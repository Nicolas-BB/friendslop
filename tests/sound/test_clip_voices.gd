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


func test_the_menu_turns_the_voice_off_and_remembers() -> void:
	var menu: PauseMenu = room.get_node("PauseMenu")
	var kept := Session.settings
	var path := "user://test_voice.cfg"
	Session.settings = PlayerSettings.new(path)
	menu.open()
	assert_true(menu._voice.button_pressed, "on at first")
	await ticks(2)
	await click(menu._voice)
	assert_false(Session.settings.uses_microphone)
	assert_false(PlayerSettings.new(path).uses_microphone)
	menu.close()
	Session.settings = kept
	DirAccess.remove_absolute(path)
