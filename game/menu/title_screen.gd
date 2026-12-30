class_name TitleScreen
extends Control
## The first screen of the game (U1-A): Multiplayer, with the rooms to create or join, and
## Quit.

@onready var _start: Control = $Center/Start
@onready var _rooms_page: Control = $Center/Rooms
@onready var _multiplayer_button: Button = $Center/Start/Multiplayer
@onready var _name_field: LineEdit = $Center/Rooms/Name/Field
@onready var _create_button: Button = $Center/Rooms/Create
@onready var _searching: Label = $Center/Rooms/Searching
@onready var _list: VBoxContainer = $Center/Rooms/Scroll/List
@onready var _address_field: LineEdit = $Center/Rooms/Address/Field
@onready var _join_button: Button = $Center/Rooms/Address/Join
@onready var _back_button: Button = $Center/Rooms/Back
@onready var _status: Label = $Status
@onready var _finder: RoomFinder = $RoomFinder


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	$Version.text = Session.get_version()
	_name_field.max_length = PlayerSettings.MAX_NAME_LENGTH
	_name_field.placeholder_text = PlayerSettings.DEFAULT_NAME
	_name_field.text = Session.settings.player_name
	_address_field.text = Session.settings.last_address
	_multiplayer_button.pressed.connect(show_rooms)
	$Center/Start/Quit.pressed.connect(get_tree().quit)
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
	if event.is_action_pressed("ui_cancel") and _rooms_page.visible and not _back_button.disabled:
		show_start()


func show_start() -> void:
	_start.visible = true
	_rooms_page.visible = false
	_status.text = ""
	_finder.stop()


func show_rooms() -> void:
	_start.visible = false
	_rooms_page.visible = true
	_finder.start()
	_show_list()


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
