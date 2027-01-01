class_name CarPanel
extends CanvasLayer
## The key to get in and out of the [Car] (VG2-A) and how many players are already in it.

const HINT_TOP := 20.0
## Below what the camcorder in the hands says.
const LOW_HINT_TOP := 76.0

@onready var _hint: Control = $Hint
@onready var _status: Control = $Status
@onready var _count: Label = $Status/Rows/Count
@onready var _car_sync: CarSync = owner.get_node("CarSync")
@onready var _room_sync: RoomSync = owner.get_node("RoomSync")
@onready var _player: Player = owner.get_node("Player")
@onready var _grabber: Grabber = owner.get_node("Player/Head/Camera/Grabber")


func _ready() -> void:
	_hint.visible = false
	_status.visible = false


func _process(_delta: float) -> void:
	_hint.visible = _is_aiming()
	_hint.position.y = LOW_HINT_TOP if _grabber.held is Camcorder else HINT_TOP
	_status.visible = _player.is_riding
	if _car_sync.is_full():
		_count.text = "Saindo em %d…" % ceili(_car_sync.time_left)
	else:
		_count.text = "%d de %d no carro" % [_car_sync.riders.size(), _room_sync.names.size()]


## Comes after the player in the tree, so it gets the keys first.
func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("use_computer"):
		return
	if _player.is_riding or _is_aiming():
		get_viewport().set_input_as_handled()
		_car_sync.ask(not _player.is_riding)


func _is_aiming() -> bool:
	if not _player.can_act() or not _grabber.get_collider() is Car:
		return false
	# The same key stops the camcorder.
	var camcorder := _grabber.held as Camcorder
	return camcorder == null or camcorder.recorder.state == Recorder.State.IDLE
