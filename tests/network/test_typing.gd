extends TwoRoomsTest
## The body with the hands on the desk while its player uses the computer (CR5-B, MT1 to MT3).

## The top of the desk, and how far from the middle of the hand it may be.
const DESK_HEIGHT := 0.78
const FAR_SPOT := Vector3(-3.6, 0.0, -2.6)

var on_host: EditingComputer
var on_guest: EditingComputer
var host_screen: EditingScreen
var guest_screen: EditingScreen


func before_each() -> void:
	await super()
	on_host = host_room.get_node("EditingComputer")
	on_guest = guest_room.get_node("EditingComputer")
	host_screen = host_player.get_node("EditingScreen")
	guest_screen = guest_player.get_node("EditingScreen")


func after_each() -> void:
	for screen: EditingScreen in [host_screen, guest_screen]:
		if screen.is_open():
			screen.close()
	super()


func _get_hand(who: Player, side: String) -> Vector3:
	return (who.get_node("Body/Torso/%sArm/Hand" % side) as Node3D).global_position


func _get_distance(who: Player, computer: EditingComputer, place: int) -> float:
	var gap := who.global_position - computer.to_global(EditingComputer.PLACES[place])
	return Vector2(gap.x, gap.z).length()


## The hands stay over the desk, close to its top, and beat it one at a time.
func _check_typing(who: Player, computer: EditingComputer) -> void:
	assert_true(who.is_typing())
	var lowest := {"Left": INF, "Right": INF}
	var highest := {"Left": -INF, "Right": -INF}
	var most_apart := 0.0
	for i in 40:
		await play(1)
		for side: String in lowest:
			var hand := _get_hand(who, side)
			lowest[side] = minf(lowest[side], hand.y)
			highest[side] = maxf(highest[side], hand.y)
			var on_desk := computer.to_local(hand)
			assert_between(on_desk.z, 0.05, 0.42, "over the desk")
		most_apart = maxf(most_apart, absf(_get_hand(who, "Left").y - _get_hand(who, "Right").y))
	for side: String in lowest:
		assert_between(lowest[side], DESK_HEIGHT, DESK_HEIGHT + 0.15)
		assert_gt(highest[side] - lowest[side], 0.05, "it beats")
	assert_gt(most_apart, 0.05, "one and then the other")


func test_the_player_slides_to_the_desk_and_types_for_everyone(
	lag: int = use_parameters([0, 6])
) -> void:
	await connect_both(lag)
	guest_player.position = FAR_SPOT
	guest_player.look_rotation = Vector3(0.3, -1.0, 0.0)
	await play(30)
	guest_screen.open(on_guest)
	assert_false(guest_player.is_typing(), "still far")
	await play(120 + lag * 2)
	assert_lt(_get_distance(guest_player, on_guest, 0), 0.1)
	await _check_typing(guest_player, on_guest)
	await _check_typing(get_guest_on_host(), on_host)
	guest_screen.close()
	await play(30 + lag * 2)
	assert_false(guest_player.is_typing())
	assert_false(get_guest_on_host().is_typing())
	assert_lt(_get_hand(guest_player, "Right").y, 0.75, "the arms go down")
	assert_true(guest_player.can_act())


func test_the_second_one_stays_beside(lag: int = use_parameters([0, 6])) -> void:
	await connect_both(lag)
	host_player.position = FAR_SPOT
	guest_player.position = FAR_SPOT + Vector3(0.0, 0.0, 1.4)
	await play(30)
	host_screen.open(on_host)
	guest_screen.open(on_guest)
	await play(200)
	assert_true(host_player.is_typing())
	assert_true(guest_player.is_typing())
	assert_gt(host_player.global_position.distance_to(guest_player.global_position), 0.65)


func test_it_types_on_the_empty_desk_without_the_keyboard() -> void:
	await connect_both()
	put_prop(get_prop_in(host_room, "Keyboard"), Vector3(3.0, 0.3, 3.0))
	host_player.position = FAR_SPOT
	await play(30)
	host_screen.open(on_host)
	await play(120)
	await _check_typing(host_player, on_host)


func test_a_fallen_player_does_not_type() -> void:
	await connect_both()
	host_player.position = FAR_SPOT
	await play(30)
	host_screen.open(on_host)
	await play(120)
	(host_player.get_node("Fall") as PlayerFall).fall()
	await play(10)
	assert_false(host_player.is_typing())
	assert_false(get_host_on_guest().is_typing())
