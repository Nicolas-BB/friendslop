extends RoomTest
## Editing the commercial on the computer (M1, M2, N2, N3), with real keys and clicks.

const CLOSED := EditingScreen.Mode.CLOSED
const EDITING := EditingScreen.Mode.EDITING
const PLAYING := EditingScreen.Mode.PLAYING
const END_CARD := EditingScreen.Mode.END_CARD

var screen: EditingScreen
var computer: EditingComputer


func before_each() -> void:
	super()
	screen = player.get_node("EditingScreen")
	computer = room.get_node("EditingComputer")
	await ticks(30)


func _open_computer() -> void:
	put_player(Vector3(-4.2, 0.0, -2.0))
	await ticks(20)
	aim(computer.to_global(Vector3(0.0, 1.13, 0.0)))
	await ticks(3)
	await key(KEY_E)


func _click_clip(index: int) -> void:
	await click(screen._clip_cards.get_child(index))


func _press_mouse(at: Vector2, is_down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if is_down else 0
	event.position = at
	event.global_position = at
	event.pressed = is_down
	get_tree().root.push_input(event)


func _move_mouse(from: Vector2, to: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	event.position = to
	event.global_position = to
	event.relative = to - from
	get_tree().root.push_input(event)


## Drags a clip of the list with the real mouse and lets it go over [param target].
func _drag_clip(index: int, target: Control) -> void:
	# The list needs a frame to place its cards.
	await ticks(2)
	var card: Control = screen._clip_cards.get_child(index)
	var from := card.get_global_rect().get_center()
	var to := target.get_global_rect().get_center()
	_press_mouse(from, true)
	for i in 5:
		_move_mouse(from.lerp(to, i / 5.0), from.lerp(to, (i + 1) / 5.0))
	_press_mouse(to, false)
	await ticks(2)


func _get_slot(index: int) -> SceneSlot:
	return screen._scene_slots.get_child(index)


## Three short clips, one in each scene.
func _edit_commercial() -> void:
	for i in 3:
		await record(40)
	await _open_computer()
	for i in 3:
		await _drag_clip(i, _get_slot(i))


func test_with_no_clips_it_opens_but_does_not_play() -> void:
	await _open_computer()
	assert_eq(screen.mode, EDITING)
	assert_false(player.can_act())
	assert_eq(recorder.state, Recorder.State.IDLE, "the same key does not record")
	assert_string_starts_with(screen._status.text, "Nenhum trecho")
	assert_true(screen._play_button.disabled)
	await key(KEY_ESCAPE)
	assert_eq(screen.mode, CLOSED)
	assert_true(player.can_act())
	assert_false(get_tree().root.disable_3d)
	await ticks(3)
	await key(KEY_E)
	assert_eq(screen.mode, EDITING)
	await click(screen._back_button)
	assert_eq(screen.mode, CLOSED, "the button does the same as Esc")
	assert_true(player.can_act())


func test_shows_a_hint_when_aiming_at_the_computer() -> void:
	put_player(Vector3(-4.2, 0.0, -2.0))
	await ticks(20)
	aim(computer.to_global(Vector3(0.0, 1.13, 0.0)))
	await ticks(3)
	assert_true(screen._hint.visible)


func test_only_plays_with_the_three_scenes_filled() -> void:
	for i in 3:
		await record(40)
	await _open_computer()
	assert_eq(screen._clip_cards.get_child_count(), 3)
	await _drag_clip(0, _get_slot(1))
	assert_eq(computer.chosen, [null, recorder.clips[0], null] as Array[Clip], "in any order")
	assert_string_contains(screen._status.text, "cena 1")
	await _drag_clip(1, _get_slot(0))
	assert_true(screen._play_button.disabled)
	assert_false(computer.is_complete())
	await _drag_clip(1, _get_slot(2))
	assert_false(screen._play_button.disabled)
	assert_true(computer.is_complete())
	await _drag_clip(2, _get_slot(2))
	assert_eq(computer.chosen[2], recorder.clips[2], "a scene can be changed")


func test_a_click_only_shows_the_clip() -> void:
	for i in 2:
		await record(40)
	await _open_computer()
	assert_null(screen._shown)
	await ticks(2)
	await _click_clip(1)
	assert_eq(screen._shown, recorder.clips[1])
	assert_eq(computer.chosen, [null, null, null] as Array[Clip])


func test_a_clip_dropped_outside_the_scenes_goes_nowhere() -> void:
	await record(40)
	await _open_computer()
	await _drag_clip(0, screen._play_button)
	assert_eq(computer.chosen, [null, null, null] as Array[Clip])
	assert_false(get_tree().root.gui_is_dragging())


func test_the_video_pauses_and_goes_to_the_chosen_moment() -> void:
	await record(120)
	await _open_computer()
	assert_true(screen._pause_button.disabled, "nothing to play yet")
	await _drag_clip(0, _get_slot(0))
	await click(screen._scene_slots.get_child(0))
	await click(screen._pause_button)
	var stopped_at := screen._time
	await ticks(20)
	assert_eq(screen._time, stopped_at)
	await click(screen._bar)
	assert_almost_eq(screen._time, recorder.clips[0].get_length() / 2.0, 0.1)
	assert_string_ends_with(screen._clock.text, "/ 00:02")
	await click(screen._pause_button)
	var from := screen._time
	await ticks(10)
	assert_gt(screen._time, from)


func test_the_scenes_are_as_wide_as_their_clips_are_long() -> void:
	await record(60)
	await record(300)
	await _open_computer()
	await _drag_clip(0, _get_slot(0))
	await _drag_clip(1, _get_slot(1))
	await ticks(2)
	assert_gt(_get_slot(1).size.x, _get_slot(0).size.x)
	assert_true((_get_slot(1).get_node("Row/Picture") as Control).visible)
	assert_false((_get_slot(0).get_node("Row/Picture") as Control).visible, "no room for it")
	for i in 2:
		var texts: Control = _get_slot(i).get_node("Row/Texts")
		assert_lte(texts.get_combined_minimum_size().y, _get_slot(i).size.y)
	var ruler := screen._ruler
	assert_eq(ruler.global_position.x, screen._scene_slots.global_position.x)
	var lengths := computer.get_lengths()
	assert_almost_eq(ruler.get_x(lengths[0]), _get_slot(1).position.x, 1.0)
	for time: float in [0.0, 0.5, lengths[0], 4.0]:
		assert_almost_eq(ruler.get_time(ruler.get_x(time)), time, 0.01)
	assert_almost_eq(ruler.get_time(5000.0), lengths[0] + lengths[1], 0.01, "the empty scene")


func test_the_video_goes_from_one_scene_to_the_next() -> void:
	for i in 2:
		await record(60)
	await _open_computer()
	await _drag_clip(0, _get_slot(0))
	await _drag_clip(1, _get_slot(2))
	await click(_get_slot(0))
	assert_eq(screen._scene, 0)
	assert_string_ends_with(screen._clock.text, "/ 00:02", "of the two scenes")
	await ticks(70)
	assert_eq(screen._scene, 2, "the empty one is skipped")
	assert_true(_get_slot(2).button_pressed)
	await ticks(60)
	assert_eq(screen._scene, 0, "and it starts again")
	await _click_clip(1)
	await ticks(70)
	assert_eq(screen._shown, recorder.clips[1], "a clip of the list plays alone")
	assert_eq(screen._scene, EditingScreen.NO_SCENE)


func test_a_click_on_the_ruler_goes_to_that_moment() -> void:
	for i in 2:
		await record(60)
	await _open_computer()
	await _drag_clip(0, _get_slot(0))
	await _drag_clip(1, _get_slot(1))
	await click(screen._pause_button)
	var ruler := screen._ruler
	var middle := ruler.get_global_rect().get_center().y
	var start := ruler.global_position.x
	var length := recorder.clips[0].get_length()
	_press_mouse(Vector2(start + ruler.get_x(length * 1.5), middle), true)
	assert_eq(screen._scene, 1)
	assert_almost_eq(screen._time, length / 2.0, 0.05)
	var from := Vector2(start + ruler.get_x(length * 1.5), middle)
	var to := Vector2(start + ruler.get_x(length * 0.5), middle)
	_move_mouse(from, to)
	_press_mouse(to, false)
	assert_eq(screen._scene, 0)
	assert_almost_eq(screen._time, length / 2.0, 0.05)
	assert_true(screen._is_paused)
	assert_false(screen._is_seeking)
	await ticks(10)
	assert_almost_eq(screen._time, length / 2.0, 0.05)


func test_each_scene_has_its_own_volume() -> void:
	await _edit_commercial()
	await click(_get_slot(1))
	await click(screen._volume)
	assert_almost_eq(computer.volumes[1], 0.5, 0.06)
	assert_almost_eq(screen._stage.volume, 0.5, 0.06)
	assert_string_ends_with((_get_slot(1).get_node("Row/Texts/Content") as Label).text, "%")
	await click(_get_slot(0))
	assert_eq(screen._volume.value, 1.0)
	assert_eq(screen._stage.volume, 1.0)
	await _click_clip(1)
	assert_false(screen._volume.editable, "a clip of the list has no volume")
	assert_eq(screen._stage.volume, 1.0)
	await click(screen._play_button)
	for i in 3:
		screen._play_scene(i)
		assert_eq(screen._stage.volume, computer.volumes[i])


func test_each_clip_is_drawn_once_and_then_cleaned() -> void:
	await record(40)
	await _open_computer()
	var thumbnail: ClipThumbnail = screen._thumbnails[recorder.clips[0]]
	await ticks(20)
	assert_eq(thumbnail.get_child_count(), 0, "the copies of the scene are gone")
	await key(KEY_ESCAPE)
	await ticks(3)
	await key(KEY_E)
	assert_eq(screen._thumbnails[recorder.clips[0]], thumbnail)
	await key(KEY_ESCAPE)
	recorder.clips.clear()
	await ticks(3)
	await key(KEY_E)
	assert_true(screen._thumbnails.is_empty())


func test_the_texts_follow_the_size_of_the_window(
	window: Vector2i = use_parameters([Vector2i(940, 530), Vector2i(1920, 1080)])
) -> void:
	get_tree().root.size = window
	await _edit_commercial()
	await ticks(3)
	var ratio := window.y / float(SCREEN_SIZE.y)
	assert_almost_eq(get_tree().root.get_final_transform().get_scale().y, ratio, 0.01)
	var note: Control = screen.get_node("Window/Note")
	assert_lt(note.get_global_rect().end.y, screen._back_button.get_global_rect().position.y)
	for slot: SceneSlot in screen._scene_slots.get_children():
		var texts: Control = slot.get_node("Row/Texts")
		assert_lte(texts.get_combined_minimum_size().y, slot.size.y, slot.name)


func test_a_click_during_the_commercial_touches_nothing_behind_it() -> void:
	await _edit_commercial()
	await click(screen._play_button)
	await _click_clip(0)
	assert_eq(screen.mode, PLAYING)
	assert_eq(screen._scene, 0)


func test_leaving_while_dragging_drops_the_clip() -> void:
	await record(40)
	await _open_computer()
	await ticks(2)
	var from: Vector2 = screen._clip_cards.get_child(0).get_global_rect().get_center()
	_press_mouse(from, true)
	_move_mouse(from, from + Vector2(60.0, 0.0))
	assert_true(get_tree().root.gui_is_dragging())
	fall.fall()
	await ticks(3)
	assert_eq(screen.mode, CLOSED)
	assert_false(get_tree().root.gui_is_dragging())
	_press_mouse(from, false)


func test_plays_the_scenes_in_order_and_ends_with_the_card() -> void:
	await _edit_commercial()
	await click(screen._play_button)
	assert_eq(screen.mode, PLAYING)
	var full_size := get_viewport().get_visible_rect().size
	assert_almost_eq(screen._screen.get_global_rect().size, full_size, Vector2.ONE)
	var order: Array[int] = []
	for i in 300:
		if screen.mode != PLAYING:
			break
		if order.is_empty() or order[-1] != screen._scene:
			order.append(screen._scene)
		await ticks(1)
	assert_eq(order, [0, 1, 2] as Array[int])
	assert_eq(screen.mode, END_CARD)
	await ticks(260)
	assert_eq(screen.mode, EDITING, "goes back to editing")


func test_escape_skips_the_commercial() -> void:
	await _edit_commercial()
	await click(screen._play_button)
	assert_eq(screen.mode, PLAYING)
	await ticks(10)
	await key(KEY_ESCAPE)
	assert_eq(screen.mode, EDITING)


func test_an_erased_clip_leaves_its_scene() -> void:
	await _edit_commercial()
	await key(KEY_ESCAPE)
	recorder.clips.remove_at(1)
	await ticks(3)
	await key(KEY_E)
	assert_null(computer.chosen[1])
	assert_not_null(computer.chosen[2])
	assert_true(screen._play_button.disabled)


func test_being_knocked_down_closes_it() -> void:
	await _open_computer()
	assert_eq(screen.mode, EDITING)
	fall.fall()
	await ticks(3)
	assert_eq(screen.mode, CLOSED)


func test_the_can_is_in_the_hand_inside_the_clip(
	is_drinking: bool = use_parameters([false, true])
) -> void:
	var can := get_prop("SodaCan")
	await pick_up(can, Vector3(3.6, 0.0, -0.5))
	assert_eq(grabber.held, can)
	player.look_rotation = Vector3.ZERO
	await ticks(90)
	if is_drinking:
		Input.action_press("drink")
		await ticks(50)
	await record(60)
	var tracks := recorder.clips[0].tracks
	var arm_key := Clip.get_key(body.get_node("Torso/RightArm"), room)
	var hand: Vector3 = tracks[arm_key].transforms[-1] * Vector3(0.0, -0.27, 0.0)
	assert_lt(hand.distance_to(tracks[Clip.get_key(can, room)].transforms[-1].origin), 0.2)
