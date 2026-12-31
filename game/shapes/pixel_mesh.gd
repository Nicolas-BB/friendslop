@tool
class_name PixelMesh
extends PrimitiveMesh
## A drawing made of small cubes, written as lines of text. It stands facing the -Z, around
## its middle, and the first letter of a line is on the left of who looks at it.

@export var lines: PackedStringArray = ["#"]:
	set(value):
		lines = value
		request_update()
## The letter that becomes cubes. The others stay empty.
@export var mark := "#":
	set(value):
		mark = value
		request_update()
@export var pixel := 0.03:
	set(value):
		pixel = value
		request_update()
@export var depth := 0.03:
	set(value):
		depth = value
		request_update()


func _create_mesh_array() -> Array:
	var merged := MergedMesh.new()
	var cube := BoxMesh.new()
	cube.size = Vector3(pixel, pixel, depth)
	var arrays := cube.get_mesh_arrays()
	for row in lines.size():
		for column in lines[row].length():
			if lines[row][column] != mark:
				continue
			var right := (column + 0.5 - lines[row].length() / 2.0) * pixel
			var up := (lines.size() / 2.0 - row - 0.5) * pixel
			merged.add(arrays, Transform3D(Basis.IDENTITY, Vector3(-right, up, 0.0)))
	return merged.to_arrays()
