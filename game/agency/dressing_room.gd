class_name DressingRoom
extends Node3D
## The dark closet behind the body in the [WardrobeScreen] (TP5-A), and its camera, which comes
## closer with the wheel of the mouse (TP7-A).

## The places in [constant Outfit.COLORS] of what hangs there, from left to right.
const HOODIE_COLORS: Array[int] = [8, 3, 8, 9]
## The closest view, in parts of the widest.
const CLOSEST := 0.5
## How much each step of the wheel goes, from 0, the widest, to 1.
const ZOOM_STEP := 0.2
const ZOOM_SPEED := 10.0

## The height that the camera looks at when it is close.
var focus := 0.7

var _wanted_zoom := 0.0
var _zoom := 0.0

@onready var _camera: Camera3D = $Camera
@onready var _wide_view := tan(deg_to_rad(_camera.fov) / 2.0)
@onready var _wide_offset := _camera.h_offset
## Where the widest view looks at, over the pedestal.
@onready var _wide_focus := _camera.position.y + _camera.position.z * tan(_camera.rotation.x)
@onready var _focus := _wide_focus


func _ready() -> void:
	for i in HOODIE_COLORS.size():
		Outfit.new(HOODIE_COLORS[i], 0).paint($Hoodies.get_child(i))


func _process(delta: float) -> void:
	var weight := 1.0 - exp(-ZOOM_SPEED * delta)
	_zoom = lerpf(_zoom, _wanted_zoom, weight)
	_focus = lerpf(_focus, focus, weight)
	_aim()


## Closer with a positive number of [param steps].
func zoom_by(steps: int) -> void:
	_wanted_zoom = clampf(_wanted_zoom + steps * ZOOM_STEP, 0.0, 1.0)


func reset_zoom() -> void:
	_wanted_zoom = 0.0
	_zoom = 0.0
	_aim()


## The body stays in the same place of the screen while it grows.
func _aim() -> void:
	var view := lerpf(1.0, CLOSEST, _zoom)
	_camera.fov = rad_to_deg(atan(_wide_view * view) * 2.0)
	_camera.h_offset = _wide_offset * view
	_camera.v_offset = (_focus - _wide_focus) * _zoom
