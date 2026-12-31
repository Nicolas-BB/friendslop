extends TwoRoomsTest
## The same commercial edited and watched on the two PCs (CR1 to CR4).

const CLOSED := EditingScreen.Mode.CLOSED
const EDITING := EditingScreen.Mode.EDITING
const PLAYING := EditingScreen.Mode.PLAYING
## In front of the computer.
const DESK_SPOT := Vector3(-4.2, 0.0, -2.0)

var on_host: EditingComputer
var on_guest: EditingComputer
var host_screen: EditingScreen
var guest_screen: EditingScreen
var host_recorder: Recorder
var guest_recorder: Recorder


func before_each() -> void:
	await super()
	on_host = host_room.get_node("EditingComputer")
	on_guest = guest_room.get_node("EditingComputer")
	host_screen = host_player.get_node("EditingScreen")
	guest_screen = guest_player.get_node("EditingScreen")
	host_recorder = (get_prop_in(host_room, "Camcorder") as Camcorder).recorder
	guest_recorder = (get_prop_in(guest_room, "Camcorder") as Camcorder).recorder


func after_each() -> void:
	for screen: EditingScreen in [host_screen, guest_screen]:
		if screen.is_open():
			screen.close()
	super()


func _record_clips(count: int) -> void:
	for i in count:
		host_recorder.press(true)
		await play(40)
		host_recorder.press(true)


func _connect_with_clips(count: int, lag := 0) -> void:
	await _record_clips(count)
	await connect_both(lag)
	await play(60)
	assert_eq(guest_recorder.clips.size(), count)


func _fill_scenes() -> void:
	for i in 3:
		on_host.choose(i, host_recorder.clips[i])
	await play(30)


func _get_choices(computer: EditingComputer) -> Array:
	return computer.chosen.map(func(clip: Clip) -> int: return clip.id if clip != null else 0)


func test_everyone_edits_the_same_commercial(lag: int = use_parameters([0, 6])) -> void:
	await _connect_with_clips(2, lag)
	guest_screen.open(on_guest)
	host_screen.open(on_host)
	guest_screen._put_clip(guest_recorder.clips[1], 0)
	assert_eq(_get_choices(on_guest), [2, 0, 0], "at once for who chose")
	await play(20 + lag * 2)
	assert_eq(_get_choices(on_host), [2, 0, 0])
	assert_eq(host_screen._shown, host_recorder.clips[1], "the open window shows it")
	host_screen._put_clip(host_recorder.clips[0], 2)
	await play(20 + lag * 2)
	assert_eq(_get_choices(on_guest), [2, 0, 1])
	var slot: SceneSlot = guest_screen._scene_slots.get_child(2)
	assert_true(slot._is_filled)


func test_the_same_scene_ends_equal_when_both_choose_together() -> void:
	await _connect_with_clips(2, 6)
	guest_screen.open(on_guest)
	host_screen.open(on_host)
	guest_screen._put_clip(guest_recorder.clips[0], 1)
	host_screen._put_clip(host_recorder.clips[1], 1)
	await play(60)
	assert_eq(_get_choices(on_host), [0, 1, 0], "the last one to reach the host")
	assert_eq(_get_choices(on_guest), [0, 1, 0])


func test_who_arrives_later_gets_the_choices() -> void:
	await _record_clips(3)
	on_host.choose(1, host_recorder.clips[2])
	on_host.choose_volume(1, 0.25)
	await connect_both()
	await play(60)
	assert_eq(_get_choices(on_guest), [0, 3, 0])
	assert_eq(on_guest.volumes, [1.0, 0.25, 1.0] as Array[float])


func test_the_volumes_are_the_same_for_everyone(lag: int = use_parameters([0, 6])) -> void:
	await _connect_with_clips(3, lag)
	await _fill_scenes()
	host_screen.open(on_host)
	on_guest.choose_volume(0, 0.5)
	await play(20 + lag * 2)
	assert_eq(on_host.volumes, [0.5, 1.0, 1.0] as Array[float])
	assert_eq(host_screen._stage.volume, 0.5, "the open window uses it")
	on_guest.volume_chosen.emit(0, 7.0)
	on_guest.volume_chosen.emit(9, 0.5)
	on_guest.volume_chosen.emit(1, NAN)
	await play(20 + lag * 2)
	var expected: Array[float] = [1.0, 1.0, 1.0]
	assert_eq(on_host.volumes, expected, "the host fixes what makes no sense")
	assert_eq(on_guest.volumes, expected)
	on_host.choose_volume(2, 0.75)
	host_screen.play()
	await play(20 + lag * 2)
	assert_eq(guest_screen._playing_volumes, [1.0, 1.0, 0.75] as Array[float])


func test_a_new_or_an_erased_clip_appears_in_the_open_window() -> void:
	await _connect_with_clips(2)
	guest_screen.open(on_guest)
	guest_screen._put_clip(guest_recorder.clips[0], 0)
	await play(20)
	await _record_clips(1)
	await play(60)
	assert_eq(guest_screen._clip_cards.get_child_count(), 3)
	host_recorder.erase(host_recorder.clips[0])
	await play(30)
	assert_eq(guest_screen._clip_cards.get_child_count(), 2)
	assert_eq(_get_choices(on_guest), [0, 0, 0])
	assert_eq(_get_choices(on_host), [0, 0, 0])
	assert_null(guest_screen._shown)


func test_the_commercial_opens_for_everyone(lag: int = use_parameters([0, 6])) -> void:
	await _connect_with_clips(3, lag)
	await _fill_scenes()
	await play(lag * 2)
	guest_screen.open(on_guest)
	assert_false(guest_screen._play_button.disabled)
	guest_screen.play()
	await play(20 + lag * 3)
	assert_eq(guest_screen.mode, PLAYING)
	assert_eq(host_screen.mode, PLAYING, "far from the computer")
	assert_eq(host_screen._playing, host_recorder.clips)
	assert_eq(guest_screen._playing, guest_recorder.clips)
	assert_almost_eq(host_screen._time, guest_screen._time, 0.3)
	# Three short clips and the end card.
	await play(420)
	assert_eq(guest_screen.mode, EDITING, "back to the computer")
	assert_eq(host_screen.mode, CLOSED, "back to what they were doing")
	assert_true(host_player.can_act())


func test_leaving_the_commercial_is_only_for_who_pressed() -> void:
	await _connect_with_clips(3)
	await _fill_scenes()
	host_screen.open(on_host)
	host_screen.play()
	await play(15)
	assert_eq(guest_screen.mode, PLAYING)
	var escape := InputEventAction.new()
	escape.action = "ui_cancel"
	escape.pressed = true
	guest_screen._unhandled_input(escape)
	assert_eq(guest_screen.mode, CLOSED)
	await play(10)
	assert_eq(host_screen.mode, PLAYING)


func test_the_commercial_closes_the_other_screens_and_reaches_the_fallen() -> void:
	await _connect_with_clips(3)
	await _fill_scenes()
	var viewer: ClipViewer = guest_player.get_node("ClipViewer")
	viewer.open(guest_recorder)
	(host_player.get_node("Fall") as PlayerFall).fall()
	host_screen.play_for_all(on_host)
	guest_screen.play_for_all(on_guest)
	await play(10)
	assert_false(viewer.is_open())
	assert_eq(guest_screen.mode, PLAYING)
	assert_eq(host_screen.mode, PLAYING)


func test_it_waits_for_the_end_of_a_recording() -> void:
	await _connect_with_clips(3)
	await _fill_scenes()
	guest_screen.open(on_guest)
	host_recorder.press(false)
	await play(20)
	assert_true(guest_screen._play_button.disabled, "also during the countdown")
	assert_string_starts_with(guest_screen._status.text, "A filmadora está gravando")
	guest_screen.play()
	# As if the message left before the recording started.
	on_guest.premiere_asked.emit()
	await play(20)
	assert_eq(host_screen.mode, CLOSED)
	assert_eq(guest_screen.mode, EDITING)
	host_recorder.press(false)
	await play(20)
	assert_false(guest_screen._play_button.disabled)


func test_the_computer_opens_with_company() -> void:
	await connect_both()
	guest_player.position = DESK_SPOT
	await play(30)
	var target := on_guest.to_global(Vector3(0.0, 1.13, 0.0))
	var direction := (target - guest_player.head.global_position).normalized()
	guest_player.look_rotation = Vector3(asin(direction.y), atan2(-direction.x, -direction.z), 0.0)
	await play(5)
	assert_true((guest_screen.get_node("Hint") as Control).visible)
	var use := InputEventAction.new()
	use.action = "use_computer"
	use.pressed = true
	guest_screen._unhandled_input(use)
	assert_eq(guest_screen.mode, EDITING)
