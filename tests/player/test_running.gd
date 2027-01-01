extends RoomTest
## Running and what it costs: crashing into what is hard (CO1-A, CO2-A, CO5-A). It plays in a
## wide and flat place, far from the room.

const FIELD := Vector3(0.0, 100.0, 0.0)
const CRATE := preload("res://game/props/crate.tscn")
const HEAVY_CRATE := preload("res://game/props/heavy_crate.tscn")

var _wall: Block


func before_each() -> void:
	super()
	_add_block(Vector3(40.0, 1.0, 40.0), FIELD + Vector3.DOWN * 0.5)
	put_player(FIELD)


func _add_block(size: Vector3, at: Vector3, turn := 0.0) -> Block:
	var block := Block.new()
	block.size = size
	block.position = at
	block.rotation.y = turn
	room.add_child(block)
	return block


func _add_wall(turn := 0.0) -> void:
	_wall = _add_block(Vector3(12.0, 3.0, 0.3), FIELD + Vector3(0.0, 1.5, -4.0), turn)


func _add_prop(scene: PackedScene, at: Vector3) -> RigidBody3D:
	var prop: RigidBody3D = scene.instantiate()
	prop.position = at
	room.add_child(prop)
	return prop


func _run(count: int) -> void:
	await ticks(5)
	Input.action_press("run")
	await hold_action("move_forward", count)
	Input.action_release("run")


func _get_walk_speed() -> float:
	return Vector2(player.velocity.x, player.velocity.z).length()


func test_runs_only_with_the_key() -> void:
	await ticks(5)
	Input.action_press("move_forward")
	await ticks(40)
	assert_almost_eq(_get_walk_speed(), Player.WALK_SPEED, 0.05)
	Input.action_press("run")
	await ticks(40)
	assert_almost_eq(_get_walk_speed(), Player.RUN_SPEED, 0.05)
	Input.action_release("run")
	await ticks(40)
	assert_almost_eq(_get_walk_speed(), Player.WALK_SPEED, 0.05)
	assert_true(player.is_standing())


func test_running_into_a_wall_knocks_down_and_back() -> void:
	_add_wall()
	await _run(50)
	assert_false(player.is_standing())
	await ticks(40)
	assert_gt(fall.get_pose()[0].origin.z, _wall.position.z + 0.3, "fell on this side")


func test_walking_into_a_wall_does_not() -> void:
	_add_wall()
	await hold_action("move_forward", 90)
	assert_true(player.is_standing())


func test_scraping_along_a_wall_does_not() -> void:
	_add_wall(deg_to_rad(60.0))
	await _run(70)
	assert_true(player.is_standing())


func test_the_end_of_the_map_only_stops() -> void:
	_add_wall()
	_wall.add_to_group(Player.BARRIER)
	await _run(70)
	assert_true(player.is_standing())
	assert_lt(_get_walk_speed(), 0.5)


func test_a_light_crate_flies_and_a_heavy_one_knocks_down() -> void:
	var crate := _add_prop(CRATE, FIELD + Vector3(0.0, 0.26, -4.0))
	await _run(50)
	assert_true(player.is_standing())
	await ticks(30)
	assert_lt(crate.position.z, -6.0)
	put_player(FIELD + Vector3.RIGHT * 5.0)
	_add_prop(HEAVY_CRATE, FIELD + Vector3(5.0, 0.46, -4.0))
	await _run(50)
	assert_false(player.is_standing())


func test_runs_up_the_stairs() -> void:
	var stairs := Stairs.new()
	stairs.position = FIELD + Vector3.FORWARD * 3.0
	room.add_child(stairs)
	await _run(58)
	assert_true(player.is_standing())
	assert_gt(player.position.y, FIELD.y + 1.0)


func test_runs_with_the_camcorder_but_not_with_a_crate() -> void:
	await pick_up(camcorder, FIELD)
	assert_eq(grabber.held, camcorder)
	player.look_rotation = Vector3.ZERO
	await _run(40)
	assert_gt(_get_walk_speed(), Player.WALK_SPEED + 1.0)
	assert_eq(grabber.held, camcorder, "keeps up")
	_add_wall()
	_wall.position = player.position + Vector3(0.0, 1.5, -4.0)
	await _run(50)
	assert_false(player.is_standing())
	assert_null(grabber.held, "dropped")


func test_a_crate_is_too_heavy_to_run_with() -> void:
	var crate := _add_prop(CRATE, FIELD)
	await pick_up(crate, FIELD)
	assert_eq(grabber.held, crate)
	player.look_rotation = Vector3.ZERO
	await _run(40)
	assert_almost_eq(_get_walk_speed(), Player.WALK_SPEED, 0.1)
