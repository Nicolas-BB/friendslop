extends RoomTest
## The first big map (NV1-A, BA1-A): the way in and up the buildings, and the end of the map.

const NEIGHBORHOOD := preload("res://game/missions/neighborhood/neighborhood.tscn")
## The ground of the blocks is a little higher than the streets.
const GROUND := 0.06
## For how long, in ticks, a walk may take before the player is stuck.
const MAX_WALK := 400


func before_each() -> void:
	await super()
	room.free()
	room = NEIGHBORHOOD.instantiate()
	add_child_autofree(room)
	player = room.get_node("Player")
	head = player.head


## Walks straight to a place, whatever its height.
func _walk_to(x: float, z: float) -> void:
	var target := Vector3(x, 0.0, z)
	Input.action_press("move_forward")
	for i in MAX_WALK:
		var way := target - player.position.slide(Vector3.UP)
		if way.length() < 0.15:
			break
		player.look_rotation = Vector3(0.0, atan2(-way.x, -way.z), 0.0)
		await ticks(1)
	Input.action_release("move_forward")
	var left := target.distance_to(player.position.slide(Vector3.UP))
	assert_lt(left, 0.3, "got to %s, and stopped at %s" % [target, player.position])


func test_walks_from_the_plaza_into_the_market() -> void:
	put_player(Vector3(-15.0, GROUND, -4.0))
	await _walk_to(-31.0, -4.0)
	assert_almost_eq(player.position.y, GROUND, 0.06)


func test_climbs_the_tallest_building_up_to_the_roof() -> void:
	var tower: Building = room.get_node("Map/Towers/TowerB")
	var middle := tower.global_position
	put_player(middle + Vector3(0.0, 0.0, 7.0))
	await ticks(5)
	for level in tower.floors:
		var side := -1.0 if level % 2 == 0 else 1.0
		await _walk_to(middle.x, middle.z + 2.5)
		await _walk_to(middle.x + side * 4.05, middle.z + 2.5)
		await _walk_to(middle.x + side * 4.05, middle.z - 4.1)
		await _walk_to(middle.x, middle.z - 4.1)
		assert_almost_eq(player.position.y, GROUND + tower.size.y * (level + 1), 0.1)


func test_jumps_from_the_tallest_roof_to_the_next_one() -> void:
	put_player(Vector3(4.0, 12.1, -46.0))
	player.look_rotation = Vector3(0.0, PI / 2.0, 0.0)
	await ticks(5)
	Input.action_press("move_forward")
	while player.position.x > 1.1 and player.is_standing():
		await ticks(1)
	Input.action_press("jump")
	await ticks(90)
	assert_between(player.position.x, -15.0, -3.0)
	assert_between(player.position.y, 8.9, 10.5, "on the roof of 9 m")


func test_crosses_the_alley_on_the_plank() -> void:
	# From the roof on the right, over the low walls.
	put_player(Vector3(-36.5, 6.1, 43.0))
	player.look_rotation = Vector3(0.0, PI / 2.0, 0.0)
	await ticks(5)
	Input.action_press("move_forward")
	while player.position.x > -37.2:
		await ticks(1)
	Input.action_press("jump")
	await ticks(5)
	Input.action_release("jump")
	await ticks(100)
	assert_lt(player.position.x, -42.5)
	assert_gt(player.position.y, 5.9)


func test_nobody_leaves_the_map_walking() -> void:
	for yaw: float in [0.0, PI / 2.0, PI, -PI / 2.0]:
		var out := Vector3.FORWARD.rotated(Vector3.UP, yaw)
		# Along a street, 4 m from the end.
		put_player(out * 55.0 + out.cross(Vector3.UP) * 20.0)
		player.look_rotation = Vector3(0.0, yaw, 0.0)
		await hold_action("move_forward", 150)
		assert_between(player.position.dot(out), 57.0, 59.5)
		assert_almost_eq(player.position.y, 0.0, 0.05)


## Whatever starts inside of a wall or in the air would be thrown or fall.
func test_every_prop_stays_where_it_was_put() -> void:
	var starts := {}
	for prop: Node3D in room.get_node("Props").get_children():
		starts[prop] = prop.global_position
	await ticks(150)
	for prop: Node3D in starts:
		assert_lt(prop.global_position.distance_to(starts[prop]), 0.3, str(prop.name))


## As in the agency, or losing one piece of the message would lose all of it.
func test_everything_fits_in_one_message_with_everyone_fallen() -> void:
	(player.get_node("Fall") as PlayerFall).fall()
	await ticks(5)
	var sync: RoomSync = room.get_node("RoomSync")
	var players := {}
	for id in Session.MAX_PLAYERS:
		players[id] = sync._read_player(player)
	assert_lt(var_to_bytes([1, sync._read_props(), players]).size(), 1300)
