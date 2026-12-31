extends RoomTest
## The rounded body and the hands of the first person (E1, E2-A, E3-A).

const BODY_LAYER := 2
const HANDS_LAYER := 4
const BOTTOM_PARTS: Array[String] = ["Body/Worn", "Body/LeftLeg/Worn", "Body/RightLeg/Worn"]
const SHOE_PLACES: Array[String] = ["Body/LeftLeg/Foot/Worn", "Body/RightLeg/Foot/Worn"]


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
	player.wear(Outfit.new(5, 4))
	assert_eq(_get_color("Body/Torso/Worn/TopHoodie/MainHood"), Outfit.COLORS[5])
	for path: String in ["Body/Torso/LeftArm/Hand", "Head/Camera/Hands/RightHand/Hand"]:
		assert_eq(_get_color(path), Outfit.SKINS[4], path)
	assert_lt(_get_color("Body/Torso/Worn/TopHoodie/Pocket").v, Outfit.COLORS[5].v)


func test_a_t_shirt_shows_the_arms_and_a_hoodie_does_not() -> void:
	var tee := 14
	player.wear(Outfit.new(5, 4).change(&"top", tee))
	for arm: String in ["Body/Torso/LeftArm", "Head/Camera/Hands/RightHand"]:
		var sleeve := arm + "/Worn/Sleeve/"
		assert_eq(_get_color(sleeve + "Arm"), Outfit.SKINS[4], arm)
		assert_eq(_get_color(sleeve + "MainSleeve"), Outfit.COLORS[5], arm)
		assert_ne(_get_color(sleeve + "MainCuff"), Outfit.COLORS[5], "the red trim stays")
	player.wear(Outfit.new(5, 4))
	for arm: String in ["Body/Torso/LeftArm", "Head/Camera/Hands/RightHand"]:
		assert_false(player.has_node(arm + "/Worn/Sleeve/Arm"), arm)


func test_every_top_has_the_color_of_the_player_and_its_print() -> void:
	for i in Outfit.count(&"top"):
		player.wear(Outfit.new(5, 4).change(&"top", i))
		var body: MeshInstance3D = player.get_node("Body/Torso/Worn").get_child(0).get_node(
			"MainBody"
		)
		var cloth := body.material_override as StandardMaterial3D
		assert_eq(cloth.albedo_color, Outfit.COLORS[5], "top %d" % i)
		assert_eq(cloth.detail_albedo != null, i > 0, "only the first is plain: %d" % i)


func test_the_bags_go_around_a_thick_jacket() -> void:
	var with_bag := Outfit.new(5, 4).change(&"back", 1)
	var depths: Array[float] = []
	# The hoodie and the puffer jacket.
	for i: int in [0, 18]:
		player.wear(with_bag.change(&"top", i))
		depths.append((player.get_node("Body/Torso/Worn/BackBackpack") as Node3D).scale.z)
	assert_eq(depths[0], 1.0)
	assert_gt(depths[1], 1.0)


func test_every_bottom_has_its_own_color_in_the_waist_and_in_both_legs() -> void:
	for i in Outfit.count(&"bottom"):
		player.wear(Outfit.new(5, 4).change(&"bottom", i).change(&"bottom_color", 2))
		for part in BOTTOM_PARTS:
			var painted := 0
			for mesh: MeshInstance3D in _get_meshes(part):
				if str(mesh.name).begins_with(Outfit.PIECE_MAIN):
					var cloth := mesh.material_override as StandardMaterial3D
					assert_eq(cloth.albedo_color, Outfit.COLORS[2], "%s %d" % [part, i])
					painted += 1
			assert_gt(painted, 0, "%s %d" % [part, i])
		assert_eq(_get_color("Body/Torso/Worn/TopHoodie/MainHood"), Outfit.COLORS[5])


func test_the_tears_show_the_skin() -> void:
	player.wear(Outfit.new(5, 4).change(&"bottom", 16))
	for tear: String in ["LeftLeg/Worn/LeftLeg/Tear", "RightLeg/Worn/RightLeg/LowTear"]:
		assert_eq(_get_color("Body/%s/Leg" % tear), Outfit.SKINS[4], tear)


func test_the_bottom_is_black_until_the_player_picks_a_color() -> void:
	player.wear(Outfit.new(5, 4))
	assert_eq(_get_color("Body/LeftLeg/Worn/LeftLeg/MainLeg"), Outfit.COLORS[8])


func test_every_shoe_has_its_own_color_in_both_feet() -> void:
	for i in Outfit.count(&"shoes"):
		player.wear(Outfit.new(5, 4).change(&"shoes", i).change(&"shoes_color", 2))
		for foot in SHOE_PLACES:
			assert_eq(player.get_node(foot).get_child_count(), 1, "%s %d" % [foot, i])
			var shoe := player.get_node(foot).get_child(0)
			var cloth: Material = (shoe.get_node("MainShoe") as MeshInstance3D).material_override
			assert_eq((cloth as StandardMaterial3D).albedo_color, Outfit.COLORS[2], str(i))
		assert_eq(_get_color("Body/Torso/Worn/TopHoodie/MainHood"), Outfit.COLORS[5])


## The replay copies what is hidden too, so it would show up there.
func test_no_piece_has_hidden_parts() -> void:
	for kind in Outfit.PIECES:
		for i in Outfit.count(kind):
			player.wear(Outfit.new(0, 1).change(kind, i))
			for worn in player.get_node("Body").find_children("Worn", "Node3D", true, false):
				for part: Node3D in worn.find_children("*", "Node3D", true, false):
					assert_true(part.visible, "%s %d: %s" % [kind, i, part.name])


