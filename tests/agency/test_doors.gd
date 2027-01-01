extends RoomTest
## The rooms of the agency and the swing doors between them (AG5-A, AG6-B).

const EAST := -PI / 2.0
const WEST := PI / 2.0
## Where to stand to walk straight through each opening, seen from the studio.
const LOUNGE_WAY := Vector3(4.6, 0.0, -3.0)
const GARAGE_WAY := Vector3(4.6, 0.0, 3.0)


func _get_door(door_name: String) -> Door:
	return room.get_node("Props/" + door_name)


func _walk(from: Vector3, yaw: float, count: int) -> void:
	put_player(from)
	player.look_rotation = Vector3(0.0, yaw, 0.0)
	await ticks(5)
	await hold_action("move_forward", count)


func test_the_doors_are_closed_and_still() -> void:
	var door := _get_door("LoungeDoorA")
	var place := door.global_transform
	await ticks(120)
	assert_almost_eq(door.get_angle(), 0.0, 0.01)
	assert_true(door.global_transform.is_equal_approx(place))


func test_walks_through_the_doors_both_ways(
	way: Vector3 = use_parameters([LOUNGE_WAY, GARAGE_WAY])
) -> void:
	await _walk(way, EAST, 70)
	assert_gt(player.position.x, 7.5, "went into the other room")
	assert_almost_eq(player.position.z, way.z, 0.5)
	await _walk(player.position, WEST, 90)
	assert_lt(player.position.x, 5.0, "came back")
	assert_true(player.is_standing(), "the doors hurt nobody who only walks")


func test_runs_through_the_doors_standing(
	way: Vector3 = use_parameters([LOUNGE_WAY, GARAGE_WAY])
) -> void:
	Input.action_press("run")
	await _walk(way, EAST, 38)
	assert_gt(player.position.x, 7.3, "went into the other room")
	assert_true(player.is_standing())


func test_the_door_opens_to_where_it_is_pushed_and_closes() -> void:
	var door := _get_door("LoungeDoorA")
	var hinge := door.get_hinge()
	await _walk(LOUNGE_WAY, EAST, 45)
	assert_gt(absf(door.get_angle()), deg_to_rad(30.0))
	assert_gt(door.global_position.x, 6.3, "to the side of the lounge")
	await hold_action("move_forward", 30)
	await ticks(400)
	assert_almost_eq(door.get_angle(), 0.0, 0.05)
	assert_almost_eq(door.get_hinge(), hinge, Vector3.ONE * 0.01)


func test_the_door_never_turns_too_far() -> void:
	var door := _get_door("GarageDoorA")
	var widest := 0.0
	door.slam(door.global_position, Vector3.RIGHT)
	for i in 120:
		await ticks(1)
		widest = maxf(widest, absf(door.get_angle()))
	assert_gt(widest, deg_to_rad(90.0))
	assert_lt(widest, Door.MAX_ANGLE + deg_to_rad(12.0))


func test_a_grabbed_door_comes_to_the_player() -> void:
	var door := _get_door("LoungeDoorA")
	put_player(Vector3(4.8, 0.0, -3.2))
	await ticks(10)
	await aim_and_grab(door)
	assert_eq(grabber.held, door)
	await hold_action("move_back", 25)
	await ticks(20)
	assert_lt(door.global_position.x, 6.0, "opened to the studio")
	assert_almost_eq(door.global_position.y, 1.12, 0.01)


func test_a_slam_knocks_down_and_a_push_does_not() -> void:
	var door := _get_door("LoungeDoorA")
	put_player(Vector3(6.95, 0.0, -3.3))
	await ticks(10)
	door.push(door.global_position, Vector3.RIGHT, Player.WALK_SPEED)
	await ticks(40)
	assert_true(player.is_standing(), "only pushed")
	put_player(LANE)
	await ticks(400)
	put_player(Vector3(6.95, 0.0, -3.3))
	await ticks(10)
	door.slam(door.global_position, Vector3.RIGHT)
	await ticks(20)
	assert_false(player.is_standing(), "slammed")


func test_throwing_a_held_door_slams_it() -> void:
	var door := _get_door("GarageDoorA")
	put_player(Vector3(4.9, 0.0, 2.8))
	await ticks(10)
	await aim_and_grab(door)
	assert_eq(grabber.held, door)
	grabber.throw()
	await ticks(2)
	assert_null(grabber.held)
	assert_gt(door.get_tip_velocity().length(), Door.KNOCK_SPEED)
	assert_gt(door.global_position.x, 6.2, "away from the player")


func test_nobody_leaves_the_agency(
	case: Array = use_parameters(
		[
			[Vector3(9.4, 0.0, -3.0), EAST],
			[Vector3(9.4, 0.0, -3.0), 0.0],
			[Vector3(9.4, 0.0, -3.0), PI],
			[Vector3(9.4, 0.0, 3.0), EAST],
			[Vector3(9.4, 0.0, 3.0), 0.0],
			[Vector3(9.4, 0.0, 3.0), PI],
		]
	)
) -> void:
	await _walk(case[0], case[1], 90)
	assert_almost_eq(player.position.y, 0.0, 0.05)
	var is_garage: bool = case[0].z > 0.0
	assert_between(player.position.x, 6.4, 16.4 if is_garage else 12.4)
	assert_between(absf(player.position.z), 0.2, 9.2 if is_garage else 6.0)
	assert_eq(signf(player.position.z), signf(case[0].z), "in the same room")


func test_the_clip_shows_the_door_moving() -> void:
	var door := _get_door("LoungeDoorA")
	door.slam(door.global_position, Vector3.RIGHT)
	await record(60)
	var clip: Clip = recorder.clips.back()
	var track: Clip.Track = clip.tracks[Clip.get_key(door, room)]
	var widest := 0.0
	for at in track.transforms:
		widest = maxf(widest, at.basis.x.angle_to(track.transforms[0].basis.x))
	assert_gt(widest, deg_to_rad(60.0))
