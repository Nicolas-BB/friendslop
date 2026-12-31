class_name WardrobeScreen
extends CanvasLayer
## The window of the [Wardrobe] (L6-A): the body of the player, which turns when they drag the
## mouse (L9), and a tab for each part of the looks (CS1-A). Each click is worn at once, so the
## others see it too.

const BODY := preload("res://game/player/body.tscn")
## In radians for each pixel of the drag.
const TURN_SPEED := 0.01
const SWATCH_SIZE := Vector2(35.0, 40.0)
const SWATCH_BORDER := 4
const SWATCH_COLUMNS := 10
const SWATCH_GAP := 5
const PIECE_SIZE := Vector2(128.0, 40.0)
const PIECE_COLUMNS := 3
## With more rows of pieces than this, they scroll. A bit of the next row shows that.
const MAX_ROWS := 3
const SCROLL_SIZE := Vector2(412.0, 156.0)
const TAB_SIZE := Vector2(76.0, 38.0)
const GAP := 8
## Marks the choice (H4).
const CHECK := preload("res://game/agency/check.svg")
const CHOSEN_COLOR := Color(0.07, 0.56, 0.4)
const BUTTON_COLOR := Color(0.97, 0.95, 0.98)
const TEXT_COLOR := Color(0.35, 0.3, 0.42)
## In the order of the tabs. The names of the pieces are in the order of [constant
## Outfit.PIECES], and a tab with no pieces has only colors.
const TABS: Array[Dictionary] = [
	{
		"title": "Cabelo",
		"piece": &"hair",
		"color": &"hair_color",
		"names": ["Nenhum", "Curto", "Cacheado", "Coque", "Comprido"],
	},
	{
		"title": "Cabeça",
		"piece": &"hat",
		"color": &"hat_color",
		"names":
		[
			"Nenhum",
			"Boné",
			"Boné virado",
			"Gorro",
			"Gorro estrela",
			"Fone",
			"Fone de gato",
			"Headset",
			"Coroa",
		],
	},
	{
		"title": "Óculos",
		"piece": &"glasses",
		"color": &"glasses_color",
		"names": ["Nenhum", "Redondo", "Escuro", "Pixelado", "Neve"],
	},
	{
		"title": "Pescoço",
		"piece": &"neck",
		"color": &"neck_color",
		"names": ["Nenhum", "Corrente", "Plaquinha", "Coleira", "Máscara", "Bandana", "Lenço"],
	},
	{
		"title": "Costas",
		"piece": &"back",
		"color": &"back_color",
		"names":
		["Nenhum", "Mochila", "Mochila rosto", "Mochila estrela", "Sacola", "Bolsa", "Skate"],
	},
	{
		"title": "Cima",
		"piece": &"top",
		"color": &"color",
		"names":
		[
			"Moletom",
			"Moletom RD",
			"Moletom rosto",
			"Moletom estrela",
			"Moletom coroa",
			"Moletom game",
			"Moletom balão",
			"Moletom alerta",
			"Raio",
			"Logo RD",
			"Número 23",
			"Coroa",
			"Raglan",
			"Monstrinho",
			"Chamas",
			"Futebol",
			"Carinha X",
			"Jaqueta time",
			"Acolchoada",
			"Com bolsos",
			"Couro",
			"Colete",
			"Xadrez",
			"Palmeiras",
			"Jaleco",
		],
	},
	{
		"title": "Baixo",
		"piece": &"bottom",
		"color": &"bottom_color",
		"names":
		[
			"Lisa",
			"Logo RD",
			"Listras RD",
			"Diagonal",
			"Número 23",
			"Estrela",
			"Rosto",
			"Balão",
			"Coroa e friso",
			"Xadrez",
			"Palmeiras",
			"Punho coroa",
			"Punho raio",
			"Cargo",
			"Camuflada",
			"Jeans",
			"Rasgada",
			"Quadriculada",
			"Risca de giz",
			"Tiras verdes",
			"Tática",
		],
	},
	{
		"title": "Calçado",
		"piece": &"shoes",
		"color": &"shoes_color",
		"names":
		[
			"Liso",
			"Alto raio",
			"Alto estrela",
			"Alto ziguezague",
			"Alto balão",
			"Listras",
			"Coroa",
			"Logo RD",
			"Raio",
			"Monstrinho",
			"Rosto",
			"Chamas",
			"Carinha X",
			"Bota fivela",
			"Bota trabalho",
			"Chinelo",
			"Quadriculado",
			"Tamanco",
			"Corrida",
		],
	},
	{"title": "Pele", "color": &"skin"},
]

