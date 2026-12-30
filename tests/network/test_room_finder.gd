extends RoomTest
## Finding the open rooms in the network, with real messages inside this PC (R2-A).

const PORT := 7797

var finder: RoomFinder
var beacon: RoomBeacon


func before_each() -> void:
	super()
	finder = add_child_autofree(RoomFinder.new())
	beacon = room.get_node("RoomBeacon")
	(room.get_node("RoomSync") as RoomSync).player_name = "Ana"


func after_each() -> void:
	super()
	finder.stop()


func _wait_for_rooms(count: int) -> void:
	for i in 400:
		if finder.rooms.size() == count:
			return
		OS.delay_msec(1)
		await ticks(1)


func test_finds_an_open_room_only_once() -> void:
	beacon.start(PORT)
	# The same room answers by two ways.
	finder.start(["127.0.0.1", "127.0.0.1"] as Array[String], PORT)
	await _wait_for_rooms(1)
	await ticks(90)
	assert_eq(finder.rooms.size(), 1)
	var found: RoomFinder.FoundRoom = finder.rooms.values()[0]
	assert_eq(found.address, "127.0.0.1")
	assert_eq(found.host, "Ana")
	assert_eq(found.players, 1)
	assert_eq(found.version, Session.get_version())


func test_forgets_a_room_that_closed() -> void:
	beacon.start(PORT)
	finder.start(["127.0.0.1"] as Array[String], PORT)
	await _wait_for_rooms(1)
	assert_eq(finder.rooms.size(), 1)
	beacon.set_process(false)
	await _wait_for_rooms(0)
	assert_eq(finder.rooms.size(), 0)


func test_ignores_what_it_does_not_understand() -> void:
	for text: String in ["", "hi", "[]", "{}", '{"id":"a"}', '{"id":"","players":1}']:
		assert_false(finder._hear("10.0.0.1", text), text)
	assert_eq(finder.rooms.size(), 0)
	assert_true(finder._hear("10.0.0.1", '{"id":"a","players":999,"host":"%s"}' % "x".repeat(99)))
	assert_eq(finder.rooms["a"].players, Session.MAX_PLAYERS)
	assert_eq(finder.rooms["a"].host.length(), PlayerSettings.MAX_NAME_LENGTH)
