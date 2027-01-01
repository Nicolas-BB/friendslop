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


## The key, the engine, the tires and the handbrake, each with what the car does (PR5-A).
func test_the_sounds_follow_the_car() -> void:
	var stage: TripStage = load("res://game/menu/trip_stage.tscn").instantiate()
	add_child_autofree(stage)
	stage.set_process(false)
	stage.leave(Travel.Place.AGENCY, Travel.Place.NEIGHBORHOOD)
	assert_true(stage._start_sound.playing)
	stage._process(0.05)
	assert_false(stage._engine_sound.playing, "the key is still turning")
	assert_eq(stage._car.position.x, 0.0)
	for i in 100:
		stage._process(0.05)
	assert_true(stage._engine_sound.playing)
	assert_almost_eq(stage._engine_sound.volume_linear, TripStage.ENGINE_VOLUME.y, 0.01)
	assert_almost_eq(stage._engine_sound.pitch_scale, TripStage.ENGINE_PITCH.y, 0.01)
	assert_false(stage._skid_sound.playing)
	stage.arrive()
	while not stage._skid_sound.playing:
		stage._process(0.05)
	assert_between(stage._speed, 2.0, TripStage.SKID_SPEED)
	assert_false(stage._handbrake_sound.playing, "still moving")
	while not stage._has_arrived:
		stage._process(0.05)
	assert_true(stage._handbrake_sound.playing)
	assert_almost_eq(stage._engine_sound.volume_linear, 0.0, 0.01)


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