func test_every_piece_can_be_worn_and_is_in_the_layer_of_the_body() -> void:
	var places: Dictionary[StringName, Array] = {&"bottom": BOTTOM_PARTS, &"shoes": SHOE_PLACES}
	for kind in Outfit.PIECES:
		for i in range(1, Outfit.count(kind)):
			player.wear(Outfit.new(0, 1).change(kind, i))
			var meshes: Array[Node] = []
			for place: String in places.get(kind, ["Body/Torso/HeadBall/Worn", "Body/Torso/Worn"]):
				meshes += _get_meshes(place)
			assert_gt(meshes.size(), 0, "%s %d" % [kind, i])
			for mesh: MeshInstance3D in meshes:
				assert_eq(mesh.layers, BODY_LAYER, str(mesh.get_path()))


func test_a_hat_tucks_the_hair_in_and_the_headphones_do_not() -> void:
	var hair := "Body/Torso/HeadBall/Worn/HairCurlyShort/"
	var curly := Outfit.new(0, 1).change(&"hair", 2)
	# With each hat: does the loose part of the hair show?
	for case: Array in [[0, true], [1, false], [4, false], [5, true], [8, true]]:
		player.wear(curly.change(&"hat", case[0]))
		assert_eq(player.has_node(hair + Outfit.LOOSE_HAIR), case[1], "hat %d" % case[0])
		assert_eq(player.has_node(hair + Outfit.TUCKED_HAIR), not case[1], "hat %d" % case[0])


## The hat hides the top of the hair, and what falls to the sides and the back stays (CB5-A).
func test_a_long_hair_still_falls_under_a_hat() -> void:
	const CAP := 1
	for hair: int in [4, 5, 6, 7, 9, 10]:
		var looks := Outfit.new(0, 1).change(&"hair", hair)
		var ends: Array[float] = []
		var tops: Array[float] = []
		for hat: int in [0, CAP]:
			player.wear(looks.change(&"hat", hat))
			var worn: Node3D = player.get_node("Body/Torso/HeadBall/Worn").get_child(0)
			var locks: MeshInstance3D = worn.find_child("MainLocks", true, false)
			ends.append(locks.get_aabb().position.y)
			tops.append(locks.get_aabb().end.y)
		assert_almost_eq(ends[1], ends[0], 0.05, "hair %d" % hair)
		assert_lt(tops[1], tops[0] - 0.1, "hair %d" % hair)


## The skin shows through a shaved hair, in any color.
func test_a_shaved_hair_takes_the_color_and_stays_thin() -> void:
	const COLOR := 3
	for hair: int in [12, 13, 14]:
		player.wear(Outfit.new(0, 1).change(&"hair", hair).change(&"hair_color", COLOR))
		var worn: Node3D = player.get_node("Body/Torso/HeadBall/Worn").get_child(0)
		var shaved: MeshInstance3D = worn.get_node("MainShaved")
		var material := shaved.get_active_material(0) as StandardMaterial3D
		assert_eq(Color(material.albedo_color, 1.0), Outfit.HAIR_COLORS[COLOR], "hair %d" % hair)
		assert_between(material.albedo_color.a, 0.1, 0.9, "hair %d" % hair)


## The band of the hair is always graphite (CB6-A), and a hat takes its place.
func test_the_band_keeps_its_color_and_leaves_with_a_hat() -> void:
	const BAND := "Body/Torso/HeadBall/Worn/HairBand/Loose/Band"
	var looks := Outfit.new(0, 1).change(&"hair", 18)
	var colors: Array[Color] = []
	for color: int in [0, 5]:
		player.wear(looks.change(&"hair_color", color))
		var band: MeshInstance3D = player.get_node(BAND)
		colors.append((band.get_active_material(0) as StandardMaterial3D).albedo_color)
	assert_eq(colors[0], colors[1])
	player.wear(looks.change(&"hat", 1))
	assert_false(player.has_node(BAND))


## The highest point of the hat that the player wears, above the middle of the head.
func _get_hat_top() -> float:
	var worn: Node3D = player.get_node("Body/Torso/HeadBall/Worn")
	var top := 0.0
	for hat: Node3D in worn.get_children():
		if not hat.name.begins_with("Hat"):
			continue
		for mesh: MeshInstance3D in hat.find_children("*", "MeshInstance3D", true, false):
			var place := worn.global_transform.affine_inverse() * mesh.global_transform
			top = maxf(top, (place * mesh.get_aabb()).end.y)
	return top


func test_every_hat_comes_down_on_a_head_with_less_hair() -> void:
	const NO_HAIR := 0
	const CURLS := 2
	const BUN := 3
	for hat in range(1, Outfit.count(&"hat")):
		var tops: Dictionary[int, float] = {}
		for hair: int in [NO_HAIR, CURLS, BUN]:
			player.wear(Outfit.new(0, 1).change(&"hat", hat).change(&"hair", hair))
			tops[hair] = _get_hat_top()
		assert_lt(tops[NO_HAIR], tops[BUN] - 0.01, "hat %d without hair" % hat)
		if hat in Outfit.HATS_ON_HAIR:
			assert_lt(tops[BUN], tops[CURLS] - 0.01, "hat %d over low hair" % hat)
		else:
			assert_almost_eq(tops[BUN], tops[CURLS], 0.001, "hat %d presses the hair" % hat)


func test_the_shoes_stand_on_the_floor() -> void:
	var body: Node3D = player.get_node("Body")
	for i in Outfit.count(&"shoes"):
		player.wear(Outfit.new(0, 1).change(&"shoes", i))
		for foot in SHOE_PLACES:
			var sole: MeshInstance3D = player.get_node(foot).get_child(0).get_node("Sole")
			var in_body := body.global_transform.affine_inverse() * sole.global_transform
			assert_almost_eq((in_body * sole.get_aabb()).position.y, 0.0, 0.02, "%s %d" % [foot, i])
