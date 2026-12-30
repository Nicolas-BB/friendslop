extends RoomTest
## Changing clothes in the wardrobe (L1, L2, L6, L7), with real keys and clicks. It never
## touches the settings of who runs the tests.

const PATH := "user://test_wardrobe.cfg"

var screen: WardrobeScreen
var wardrobe: Wardrobe
var _real_settings: PlayerSettings


func before_each() -> void:
	_real_settings = Session.settings
	Session.settings = PlayerSettings.new(PATH)
	Session.settings.outfit = Outfit.new(0, 1)
	super()
	screen = player.get_node("WardrobeScreen")
	wardrobe = room.get_node("Wardrobe")
	await ticks(30)


func after_each() -> void:
	super()
	Session.settings = _real_settings
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func _stand_at_wardrobe() -> void:
	put_player(wardrobe.position + Vector3(0.0, 0.0, 1.5))
	await ticks(20)
	aim(wardrobe.to_global(Vector3(0.0, 1.2, 0.0)))
	await ticks(3)


func _get_color(mesh_path: String) -> Color:
	var mesh: MeshInstance3D = player.get_node(mesh_path)
	return (mesh.material_override as StandardMaterial3D).albedo_color


func test_shows_a_hint_when_aiming_at_the_wardrobe() -> void:
	assert_false(screen._hint.visible)
	await _stand_at_wardrobe()
	assert_true(screen._hint.visible)


func test_the_open_doors_are_solid_and_part_of_the_wardrobe() -> void:
	put_player(wardrobe.position + Vector3(0.0, 0.0, 2.5))
	await ticks(20)
	for door: String in ["LeftDoor", "RightDoor"]:
		aim((wardrobe.get_node(door + "/Door") as Node3D).global_position)
		await ticks(3)
		assert_true(screen._hint.visible, door)
		assert_almost_eq(
			(wardrobe.get_node(door + "Shape") as Node3D).global_position,
			(wardrobe.get_node(door + "/Door") as Node3D).global_position,
			Vector3.ONE * 0.02,
			door
		)


func test_the_clothes_inside_have_colors_that_can_be_chosen() -> void:
	var hoodies := wardrobe.get_node("Hoodies").get_children()
	assert_eq(hoodies.size(), Wardrobe.HOODIE_COLORS.size())
	assert_eq(wardrobe.get_node("Shoes").get_child_count(), Wardrobe.SHOE_COLORS.size())
	for i in hoodies.size():
		var mesh: MeshInstance3D = hoodies[i].get_node("LeftArm/Sleeve")
		var material := mesh.material_override as StandardMaterial3D
		assert_eq(material.albedo_color, Outfit.COLORS[Wardrobe.HOODIE_COLORS[i]])


func test_opens_and_closes_with_the_keys_and_the_button() -> void:
	await _stand_at_wardrobe()
	await key(KEY_E)
	assert_true(screen.is_open())
	assert_false(player.can_act())
	assert_eq(recorder.state, Recorder.State.IDLE, "the same key does not record")
	await key(KEY_ESCAPE)
	assert_false(screen.is_open())
	assert_false(player.is_in_menu, "the same key does not open the menu")
	assert_true(player.can_act())
	assert_false(get_tree().root.disable_3d)
	await key(KEY_E)
	assert_true(screen.is_open())
	await click(screen.get_node("Window/Panel/Choices/Done"))
	assert_false(screen.is_open())


func test_a_click_changes_the_clothes_and_the_skin_at_once() -> void:
	await _stand_at_wardrobe()
	await key(KEY_E)
	await click(screen._colors.get_child(5))
	await click(screen._skins.get_child(4))
	assert_eq([player.outfit.color, player.outfit.skin], [5, 4])
	for path: String in ["Body/Torso/Hoodie", "Body/LeftLeg/Shoe/Shoe"]:
		assert_eq(_get_color(path), Outfit.COLORS[5], path)
	assert_eq(_get_color("Head/Camera/Hands/LeftHand/Sleeve"), Outfit.COLORS[5])
	for path: String in ["Body/Torso/HeadBall/Ball", "Head/Camera/Hands/RightHand/Hand"]:
		assert_eq(_get_color(path), Outfit.SKINS[4], path)
	assert_true((screen._colors.get_child(5) as Button).button_pressed)
	assert_false((screen._colors.get_child(0) as Button).button_pressed)


func test_remembers_the_outfit() -> void:
	await _stand_at_wardrobe()
	await key(KEY_E)
	await click(screen._colors.get_child(3))
	var again := PlayerSettings.new(PATH).outfit
	assert_eq([again.color, again.skin], [3, 1])


func test_the_camcorder_does_not_record_the_body_in_the_window() -> void:
	var count := get_tree().get_node_count_in_group(Clip.RECORDED_GROUP)
	await _stand_at_wardrobe()
	await key(KEY_E)
	assert_eq(get_tree().get_node_count_in_group(Clip.RECORDED_GROUP), count)


func test_a_fall_closes_the_window() -> void:
	await _stand_at_wardrobe()
	await key(KEY_E)
	fall.fall()
	await ticks(5)
	assert_false(screen.is_open())


func test_leaving_the_room_with_the_window_open_gives_the_3d_back() -> void:
	await _stand_at_wardrobe()
	await key(KEY_E)
	assert_true(get_tree().root.disable_3d)
	remove_child(room)
	assert_false(get_tree().root.disable_3d)


func test_a_wrong_outfit_becomes_a_valid_one() -> void:
	var outfit := Outfit.new(99, -5)
	assert_eq([outfit.color, outfit.skin], [Outfit.COLORS.size() - 1, 0])
