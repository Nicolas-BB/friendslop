@tool
class_name WindowWall
extends StaticBody3D
## A big window: a grid of bars with glass behind, along x and with the origin in the middle.
## Nobody goes through the glass, but the sun does.

const BAR := 0.14

## The width and the height, in meters.
@export var size := Vector2(4.0, 3.0)
@export var columns := 3
@export var rows := 2
@export var frame: Material
@export var glass: Material


func _ready() -> void:
	for i in columns + 1:
		var x := lerpf(-size.x / 2.0, size.x / 2.0, i / float(columns))
		_add_bar(Vector3(BAR, size.y + BAR, BAR), Vector3(x, 0.0, 0.0))
	for i in rows + 1:
		var y := lerpf(-size.y / 2.0, size.y / 2.0, i / float(rows))
		_add_bar(Vector3(size.x, BAR, BAR * 0.8), Vector3(0.0, y, 0.0))
	var pane := _add_bar(Vector3(size.x, size.y, 0.02), Vector3.ZERO)
	pane.material_override = glass
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x, size.y, 0.2)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	add_child(collision)


func _add_bar(bar_size: Vector3, at: Vector3) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = bar_size
	var mesh := MeshInstance3D.new()
	mesh.mesh = box
	mesh.material_override = frame
	mesh.position = at
	add_child(mesh)
	return mesh
