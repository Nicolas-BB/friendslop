extends RoomTest
## The desk of the computer, with almost everything on it loose (PC2-A, PC3-C, PC4-A).

const LOOSE: Array[String] = [
	"Keyboard",
	"Mouse",
	"LeftSpeaker",
	"RightSpeaker",
	"RubberDuck",
	"DeskLamp",
	"Mug",
	"Plant",
	"PcTower",
	"OfficeChair",
]


func test_everything_stays_in_place_until_touched() -> void:
	var places: Array[Vector3] = []
	for prop_name in LOOSE:
		places.append(get_prop(prop_name).global_position)
	await ticks(120)
	for i in LOOSE.size():
		var prop := get_prop(LOOSE[i])
		assert_lt(prop.global_position.distance_to(places[i]), 0.02, LOOSE[i])
		assert_lt(get_tilt(prop), 2.0, LOOSE[i])


func test_everything_can_be_held_and_thrown(prop_name: String = use_parameters(LOOSE)) -> void:
	var prop := get_prop(prop_name)
	put_player(LANE)
	put_prop(prop, LANE + Vector3(0.0, 1.0, -1.2))
	await ticks(1)
	grabber.hold(prop, Vector3.ZERO)
	await ticks(60)
	assert_eq(grabber.held, prop, "does not slip")
	assert_gt(prop.global_position.y, 0.6)
	grabber.throw()
	await ticks(3)
	assert_lt(prop.linear_velocity.z, -3.0)
	await ticks(90)
	assert_inside_room(prop)


## At the speed that a throw gives to each one.
func test_only_the_heavy_ones_knock_down(prop_name: String = use_parameters(LOOSE)) -> void:
	var prop := get_prop(prop_name)
	put_player(LANE)
	await ticks(20)
	put_prop(prop, LANE + Vector3(0.0, 0.9, -1.5))
	var impulse := minf(prop.mass * Grabber.THROW_SPEED, Grabber.MAX_THROW_IMPULSE)
	prop.apply_central_impulse(Vector3.BACK * impulse)
	await ticks(30)
	assert_eq(player.is_standing(), prop.mass < Grabber.LIGHT_MASS)


func test_the_chair_rolls_when_someone_walks_into_it() -> void:
	var chair := get_prop("OfficeChair")
	put_player(LANE)
	put_prop(chair, LANE + Vector3(0.0, 0.452, -1.2))
	await ticks(20)
	var start := chair.global_position
	await hold_action("move_forward", 45)
	await ticks(60)
	assert_gt(start.z - chair.global_position.z, 1.0)
	assert_lt(get_tilt(chair), 10.0, "still on its wheels")


func test_the_chair_does_not_block_the_computer() -> void:
	put_player(Vector3(-4.2, 0.0, -2.0))
	await ticks(20)
	assert_almost_eq(player.position, Vector3(-4.2, 0.0, -2.0), Vector3.ONE * 0.05)
	aim(room.get_node("EditingComputer").to_global(Vector3(0.0, 1.2, 0.0)))
	await ticks(2)
	assert_true(grabber.get_collider() is EditingComputer)
