extends GutTest
## All the keys of a keyboard in one mesh.


func _make_keys() -> KeyGridMesh:
	var keys := KeyGridMesh.new()
	keys.columns = 3
	keys.rows = 2
	keys.key_size = Vector3(1.0, 0.5, 1.0)
	keys.gap = 0.5
	return keys


func test_the_keys_fill_the_grid_around_the_middle() -> void:
	var box := _make_keys().get_aabb()
	assert_almost_eq(box.position, Vector3(-2.0, 0.0, -1.25), Vector3.ONE * 0.001)
	assert_almost_eq(box.size, Vector3(4.0, 0.5, 2.5), Vector3.ONE * 0.001)


## A face turned inwards would be invisible.
func test_every_face_points_out_of_its_key() -> void:
	var keys := _make_keys()
	keys.columns = 1
	keys.rows = 1
	var arrays := keys.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var middle := Vector3(0.0, 0.25, 0.0)
	for i in range(0, indices.size(), 3):
		var a := vertices[indices[i]]
		var b := vertices[indices[i + 1]]
		var c := vertices[indices[i + 2]]
		# Godot shows the side from where the corners go clockwise.
		var front := (c - a).cross(b - a)
		assert_gt(front.dot((a + b + c) / 3.0 - middle), 0.0)
		assert_gt(front.dot(normals[indices[i]]), 0.0)
