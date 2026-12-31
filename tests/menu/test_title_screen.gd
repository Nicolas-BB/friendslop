extends GutTest
## The title screen and what it remembers (U1, U2, U4, U6). It never touches the settings
## of who runs the tests.

const SCREEN := preload("res://game/menu/title_screen.tscn")
const PATH := "user://test_settings.cfg"

var screen: TitleScreen
var _real_settings: PlayerSettings


func before_each() -> void:
	_real_settings = Session.settings
	Session.settings = PlayerSettings.new(PATH)
	Session.settings.player_name = "Ana"
	screen = add_child_autofree(SCREEN.instantiate())


func after_each() -> void:
	screen._finder.stop()
	Session.settings = _real_settings
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func _add_room(id: String, players: int, version: String) -> void:
	var found := RoomFinder.FoundRoom.new()
	found.host = "Bia"
	found.players = players
	found.version = version
	screen._finder.rooms[id] = found


func test_goes_to_the_rooms_and_back() -> void:
	assert_true(screen._start.visible)
	screen._play_button.pressed.emit()
	assert_false(screen._start.visible)
	assert_true(screen._rooms_page.visible)
	assert_eq(screen._name_field.text, "Ana")
	screen._back_button.pressed.emit()
	assert_true(screen._start.visible)


func test_shows_the_rooms_and_only_opens_the_ones_that_fit() -> void:
	screen.show_rooms()
	assert_true(screen._searching.visible)
	_add_room("a", 2, Session.get_version())
	_add_room("b", 4, Session.get_version())
	_add_room("c", 1, "0.0.1")
	screen._show_list()
	assert_false(screen._searching.visible)
	var texts: Array[String] = []
	var closed: Array[bool] = []
	for button: Button in screen._list.get_children():
		texts.append(button.text)
		closed.append(button.disabled)
	assert_eq(texts[0], "Sala de Bia, 2 de 4")
	assert_string_ends_with(texts[1], "(cheia)")
	assert_string_ends_with(texts[2], "(versão diferente)")
	assert_eq(closed, [false, true, true] as Array[bool])


func test_asks_for_the_address_when_it_is_empty() -> void:
	screen.show_rooms()
	screen._address_field.text = "  "
	screen._join_button.pressed.emit()
	assert_string_starts_with(screen._status.text, "Digite o IP")
	assert_false(screen._join_button.disabled)


func test_waits_while_joining_and_says_what_went_wrong() -> void:
	screen.show_rooms()
	screen._set_waiting(true)
	assert_true(screen._create_button.disabled)
	Session.failed.emit("Deu errado.")
	assert_eq(screen._status.text, "Deu errado.")
	assert_false(screen._create_button.disabled)


func test_remembers_the_name_and_the_address() -> void:
	assert_eq(PlayerSettings.new(PATH).player_name, "", "nothing saved yet")
	Session.settings.last_address = "10.0.0.7"
	Session.settings.save()
	var again := PlayerSettings.new(PATH)
	assert_eq(again.player_name, "Ana")
	assert_eq(again.last_address, "10.0.0.7")


func test_the_options_are_shown_and_remembered() -> void:
	Session.settings.volume = 0.5
	Session.settings.uses_microphone = false
	screen._options_button.pressed.emit()
	assert_true(screen._options_page.visible)
	assert_false(screen._start.visible)
	var box := screen._options
	assert_eq(box._volume.value, 0.5)
	assert_false(box._voice.button_pressed)
	assert_false(box._fullscreen.button_pressed)
	box._voice.button_pressed = true
	box._fullscreen.button_pressed = true
	var again := PlayerSettings.new(PATH)
	assert_true(again.uses_microphone)
	assert_true(again.is_fullscreen)
	box._fullscreen.button_pressed = false
	assert_false(PlayerSettings.new(PATH).is_fullscreen)
	screen.show_start()
	assert_false(screen._options_page.visible)


func test_changes_clothes_without_a_room() -> void:
	Session.settings.outfit = Outfit.new(0, 1)
	screen._wardrobe_button.pressed.emit()
	assert_true(screen._wardrobe.is_open())
	(screen._wardrobe._options[&"hat"].get_child(2) as Button).pressed.emit()
	await wait_physics_frames(2)
	assert_eq(Session.settings.outfit.hat, 0, "not before saving")
	screen._wardrobe.save()
	assert_eq(Session.settings.outfit.hat, 2)
	assert_eq(PlayerSettings.new(PATH).outfit.hat, 2, "remembered")
	assert_eq(Input.mouse_mode, Input.MOUSE_MODE_VISIBLE)
	assert_false(get_viewport().disable_3d)
	var head: Node = screen._lobby._dolls[0].get_node("Torso/HeadBall/Worn")
	assert_eq(
		head.get_child(head.get_child_count() - 1).scene_file_path,
		(Outfit.PIECES[&"hat"][2] as PackedScene).resource_path,
		"the doll of the menu wears it too"
	)


func test_the_player_and_three_friends_are_in_the_lobby() -> void:
	assert_eq(screen._lobby._dolls.size(), 4)
	for doll in screen._lobby._dolls:
		assert_false(doll.is_in_group(Clip.RECORDED_GROUP))
	assert_not_null(screen._lobby.get_viewport().get_camera_3d())


func test_cleans_the_names() -> void:
	assert_eq(PlayerSettings.clean_name("  Zé\n\t "), "Zé")
	assert_eq(PlayerSettings.clean_name("   "), PlayerSettings.DEFAULT_NAME)
	assert_eq(PlayerSettings.clean_name("a".repeat(50)).length(), PlayerSettings.MAX_NAME_LENGTH)
