extends GutTest
## The box with round edges (H1-A).


func _make_box(size: Vector3, radius: float) -> RoundedBoxMesh:
	var box := RoundedBoxMesh.new()
	box.size = size
	box.radius = radius
	return box


## On which side of its triangles a mesh is painted, compared with where it points.
func _get_sides(mesh: Mesh) -> Array[float]:
	var arrays := mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var sides: Array[float] = []
	for i in range(0, indices.size(), 3):
		var a := vertices[indices[i]]
		var turn := (vertices[indices[i + 1]] - a).cross(vertices[indices[i + 2]] - a)
		var side := signf(turn.dot(normals[indices[i]]))
		if turn.length() > 0.000001 and side not in sides:
			sides.append(side)
	return sides


func test_has_the_size_it_was_given() -> void:
	var box := _make_box(Vector3(1.0, 2.0, 0.5), 0.1)
	assert_almost_eq(box.get_aabb().size, Vector3(1.0, 2.0, 0.5), Vector3.ONE * 0.001)
	assert_almost_eq(box.get_aabb().get_center(), Vector3.ZERO, Vector3.ONE * 0.001)


func test_the_corners_are_round() -> void:
	var vertices: PackedVector3Array = _make_box(Vector3.ONE, 0.2).surface_get_arrays(0)[
		Mesh.ARRAY_VERTEX
	]
	var farthest := 0.0
	for vertex in vertices:
		farthest = maxf(farthest, vertex.length())
	# The corner of the box inside, plus the radius.
	assert_almost_eq(farthest, Vector3(0.3, 0.3, 0.3).length() + 0.2, 0.001)


func test_is_painted_on_the_outside_like_the_box_of_godot() -> void:
	assert_eq(_get_sides(_make_box(Vector3(1.0, 2.0, 0.5), 0.1)), _get_sides(BoxMesh.new()))


func test_the_top_can_be_narrower() -> void:
	var box := _make_box(Vector3(1.0, 2.0, 1.0), 0.0)
	box.taper = 0.5
	var arrays := box.surface_get_arrays(0)
	var widths := {}
	for vertex: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		widths[signf(vertex.y)] = maxf(widths.get(signf(vertex.y), 0.0), absf(vertex.x) * 2.0)
	assert_almost_eq(widths[-1.0], 1.0, 0.001)
	assert_almost_eq(widths[1.0], 0.5, 0.001)
	assert_eq(_get_sides(box), _get_sides(BoxMesh.new()))


func test_a_drawing_goes_once_around_the_box() -> void:
	var box := _make_box(Vector3(1.0, 1.0, 1.0), 0.2)
	box.wraps_drawing = true
	var arrays := box.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	for i in vertices.size():
		if vertices[i].z < -0.49 and is_zero_approx(vertices[i].x):
			assert_almost_eq(uvs[i].x, 0.5, 0.001, "the middle is in the front")
	# On the sides, no triangle has a big part of the drawing: that would be the whole of it,
	# squeezed in the back.
	var widest := 0.0
	for i in range(0, vertices.size(), 3):
		if absf(vertices[i].y) < 0.3 and absf(vertices[i + 1].y) < 0.3:
			var turns := [uvs[i].x, uvs[i + 1].x, uvs[i + 2].x]
			widest = maxf(widest, turns.max() - turns.min())
	assert_between(widest, 0.001, 0.1)
	assert_eq(_get_sides(box), _get_sides(BoxMesh.new()))


func test_a_radius_too_big_does_not_break_a_thin_box() -> void:
	var box := _make_box(Vector3(1.0, 1.0, 0.04), 0.5)
	assert_almost_eq(box.get_aabb().size, Vector3(1.0, 1.0, 0.04), Vector3.ONE * 0.001)