var _doll: Node3D
## The buttons of each of the [constant Outfit.CHOICES].
var _options: Dictionary[StringName, GridContainer] = {}
## The colors of each kind of piece, which only show with something to paint.
var _piece_colors: Dictionary[StringName, Control] = {}

@onready var _hint: Label = $Hint
@onready var _window: Control = $Window
@onready var _tabs: GridContainer = $Window/Panel/Choices/Tabs
@onready var _pages: Control = $Window/Panel/Choices/Pages
@onready var _viewport: SubViewport = $Window/Screen/Viewport
@onready var _player: Player = owner
@onready var _grabber: Grabber = owner.get_node("%Grabber")


func _ready() -> void:
	var group := ButtonGroup.new()
	for i in TABS.size():
		var tab := _make_text_button(TABS[i]["title"], TAB_SIZE, group)
		tab.pressed.connect(_open_tab.bind(i))
		_tabs.add_child(tab)
		_pages.add_child(_make_page(TABS[i]))
	(_tabs.get_child(0) as Button).button_pressed = true
	_open_tab(0)
	$Window/Panel/Choices/Done.pressed.connect(close)
	_window.gui_input.connect(_turn_doll)
	_window.visible = false
	_hint.visible = false


func _process(_delta: float) -> void:
	_hint.visible = not is_open() and _is_aiming()


func _physics_process(_delta: float) -> void:
	# Someone knocked the player down.
	if is_open() and not _player.is_standing():
		close()


func _unhandled_input(event: InputEvent) -> void:
	if is_open():
		get_viewport().set_input_as_handled()
		if event.is_action_pressed("ui_cancel"):
			close()
	elif event.is_action_pressed("use_computer") and _is_aiming():
		get_viewport().set_input_as_handled()
		open()


func _exit_tree() -> void:
	# The host may close the room with this open, and the next room needs the 3D again.
	if is_open():
		get_viewport().disable_3d = false


func is_open() -> bool:
	return _doll != null


