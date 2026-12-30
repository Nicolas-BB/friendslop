class_name Camcorder
extends RigidBody3D
## The camcorder: a prop like the others (C1-A), with a built-in tripod that opens and
## closes (C2-A) and can be knocked over (C3-A). The origin is the middle of the camera.

## How high the camera stands over the floor on the open tripod.
const TRIPOD_HEIGHT := 1.11
## The room the open legs need around the camera.
const TRIPOD_RADIUS := 0.42
const MAX_TILT := deg_to_rad(60.0)
## Where the player holds it, seen from their eyes: closed, and by the open tripod.
const HOLD_POINT := Vector3(0.0, -0.25, -0.7)
const OPEN_HOLD_POINT := Vector3(0.0, -0.05, -0.9)
## The balance point: in the camera when closed, down the legs when open.
const OPEN_CENTER_OF_MASS := Vector3(0.0, -0.45, 0.0)
const OBSTACLE_MASK := 5
const NOBODY := 0

var is_open := false
## The network id of the player who looks through it, one at a time (FR6-A).
var viewer := NOBODY

## Turns over the tripod to frame the shot. Points straight ahead when closed.
@onready var pan_tilt: Node3D = $PanTilt
@onready var lens: Camera3D = $PanTilt/Lens
@onready var recorder: Recorder = $Recorder
@onready var _closed_legs: MeshInstance3D = $ClosedLegs
@onready var _closed_shape: CollisionShape3D = $ClosedShape
@onready var _open_legs: Node3D = $OpenLegs
@onready var _open_shapes: Array[CollisionShape3D] = [$LegShapeA, $LegShapeB, $LegShapeC]


func _ready() -> void:
	_show_legs(false)


## Stands the open tripod on the floor under [param spot], turned to [param look].
## Returns false, and changes nothing, when it does not fit there.
func open_at(spot: Vector3, look: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(spot, spot + Vector3.DOWN * 3.0, OBSTACLE_MASK)
	ray.exclude = [get_rid()]
	var hit := space.intersect_ray(ray)
	if not hit:
		return false

	var room := CylinderShape3D.new()
	room.radius = TRIPOD_RADIUS
	room.height = TRIPOD_HEIGHT
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = room
	# A little above the floor, which would count as an obstacle.
	query.transform.origin = hit.position + Vector3.UP * (TRIPOD_HEIGHT / 2.0 + 0.05)
	query.collision_mask = OBSTACLE_MASK
	query.exclude = [get_rid()]
	if not space.intersect_shape(query, 1).is_empty():
		return false

	_show_legs(true)
	global_transform = Transform3D(
		Basis(Vector3.UP, look.y), hit.position + Vector3.UP * TRIPOD_HEIGHT
	)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	pan_tilt.rotation = Vector3(clampf(look.x, -MAX_TILT, MAX_TILT), 0.0, 0.0)
	reset_physics_interpolation()
	return true


func close() -> void:
	_show_legs(false)
	pan_tilt.rotation = Vector3.ZERO
	sleeping = false


## The other PCs only: what the host said about the tripod.
func show_open(open: bool) -> void:
	if open != is_open:
		_show_legs(open)


## Turns the camera over the tripod, in radians.
func turn(yaw: float, tilt: float) -> void:
	pan_tilt.rotation.y = wrapf(pan_tilt.rotation.y + yaw, -PI, PI)
	pan_tilt.rotation.x = clampf(pan_tilt.rotation.x + tilt, -MAX_TILT, MAX_TILT)


## Where the player with these [param eyes] holds it: pointing to where they look, or
## upright when the tripod is open, so the legs do not hit everything.
func get_hold_transform(eyes: Transform3D) -> Transform3D:
	if not is_open:
		return eyes * Transform3D(Basis.IDENTITY, HOLD_POINT)
	var upright := Basis(Vector3.UP, eyes.basis.get_euler().y)
	return Transform3D(upright, eyes.origin + upright * OPEN_HOLD_POINT)


func _show_legs(open: bool) -> void:
	is_open = open
	_open_legs.visible = open
	_closed_legs.visible = not open
	_closed_shape.disabled = open
	for shape in _open_shapes:
		shape.disabled = not open
	center_of_mass = OPEN_CENTER_OF_MASS if open else Vector3.ZERO
