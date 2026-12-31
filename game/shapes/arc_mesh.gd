@tool
class_name ArcMesh
extends PrimitiveMesh
## A piece of a ring with round ends, like the band of a headphone or a handle. It stands
## around the Z, and its middle is in the +Y.

## In how many strips each round end is cut.
const END_STRIPS := 4

## Up to the middle of the band.
@export var radius := 0.4:
	set(value):
		radius = value
		request_update()
## In degrees: 180 is half of a ring.
@export_range(1.0, 360.0) var angle := 180.0:
	set(value):
		angle = value
		request_update()
@export var thickness := 0.05:
	set(value):
		thickness = value
		request_update()
## Along the Z.
@export var width := 0.1:
	set(value):
		width = value
		request_update()
@export_range(4, 96) var strips := 32:
	set(value):
		strips = value
		request_update()
@export_range(6, 32) var sides := 14:
	set(value):
		sides = value
		request_update()


func _create_mesh_array() -> Array:
	# For each cut: the angle, how much it goes on past the end, and how big it is.
	var cuts: Array[Vector3] = []
	var half := deg_to_rad(angle) / 2.0
	for i in range(END_STRIPS, 0, -1):
		cuts.append(_get_end(-half, -float(i) / END_STRIPS))
	for i in strips + 1:
		cuts.append(Vector3(lerpf(-half, half, float(i) / strips), 0.0, 1.0))
	for i in range(1, END_STRIPS + 1):
		cuts.append(_get_end(half, float(i) / END_STRIPS))
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for i in cuts.size():
		var cut := cuts[i]
		var out := Vector3(sin(cut.x), cos(cut.x), 0.0)
		var along := Vector3(cos(cut.x), -sin(cut.x), 0.0)
		var middle := out * radius + along * cut.y * thickness / 2.0
		for side in sides + 1:
			var turn := TAU * side / sides
			var across := out * cos(turn) * thickness / 2.0
			across += Vector3.BACK * sin(turn) * width / 2.0
			var normal := out * cos(turn) / thickness + Vector3.BACK * sin(turn) / width
			vertices.append(middle + across * cut.z)
			normals.append((normal.normalized() * cut.z + along * cut.y).normalized())
			uvs.append(Vector2(float(side) / sides, float(i) / (cuts.size() - 1)))
	var count := sides + 1
	for row in cuts.size() - 1:
		for side in sides:
			var at := row * count + side
			indices.append_array([at, at + count, at + 1])
			indices.append_array([at + 1, at + count, at + count + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays


## [param way] goes from 0, at the end of the arc, to 1 or -1, at the tip.
func _get_end(at_angle: float, way: float) -> Vector3:
	var turn := way * PI / 2.0
	return Vector3(at_angle, sin(turn), cos(turn))
