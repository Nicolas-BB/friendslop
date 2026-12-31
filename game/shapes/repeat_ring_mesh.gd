@tool
class_name RepeatRingMesh
extends PrimitiveMesh
## The same small mesh many times around a circle, like the links of a chain. The circle lies
## around the Y. In each copy, the X goes along the circle and the Z points out of it.

@export var piece: PrimitiveMesh:
	set(value):
		piece = value
		request_update()
@export_range(1, 200) var count := 12:
	set(value):
		count = value
		request_update()
@export var radius := 0.2:
	set(value):
		radius = value
		request_update()
## How much each copy rolls along the circle after the one before, in degrees.
@export var roll_step := 0.0:
	set(value):
		roll_step = value
		request_update()
## In degrees, before the copy goes to its place.
@export var piece_turn := Vector3.ZERO:
	set(value):
		piece_turn = value
		request_update()
@export var piece_scale := Vector3.ONE:
	set(value):
		piece_scale = value
		request_update()


func _create_mesh_array() -> Array:
	var merged := MergedMesh.new()
	# A mesh cannot be empty, not even while the scene still loads.
	var arrays := (piece if piece != null else BoxMesh.new()).get_mesh_arrays()
	var turn := Basis.from_euler(piece_turn * PI / 180.0)
	for i in count:
		var around := Basis(Vector3.UP, TAU * i / count)
		var rolled := around * Basis(Vector3.RIGHT, deg_to_rad(roll_step * i))
		var at := Transform3D(
			rolled * Basis.from_scale(piece_scale) * turn, around * Vector3.BACK * radius
		)
		merged.add(arrays, at)
	return merged.to_arrays()
