@tool
class_name Block
extends StaticBody3D
## A piece of a building: a wall, a floor or a post. It makes its own mesh and shape, so a
## whole room is only a list of sizes and materials.

## How far the skirting board comes out of the wall, and how tall it is, in meters.
const SKIRTING_DEPTH := 0.03
const SKIRTING_HEIGHT := 0.18

@export var size := Vector3.ONE
@export var material: Material
## Runs around the bottom of a wall. With none there is no skirting board.
@export var skirting: Material
## False for what is only painted, like the lines on the floor.
@export var is_solid := true


func _ready() -> void:
	_add_mesh(size, Vector3.ZERO, material)
	if skirting != null:
		var out := Vector3(SKIRTING_DEPTH, 0.0, SKIRTING_DEPTH) * 2.0
		var board := Vector3(size.x, SKIRTING_HEIGHT, size.z) + out
		_add_mesh(board, Vector3.DOWN * (size.y - SKIRTING_HEIGHT) / 2.0, skirting)
	if is_solid:
		var shape := BoxShape3D.new()
		shape.size = size
		var collision := CollisionShape3D.new()
		collision.shape = shape
		add_child(collision)


func _add_mesh(mesh_size: Vector3, at: Vector3, mesh_material: Material) -> void:
	var box := BoxMesh.new()
	box.size = mesh_size
	box.material = mesh_material
	var mesh := MeshInstance3D.new()
	mesh.mesh = box
	mesh.position = at
	add_child(mesh)
