class_name TitleScreen
extends Control
## The first screen of the game: Play, with the rooms to create or join (ME3-A), the options
## (ME5-A), the wardrobe (ME4-A) and Quit.

@onready var _start: Control = $Start
@onready var _rooms_page: Control = $Rooms
@onready var _options_page: Control = $OptionsPage
@onready var _play_button: Button = $Start/Play
@onready var _options_button: Button = $Start/Options
@onready var _wardrobe_button: Button = $Start/Wardrobe
@onready var _name_field: LineEdit = $Rooms/Page/Name/Field
@onready var _create_button: Button = $Rooms/Page/Create
@onready var _searching: Label = $Rooms/Page/Searching
@onready var _list: VBoxContainer = $Rooms/Page/Scroll/List
@onready var _address_field: LineEdit = $Rooms/Page/Address/Field
@onready var _join_button: Button = $Rooms/Page/Address/Join
@onready var _back_button: Button = $Rooms/Page/Back
@onready var _status: Label = $Rooms/Page/Status
@onready var _options: OptionsBox = $OptionsPage/Page/Box
@onready var _lobby: LobbyView = $LobbyView
@onready var _wardrobe: WardrobeScreen = $WardrobeScreen
@onready var _finder: RoomFinder = $RoomFinder


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	$Version.text = "v" + Session.get_version()
	_name_field.max_length = PlayerSettings.MAX_NAME_LENGTH
	_name_field.placeholder_text = PlayerSettings.DEFAULT_NAME
	_name_field.text = Session.settings.player_name
	_address_field.text = Session.settings.last_address
	_play_button.pressed.connect(show_rooms)
	_options_button.pressed.connect(show_options)
	_wardrobe_button.pressed.connect(_wardrobe.open)
	$Start/Quit.pressed.connect(get_tree().quit)
	$OptionsPage/Page/Back.pressed.connect(show_start)
	_wardrobe.closed.connect(func() -> void: _lobby.dress_player(Session.settings.outfit))
	_create_button.pressed.connect(_create)
	_join_button.pressed.connect(_join_typed)
	_address_field.text_submitted.connect(func(_text: String) -> void: _join_typed())
	_back_button.pressed.connect(show_start)
	_finder.changed.connect(_show_list)
	Session.failed.connect(_on_failed)
	show_start()
	# Who was in a room comes back to where the rooms are.
	var message := Session.take_message()
	if not message.is_empty():
		show_rooms()
		_status.text = message


func _unhandled_input(event: InputEvent) -> void:
	# While it joins a room, there is no way back.
	if event.is_action_pressed("ui_cancel") and not _back_button.disabled:
		show_start()


func show_start() -> void:
	_show_page(_start)
	_status.text = ""
	_finder.stop()


func show_rooms() -> void:
	_show_page(_rooms_page)
	_finder.start()
	_show_list()


func show_options() -> void:
	_show_page(_options_page)
	_options.refresh()


func _show_page(page: Control) -> void:
	for other: Control in [_start, _rooms_page, _options_page]:
		other.visible = other == page


func _create() -> void:
	_keep_name()
	_status.text = Session.create_room()


func _join_typed() -> void:
	var address := _address_field.text.strip_edges()
	if address.is_empty():
		_status.text = "Digite o IP de quem criou a sala."
		return
	Session.settings.last_address = address
	_join(address)


func _join(address: String) -> void:
	_keep_name()
	_set_waiting(true)
	_status.text = "Entrando na sala…"
	Session.join(address)


func _on_failed(message: String) -> void:
	_set_waiting(false)
	_status.text = message


func _keep_name() -> void:
	Session.settings.player_name = _name_field.text.strip_edges()


func _set_waiting(is_waiting: bool) -> void:
	for button: Button in [_create_button, _join_button, _back_button]:
		button.disabled = is_waiting
	_address_field.editable = not is_waiting
	_name_field.editable = not is_waiting
	_show_list()


func _show_list() -> void:
	for button in _list.get_children():
		_list.remove_child(button)
		button.queue_free()
	_searching.visible = _finder.rooms.is_empty()
	for id in _finder.rooms:
		var found := _finder.rooms[id]
		var is_full := found.players >= Session.MAX_PLAYERS
		var is_same_version := Session.is_same_version(found.version)
		var button := Button.new()
		button.text = "Sala de %s, %d de %d" % [found.host, found.players, Session.MAX_PLAYERS]
		if not is_same_version:
			button.text += "  (versão diferente)"
		elif is_full:
			button.text += "  (cheia)"
		button.disabled = is_full or not is_same_version or _create_button.disabled
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size.y = 40
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_join.bind(found.address))
		_list.add_child(button)