func open() -> void:
	_doll = _make_doll()
	_viewport.add_child(_doll)
	_show_outfit()
	# The window takes the mouse, so the player would never let go.
	_grabber.release()
	_window.visible = true
	get_viewport().disable_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	_doll.queue_free()
	_doll = null
	_window.visible = false
	get_viewport().disable_3d = false
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## The front of the body follows the mouse. The panel keeps the clicks on it, so a drag that
## starts there never gets here.
func _turn_doll(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if is_open() and motion != null and motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_doll.rotate_y(motion.relative.x * TURN_SPEED)


## The choice stays for the next time the game opens (L7-A).
func _wear(choice: StringName, value: int) -> void:
	_player.wear(_player.outfit.change(choice, value))
	_show_outfit()
	Session.settings.outfit = _player.outfit
	Session.settings.save()


func _show_outfit() -> void:
	_player.outfit.dress(_doll)
	for choice in _options:
		var chosen: int = _player.outfit.get(choice)
		(_options[choice].get_child(chosen) as Button).button_pressed = true
	for piece in _piece_colors:
		_piece_colors[piece].visible = _player.outfit.has_color(piece)


func _open_tab(tab: int) -> void:
	for i in _pages.get_child_count():
		(_pages.get_child(i) as Control).visible = i == tab


## The body with nothing that makes it move, and out of what the camcorders record.
func _make_doll() -> Node3D:
	var doll: Node3D = BODY.instantiate()
	doll.set_script(null)
	doll.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	doll.remove_from_group(Clip.RECORDED_GROUP)
	for part in doll.find_children("*"):
		part.remove_from_group(Clip.RECORDED_GROUP)
	# Starts facing the camera.
	doll.rotation.y = PI
	return doll


func _make_page(tab: Dictionary) -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", GAP * 2)
	if tab.has("piece"):
		var piece: StringName = tab["piece"]
		var pieces := _make_options(piece, PIECE_COLUMNS, GAP)
		var names: Array = tab["names"]
		var group := ButtonGroup.new()
		for i in names.size():
			var button := _make_text_button(names[i], PIECE_SIZE, group)
			button.pressed.connect(_wear.bind(piece, i))
			pieces.add_child(button)
		if names.size() > PIECE_COLUMNS * MAX_ROWS:
			var scroll := ScrollContainer.new()
			scroll.custom_minimum_size = SCROLL_SIZE
			scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			scroll.add_child(pieces)
			page.add_child(scroll)
		else:
			page.add_child(pieces)
	var color_choice: StringName = tab["color"]
	var colors := _make_options(color_choice, SWATCH_COLUMNS, SWATCH_GAP)
	var color_group := ButtonGroup.new()
	var palette := Outfit.PALETTES[color_choice]
	for i in palette.size():
		var swatch := _make_swatch(palette[i], color_group)
		swatch.pressed.connect(_wear.bind(color_choice, i))
		colors.add_child(swatch)
	page.add_child(colors)
	if tab.has("piece"):
		_piece_colors[tab["piece"]] = colors
	return page


func _make_options(choice: StringName, columns: int, gap: int) -> GridContainer:
	var options := GridContainer.new()
	options.columns = columns
	options.add_theme_constant_override("h_separation", gap)
	options.add_theme_constant_override("v_separation", gap)
	_options[choice] = options
	return options


func _make_text_button(text: String, size: Vector2, group: ButtonGroup) -> Button:
	var button := _make_button(size, BUTTON_COLOR, CHOSEN_COLOR, group)
	button.text = text
	button.add_theme_font_size_override("font_size", 16)
	for state: String in ["font_color", "font_hover_color"]:
		button.add_theme_color_override(state, TEXT_COLOR)
	for state: String in ["font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, Color.WHITE)
	return button


func _make_swatch(color: Color, group: ButtonGroup) -> Button:
	var button := _make_button(SWATCH_SIZE, color, color, group)
	button.icon = CHECK
	button.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	button.add_theme_constant_override("icon_max_width", 17)
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		button.add_theme_color_override(
			"icon_%s_color" % state, Color.WHITE if "pressed" in state else Color.TRANSPARENT
		)
	return button


## Only one of each [param group] stays pressed.
func _make_button(size: Vector2, color: Color, chosen: Color, group: ButtonGroup) -> Button:
	var button := Button.new()
	button.custom_minimum_size = size
	button.focus_mode = Control.FOCUS_NONE
	button.toggle_mode = true
	button.button_group = group
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var is_chosen := state.contains("pressed")
		var style := StyleBoxFlat.new()
		style.bg_color = chosen if is_chosen else color
		if state == "hover":
			style.bg_color = color.lerp(CHOSEN_COLOR, 0.15)
		style.border_color = CHOSEN_COLOR
		style.set_border_width_all(SWATCH_BORDER if is_chosen else 0)
		style.set_corner_radius_all(12)
		style.set_content_margin_all(0.0)
		button.add_theme_stylebox_override(state, style)
	return button


## True with the wardrobe in the middle of the screen. With the camcorder in the hands, the
## same key records.
func _is_aiming() -> bool:
	if not _player.can_act() or _grabber.held is Camcorder:
		return false
	return _grabber.get_collider() is Wardrobe
