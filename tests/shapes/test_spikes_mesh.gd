extends GutTest
## Hair made of pointed tufts, all in one mesh.


func _get_points(spikes: SpikesMesh) -> PackedVector3Array:
	return spikes.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]


## A face turned inwards would be invisible.
func test_every_face_points_out_of_its_tuft() -> void:
	for is_crest: bool in [false, true]:
		var spikes := SpikesMesh.new()
		spikes.is_crest = is_crest
		spikes.count = 20
		spikes.fall = 0.3
		var arrays := spikes.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var wrong := 0
		for i in range(0, indices.size(), 3):
			var a := vertices[indices[i]]
			# Godot shows the side from where the corners go clockwise.
			var front := (vertices[indices[i + 2]] - a).cross(vertices[indices[i + 1]] - a)
			if front.dot(normals[indices[i]] + normals[indices[i + 1]]) < 0.0:
				wrong += 1
		assert_eq(wrong, 0, "crest: %s" % is_crest)


func test_a_crest_is_a_line_in_the_middle_of_the_head() -> void:
	var spikes := SpikesMesh.new()
	spikes.is_crest = true
	spikes.count = 12
	assert_eq(spikes.get_directions().size(), 12)
	for point in _get_points(spikes):
		assert_lt(absf(point.x), spikes.tuft_size.x + 0.001)


func test_no_tuft_starts_where_the_hat_is() -> void:
	var spikes := SpikesMesh.new()
	var all := spikes.get_directions().size()
	spikes.highest = 0.1
	assert_between(spikes.get_directions().size(), 1, all - 1)
	for direction in spikes.get_directions():
		assert_lt(direction.y * spikes.head_radius, 0.1)


func test_the_same_hair_is_the_same_on_every_pc() -> void:
	assert_eq(_get_points(SpikesMesh.new()), _get_points(SpikesMesh.new()))
