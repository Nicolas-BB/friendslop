extends RoomTest
## Recording effects over the commercial and changing them (EF1 to EF5). No test opens the
## real microphone.

const EDITING := EditingScreen.Mode.EDITING
const PLAYING := EditingScreen.Mode.PLAYING
const END_CARD := EditingScreen.Mode.END_CARD

var screen: EditingScreen
var computer: EditingComputer
var microphone: FakeMicrophone
var voice_sync: VoiceSync


## The three scenes with clips of two seconds.
func before_each() -> void:
	super()
	screen = player.get_node("EditingScreen")
	computer = room.get_node("EditingComputer")
	voice_sync = room.get_node("VoiceSync")
	microphone = FakeMicrophone.new()
	microphone.said = 3000
	voice_sync.microphone = microphone
	put_player(LANE)
	await ticks(30)
	Session.settings.uses_microphone = false
	for i in 3:
		await record(120)
		computer.choose(i, recorder.clips[i])


func after_each() -> void:
	Session.settings.uses_microphone = true
	if screen.is_open():
		screen.close()
	super()


## Opens the screen stopped at [param time] of the commercial.
func _open_at(time: float) -> void:
	screen.open(computer)
	await ticks(3)
	screen._set_paused(true)
	screen._seek_commercial(time)


func _add_effect(scene: int, start: float, length := 1.0) -> RecordedEffect:
	var effect := RecordedEffect.new()
	effect.scene = scene
	effect.start = start
	effect.samples = FakeMicrophone.make_samples(3000, int(length * Microphone.RATE))
	computer.effect_recorded.emit(effect)
	await ticks(3)
	return effect


func _is_playing(effect: RecordedEffect) -> bool:
	return screen._effects._players[effect].playing


