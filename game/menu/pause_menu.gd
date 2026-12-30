class_name PauseMenu
extends CanvasLayer
## The menu of Esc in the room (U3-A). Nothing stops, because the others go on playing.

@onready var _continue_button: Button = $Back/Center/Buttons/Continue
@onready var _leave_button: Button = $Back/Center/Buttons/Leave
@onready var _player: Player = owner.get_node("Player")


func _ready() -> void:
	visible = false
	_player.menu_asked.connect(open)
	_continue_button.pressed.connect(close)
	_leave_button.pressed.connect(Session.leave)


## Comes after the player in the tree, so it gets the keys first.
func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed("ui_cancel"):
		close()


func open() -> void:
	visible = true
	_player.is_in_menu = true
	# The buttons take the mouse, so the player would never let go.
	(_player.get_node("%Grabber") as Grabber).release()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	visible = false
	_player.is_in_menu = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
