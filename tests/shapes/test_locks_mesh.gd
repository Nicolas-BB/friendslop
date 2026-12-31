extends GutTest
## Hair made of locks, all in one mesh.

const HEAD := 0.32
## Where the eyes and the mouth are, on each side of the middle of the face, in degrees.
const FACE := 35.0


func _make_locks() -> LocksMesh:
	var locks := LocksMesh.new()
	locks.side_end = -0.3
	locks.back_end = -0.4
	return locks


## A face turned inwards would be invisible.
func test_every_face_points_out_of_its_lock() -> void:
	var arrays := _make_locks().surface_get_arrays(0)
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
	assert_eq(wrong, 0)


func test_the_locks_leave_the_face_free_and_reach_their_ends() -> void:
	var locks := _make_locks()
	for part: float in [-50.0, 0.0, 50.0]:
		locks.part = part
		for i in locks.count:
			var path := locks.get_path_of(i)
			for point in path:
				var side := rad_to_deg(absf(Vector2(-point.z, point.x).angle()))
				var is_over_face := side < FACE and point.y < HEAD * 0.3
				assert_false(is_over_face, "part %d, lock %d" % [part, i])
			assert_between(path[path.size() - 1].y, -0.4, -0.3)


func test_a_hat_takes_the_top_away() -> void:
	var locks := _make_locks()
	locks.highest = 0.1
	for i in locks.count:
		for point in locks.get_path_of(i):
			assert_lt(point.y, 0.1 + absf(point.z) * LocksMesh.HAT_SLOPE + 0.001)


func test_the_same_hair_is_the_same_on_every_pc() -> void:
	var locks := _make_locks()
	locks.wave = 0.03
	locks.is_curly = true
	var other := _make_locks()
	other.wave = 0.03
	other.is_curly = true
	var points: PackedVector3Array = locks.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	assert_eq(points, other.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array)
