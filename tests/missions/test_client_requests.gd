extends RoomTest
## The requests of the client (NV3-A to NV5-A, PE1 to PE8): each one acted for real in the
## neighborhood, and refused when a piece of it is missing. Carrying a friend needs another
## player, so it is in test_shared_requests.gd.

enum Want {
	DRINK_ON_ROOF,
	DUCK_IN_LAKE,
	LIE_ON_COURT,
	MUG_ON_WORKS,
	CHAIR_AT_FOUNTAIN,
	CONE_IN_GAZEBO,
	CARRY_IN_PARK,
	PC_FLIES,
	LIE_ON_ROOF,
	RUN_IN_ALLEY,
	POUF_IN_MARKET,
	JUMP_IN_MARKET,
}

const NEIGHBORHOOD := preload("res://game/missions/neighborhood/neighborhood.tscn")
const ON_ROOF := Vector3(6.0, 12.1, -46.0)
const OVER_LAKE := Vector3(42.0, 0.3, -7.0)
const ON_COURT := Vector3(40.0, 0.1, -40.0)
const IN_MARKET := Vector3(-31.0, 0.1, -4.0)

var clip: Clip


func before_each() -> void:
	await super()
	room.free()
	room = NEIGHBORHOOD.instantiate()
	add_child_autofree(room)
	player = room.get_node("Player")
	head = player.head
	fall = player.get_node("Fall")
	grabber = player.get_node("Head/Camera/Grabber")
	clip = Clip.new()
	await ticks(5)


func _film(from: Vector3, to: Vector3, count: int) -> void:
	var lens := Transform3D(Basis.IDENTITY, from).looking_at(to)
	for i in count:
		await ticks(1)
		clip.add_frame(lens, room)


func _get_shown(of_clip := clip) -> Array[int]:
	var shown: Array[int] = []
	var judge := RequestJudge.new(of_clip, room)
	for i in ClientRequest.get_all().size():
		if judge.is_shown(ClientRequest.get_all()[i]):
			shown.append(i)
	return shown


func _assert_shows(wanted: Array[int]) -> void:
	assert_eq(_get_shown(), wanted)


## Lets the prop fall on the place, and films it from 4 m away.
func _film_prop(prop_name: String, at: Vector3, count := 80) -> void:
	put_prop(get_prop(prop_name), at)
	await ticks(60)
	await _film(at + Vector3(0.0, 1.5, 4.0), at, count)


func test_drinking_on_a_roof() -> void:
	await pick_up(get_prop("KioskCanA"), ON_ROOF)
	Input.action_press("drink")
	await ticks(40)
	await _film(ON_ROOF + Vector3(-3.0, 1.5, -2.0), ON_ROOF + Vector3.UP, 80)
	_assert_shows([Want.DRINK_ON_ROOF])


func test_only_holding_the_can_on_the_roof_is_not_drinking() -> void:
	await pick_up(get_prop("KioskCanA"), ON_ROOF)
	await _film(ON_ROOF + Vector3(-3.0, 1.5, -2.0), ON_ROOF + Vector3.UP, 80)
	_assert_shows([])


func test_drinking_on_the_street_is_not_up_high() -> void:
	await pick_up(get_prop("KioskCanA"), Vector3(0.0, 0.0, 22.0))
	Input.action_press("drink")
	await ticks(40)
	await _film(Vector3(-3.0, 1.5, 20.0), Vector3(0.0, 1.0, 22.0), 80)
	_assert_shows([])


func test_things_in_their_places(
	params: Array = use_parameters(
		[
			["TowerDuck", OVER_LAKE, Want.DUCK_IN_LAKE],
			["PlazaMug", Vector3(-45.0, 9.9, -47.0), Want.MUG_ON_WORKS],
			["TowerChairA", Vector3(0.0, 0.7, 4.0), Want.CHAIR_AT_FOUNTAIN],
			["ArrivalConeA", Vector3(45.0, 0.6, 9.0), Want.CONE_IN_GAZEBO],
			["HousePouf", IN_MARKET + Vector3.UP * 0.3, Want.POUF_IN_MARKET],
		]
	)
) -> void:
	await _film_prop(params[0], params[1])
	_assert_shows([params[2]])


