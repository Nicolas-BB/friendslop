class_name MergedMesh
extends RefCounted
## Joins copies of other meshes in a single one, because each mesh costs a drawing.

var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _uvs := PackedVector2Array()
var _indices := PackedInt32Array()


## Adds a copy of [param arrays], from [method PrimitiveMesh.get_mesh_arrays].
func add(arrays: Array, at: Transform3D) -> void:
	var first := _vertices.size()
	# With the sides stretched in different ways, the normals turn the other way around.
	var turn := at.basis.inverse().transposed()
	for vertex: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		_vertices.append(at * vertex)
	for normal: Vector3 in arrays[Mesh.ARRAY_NORMAL]:
		_normals.append((turn * normal).normalized())
	_uvs.append_array(arrays[Mesh.ARRAY_TEX_UV])
	for index: int in arrays[Mesh.ARRAY_INDEX]:
		_indices.append(first + index)


func to_arrays() -> Array:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_INDEX] = _indices
	return arrays
