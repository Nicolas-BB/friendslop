class_name WardrobeScreen
extends CanvasLayer
## The window of the [Wardrobe] (L6-A): the body of the player, which turns when they drag the
## mouse (L9), and the pieces in three tabs (TP2-A), each with its picture (TP4-A). The body here
## changes at once, but the player and the others only see the new looks after Save (TP6-A). In
## the main menu there is no player yet, and it changes only what the game remembers (ME4-A).

signal closed

## In radians for each pixel of the drag.
const TURN_SPEED := 0.01
const SWATCH_SIZE := Vector2(27.0, 27.0)
const SWATCH_GAP := 6
const GAP := 6
const TAB_SIZE := Vector2(0.0, 46.0)
const ICON_WIDTH := 22
const SECTION_ICON_SIZE := Vector2(18.0, 18.0)
const SECTION_FONT_SIZE := 15
const CHECK_SIZE := 18.0
const CHECK := preload("res://game/agency/check.svg")
const NONE := preload("res://game/menu/icons/none.svg")
const SHIRT := preload("res://game/menu/icons/shirt.svg")
const HAT := preload("res://game/menu/icons/hat.svg")
const HAIR := preload("res://game/menu/icons/hair.svg")
const CHOSEN_COLOR := Color(0.05, 0.8, 0.55)
## Around the colors that are not chosen, or the black one would vanish in the panel.
const EDGE_COLOR := Color(0.33, 0.33, 0.4)
## What the camera looks at when it is close, in meters from the floor.
const HEAD_HEIGHT := 1.15
const TORSO_HEIGHT := 0.68
const LEGS_HEIGHT := 0.3
## The names of the pieces are in the order of [constant Outfit.PIECES], and show with the mouse
## over the card (TP8-A). Where the cards go in another order, "order" has it.
const TABS: Array[Dictionary] = [
	{
		"title": "Visual",
		"icon": SHIRT,
		"columns": 7,
		"card": 69.0,
		"sections":
		[
			{
				"title": "Parte de cima",
				"icon": SHIRT,
				"piece": &"top",
				"color": &"color",
				"color_title": "Cor da parte de cima",
				"focus": TORSO_HEIGHT,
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
				"title": "Parte de baixo",
				"icon": preload("res://game/menu/icons/pants.svg"),
				"piece": &"bottom",
				"color": &"bottom_color",
				"color_title": "Cor da parte de baixo",
				"focus": LEGS_HEIGHT,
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
				"icon": preload("res://game/menu/icons/shoe.svg"),
				"piece": &"shoes",
				"color": &"shoes_color",
				"color_title": "Cor do calçado",
				"focus": LEGS_HEIGHT,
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
		],
	},
	{
		"title": "Acessórios",
		"icon": HAT,
		"columns": 7,
		"card": 67.0,
		"sections":
		[
			{
				"title": "Cabeça",
				"icon": HAT,
				"piece": &"hat",
				"color": &"hat_color",
				"color_title": "Cor do acessório da cabeça",
				"focus": HEAD_HEIGHT,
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
				"icon": preload("res://game/menu/icons/glasses.svg"),
				"piece": &"glasses",
				"color": &"glasses_color",
				"color_title": "Cor dos óculos",
				"focus": HEAD_HEIGHT,
				"names": ["Nenhum", "Redondo", "Escuro", "Pixelado", "Neve"],
			},
			{
				"title": "Pescoço",
				"icon": preload("res://game/menu/icons/necklace.svg"),
				"piece": &"neck",
				"color": &"neck_color",
				"color_title": "Cor do acessório do pescoço",
				"focus": TORSO_HEIGHT,
				"names":
				["Nenhum", "Corrente", "Plaquinha", "Coleira", "Máscara", "Bandana", "Lenço"],
			},
			{
				"title": "Costas",
				"icon": preload("res://game/menu/icons/backpack.svg"),
				"piece": &"back",
				"color": &"back_color",
				"color_title": "Cor do acessório das costas",
				"focus": TORSO_HEIGHT,
				"names":
				[
					"Nenhum",
					"Mochila",
					"Mochila rosto",
					"Mochila estrela",
					"Sacola",
					"Bolsa",
					"Skate",
				],
			},
		],
	},
	{
		"title": "Cabelos",
		"icon": HAIR,
		"columns": 5,
		"card": 99.0,
		"sections":
		[
			{
				"title": "Cabelo",
				"icon": HAIR,
				"piece": &"hair",
				"color": &"hair_color",
				"color_title": "Cor do cabelo",
				"focus": HEAD_HEIGHT,
				"names":
				[
					"Nenhum",
					"Liso curto",
					"Cacheado curto",
					"Coque",
					"Liso longo",
					"Liso médio",
					"Cacheado médio",
					"Cacheado longo",
					"Ondulado curto",
					"Ondulado médio",
					"Ondulado longo",
					"Moicano",
					"Undercut",
					"Corte militar",
					"Tranças",
					"Rabo de cavalo",
					"Cabelo espetado",
					"Cabelo desgrenhado",
					"Cabelo com faixa",
				],
				"order": [0, 1, 5, 4, 2, 6, 7, 8, 9, 10, 11, 12, 13, 14, 3, 15, 16, 17, 18],
			},
		],
	},
]

var _doll: Node3D
## What the body here wears, not saved yet.
var _draft: Outfit
## What holds the buttons of each of the [constant Outfit.CHOICES], and the buttons in the order
## of the values.
var _options: Dictionary[StringName, Container] = {}
var _buttons: Dictionary[StringName, Array] = {}
## Of each kind of piece, only while the window is open.
var _photos: Dictionary[StringName, PiecePhotos] = {}
## The section of the last piece that the player clicked in each tab: its color shows below
## (TP3-A).
var _last_sections: Array[Dictionary] = []
var _tab := 0

@onready var _hint: Control = $Hint
@onready var _window: Control = $Window
@onready var _tabs: HBoxContainer = $Window/Tabs
@onready var _pages: PanelContainer = $Window/Pieces
@onready var _color_title: Label = $Window/Colors/Sides/Piece/Title/Label
@onready var _no_color: Label = $Window/Colors/Sides/Piece/NoColor
@onready var _save_button: Button = $Window/Footer/Save
@onready var _back_button: Button = $Window/Footer/Back
@onready var _viewport: SubViewport = $Window/Screen/Viewport
@onready var _room: DressingRoom = $Window/Screen/Viewport/DressingRoom
## Both are null in the main menu.
@onready var _player := owner as Player
@onready var _grabber: Grabber = owner.get_node_or_null("%Grabber")


func _ready() -> void:
	var group := ButtonGroup.new()
	$Window/Colors/Sides/Skin.add_child(_make_swatches(&"skin"))
	for i in TABS.size():
		var tab := _make_button(TAB_SIZE, group, &"ChoiceButton")
		tab.text = TABS[i]["title"]
		tab.icon = TABS[i]["icon"]
		tab.add_theme_constant_override("icon_max_width", ICON_WIDTH)
		tab.add_theme_constant_override("h_separation", GAP)
		tab.pressed.connect(_open_tab.bind(i))
		_tabs.add_child(tab)
		_pages.add_child(_make_page(TABS[i]))
		for section: Dictionary in TABS[i]["sections"]:
			$Window/Colors/Sides/Piece.add_child(_make_swatches(section["color"]))
		_last_sections.append(TABS[i]["sections"][0])
	_save_button.pressed.connect(save)
	_back_button.pressed.connect(close)
	_window.gui_input.connect(_move_view)
	# Over the panels, the wheel only scrolls the pieces.
	for panel: Control in [_pages, $Window/Colors, $Window/Footer]:
		panel.mouse_force_pass_scroll_events = false
	_window.visible = false
	_hint.visible = false


func _process(_delta: float) -> void:
	_hint.visible = not is_open() and _is_aiming()


func _physics_process(_delta: float) -> void:
	# Someone knocked the player down.
	if is_open() and _player != null and not _player.is_standing():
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


func get_button(choice: StringName, value: int) -> Button:
	return _buttons[choice][value]


func is_open() -> bool:
	return _doll != null


func open() -> void:
	_draft = _player.outfit if _player != null else Session.settings.outfit
	_doll = Doll.make()
	# Starts facing the camera.
	_doll.rotation.y = PI
	_viewport.add_child(_doll)
	_room.reset_zoom()
	if _grabber != null:
		# The window takes the mouse, so the player would never let go.
		_grabber.release()
	_window.visible = true
	(_tabs.get_child(0) as Button).button_pressed = true
	_open_tab(0)
	get_viewport().disable_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## The choice stays for the next time the game opens (L7-A).
func save() -> void:
	if _player != null:
		_player.wear(_draft)
	Session.settings.outfit = _draft
	Session.settings.save()
	close()


## Forgets what was not saved.
func close() -> void:
	_doll.queue_free()
	_doll = null
	for piece in _photos:
		for card: Button in _buttons[piece]:
			card.icon = null
		_photos[piece].queue_free()
	_photos.clear()
	_window.visible = false
	get_viewport().disable_3d = false
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if _player != null:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	closed.emit()


## The front of the body follows the mouse, and the wheel brings it closer. The panels keep the
## clicks on them, so a drag that starts there never gets here.
func _move_view(event: InputEvent) -> void:
	if not is_open():
		return
	var motion := event as InputEventMouseMotion
	if motion != null and motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_doll.rotate_y(motion.relative.x * TURN_SPEED)
	var button := event as InputEventMouseButton
	if button != null and button.pressed:
		if button.button_index == MOUSE_BUTTON_WHEEL_UP:
			_room.zoom_by(1)
		elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_room.zoom_by(-1)


func _try_on(choice: StringName, value: int) -> void:
	_draft = _draft.change(choice, value)
	_show_draft()


func _pick_piece(section: Dictionary, value: int) -> void:
	_last_sections[_tab] = section
	_try_on(section["piece"], value)


func _show_draft() -> void:
	_draft.dress(_doll)
	for choice in _options:
		get_button(choice, _draft.get(choice)).button_pressed = true
	for photos: PiecePhotos in _photos.values():
		photos.show_colors(_draft)
	var last := _last_sections[_tab]
	var has_color := _draft.has_color(last["piece"])
	_room.focus = last["focus"]
	_color_title.text = last["color_title"]
	_no_color.visible = not has_color
	for tab in TABS:
		for section: Dictionary in tab["sections"]:
			_options[section["color"]].visible = has_color and section == last


func _open_tab(tab: int) -> void:
	_tab = tab
	for i in _pages.get_child_count():
		(_pages.get_child(i) as Control).visible = i == tab
	_show_draft()
	for section: Dictionary in TABS[tab]["sections"]:
		# One kind in each frame, or the game of the host would stop for everyone. The scroll
		# also only knows its size after the page shows.
		await get_tree().process_frame
		if not is_inside_tree() or not is_open() or _tab != tab:
			return
		_take_photos(section)
		var piece: StringName = section["piece"]
		var scroll: ScrollContainer = _options[piece].get_parent()
		scroll.ensure_control_visible(get_button(piece, _draft.get(piece)))


func _take_photos(section: Dictionary) -> void:
	var piece: StringName = section["piece"]
	if _photos.has(piece):
		return
	var photos := PiecePhotos.new(piece, section["color"], _draft)
	_photos[piece] = photos
	add_child(photos)
	for i in Outfit.count(piece):
		var photo := photos.get_photo(i)
		get_button(piece, i).icon = photo if photo != null else NONE


func _make_page(tab: Dictionary) -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", GAP)
	for section: Dictionary in tab["sections"]:
		var title := HBoxContainer.new()
		var icon := TextureRect.new()
		icon.texture = section["icon"]
		icon.custom_minimum_size = SECTION_ICON_SIZE
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		title.add_child(icon)
		var label := Label.new()
		label.text = section["title"]
		label.add_theme_font_size_override("font_size", SECTION_FONT_SIZE)
		title.add_child(label)
		page.add_child(title)
		page.add_child(_make_cards(section, tab["columns"], tab["card"]))
	return page


## The pieces of a section. The ones that do not fit scroll.
func _make_cards(section: Dictionary, columns: int, card_size: float) -> ScrollContainer:
	var cards := GridContainer.new()
	cards.columns = columns
	cards.add_theme_constant_override("h_separation", GAP)
	cards.add_theme_constant_override("v_separation", GAP)
	var group := ButtonGroup.new()
	var names: Array = section["names"]
	var buttons := []
	buttons.resize(names.size())
	for i: int in section.get("order", range(names.size())):
		var card := _make_button(Vector2.ONE * card_size, group, &"CardButton")
		card.tooltip_text = names[i]
		card.expand_icon = true
		card.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(_make_check(card))
		card.pressed.connect(_pick_piece.bind(section, i))
		cards.add_child(card)
		buttons[i] = card
	_options[section["piece"]] = cards
	_buttons[section["piece"]] = buttons
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(cards)
	return scroll


## The mark in the corner of [param card] while it is the chosen one (H4).
func _make_check(card: Button) -> TextureRect:
	var check := TextureRect.new()
	check.texture = CHECK
	check.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	check.mouse_filter = Control.MOUSE_FILTER_IGNORE
	check.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	check.offset_left = -CHECK_SIZE - 3.0
	check.offset_right = -3.0
	check.offset_top = 3.0
	check.offset_bottom = CHECK_SIZE + 3.0
	check.visible = false
	card.toggled.connect(func(is_chosen: bool) -> void: check.visible = is_chosen)
	return check


func _make_swatches(choice: StringName) -> Container:
	var swatches := HBoxContainer.new()
	swatches.add_theme_constant_override("separation", SWATCH_GAP)
	var group := ButtonGroup.new()
	var palette := Outfit.PALETTES[choice]
	for i in palette.size():
		var swatch := _make_swatch(palette[i], group)
		swatch.pressed.connect(_try_on.bind(choice, i))
		swatches.add_child(swatch)
	_options[choice] = swatches
	_buttons[choice] = swatches.get_children()
	return swatches


## A round button, with a green ring when it is the chosen one.
func _make_swatch(color: Color, group: ButtonGroup) -> Button:
	var swatch := _make_button(SWATCH_SIZE, group, &"")
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var is_chosen := "pressed" in state
		var style := StyleBoxFlat.new()
		style.bg_color = color
		style.border_color = EDGE_COLOR if state == "normal" else CHOSEN_COLOR
		style.set_border_width_all(4 if is_chosen else 2)
		style.set_corner_radius_all(int(SWATCH_SIZE.x / 2.0))
		style.set_content_margin_all(0.0)
		swatch.add_theme_stylebox_override(state, style)
	return swatch


## Only one of each [param group] stays pressed.
func _make_button(size: Vector2, group: ButtonGroup, type: StringName) -> Button:
	var button := Button.new()
	button.custom_minimum_size = size
	button.theme_type_variation = type
	button.focus_mode = Control.FOCUS_NONE
	button.toggle_mode = true
	button.button_group = group
	return button


## True with the wardrobe in the middle of the screen. With the camcorder in the hands, the
## same key records.
func _is_aiming() -> bool:
	if _player == null or not _player.can_act() or _grabber.held is Camcorder:
		return false
	return _grabber.get_collider() is Wardrobe