func _send_mouse(at: Vector2, is_down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.global_position = at
	event.pressed = is_down
	get_tree().root.push_input(event)


## A real drag of a block, by its middle.
func _drag_block(effect: RecordedEffect, distance: float) -> void:
	var track := screen._track
	var from := track.global_position + track.get_blocks()[effect].get_center()
	_send_mouse(from, true)
	var motion := InputEventMouseMotion.new()
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	motion.position = from + Vector2(distance, 0.0)
	motion.global_position = motion.position
	get_tree().root.push_input(motion)
	_send_mouse(motion.position, false)
	await ticks(3)


func test_the_button_records_over_the_silent_video() -> void:
	await _open_at(1.5)
	await click(screen._dub_button)
	assert_true(microphone.is_open)
	assert_true((voice_sync.get_node("Icon") as CanvasLayer).visible, "the red icon")
	assert_false(screen._is_paused, "the video plays")
	assert_eq(screen._stage.volume, 0.0)
	assert_true(screen._play_button.disabled)
	await ticks(60)
	assert_eq(screen._scene, 1, "it goes on to the next scene")
	assert_eq(screen._stage.volume, 0.0)
	await click(screen._dub_button)
	assert_false(microphone.is_open)
	assert_eq(computer.effects.size(), 1)
	var effect := computer.effects[0]
	assert_eq(effect.scene, 0)
	assert_almost_eq(effect.start, 1.5, 0.05)
	assert_almost_eq(effect.get_length(), 1.05, 0.1)
	assert_true(screen._is_paused)
	assert_almost_eq(screen._get_commercial_time(), 1.5, 0.05, "back to hear it")
	assert_eq(screen._stage.volume, 1.0)


func test_it_stops_alone_after_five_seconds_or_at_the_end() -> void:
	await _open_at(0.0)
	await click(screen._dub_button)
	await ticks(320)
	assert_null(screen._dub)
	assert_almost_eq(computer.effects[0].get_length(), 5.0, 0.1)
	screen._seek_commercial(5.0)
	await click(screen._dub_button)
	await ticks(75)
	assert_null(screen._dub, "the commercial is over")
	assert_almost_eq(computer.effects[1].get_length(), 1.0, 0.1)
	assert_eq(computer.effects[1].scene, 2)


func test_what_is_too_short_or_silent_is_not_kept() -> void:
	await _open_at(0.0)
	await click(screen._dub_button)
	await click(screen._dub_button)
	assert_string_starts_with(screen._status.text, "O som ficou curto")
	microphone.said = 0
	await click(screen._dub_button)
	await ticks(30)
	await click(screen._dub_button)
	assert_string_starts_with(screen._status.text, "O microfone não ouviu nada")
	assert_eq(computer.effects.size(), 0)


func test_leaving_in_the_middle_keeps_what_was_recorded() -> void:
	await _open_at(0.0)
	await click(screen._dub_button)
	await ticks(40)
	await key(KEY_ESCAPE)
	assert_false(microphone.is_open)
	assert_eq(computer.effects.size(), 1)


func test_the_late_microphone_does_not_make_it_early() -> void:
	assert_true(voice_sync.start_effect())
	microphone.said = 500
	voice_sync._effect_ticks = 12
	await ticks(30)
	var samples := voice_sync.finish_effect()
	assert_eq(samples.decode_s16(0), 0, "silence until it woke up")
	assert_eq(samples.decode_s16(int(0.3 * Microphone.RATE) * 2), 500)


func test_the_clip_waits_for_the_microphone() -> void:
	Session.settings.uses_microphone = true
	voice_sync.start_effect()
	recorder.press(true)
	await ticks(30)
	assert_true(voice_sync.is_recording_effect)
	voice_sync.finish_effect()
	await ticks(30)
	assert_true(microphone.is_open, "now it is for the clip")
	recorder.press(true)
	var voice := recorder.clips[-1].voices[player.id]
	assert_almost_eq(voice.samples.size() / 2.0 / Microphone.RATE, 0.5, 0.1)


func test_an_effect_plays_at_its_moment_across_two_scenes() -> void:
	var effect := await _add_effect(0, 1.5)
	await _open_at(1.0)
	screen._set_paused(false)
	await ticks(20)
	assert_false(_is_playing(effect))
	await ticks(20)
	assert_true(_is_playing(effect))
	await ticks(35)
	assert_eq(screen._scene, 1)
	assert_true(_is_playing(effect), "it goes on in the next scene")
	screen._set_paused(true)
	await ticks(2)
	assert_false(_is_playing(effect))
	screen._set_paused(false)
	await ticks(2)
	assert_true(_is_playing(effect), "from the middle")
	screen._look_at_clip(recorder.clips[1])
	await ticks(2)
	assert_false(_is_playing(effect), "not with a clip of the list")


func test_it_plays_in_the_commercial_and_over_the_card() -> void:
	var effect := await _add_effect(2, 1.5, 1.5)
	screen.play_for_all(computer)
	await ticks(300)
	assert_eq(screen.mode, PLAYING)
	assert_false(_is_playing(effect))
	for i in 120:
		if screen.mode == END_CARD:
			break
		await ticks(1)
	await ticks(3)
	assert_eq(screen.mode, END_CARD)
	assert_true(_is_playing(effect))
	screen.close()
	assert_false(_is_playing(effect))


func test_a_drag_takes_it_to_another_scene() -> void:
	var effect := await _add_effect(0, 0.5)
	await _open_at(0.0)
	var before := computer.get_moment(effect)
	var slot_width: float = screen._ruler.get_x(2.0) - screen._ruler.get_x(0.0)
	await _drag_block(effect, slot_width)
	assert_eq(effect.scene, 1)
	assert_almost_eq(computer.get_moment(effect), before + 2.0, 0.05)
	assert_eq(screen._selected, effect)
	await _drag_block(effect, 5000.0)
	assert_eq(effect.scene, 2)
	assert_lt(computer.get_moment(effect), 6.0, "not where nobody hears it")
	await _drag_block(effect, -5000.0)
	assert_eq([effect.scene, effect.start], [0, 0.0])


func test_it_has_its_own_volume_and_can_be_erased() -> void:
	var effect := await _add_effect(1, 0.5)
	await _open_at(0.0)
	assert_false(screen._erase_button.visible)
	await _drag_block(effect, 0.0)
	assert_eq(screen._volume_title.text, "Volume do efeito")
	await click(screen._volume)
	assert_almost_eq(effect.volume, 0.5, 0.06)
	assert_almost_eq(screen._effects._players[effect].volume_db, -6.0, 1.0)
	assert_eq(computer.volumes, [1.0, 1.0, 1.0] as Array[float])
	await click(screen._scene_slots.get_child(0))
	assert_eq(screen._volume_title.text, "Volume da cena")
	assert_eq(screen._volume.value, 1.0)
	await _drag_block(effect, 0.0)
	await click(screen._erase_button)
	assert_eq(computer.effects.size(), 0)
	assert_false(screen._erase_button.visible)
	assert_true(screen._effects._players.is_empty())


func test_it_follows_its_scene_when_the_clips_change() -> void:
	var effect := await _add_effect(1, 1.5)
	assert_almost_eq(computer.get_moment(effect), 3.5, 0.05)
	await record(40)
	var short := recorder.clips[-1]
	computer.choose(0, short)
	assert_almost_eq(computer.get_moment(effect), short.get_length() + 1.5, 0.05)
	computer.choose(1, short)
	assert_almost_eq(computer.get_moment(effect), short.get_length() * 2.0, 0.05, "at the end")
	computer.chosen[1] = null
	assert_eq(computer.get_moment(effect), -1.0)
	await _open_at(0.0)
	assert_false(screen._track.get_blocks().has(effect), "hidden, but still there")
	computer.choose(1, recorder.clips[1])
	assert_almost_eq(computer.get_moment(effect), short.get_length() + 1.5, 0.05)


func test_blocks_at_the_same_moment_do_not_cover_each_other() -> void:
	for i in 3:
		await _add_effect(0, 0.2 * i)
	await _add_effect(2, 0.0)
	await _open_at(0.0)
	var blocks := screen._track.get_blocks().values()
	for i in 3:
		for k in i:
			assert_false((blocks[i] as Rect2).intersects(blocks[k]))
	assert_eq((blocks[3] as Rect2).position.y, 0.0, "the first line is free again")


func test_there_is_a_limit_of_effects() -> void:
	for i in EditingComputer.MAX_EFFECTS + 1:
		await _add_effect(i % 3, 0.1 * i)
	assert_eq(computer.effects.size(), EditingComputer.MAX_EFFECTS)
	await _open_at(0.0)
	assert_true(screen._dub_button.disabled)
