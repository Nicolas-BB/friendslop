@tool
class_name RoundedBoxMesh
extends PrimitiveMesh
## A box with round edges and corners, the base of the toy look of the game (H1-A). Godot only
## has the one with sharp edges.

## The outside size, with the round edges already in it.
@export var size := Vector3.ONE:
	set(value):
		size = value
		request_update()
## How round the edges are. It never goes past half of the thinnest side.
@export var radius := 0.1:
	set(value):
		radius = value
		request_update()
## How much narrower the top is than the bottom, from 0 to almost 1.
@export_range(0.0, 0.9) var taper := 0.0:
	set(value):
		taper = value
		request_update()
## In how many flat strips each half of a round edge is cut.
@export_range(1, 8) var segments := 3:
	set(value):
		segments = value
		request_update()


func _create_mesh_array() -> Array:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for axis in 3:
		for side: float in [-1.0, 1.0]:
			_add_face(axis, side, vertices, normals, uvs, indices)
	_narrow_top(vertices, normals)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays


## Each face is a grid: the middle is flat, and the lines near the border bend around the edge
## until they meet the ones of the next face.
func _add_face(
	axis: int,
	side: float,
	vertices: PackedVector3Array,
	normals: PackedVector3Array,
	uvs: PackedVector2Array,
	indices: PackedInt32Array
) -> void:
	var half := size / 2.0
	var bend := clampf(radius, 0.0, minf(half.x, minf(half.y, half.z)))
	var out := Vector3.ZERO
	out[axis] = side
	var across := Vector3.ZERO
	across[(axis + 1) % 3] = 1.0
	var along := out.cross(across)
	var lines := _get_lines()
	var first := vertices.size()
	for row in lines:
		for column in lines:
			var normal := (out + across * column.y + along * row.y).normalized()
			# The sides of the box inside, which the round edges surround.
			var corner := (out + across * column.x + along * row.x) * (half - Vector3.ONE * bend)
			vertices.append(corner + normal * bend)
			normals.append(normal)
			uvs.append(Vector2(column.x + 1.0, row.x + 1.0) / 2.0)
	var count := lines.size()
	for row in count - 1:
		for column in count - 1:
			var at := first + row * count + column
			indices.append_array([at, at + count, at + 1])
			indices.append_array([at + 1, at + count, at + count + 1])


func _narrow_top(vertices: PackedVector3Array, normals: PackedVector3Array) -> void:
	if is_zero_approx(taper):
		return
	for i in vertices.size():
		var at := vertices[i]
		var normal := normals[i]
		var width := 1.0 - taper * (at.y / size.y + 0.5)
		vertices[i] = Vector3(at.x * width, at.y, at.z * width)
		# The sides lean inwards, so they point a little up.
		var lean := (at.x * normal.x + at.z * normal.z) * taper / size.y
		normals[i] = Vector3(normal.x, normal.y * width + lean, normal.z).normalized()


## For each line of the grid, the side it belongs to and how much it leans to that side.
func _get_lines() -> Array[Vector2]:
	var lines: Array[Vector2] = []
	for i in range(segments, -1, -1):
		lines.append(Vector2(-1.0, -tan(PI / 4.0 * i / segments)))
	for i in segments + 1:
		lines.append(Vector2(1.0, tan(PI / 4.0 * i / segments)))
	return lines
