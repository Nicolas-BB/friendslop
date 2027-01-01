extends RoomTest
## Getting in the car alone: one is everybody, so it leaves (VG2-A, VG3-A, VG5-A, VG6-A).

const PLAZA := preload("res://game/missions/plaza.tscn")

var car: Car
var car_sync: CarSync
var panel: CarPanel
## What [member CarSync.depart] was called with: the place and the work.
var departures := []


func before_each() -> void:
	await super()
	_prepare()


func after_each() -> void:
	super()
	Session.travel.reset()


func _prepare() -> void:
	car = Car.find_in(room)
	car_sync = room.get_node("CarSync")
	panel = room.get_node("CarPanel")
	departures = []
	car_sync.depart = func(place: Travel.Place, work: RoomWork) -> void: departures = [place, work]


## Changes the room of the test, as after a trip.
func _go_to(scene: PackedScene, place: Travel.Place) -> void:
	room.free()
	Session.travel.place = place
	Session.travel.came_by_car = true
	room = scene.instantiate()
	add_child_autofree(room)
	player = room.get_node("Player")
	head = player.head
	grabber = player.get_node("Head/Camera/Grabber")
	camcorder = room.get_node("Props/Camcorder")
	recorder = camcorder.recorder
	_prepare()
	await ticks(20)


func _stand_by_the_car() -> void:
	put_player(car.get_arrival_spot(0))
	aim(car.global_position + Vector3.UP * 0.6)
	await ticks(3)


func test_gets_in_and_out_with_the_key() -> void:
	await ticks(2)
	assert_false(panel._hint.visible, "far from the car")
	await _stand_by_the_car()
	assert_true(panel._hint.visible)
	press("use_computer")
	await ticks(3)
	assert_true(player.is_riding)
	assert_false(player.get_node("Body").visible)
	assert_false(player.can_act())
	assert_true(car.camera.current)
	assert_false(panel._hint.visible)
	assert_eq(panel._count.text, "Saindo em 3…")
	var before := player.position
	await hold_action("move_forward", 20)
	assert_eq(player.position, before)
	press("use_computer")
	await ticks(3)
	assert_false(player.is_riding)
	assert_true(player.get_node("Body").visible)
	assert_true((head.get_node("Camera") as Camera3D).current)
	assert_eq(car_sync.time_left, CarSync.COUNTDOWN)
	await ticks(200)
	assert_eq(departures, [], "nobody is in the car")


func test_leaves_after_the_countdown_with_the_work() -> void:
	record(60)
	await ticks(65)
	room.get_node("EditingComputer").choose(1, recorder.clips[0])
	await _stand_by_the_car()
	press("use_computer")
	await ticks(170)
	assert_eq(departures, [])
	await ticks(20)
	assert_eq(departures[0], Travel.Place.PLAZA)
	assert_eq(departures[1].clips.size(), 1)
	assert_eq(departures[1].chosen[1], departures[1].clips[0])


func test_a_recording_ends_when_the_car_leaves() -> void:
	recorder.press(true)
	await _stand_by_the_car()
	car_sync.ask(true)
	await ticks(190)
	assert_eq(departures[1].clips.size(), 1)
	assert_eq(recorder.state, Recorder.State.IDLE)


func test_the_key_gets_in_with_the_camcorder_in_hands_but_still_stops_it() -> void:
	await pick_up(camcorder, car.get_arrival_spot(0))
	assert_eq(grabber.held, camcorder)
	aim(car.global_position + Vector3.UP * 0.6)
	await ticks(20)
	recorder.press(true)
	await ticks(40)
	# The real key, because it is the one of the camcorder too.
	await key(KEY_E)
	assert_eq(recorder.state, Recorder.State.IDLE, "stopped")
	assert_false(player.is_riding)
	await key(KEY_E)
	assert_true(player.is_riding)
	assert_eq(recorder.state, Recorder.State.IDLE)
	assert_null(grabber.held)


func test_nothing_knocks_down_who_is_in_the_car() -> void:
	await _stand_by_the_car()
	car_sync.ask(true)
	await ticks(3)
	(player.get_node("Fall") as PlayerFall).fall()
	press("fall")
	await ticks(3)
	assert_true(player.is_standing())


func test_cannot_get_in_from_far_away() -> void:
	car_sync.ask(true)
	await ticks(3)
	assert_eq(car_sync.riders.size(), 0)


func test_each_place_keeps_its_own_work() -> void:
	record(60)
	await ticks(65)
	room.get_node("EditingComputer").choose(0, recorder.clips[0])
	Session.travel._works[Travel.Place.AGENCY] = room.get_node("ComputerSync").pack()
	await _go_to(PLAZA, Travel.Place.PLAZA)
	var notebook: EditingComputer = room.get_node("EditingComputer")
	assert_eq(notebook.get_clips().size(), 0)
	assert_eq(car.destination, Travel.Place.AGENCY)
	record(60)
	await ticks(65)
	assert_eq(notebook.get_clips().size(), 1, "the plaza records too")
	await _go_to(ROOM, Travel.Place.AGENCY)
	var computer: EditingComputer = room.get_node("EditingComputer")
	assert_eq(computer.get_clips().size(), 1)
	assert_eq(computer.chosen[0], computer.get_clips()[0])
	record(60)
	await ticks(65)
	assert_eq(recorder.clips[1].id, 2, "the ids go on")


func test_arrives_beside_the_car_standing_on_the_floor() -> void:
	for scene: PackedScene in [PLAZA, ROOM]:
		await _go_to(scene, Travel.Place.PLAZA if scene == PLAZA else Travel.Place.AGENCY)
		var distance := player.global_position.distance_to(car.global_position)
		assert_between(distance, 1.2, 2.2)
		assert_between(player.position.y, -0.02, 0.1)
		var ahead := Vector3.FORWARD.rotated(Vector3.UP, player.look_rotation.y)
		var away := (player.global_position - car.global_position).slide(Vector3.UP)
		assert_gt(ahead.dot(away.normalized()), 0.8, "looks away from the car")


func test_nobody_leaves_the_plaza_walking() -> void:
	await _go_to(PLAZA, Travel.Place.PLAZA)
	for yaw: float in [0.0, PI / 2.0, PI, -PI / 2.0]:
		put_player(Vector3(-9.0, 0.0, 4.0))
		player.look_rotation = Vector3(0.0, yaw, 0.0)
		await hold_action("move_forward", 330)
		assert_lt(maxf(absf(player.position.x), absf(player.position.z)), 13.2)
		assert_almost_eq(player.position.y, 0.0, 0.05)


func test_the_notebook_opens_the_editing_screen() -> void:
	await _go_to(PLAZA, Travel.Place.PLAZA)
	var notebook: EditingComputer = room.get_node("EditingComputer")
	put_player(notebook.to_global(Vector3(0.0, 0.0, 0.9)))
	aim(notebook.to_global(Vector3(0.0, 1.0, -0.2)))
	await ticks(3)
	press("use_computer")
	await ticks(60)
	var screen: EditingScreen = player.get_node("EditingScreen")
	assert_true(screen.is_open())
	assert_true(player.is_typing(), "got to the keyboard")
