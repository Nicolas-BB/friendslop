class_name WardrobeScreen
extends CanvasLayer
## The window of the [Wardrobe] (L6-A): the body of the player turns around while they pick
## the color of the clothes and the tone of the skin. Each click is worn at once, so the
## others see it too.

const BODY := preload("res://game/player/body.tscn")
## In radians per second.
const TURN_SPEED := 0.8
const SWATCH_SIZE := Vector2(52.0, 52.0)
const SWATCH_BORDER := 4
## Marks the choice (H4).
const CHECK := preload("res://game/agency/check.svg")
const CHOSEN_COLOR := Color(0.07, 0.56, 0.4)

var _doll: Node3D

@onready var _hint: Label = $Hint
@onready var _window: Control = $Window
@onready var _colors: GridContainer = $Window/Panel/Choices/Colors
@onready var _skins: GridContainer = $Window/Panel/Choices/Skins
@onready var _viewport: SubViewport = $Window/Screen/Viewport
@onready var _player: Player = owner
@onready var _grabber: Grabber = owner.get_node("%Grabber")


func _ready() -> void:
	for i in Outfit.COLORS.size():
		_add_swatch(_colors, Outfit.COLORS[i], func() -> void: _wear(i, _player.outfit.skin))
	for i in Outfit.SKINS.size():
		_add_swatch(_skins, Outfit.SKINS[i], func() -> void: _wear(_player.outfit.color, i))
	$Window/Panel/Choices/Done.pressed.connect(close)
	_window.visible = false
	_hint.visible = false


func _process(delta: float) -> void:
	_hint.visible = not is_open() and _is_aiming()
	if is_open():
		_doll.rotate_y(TURN_SPEED * delta)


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


## The choice stays for the next time the game opens (L7-A).
func _wear(color: int, skin: int) -> void:
	_player.wear(Outfit.new(color, skin))
	_show_outfit()
	Session.settings.outfit = _player.outfit
	Session.settings.save()


func _show_outfit() -> void:
	_player.outfit.paint(_doll)
	(_colors.get_child(_player.outfit.color) as Button).button_pressed = true
	(_skins.get_child(_player.outfit.skin) as Button).button_pressed = true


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


func _add_swatch(to: GridContainer, color: Color, on_pressed: Callable) -> void:
	var button := Button.new()
	button.custom_minimum_size = SWATCH_SIZE
	button.focus_mode = Control.FOCUS_NONE
	button.toggle_mode = true
	# Only one of them stays pressed.
	button.button_group = _get_group(to)
	button.icon = CHECK
	button.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	button.add_theme_constant_override("icon_max_width", 20)
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var is_chosen := state.contains("pressed")
		var style := StyleBoxFlat.new()
		style.bg_color = color.lightened(0.15) if state == "hover" else color
		style.border_color = CHOSEN_COLOR
		style.set_border_width_all(SWATCH_BORDER if is_chosen else 0)
		style.set_corner_radius_all(14)
		style.set_content_margin_all(0.0)
		button.add_theme_stylebox_override(state, style)
		button.add_theme_color_override(
			"icon_%s_color" % state, Color.WHITE if is_chosen else Color.TRANSPARENT
		)
	button.pressed.connect(on_pressed)
	to.add_child(button)


func _get_group(of: GridContainer) -> ButtonGroup:
	if of.get_child_count() == 0:
		return ButtonGroup.new()
	return (of.get_child(0) as Button).button_group


## True with the wardrobe in the middle of the screen. With the camcorder in the hands, the
## same key records.
func _is_aiming() -> bool:
	if not _player.can_act() or _grabber.held is Camcorder:
		return false
	return _grabber.get_collider() is Wardrobe
