@tool
class_name SpherePatchMesh
extends PrimitiveMesh
## A piece of the skin of a sphere, for a drawing to lie flat on it (I2-A). The sphere is
## around the origin, and the middle of the piece is ahead, in the -Z: turning the node slides
## the drawing over the sphere.

@export var radius := 0.5:
	set(value):
		radius = value
		request_update()
## The width and the height, measured over the sphere.
@export var size := Vector2(0.2, 0.2):
	set(value):
		size = value
		request_update()
## In how many strips each side is cut.
@export_range(1, 32) var segments := 8:
	set(value):
		segments = value
		request_update()


func _create_mesh_array() -> Array:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for row in segments + 1:
		for column in segments + 1:
			var uv := Vector2(column, row) / segments
			# Who looks at the drawing sees the +X on the left.
			var angles := (Vector2(0.5, 0.5) - uv) * size / radius
			var normal := Vector3(
				sin(angles.x) * cos(angles.y), sin(angles.y), -cos(angles.x) * cos(angles.y)
			)
			vertices.append(normal * radius)
			normals.append(normal)
			uvs.append(uv)
	var count := segments + 1
	for row in segments:
		for column in segments:
			var at := row * count + column
			indices.append_array([at, at + 1, at + count])
			indices.append_array([at + 1, at + count + 1, at + count])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays
