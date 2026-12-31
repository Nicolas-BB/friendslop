extends GutTest
## What covers the game while a scene loads (UI7, TC2-A, TC3-A).

const SMALL_SCENE := "res://game/props/mug.tscn"
const FRAMES_PER_SECOND := 60


func after_each() -> void:
	var opened := get_tree().current_scene
	if opened != null and opened.scene_file_path == SMALL_SCENE:
		get_tree().current_scene = null
		opened.free()


func test_every_tip_has_its_green_part() -> void:
	for tip in LoadingScreen.TIPS:
		assert_eq(tip.count("*"), 2, tip)
		var painted := LoadingScreen.paint_tip(tip)
		assert_false(painted.contains("*"), tip)
		assert_eq(painted.count("[color="), 1, tip)
		assert_eq(painted.count("[/color]"), 1, tip)


func test_stays_for_the_minimum_time_and_then_shows_the_scene() -> void:
	var before := get_tree().current_scene
	var screen := LoadingScreen.open(get_tree(), SMALL_SCENE)
	await wait_process_frames(roundi(LoadingScreen.MIN_TIME * FRAMES_PER_SECOND * 0.8))
	assert_eq(get_tree().current_scene, before, "too early")
	assert_between(screen._bar.value, 0.5, 0.95)
	assert_eq(screen._percent.text, "%d%%" % roundi(screen._bar.value * 100.0))
	assert_ne(screen._tip.text, "")
	assert_true(await wait_for_signal(screen.opened, 5.0))
	assert_eq(get_tree().current_scene.scene_file_path, SMALL_SCENE)
	await wait_process_frames(2)
	assert_false(is_instance_valid(screen))


func test_the_keys_do_not_reach_the_screen_below() -> void:
	var screen := LoadingScreen.open(get_tree(), SMALL_SCENE)
	await wait_process_frames(2)
	var field: LineEdit = add_child_autofree(LineEdit.new())
	field.grab_focus()
	var key := InputEventKey.new()
	key.keycode = KEY_A
	key.unicode = "a".unicode_at(0)
	key.pressed = true
	get_viewport().push_input(key)
	assert_eq(field.text, "")
	screen.free()
	get_viewport().push_input(key)
	assert_eq(field.text, "a")
