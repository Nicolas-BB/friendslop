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


func _open_at_wardrobe() -> void:
	await _stand_at_wardrobe()
	await key(KEY_E)
	# The pictures come one kind in each frame.
	await ticks(4)


## Clicks the tab where this choice is, and then the option. The color of a piece only shows
## after a click on the piece.
func _click_option(choice: StringName, value: int) -> void:
	for i in WardrobeScreen.TABS.size():
		for section: Dictionary in WardrobeScreen.TABS[i]["sections"]:
			if choice not in section.values():
				continue
			if screen._tab != i:
				await click(screen._tabs.get_child(i))
				await ticks(5)
			if choice == section["color"]:
				await _click_card(section["piece"], screen._draft.get(section["piece"]))
			else:
				await _click_card(choice, value)
				return
	await click(screen.get_button(choice, value))


func _click_card(piece: StringName, value: int) -> void:
	var card := screen.get_button(piece, value)
	(screen._options[piece].get_parent() as ScrollContainer).ensure_control_visible(card)
	await ticks(2)
	await click(card)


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
	await click(screen._back_button)
	assert_false(screen.is_open())
	await key(KEY_E)
	assert_true(screen.is_open())
	await click(screen._save_button)
	assert_false(screen.is_open())


func test_going_back_forgets_what_was_not_saved() -> void:
	await _open_at_wardrobe()
	var before := player.outfit.to_bytes()
	await _click_option(&"top", 3)
	await _click_option(&"skin", 4)
	assert_true(screen._doll.has_node("Torso/Worn/HoodieStar"), "the body here wears it")
	assert_eq(player.outfit.to_bytes(), before, "the player does not, yet")
	await click(screen._back_button)
	assert_eq(player.outfit.to_bytes(), before)
	assert_false(FileAccess.file_exists(PATH), "nothing was kept for the next time")
	await key(KEY_E)
	assert_eq(screen._draft.to_bytes(), before, "it starts again from what the player wears")


func test_saving_changes_the_clothes_and_the_skin() -> void:
	await _open_at_wardrobe()
	await _click_option(&"color", 5)
	await _click_option(&"skin", 4)
	await click(screen._save_button)
	assert_eq([player.outfit.color, player.outfit.skin], [5, 4])
	assert_eq(_get_color("Body/Torso/Worn/TopHoodie/MainBody"), Outfit.COLORS[5])
	assert_eq(_get_color("Head/Camera/Hands/LeftHand/Worn/Sleeve/MainSleeve"), Outfit.COLORS[5])
	for path: String in ["Body/Torso/HeadBall/Ball", "Head/Camera/Hands/RightHand/Hand"]:
		assert_eq(_get_color(path), Outfit.SKINS[4], path)
	assert_true((screen._options[&"color"].get_child(5) as Button).button_pressed)
	assert_false((screen._options[&"color"].get_child(0) as Button).button_pressed)


func test_picks_every_piece_with_its_own_color() -> void:
	await _open_at_wardrobe()
	await _click_option(&"hat", 0)
	assert_false(screen._options[&"hat_color"].visible, "no color without a hat")
	assert_true(screen._no_color.visible)
	await _click_option(&"hair", 2)
	await _click_option(&"hair_color", 7)
	await _click_option(&"hat", 3)
	await _click_option(&"hat_color", 8)
	await _click_option(&"glasses", 3)
	await _click_option(&"glasses_color", 9)
	await _click_option(&"back", 5)
	await _click_option(&"back_color", 4)
	await click(screen._save_button)
	var worn := "Body/Torso/HeadBall/Worn/"
	assert_eq(_get_color(worn + "HairCurlyShort/MainCap"), Outfit.HAIR_COLORS[7])
	assert_eq(_get_color(worn + "HatBeanie/Base/MainCrown"), Outfit.COLORS[8])
	assert_eq(_get_color(worn + "GlassesPixel/MainFrame"), Outfit.COLORS[9])
	assert_eq(_get_color("Body/Torso/Worn/BackSling/Bag/MainBag"), Outfit.COLORS[4])
	assert_eq(PlayerSettings.new(PATH).outfit.to_bytes(), player.outfit.to_bytes())
	await key(KEY_E)
	await _click_option(&"hat", 0)
	await click(screen._save_button)
	assert_null(player.get_node_or_null(worn + "HatBeanie"))


func test_the_gold_chain_has_no_color_to_pick() -> void:
	await _open_at_wardrobe()
	await _click_option(&"neck", 2)
	assert_true(screen._options[&"neck_color"].visible)
	await _click_option(&"neck", Outfit.GOLD_CHAIN)
	assert_false(screen._options[&"neck_color"].visible)


func test_picks_a_top_and_reaches_the_ones_below() -> void:
	await _open_at_wardrobe()
	await _click_option(&"top", 2)
	assert_true(screen._doll.has_node("Torso/Worn/HoodieFace"))
	var last := Outfit.count(&"top") - 1
	await _click_option(&"top", last)
	await click(screen._save_button)
	assert_eq(player.outfit.top, last)
	assert_eq(PlayerSettings.new(PATH).outfit.top, last)


func test_picks_a_bottom_and_its_color() -> void:
	await _open_at_wardrobe()
	await _click_option(&"bottom", 5)
	await _click_option(&"bottom_color", 3)
	await click(screen._save_button)
	assert_true(player.has_node("Body/Worn/ShortsStar"))
	assert_eq(_get_color("Body/LeftLeg/Worn/LeftLeg/MainLeg"), Outfit.COLORS[3])
	var again := PlayerSettings.new(PATH).outfit
	assert_eq([again.bottom, again.bottom_color], [5, 3])


func test_picks_the_shoes_and_their_color() -> void:
	await _open_at_wardrobe()
	await _click_option(&"shoes", 5)
	await _click_option(&"shoes_color", 4)
	await click(screen._save_button)
	for foot: String in ["LeftLeg", "RightLeg"]:
		var path := "Body/%s/Foot/Worn/SneakerStripes/MainShoe" % foot
		assert_eq(_get_color(path), Outfit.COLORS[4], foot)
	var again := PlayerSettings.new(PATH).outfit
	assert_eq([again.shoes, again.shoes_color], [5, 4])


func test_the_window_has_every_option() -> void:
	for choice in Outfit.CHOICES:
		var buttons: Array = screen._buttons[choice].duplicate()
		assert_eq(buttons.size(), Outfit.count(choice), choice)
		# Also where the cards go in another order.
		for button in screen._options[choice].get_children():
			buttons.erase(button)
		assert_eq(buttons, [], choice)


func test_remembers_the_outfit() -> void:
	await _open_at_wardrobe()
	await _click_option(&"color", 3)
	await click(screen._save_button)
	var again := PlayerSettings.new(PATH).outfit
	assert_eq([again.color, again.skin], [3, 1])


## Who already played keeps the colors, and gets the hair at random.
func test_reads_the_outfit_of_an_older_version() -> void:
	var file := ConfigFile.new()
	file.set_value(PlayerSettings.OUTFIT_SECTION, "color", 4)
	file.set_value(PlayerSettings.OUTFIT_SECTION, "skin", 2)
	file.save(PATH)
	var outfit := PlayerSettings.new(PATH).outfit
	assert_eq([outfit.color, outfit.skin, outfit.hat, outfit.glasses], [4, 2, 0, 0])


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
	assert_eq(Outfit.from_bytes([1, 1, 250]).hair, Outfit.count(&"hair") - 1)
	assert_eq(Outfit.from_bytes([]).to_bytes(), Outfit.new(0, 0).to_bytes())
