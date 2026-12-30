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
	await click(screen._clip_buttons.get_child(index))


## Three short clips, one in each scene.
func _edit_commercial() -> void:
	for i in 3:
		await record(40)
	await _open_computer()
	for i in 3:
		await _click_clip(i)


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
	assert_eq(screen._clip_buttons.get_child_count(), 3)
	await _click_clip(0)
	assert_eq(computer.chosen[0], recorder.clips[0])
	assert_eq(screen._scene, 1, "goes to the next scene")
	await _click_clip(1)
	assert_true(screen._play_button.disabled)
	assert_false(computer.is_complete())
	await _click_clip(1)
	assert_false(screen._play_button.disabled)
	assert_true(computer.is_complete())
	await click(screen._scene_buttons.get_child(2))
	await _click_clip(2)
	assert_eq(computer.chosen[2], recorder.clips[2], "a scene can be changed")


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
	var arm_path := body.get_node("Torso/RightArm").get_path()
	var hand: Vector3 = tracks[arm_path].transforms[-1] * Vector3(0.0, -0.27, 0.0)
	assert_lt(hand.distance_to(tracks[can.get_path()].transforms[-1].origin), 0.2)
