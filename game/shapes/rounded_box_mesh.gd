@tool
class_name RoundedBoxMesh
extends PrimitiveMesh
## A box with round edges and corners, the base of the toy look of the game (H1-A). Godot only
## has the one with sharp edges.

## In how many strips the flat middle of each side is cut, with a drawing around the box.
const WRAP_STRIPS := 6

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
## One drawing goes once around the four sides, like the cloth of a shirt, with its middle in
## the front (-Z). Without it, each side has the whole drawing.
@export var wraps_drawing := false:
	set(value):
		wraps_drawing = value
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
	if wraps_drawing:
		return _wrap_drawing(vertices, normals, indices)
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


## Places the drawing by the angle around the box. No triangle shares its corners, because the
## two ends of the drawing meet in the back.
func _wrap_drawing(
	vertices: PackedVector3Array, normals: PackedVector3Array, indices: PackedInt32Array
) -> Array:
	var new_vertices := PackedVector3Array()
	var new_normals := PackedVector3Array()
	var new_uvs := PackedVector2Array()
	for i in range(0, indices.size(), 3):
		var turns: Array[float] = []
		for j in 3:
			var at := vertices[indices[i + j]]
			new_vertices.append(at)
			new_normals.append(normals[indices[i + j]])
			turns.append(atan2(-at.x, -at.z) / TAU + 0.5)
		var crosses_ends: bool = turns.max() - turns.min() > 0.5
		for j in 3:
			var turn := turns[j] + (1.0 if crosses_ends and turns[j] < 0.5 else 0.0)
			new_uvs.append(Vector2(turn, 0.5 - vertices[indices[i + j]].y / size.y))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = new_vertices
	arrays[Mesh.ARRAY_NORMAL] = new_normals
	arrays[Mesh.ARRAY_TEX_UV] = new_uvs
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range(new_vertices.size()))
	return arrays


## For each line of the grid, the side it belongs to and how much it leans to that side.
func _get_lines() -> Array[Vector2]:
	var lines: Array[Vector2] = []
	for i in range(segments, -1, -1):
		lines.append(Vector2(-1.0, -tan(PI / 4.0 * i / segments)))
	if wraps_drawing:
		# More lines in the flat middle, or the drawing would bend there.
		for i in range(1, WRAP_STRIPS):
			lines.append(Vector2(2.0 * i / WRAP_STRIPS - 1.0, 0.0))
	for i in segments + 1:
		lines.append(Vector2(1.0, tan(PI / 4.0 * i / segments)))
	return lines
