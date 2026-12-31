@tool
class_name CurlsMesh
extends PrimitiveMesh
## Small balls spread over a head, all in one mesh, because each mesh costs a drawing. The
## head is a ball around the origin, and its top is in the +Y.

## The turn that spreads points evenly over a ball.
const GOLDEN_ANGLE := 2.399963
const CURL_SIDES := 12
const CURL_RINGS := 6

@export var head_radius := 0.33:
	set(value):
		head_radius = value
		request_update()
@export var curl_radius := 0.085:
	set(value):
		curl_radius = value
		request_update()
## How many there would be with the whole ball covered.
@export_range(8, 200) var count := 80:
	set(value):
		count = value
		request_update()
## How far from the middle of the hair they go, in degrees.
@export_range(1.0, 180.0) var angle := 84.0:
	set(value):
		angle = value
		request_update()
## How far back the middle of the hair is, in degrees from the top.
@export_range(0.0, 90.0) var lean := 42.0:
	set(value):
		lean = value
		request_update()
## No curl is above this, to leave room for a hat.
@export var highest := 1.0:
	set(value):
		highest = value
		request_update()


func _create_mesh_array() -> Array:
	var curl := SphereMesh.new()
	curl.radius = curl_radius
	curl.height = curl_radius * 2.0
	curl.radial_segments = CURL_SIDES
	curl.rings = CURL_RINGS
	var one := curl.get_mesh_arrays()
	var one_vertices: PackedVector3Array = one[Mesh.ARRAY_VERTEX]
	var one_indices: PackedInt32Array = one[Mesh.ARRAY_INDEX]
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for place in get_places():
		var first := vertices.size()
		for vertex in one_vertices:
			vertices.append(vertex + place)
		normals.append_array(one[Mesh.ARRAY_NORMAL])
		uvs.append_array(one[Mesh.ARRAY_TEX_UV])
		for index in one_indices:
			indices.append(first + index)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays


## The middle of each curl.
func get_places() -> PackedVector3Array:
	var places := PackedVector3Array()
	var middle := Vector3.UP.rotated(Vector3.RIGHT, deg_to_rad(lean))
	for i in count:
		var height := 1.0 - 2.0 * (i + 0.5) / count
		var side := sqrt(1.0 - height * height)
		var direction := Vector3(cos(i * GOLDEN_ANGLE) * side, height, sin(i * GOLDEN_ANGLE) * side)
		if direction.angle_to(middle) < deg_to_rad(angle) and height * head_radius < highest:
			places.append(direction * head_radius)
	return places
