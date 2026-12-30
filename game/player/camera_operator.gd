class_name CameraOperator
extends Node
## What the player does with a [Camcorder], in the hands or in front of them: opens and
## closes the tripod and looks through the lens to frame the shot (C6-Ok).

## Slower than the look of the player, to frame with care.
const FRAMING_SENSITIVITY := 0.0015
## Where the tripod is put, in meters ahead of the player: the first that fits.
const PLACE_DISTANCES: Array[float] = [0.9, 0.8]
## Looking through a camera on the tripod ends when it goes farther than this.
const MAX_FRAMING_DISTANCE := 3.5

## The camcorder being looked through, or null.
var viewing: Camcorder

@onready var _player: Player = owner
@onready var _grabber: Grabber = owner.get_node("%Grabber")
@onready var _outside_view: OutsideView = owner.get_node("Head/OutsideView")
@onready var _viewer: ClipViewer = owner.get_node("ClipViewer")
@onready var _crosshair: Control = owner.get_node("Interface/Crosshair")


func _unhandled_input(event: InputEvent) -> void:
	if not _player.is_standing() or _player.has_company():
		return
	if event.is_action_pressed("toggle_tripod"):
		toggle_tripod()
	elif event.is_action_pressed("record"):
		press_record()
	elif event.is_action_pressed("watch_clips"):
		watch_clips()
	elif event.is_action_pressed("look_through_camera"):
		if viewing != null:
			stop_viewing()
		else:
			start_viewing()


func _physics_process(_delta: float) -> void:
	if viewing == null:
		return
	var distance := viewing.global_position.distance_to(_player.head.global_position)
	var lost := not viewing.is_open and _grabber.held != viewing
	if lost or not _player.is_standing() or distance > MAX_FRAMING_DISTANCE:
		stop_viewing()


## True while the mouse turns the camera on the tripod, and not the player.
func is_framing() -> bool:
	return viewing != null and _grabber.held != viewing


func frame(motion: Vector2) -> void:
	viewing.turn(-motion.x * FRAMING_SENSITIVITY, -motion.y * FRAMING_SENSITIVITY)


func toggle_tripod() -> void:
	var camcorder := _find_camcorder()
	if camcorder == null:
		return
	if camcorder.is_open:
		camcorder.close()
	elif _grabber.held == camcorder:
		_put_ahead(camcorder)
	else:
		camcorder.open_at(camcorder.global_position + Vector3.UP * 0.3, _player.look_rotation)


func press_record() -> void:
	var camcorder := _find_camcorder()
	if camcorder != null:
		camcorder.recorder.press(_grabber.held == camcorder)


func watch_clips() -> void:
	var camcorder := _find_camcorder()
	if camcorder == null or camcorder.recorder.clips.is_empty():
		return
	# The camera cannot show clips while it records another one.
	if camcorder.recorder.state != Recorder.State.IDLE:
		return
	if viewing != null:
		stop_viewing()
	_viewer.open(camcorder.recorder)


func start_viewing() -> void:
	viewing = _find_camcorder()
	# A closed camcorder on the floor has nothing to frame.
	if viewing != null and not viewing.is_open and _grabber.held != viewing:
		viewing = null
	if viewing != null:
		viewing.lens.make_current()
		_crosshair.visible = false


func stop_viewing() -> void:
	viewing = null
	_crosshair.visible = true
	_outside_view.show_view(_outside_view.view)


func _put_ahead(camcorder: Camcorder) -> void:
	var ahead := Vector3.FORWARD.rotated(Vector3.UP, _player.look_rotation.y)
	for distance in PLACE_DISTANCES:
		var spot := _player.global_position + ahead * distance + Vector3.UP
		if camcorder.open_at(spot, _player.look_rotation):
			_grabber.release(true)
			return


## The one in the hands, the one being looked through, or the one in the middle of the screen.
func get_camcorder_in_reach() -> Camcorder:
	if _grabber.held is Camcorder:
		return _grabber.held
	if viewing != null:
		return viewing
	return _grabber.get_collider() as Camcorder


## The same, but with where the player looks right now, for the keys.
func _find_camcorder() -> Camcorder:
	_grabber.force_raycast_update()
	return get_camcorder_in_reach()
