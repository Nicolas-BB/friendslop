@tool
class_name Stairs
extends StaticBody3D
## A closed staircase that climbs to -z, with the origin in the middle of its foot. What is
## solid is a smooth ramp, so who walks does not shake on every step.

const TREAD_HEIGHT := 0.06
## How much the tread comes out over the step below, in meters.
const TREAD_NOSE := 0.03

## Width, height and length, in meters.
@export var size := Vector3(1.4, 3.0, 4.2)
@export var steps := 15
@export var tread: Material
@export var body: Material


func _ready() -> void:
	var rise := size.y / steps
	var depth := size.z / steps
	for i in steps:
		var top := rise * (i + 1)
		var z := -depth * (i + 0.5)
		var block_height := top - TREAD_HEIGHT
		_add_box(Vector3(size.x, block_height, depth), Vector3(0.0, block_height / 2.0, z), body)
		var tread_size := Vector3(size.x, TREAD_HEIGHT, depth + TREAD_NOSE)
		var at := Vector3(0.0, top - TREAD_HEIGHT / 2.0, z + TREAD_NOSE / 2.0)
		_add_box(tread_size, at, tread)
	_add_ramp(depth / 2.0)


func _add_box(box_size: Vector3, at: Vector3, material: Material) -> void:
	var box := BoxMesh.new()
	box.size = box_size
	box.material = material
	var mesh := MeshInstance3D.new()
	mesh.mesh = box
	mesh.position = at
	add_child(mesh)


## It starts a little before the first step, to pass through the middle of all of them.
func _add_ramp(ahead: float) -> void:
	var points := PackedVector3Array()
	for x: float in [-size.x / 2.0, size.x / 2.0]:
		points.append(Vector3(x, 0.0, ahead))
		points.append(Vector3(x, size.y, ahead - size.z))
		points.append(Vector3(x, size.y, -size.z))
		points.append(Vector3(x, 0.0, -size.z))
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	var collision := CollisionShape3D.new()
	collision.shape = shape
	add_child(collision)