func test_things_out_of_their_places() -> void:
	await _film_prop("TowerDuck", Vector3(30.0, 0.3, 4.0))
	_assert_shows([])
	# The right prop in the wrong place is almost there, and the others are only wrong.
	var judge := RequestJudge.new(clip, room)
	var all := ClientRequest.get_all()
	assert_eq(judge.grade(all[Want.DUCK_IN_LAKE]), ClientVerdict.Grade.ALMOST)
	assert_eq(judge.grade(all[Want.MUG_ON_WORKS]), ClientVerdict.Grade.WRONG)
	assert_eq(judge.grade(all[Want.CARRY_IN_PARK]), ClientVerdict.Grade.WRONG)


func test_nothing_is_ready_when_the_players_arrive() -> void:
	await ticks(60)
	for at: Vector3 in [OVER_LAKE, ON_COURT, Vector3(-45.0, 9.9, -47.0), Vector3(0.0, 0.5, 4.0)]:
		await _film(at + Vector3(0.0, 2.0, 6.0), at, 80)
	_assert_shows([])


func test_falling_on_the_court_with_the_ball() -> void:
	put_player(ON_COURT)
	put_prop(get_prop("CourtBall"), ON_COURT + Vector3(1.3, 0.3, 0.0))
	fall.fall()
	await ticks(60)
	await _film(ON_COURT + Vector3(0.0, 2.0, 5.0), ON_COURT, 80)
	_assert_shows([Want.LIE_ON_COURT])


func test_standing_on_the_court_with_the_ball_is_not_enough() -> void:
	put_player(ON_COURT)
	put_prop(get_prop("CourtBall"), ON_COURT + Vector3(1.3, 0.3, 0.0))
	await _film(ON_COURT + Vector3(0.0, 2.0, 5.0), ON_COURT, 80)
	_assert_shows([])


func test_falling_far_from_the_ball_is_not_enough() -> void:
	put_player(ON_COURT)
	put_prop(get_prop("CourtBall"), ON_COURT + Vector3(6.0, 0.3, 0.0))
	fall.fall()
	await ticks(60)
	await _film(ON_COURT + Vector3(3.0, 3.0, 8.0), ON_COURT + Vector3(3.0, 0.0, 0.0), 80)
	_assert_shows([])


func test_falling_on_a_roof_with_the_cushion() -> void:
	put_player(ON_ROOF)
	put_prop(get_prop("RoofCushion"), ON_ROOF + Vector3(1.3, 0.3, 0.0))
	fall.fall()
	await ticks(60)
	await _film(ON_ROOF + Vector3(0.0, 2.0, 2.8), ON_ROOF, 80)
	_assert_shows([Want.LIE_ON_ROOF])


func test_throwing_the_computer_from_a_roof() -> void:
	var tower := get_prop("TowerPc")
	put_prop(tower, ON_ROOF + Vector3(0.0, 1.0, 2.0))
	tower.linear_velocity = Vector3(0.0, 3.0, 7.0)
	await _film(Vector3(22.0, 8.0, -36.0), Vector3(6.0, 8.0, -38.0), 120)
	_assert_shows([Want.PC_FLIES])


func test_the_computer_dropped_on_the_street_did_not_take_off() -> void:
	put_prop(get_prop("TowerPc"), Vector3(6.0, 9.0, -38.0))
	await _film(Vector3(22.0, 8.0, -36.0), Vector3(6.0, 8.0, -38.0), 120)
	_assert_shows([])


