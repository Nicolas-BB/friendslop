extends RoomTest
## Sending the commercial alone (EN1-A to EN3-A) and the answer of the client (EN4-A to EN7-A).

const NEIGHBORHOOD := preload("res://game/missions/neighborhood/neighborhood.tscn")

var delivery: ClientDelivery
var panel: DeliveryPanel
var computer: EditingComputer
var screen: EditingScreen
## What [member ClientDelivery.depart] was called with.
var departures := []


func before_each() -> void:
	await super()
	room.free()
	room = NEIGHBORHOOD.instantiate()
	add_child_autofree(room)
	player = room.get_node("Player")
	camcorder = room.get_node("Props/Camcorder")
	recorder = camcorder.recorder
	delivery = room.get_node("ClientDelivery")
	panel = room.get_node("DeliveryPanel")
	computer = room.get_node("EditingComputer")
	screen = player.get_node("EditingScreen")
	departures = []
	delivery.depart = func(place: Travel.Place, work: RoomWork, verdict: ClientVerdict) -> void:
		departures.append([place, work, verdict])
	await ticks(20)


func after_each() -> void:
	super()
	Session.travel.reset()


func _fill_scenes() -> void:
	await record(70)
	await ticks(2)
	for i in 3:
		computer.choose(i, recorder.clips[0])


func test_the_button_asks_and_the_key_sends() -> void:
	screen.open(computer)
	await ticks(2)
	assert_true(screen._send_button.visible)
	assert_true(screen._send_button.disabled, "the scenes are empty")
	await _fill_scenes()
	await ticks(2)
	assert_false(screen._send_button.disabled)
	await click(screen._send_button)
	assert_true(delivery.is_asking)
	await ticks(30)
	assert_eq(departures.size(), 0, "who asks still has to confirm")
	assert_true(panel.visible)
	await key(KEY_Y)
	await ticks(3)
	assert_eq(departures.size(), 1)
	assert_eq(departures[0][0], Travel.Place.AGENCY)
	assert_null(departures[0][1], "nothing stays for the next mission")
	var verdict: ClientVerdict = departures[0][2]
	assert_eq(verdict.requests, (room.get_node("ClientRequests") as ClientRequests).drawn)
	assert_eq(verdict.grades.size(), 3)
	screen.close()


func test_refusing_cancels() -> void:
	await _fill_scenes()
	delivery.ask()
	await key(KEY_N)
	await ticks(3)
	assert_false(delivery.is_asking)
	assert_eq(panel._title.text, "Envio cancelado")
	assert_true(panel.visible)
	await key(KEY_Y)
	await ticks(5)
	assert_eq(departures.size(), 0)


func test_does_not_wait_forever() -> void:
	await _fill_scenes()
	delivery.ask()
	delivery.time_left = 0.1
	await ticks(10)
	assert_false(delivery.is_asking)
	assert_eq(departures.size(), 0)


func test_changing_a_scene_cancels() -> void:
	await _fill_scenes()
	await record(30)
	await ticks(2)
	delivery.ask()
	await ticks(3)
	assert_true(delivery.is_asking)
	computer.choose(1, recorder.clips[1])
	await ticks(3)
	assert_false(delivery.is_asking)


func test_does_not_ask_with_an_empty_scene() -> void:
	await record(30)
	await ticks(2)
	computer.choose(0, recorder.clips[0])
	delivery.ask()
	assert_false(delivery.is_asking)


func test_stars() -> void:
	var stars := {
		[0, 0, 0]: 1,
		[1, 0, 0]: 2,
		[2, 0, 0]: 2,
		[1, 2, 0]: 3,
		[2, 2, 0]: 4,
		[2, 2, 1]: 4,
		[2, 2, 2]: 5
	}
	for grades: Array in stars:
		var typed: Array[int] = []
		typed.assign(grades)
		assert_eq(ClientVerdict.new([0, 1, 2], typed).get_stars(), stars[grades], str(grades))
	assert_eq(ClientVerdict.COMMENTS.size(), ClientRequest.get_all().size())


func test_the_verdict_goes_through_the_network() -> void:
	var verdict := ClientVerdict.new([4, 11, 0], [2, 1, 0])
	var copy := ClientVerdict.from_data(bytes_to_var(var_to_bytes(verdict.to_data())))
	assert_eq(copy.requests, verdict.requests)
	assert_eq(copy.grades, verdict.grades)
	var numbers := PackedInt32Array([0, 1, 99])
	for data: Array in [[], [numbers, numbers], [PackedInt32Array(), PackedInt32Array()], [1, 2]]:
		assert_null(ClientVerdict.from_data(data))


func test_the_client_answers_at_the_agency() -> void:
	room.free()
	Session.travel.verdict = ClientVerdict.new([1, 2, 3], [2, 1, 0])
	room = ROOM.instantiate()
	add_child_autofree(room)
	player = room.get_node("Player")
	await ticks(5)
	var message: ClientMessage = room.get_node("ClientMessage")
	assert_true(message.visible)
	assert_false(player.can_act())
	assert_string_contains(message._message.text, ClientVerdict.MESSAGES[2])
	assert_eq(message._comments.get_child_count(), 3)
	await key(KEY_ESCAPE)
	assert_false(message.visible)
	assert_true(player.can_act())
	assert_false(room.get_node("PauseMenu").visible)
	await ticks(5)
	assert_false(message.visible, "only once")
