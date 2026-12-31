extends RoomTest
## The furniture of the agency: the big pieces stand still and the small ones are loose
## (AG4-A, AG8-B).

const LOOSE: Array[String] = [
	"CushionA",
	"CushionB",
	"TableMug",
	"TablePlant",
	"CounterMug",
	"PoufA",
	"PoufB",
	"ConeA",
	"ConeB",
]


func test_the_loose_things_rest_where_they_were_put() -> void:
	var places: Dictionary[String, Vector3] = {}
	for prop_name in LOOSE:
		places[prop_name] = get_prop(prop_name).global_position
	await ticks(180)
	for prop_name in LOOSE:
		var prop := get_prop(prop_name)
		assert_almost_eq(prop.global_position, places[prop_name], Vector3.ONE * 0.12, prop_name)
		assert_lt(prop.linear_velocity.length(), 0.05, prop_name)


func test_a_cushion_can_be_picked_up_and_thrown() -> void:
	var cushion := get_prop("CushionA")
	await pick_up(cushion)
	assert_eq(grabber.held, cushion)
	await ticks(60)
	grabber.throw()
	await ticks(5)
	assert_gt(cushion.linear_velocity.length(), 4.0)


func test_a_thrown_pouf_knocks_down() -> void:
	var pouf := get_prop("PoufA")
	put_player(LANE)
	put_prop(pouf, LANE + Vector3(0.0, 0.9, -2.0))
	pouf.linear_velocity = Vector3(0.0, 0.0, 8.0)
	await ticks(30)
	assert_false(player.is_standing())


func test_a_player_fits_behind_the_reception_desk() -> void:
	put_player(Vector3(-2.3, 0.0, -4.8))
	await ticks(5)
	player.look_rotation = Vector3(0.0, -PI / 2.0, 0.0)
	await hold_action("move_forward", 30)
	assert_almost_eq(player.position.x, -0.2, 0.6)
	player.look_rotation = Vector3(0.0, PI, 0.0)
	await hold_action("move_forward", 60)
	assert_lt(player.position.z, -4.2, "the desk is solid")


func test_the_clip_shows_the_furniture() -> void:
	await record(60)
	var stage := ClipStage.new()
	var camera := Camera3D.new()
	camera.name = "Camera"
	stage.add_child(camera)
	add_child_autofree(stage)
	stage.load_clip(recorder.clips.back(), room)
	var logos := stage.find_children("*", "Sprite3D", true, false).filter(
		func(sprite: Sprite3D) -> bool: return sprite.texture.resource_path.ends_with("/logo.svg")
	)
	assert_eq(logos.size(), 4, "on the wall, on the desk, on the rug and in the garage")
