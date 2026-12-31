class_name PauseMenu
extends CanvasLayer
## The menu of Esc in the room (U3-A). Nothing stops, because the others go on playing.

## The networks of a home or an office, the most common first. Windows and Docker also make
## up networks inside the PC, and those rarely start like these.
const HOME_NETWORKS: Array[String] = ["192.168.", "10."]
const MADE_UP_NETWORK := "vEthernet"

@onready var _continue_button: Button = $Back/Center/Buttons/Continue
@onready var _leave_button: Button = $Back/Center/Buttons/Leave
@onready var _address: Label = $Back/Center/Buttons/Address
@onready var _volume: HSlider = $Back/Center/Buttons/Volume/Bar
@onready var _voice: CheckButton = $Back/Center/Buttons/Voice
@onready var _player: Player = owner.get_node("Player")


func _ready() -> void:
	visible = false
	_player.menu_asked.connect(open)
	_continue_button.pressed.connect(close)
	_leave_button.pressed.connect(Session.leave)
	_volume.value_changed.connect(_change_volume)
	_volume.drag_ended.connect(func(_changed: bool) -> void: Session.settings.save())
	_voice.toggled.connect(_change_voice)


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
	_volume.set_value_no_signal(Session.settings.volume)
	_voice.set_pressed_no_signal(Session.settings.uses_microphone)
	# For the friends who do not see the room in their list (U7-A).
	var address := find_address(IP.get_local_interfaces()) if Session.is_hosting else ""
	_address.visible = not address.is_empty()
	_address.text = "Seu IP: %s" % address
	# The buttons take the mouse, so the player would never let go.
	(_player.get_node("%Grabber") as Grabber).release()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	visible = false
	_player.is_in_menu = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Heard at once, because the game goes on behind the menu.
func _change_volume(volume: float) -> void:
	Session.settings.volume = volume
	Session.settings.apply_volume()


## Also in the middle of a recording: the microphone goes on or off at once.
func _change_voice(is_on: bool) -> void:
	Session.settings.uses_microphone = is_on
	Session.settings.save()


## The address of this PC in the home network, or empty. [param interfaces] comes from
## IP.get_local_interfaces().
static func find_address(interfaces: Array[Dictionary]) -> String:
	for network in HOME_NETWORKS:
		for interface in interfaces:
			if str(interface.friendly).begins_with(MADE_UP_NETWORK):
				continue
			for address: String in interface.addresses:
				if address.begins_with(network):
					return address
	return ""
