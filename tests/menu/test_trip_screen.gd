extends GutTest
## The car on the street while the place loads (VG4-A), and the wait for the others (VG7-B).

const SMALL_SCENE := "res://game/props/mug.tscn"


func after_each() -> void:
	Session.travel.reset()
	var opened := get_tree().current_scene
	if opened != null and opened.scene_file_path == SMALL_SCENE:
		get_tree().current_scene = null
		opened.free()


func _open() -> TripScreen:
	Session.travel.place = Travel.Place.NEIGHBORHOOD
	var screen: TripScreen = LoadingScreen.open(get_tree(), SMALL_SCENE, Travel.TRIP_SCENE)
	Session.travel.screen = screen
	return screen


func test_leaves_one_place_and_arrives_at_the_other() -> void:
	var screen := _open()
	await wait_process_frames(10)
	var stage := screen._stage
	assert_true(stage.get_node("Agency").visible)
	assert_false(stage.get_node("Plaza").visible)
	assert_true(await wait_for_signal(screen.changed, 8.0))
	var car: Node3D = stage.get_node("Car")
	assert_gt(car.position.x, 10.0, "already on the way")
	var plaza: Node3D = stage.get_node("Plaza")
	# The screen leaves right after it, with everything inside.
	var ends := []
	stage.arrived.connect(
		func() -> void: ends.append_array([plaza.visible, car.position.x - plaza.position.x])
	)
	assert_true(await wait_for_signal(screen.opened, 8.0))
	assert_true(ends[0])
	assert_almost_eq(ends[1], 0.0, 0.02)


func test_waits_for_the_others_before_and_after_the_change() -> void:
	var before := get_tree().current_scene
	var screen := _open()
	screen.can_change = false
	screen.can_open = false
	await wait_seconds(TripScreen.MIN_TRIP_TIME + 1.0)
	assert_eq(get_tree().current_scene, before)
	assert_eq(screen._doing.text, LoadingScreen.WAITING)
	screen.can_change = true
	await wait_for_signal(screen.changed, 4.0)
	watch_signals(screen)
	await wait_seconds(5.0)
	assert_signal_not_emitted(screen, "opened")
	assert_true(Session.travel.is_covering())
	screen.can_open = true
	assert_true(await wait_for_signal(screen.opened, 8.0))
	await wait_process_frames(2)
	assert_false(Session.travel.is_covering())
