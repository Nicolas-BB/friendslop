@tool
class_name KeyGridMesh
extends PrimitiveMesh
## All the keys of a keyboard in a single mesh, because drawing one by one would be slow.
## The keys stand on the ground of the mesh, around its middle, and are narrower on the top.

@export var columns := 12:
	set(value):
		columns = value
		request_update()
@export var rows := 4:
	set(value):
		rows = value
		request_update()
## The width, the height and the depth of each key.
@export var key_size := Vector3(0.034, 0.014, 0.032):
	set(value):
		key_size = value
		request_update()
## The empty space between two keys.
@export var gap := 0.006:
	set(value):
		gap = value
		request_update()
@export_range(0.0, 0.9) var taper := 0.25:
	set(value):
		taper = value
		request_update()


func _create_mesh_array() -> Array:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	var step := Vector3(key_size.x + gap, 0.0, key_size.z + gap)
	for row in rows:
		for column in columns:
			var place := Vector3(column - (columns - 1) / 2.0, 0.0, row - (rows - 1) / 2.0)
			_add_key(place * step, vertices, normals, indices)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays


## The top and the four sides. Nobody sees the bottom.
func _add_key(
	middle: Vector3,
	vertices: PackedVector3Array,
	normals: PackedVector3Array,
	indices: PackedInt32Array
) -> void:
	var bottom: Array[Vector3] = []
	var top: Array[Vector3] = []
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var side := Vector3(corner.x * key_size.x, 0.0, corner.y * key_size.z) / 2.0
		bottom.append(middle + side)
		top.append(middle + side * (1.0 - taper) + Vector3.UP * key_size.y)
	_add_face([top[0], top[1], top[2], top[3]], vertices, normals, indices)
	for i in 4:
		var next := (i + 1) % 4
		_add_face([bottom[i], bottom[next], top[next], top[i]], vertices, normals, indices)


## The corners go clockwise, seen from outside.
func _add_face(
	corners: Array[Vector3],
	vertices: PackedVector3Array,
	normals: PackedVector3Array,
	indices: PackedInt32Array
) -> void:
	var first := vertices.size()
	var normal := (corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized()
	for corner in corners:
		vertices.append(corner)
		normals.append(normal)
	for i: int in [0, 1, 2, 0, 2, 3]:
		indices.append(first + i)