func test_running_in_the_alley_with_the_can() -> void:
	await pick_up(get_prop("AlleyCan"), Vector3(-40.0, 0.1, 47.0))
	Input.action_press("run")
	Input.action_press("move_forward")
	await _film(Vector3(-40.0, 1.8, 33.0), Vector3(-40.0, 1.0, 47.0), 110)
	assert_true(player.is_standing())
	_assert_shows([Want.RUN_IN_ALLEY])


func test_walking_in_the_alley_is_not_fast() -> void:
	await pick_up(get_prop("AlleyCan"), Vector3(-40.0, 0.1, 47.0))
	Input.action_press("move_forward")
	await _film(Vector3(-40.0, 1.8, 33.0), Vector3(-40.0, 1.0, 47.0), 110)
	_assert_shows([])


func test_jumping_in_the_market_with_a_crate() -> void:
	await pick_up(get_prop("MarketCrateA"), IN_MARKET)
	Input.action_press("jump")
	await _film(IN_MARKET + Vector3(3.0, 1.5, 3.0), IN_MARKET + Vector3.UP, 120)
	_assert_shows([Want.JUMP_IN_MARKET])


func test_holding_a_crate_in_the_market_is_not_jumping() -> void:
	await pick_up(get_prop("MarketCrateA"), IN_MARKET)
	await _film(IN_MARKET + Vector3(3.0, 1.5, 3.0), IN_MARKET + Vector3.UP, 120)
	_assert_shows([])


func test_what_is_not_well_seen_does_not_count() -> void:
	var duck := get_prop("TowerDuck")
	put_prop(duck, OVER_LAKE)
	await ticks(60)
	var at := duck.global_position
	# Too short.
	await _film(at + Vector3(0.0, 1.5, 4.0), at, 40)
	_assert_shows([])
	# The lens looks the other way, and then from too far.
	clip = Clip.new()
	await _film(at + Vector3(0.0, 1.5, 4.0), at + Vector3(0.0, 1.5, 9.0), 80)
	await _film(at + Vector3(0.0, 20.0, 45.0), at, 80)
	_assert_shows([])
	# The two pieces together are enough.
	clip = Clip.new()
	await _film(at + Vector3(0.0, 1.5, 4.0), at, 40)
	await _film(at + Vector3(0.0, 1.5, 4.0), at + Vector3(0.0, 1.5, 9.0), 20)
	await _film(at + Vector3(0.0, 1.5, 4.0), at, 40)
	_assert_shows([Want.DUCK_IN_LAKE])


func test_a_wall_hides_it() -> void:
	put_prop(get_prop("HousePouf"), IN_MARKET + Vector3.UP * 0.3)
	await ticks(60)
	# From behind the shop, through the back wall.
	await _film(Vector3(-31.0, 1.5, -14.5), IN_MARKET, 80)
	_assert_shows([])


func test_each_scene_is_worth_one_request() -> void:
	var all := ClientRequest.get_all()
	var wanted: Array[ClientRequest] = [
		all[Want.DUCK_IN_LAKE], all[Want.LIE_ON_COURT], all[Want.POUF_IN_MARKET]
	]
	await _film_prop("TowerDuck", OVER_LAKE)
	var duck := clip
	clip = Clip.new()
	await _film_prop("HousePouf", IN_MARKET + Vector3.UP * 0.3)
	var pouf := clip
	# In any order, and the same clip twice does not help.
	var clips: Array[Clip] = [pouf, duck, duck]
	assert_eq(RequestJudge.grade_all(wanted, clips, room), [2, 0, 2] as Array[int])
	# One clip that shows two requests.
	await _film(OVER_LAKE + Vector3(0.0, 1.5, 4.0), OVER_LAKE, 80)
	assert_eq(_get_shown(), [Want.DUCK_IN_LAKE, Want.POUF_IN_MARKET] as Array[int])
	clips = [clip, null, null]
	assert_eq(RequestJudge.grade_all(wanted, clips, room).count(0), 2)
	clips = [clip, duck, null]
	assert_eq(RequestJudge.grade_all(wanted, clips, room), [2, 0, 2] as Array[int])
