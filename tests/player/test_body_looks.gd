extends RoomTest
## The rounded body and the hands of the first person (E1, E2-A, E3-A).

const BODY_LAYER := 2
const HANDS_LAYER := 4
const ALWAYS_BLACK: Array[String] = ["Shorts", "ShortsLeg"]


func _get_meshes(path: String) -> Array[Node]:
	return player.get_node(path).find_children("*", "MeshInstance3D", true, false)


func _get_color(path: String) -> Color:
	var mesh: MeshInstance3D = player.get_node(path)
	return (mesh.get_active_material(0) as StandardMaterial3D).albedo_color


## A piece left in the wrong layer would float in front of the player's own camera.
func test_every_piece_is_in_its_layer() -> void:
	for mesh: MeshInstance3D in _get_meshes("Body"):
		assert_eq(mesh.layers, BODY_LAYER, str(mesh.get_path()))
	for mesh: MeshInstance3D in _get_meshes("Head/Camera/Hands"):
		assert_eq(mesh.layers, HANDS_LAYER, str(mesh.get_path()))


func test_the_outfit_paints_the_clothes_and_the_skin() -> void:
	var outfit := Outfit.new(5, 4)
	outfit.paint(player)
	for path: String in ["Body/Torso/HoodBack", "Body/RightLeg/Shoe/Ankle/Shoe"]:
		assert_eq(_get_color(path), Outfit.COLORS[5], path)
	for path: String in ["Body/Torso/LeftArm/Hand", "Head/Camera/Hands/RightHand/Hand"]:
		assert_eq(_get_color(path), Outfit.SKINS[4], path)
	assert_lt(_get_color("Body/Torso/Pocket").v, Outfit.COLORS[5].v)


func test_the_outfit_does_not_paint_the_shorts() -> void:
	Outfit.new(5, 4).paint(player)
	for mesh: MeshInstance3D in _get_meshes("Body"):
		if str(mesh.name) in ALWAYS_BLACK:
			assert_null(mesh.material_override, str(mesh.get_path()))


func test_every_piece_can_be_worn_and_is_in_the_layer_of_the_body() -> void:
	for kind in Outfit.PIECES:
		for i in range(1, Outfit.count(kind)):
			player.wear(Outfit.new(0, 1).change(kind, i))
			var meshes := _get_meshes("Body/Torso/HeadBall/Worn") + _get_meshes("Body/Torso/Worn")
			assert_gt(meshes.size(), 0, "%s %d" % [kind, i])
			for mesh: MeshInstance3D in meshes:
				assert_eq(mesh.layers, BODY_LAYER, str(mesh.get_path()))


func test_a_hat_tucks_the_hair_in_and_the_headphones_do_not() -> void:
	var hair := "Body/Torso/HeadBall/Worn/HairCurly/"
	var curly := Outfit.new(0, 1).change(&"hair", 2)
	# With each hat: does the loose part of the hair show?
	for case: Array in [[0, true], [1, false], [4, false], [5, true], [8, true]]:
		player.wear(curly.change(&"hat", case[0]))
		assert_eq(player.has_node(hair + Outfit.LOOSE_HAIR), case[1], "hat %d" % case[0])
		assert_eq(player.has_node(hair + Outfit.TUCKED_HAIR), not case[1], "hat %d" % case[0])


func test_the_shoes_stand_on_the_floor() -> void:
	var body: Node3D = player.get_node("Body")
	for leg: String in ["LeftLeg", "RightLeg"]:
		var sole: MeshInstance3D = body.get_node(leg + "/Shoe/Sole")
		var box := body.global_transform.affine_inverse() * sole.global_transform * sole.get_aabb()
		assert_almost_eq(box.position.y, 0.0, 0.02, leg)
