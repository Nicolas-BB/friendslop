extends TwoRoomsTest
## The car with two players: it waits for both (MS3-A) and gives up when one gets out (VG3-A).

var host_car: CarSync
var guest_car: CarSync
## How many times the host left.
var departures := 0


func before_each() -> void:
	await super()
	departures = 0
	host_car = host_room.get_node("CarSync")
	guest_car = guest_room.get_node("CarSync")
	host_car.depart = func(_place: Travel.Place, _work: RoomWork) -> void: departures += 1
	await connect_both()
	host_player.position = host_car.car.get_arrival_spot(0)
	guest_player.position = guest_car.car.get_arrival_spot(1)
	await play(30)


func test_leaves_only_with_everybody_inside() -> void:
	host_car.ask(true)
	await play(220)
	assert_eq(departures, 0)
	assert_true(get_host_on_guest().is_riding)
	assert_false(get_host_on_guest().get_node("Body").visible)
	var panel: CarPanel = host_room.get_node("CarPanel")
	assert_eq(panel._count.text, "1 de 2 no carro")
	guest_car.ask(true)
	await play(30)
	assert_true(guest_player.is_riding)
	assert_true(get_guest_on_host().is_riding)
	assert_eq(panel._count.text, "Saindo em 3…")
	assert_lt(guest_car.time_left, CarSync.COUNTDOWN, "the guest counts too")
	await play(190)
	assert_eq(departures, 1)


func test_getting_out_stops_the_countdown() -> void:
	host_car.ask(true)
	guest_car.ask(true)
	await play(90)
	guest_car.ask(false)
	await play(200)
	assert_eq(departures, 0)
	assert_false(guest_player.is_riding)
	assert_eq(host_car.riders, [RoomSync.HOST_ID] as Array[int])
	assert_eq(guest_car.riders, [RoomSync.HOST_ID] as Array[int])


func test_goes_without_who_left_the_match() -> void:
	host_car.ask(true)
	await play(30)
	await leave_as_guest()
	await play(200)
	assert_eq(departures, 1)


func test_nobody_bumps_into_who_is_in_the_car() -> void:
	guest_car.ask(true)
	await play(30)
	var spot := get_guest_on_host().position
	host_player.position = spot
	await play(60)
	var moved := (host_player.position - spot).slide(Vector3.UP).length()
	assert_lt(moved, 0.05)
