extends RoomTest
## The menu of Esc (U3) and the list of players (S5), inside the room.

var menu: PauseMenu
var list: PlayerList


func before_each() -> void:
	super()
	menu = room.get_node("PauseMenu")
	list = room.get_node("PlayerList")
	put_player(LANE)
	await ticks(30)


func test_escape_opens_and_closes_the_menu() -> void:
	await key(KEY_ESCAPE)
	assert_true(menu.visible)
	assert_false(player.can_act())
	var from := player.position
	await hold_action("move_forward", 20)
	assert_lt(player.position.distance_to(from), 0.01)
	press("fall")
	assert_eq(fall.state, PlayerFall.State.STANDING, "the keys stay in the menu")
	await key(KEY_ESCAPE)
	assert_false(menu.visible)
	assert_true(player.can_act())


func test_the_continue_button_closes_the_menu() -> void:
	await key(KEY_ESCAPE)
	await click(menu._continue_button)
	assert_false(menu.visible)
	assert_true(player.can_act())


func test_opening_the_menu_drops_the_prop() -> void:
	await pick_up(get_prop("Ball"))
	assert_not_null(grabber.held)
	await key(KEY_ESCAPE)
	assert_null(grabber.held)


func test_escape_in_the_computer_only_leaves_the_computer() -> void:
	var screen: EditingScreen = player.get_node("EditingScreen")
	screen.open(room.get_node("EditingComputer"))
	await key(KEY_ESCAPE)
	assert_false(screen.is_open())
	assert_false(menu.visible)


func test_only_the_host_sees_the_address() -> void:
	menu.open()
	assert_false(menu._address.visible)
	menu.close()
	var address := PauseMenu.find_address(IP.get_local_interfaces())
	Session.is_hosting = true
	menu.open()
	Session.is_hosting = false
	assert_eq(menu._address.visible, not address.is_empty())
	assert_eq(menu._address.text, "Seu IP: %s" % address)


func test_picks_the_address_of_the_home_network() -> void:
	var interfaces: Array[Dictionary] = [
		{"friendly": "Loopback", "addresses": ["127.0.0.1", "::1"]},
		{"friendly": "vEthernet (Default Switch)", "addresses": ["192.168.99.1"]},
		{"friendly": "Local", "addresses": ["169.254.9.71"]},
		{"friendly": "VPN", "addresses": ["10.8.0.2"]},
		{"friendly": "Wi-Fi", "addresses": ["fe80::1", "192.168.1.20"]},
	]
	assert_eq(PauseMenu.find_address(interfaces), "192.168.1.20")
	assert_eq(PauseMenu.find_address(interfaces.slice(0, 3)), "")


func test_the_list_shows_only_while_the_key_is_held() -> void:
	(room.get_node("RoomSync") as RoomSync).names.assign({1: "Ana", 2: "Bia"})
	Input.action_press("show_players")
	await ticks(3)
	assert_true(list.visible)
	assert_eq(list._text.text, "Jogadores: 2 de 4\nAna  (anfitrião)\nBia")
	Input.action_release("show_players")
	await ticks(3)
	assert_false(list.visible)
