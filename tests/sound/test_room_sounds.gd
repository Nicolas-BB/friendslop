extends RoomTest
## What makes a sound in the room, and what stays silent (SJ2-A).

const PATH := "user://test_sound_settings.cfg"

var sounds: RoomSounds
## Each sound that played, as [sound, strength].
var heard: Array[Array] = []


func before_each() -> void:
	super()
	heard.clear()
	sounds = room.get_node("RoomSounds")
	sounds.played.connect(
		func(sound: SoundBank.Sound, _at: Vector3, strength: float, _pitch: float) -> void:
			heard.append([sound, strength])
	)


func _count(sound: SoundBank.Sound) -> int:
	return heard.filter(func(one: Array) -> bool: return one[0] == sound).size()


func _get_loudest(sound: SoundBank.Sound) -> float:
	var loudest := 0.0
	for one in heard:
		if one[0] == sound:
			loudest = maxf(loudest, one[1])
	return loudest


func _drop(prop_name: String, height: float) -> void:
	heard.clear()
	put_prop(get_prop(prop_name), LANE + Vector3(0.0, height, -1.5))
	await ticks(90)


func test_every_sound_has_a_file_and_a_volume() -> void:
	assert_eq(SoundBank.STREAMS.size(), SoundBank.Sound.size())
	assert_eq(SoundBank.VOLUMES.size(), SoundBank.Sound.size())


func test_a_light_knock_is_quiet_even_in_the_hands() -> void:
	sounds.play(SoundBank.Sound.WOOD, player.head.global_position, 0.1)
	var voice: AudioStreamPlayer3D = sounds.get_child(0)
	assert_almost_eq(voice.max_db, SoundBank.VOLUMES[SoundBank.Sound.WOOD] - 20.0, 0.01)


func test_a_quiet_room_is_silent() -> void:
	put_player(LANE)
	await ticks(120)
	heard.clear()
	await ticks(120)
	assert_eq(heard, [])


func test_each_material_has_its_sound(
	params: Array = use_parameters(
		[
			["CrateA", SoundBank.Sound.WOOD],
			["HeavyCrate", SoundBank.Sound.WOOD],
			["SodaCan", SoundBank.Sound.METAL],
			["Mug", SoundBank.Sound.CERAMIC],
			["Plant", SoundBank.Sound.CERAMIC],
			["Ball", SoundBank.Sound.BALL],
			["RubberDuck", SoundBank.Sound.DUCK],
			["Keyboard", SoundBank.Sound.PLASTIC],
			["Camcorder", SoundBank.Sound.PLASTIC],
		]
	)
) -> void:
	await _drop(params[0], 1.5)
	assert_gt(_count(params[1]), 0, params[0])


func test_a_harder_hit_is_louder() -> void:
	await _drop("Mug", 0.3)
	var soft := _get_loudest(SoundBank.Sound.CERAMIC)
	await _drop("Mug", 2.0)
	assert_gt(_get_loudest(SoundBank.Sound.CERAMIC), soft + 0.2)


func test_the_steps_follow_the_walk() -> void:
	put_player(LANE)
	await ticks(30)
	heard.clear()
	var from := player.position
	await hold_action("move_forward", 60)
	var meters := player.position.distance_to(from)
	assert_almost_eq(float(_count(SoundBank.Sound.STEP)), meters / 1.2, 1.0)
	await ticks(30)
	heard.clear()
	await ticks(60)
	assert_eq(_count(SoundBank.Sound.STEP), 0, "standing still")


func test_a_jump_sounds_once_and_so_does_the_landing() -> void:
	put_player(LANE)
	await ticks(30)
	heard.clear()
	await hold_action("jump", 3)
	await ticks(90)
	assert_eq(_count(SoundBank.Sound.JUMP), 1)
	assert_eq(_count(SoundBank.Sound.LAND), 1)


func test_the_fallen_body_hits_the_floor() -> void:
	put_player(LANE)
	await ticks(30)
	heard.clear()
	fall.fall()
	await ticks(90)
	assert_between(_count(SoundBank.Sound.FALL), 1, 3)
	assert_eq(_count(SoundBank.Sound.LAND), 0)


func test_a_scare_is_a_bump() -> void:
	put_player(LANE)
	await ticks(30)
	heard.clear()
	fall.startled.emit()
	await ticks(90)
	assert_eq(_count(SoundBank.Sound.BUMP), 1)


func test_only_a_throw_makes_the_wind() -> void:
	await pick_up(get_prop("CrateA"))
	grabber.release()
	assert_eq(_count(SoundBank.Sound.THROW), 0)
	await ticks(60)
	await aim_and_grab(get_prop("CrateA"))
	grabber.throw()
	assert_eq(_count(SoundBank.Sound.THROW), 1)


func test_drinking_sounds_until_the_can_leaves_the_mouth() -> void:
	await pick_up(get_prop("SodaCan"))
	await ticks(60)
	await hold_action("drink", 90)
	assert_eq(_count(SoundBank.Sound.DRINK), 2)
	heard.clear()
	await ticks(60)
	assert_eq(_count(SoundBank.Sound.DRINK), 0)


func test_the_camcorder_beeps_in_the_countdown_and_at_the_ends() -> void:
	recorder.press(false)
	await ticks(100)
	assert_eq(_count(SoundBank.Sound.BEEP), 2, "one for each second")
	await ticks(100)
	assert_eq(recorder.state, Recorder.State.RECORDING)
	assert_eq(_count(SoundBank.Sound.BEEP), 4, "the last one starts it")
	await ticks(40)
	recorder.press(false)
	assert_eq(_count(SoundBank.Sound.BEEP), 5)
	var in_clip := recorder.clips[0].sounds.filter(
		func(note: Clip.SoundNote) -> bool: return note.sound == SoundBank.Sound.BEEP
	)
	assert_eq(in_clip, [])


func test_the_volume_changes_and_is_remembered() -> void:
	var real_settings := Session.settings
	Session.settings = PlayerSettings.new(PATH)
	var menu: PauseMenu = room.get_node("PauseMenu")
	menu.open()
	await ticks(2)
	await click(menu.get_node("Back/Center/Buttons/Volume/Bar"))
	var volume := Session.settings.volume
	assert_almost_eq(volume, 0.5, 0.051)
	assert_almost_eq(AudioServer.get_bus_volume_linear(0), volume, 0.01)
	assert_almost_eq(PlayerSettings.new(PATH).volume, volume, 0.001)
	Session.settings.volume = 0.0
	Session.settings.apply_volume()
	assert_true(AudioServer.is_bus_mute(0))
	menu.close()
	DirAccess.remove_absolute(PATH)
	Session.settings = real_settings
	Session.settings.apply_volume()
