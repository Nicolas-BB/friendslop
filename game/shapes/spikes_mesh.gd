@tool
class_name SpikesMesh
extends PrimitiveMesh
## Pointed tufts of hair spread over a head, all in one mesh, because each mesh costs a drawing.
## The head is a ball around the origin, its top is in the +Y and the face is in the -Z.

## The turn that spreads points evenly over a ball.
const GOLDEN_ANGLE := 2.399963
const SIDES := 6
## How thick a tuft is along its way, in parts of its size. It ends in a point.
const OUTLINE: Array[float] = [0.75, 1.0, 0.92, 0.68, 0.36]
## How deep the tufts start inside the hair, in meters.
const ROOT := 0.03
## How long the first and the last tufts of a crest are, in parts of the middle one.
const CREST_END := 0.55

@export var head_radius := 0.34:
	set(value):
		head_radius = value
		request_update()
## How many there would be with the whole ball covered, or how many a crest has.
@export_range(3, 200) var count := 80:
	set(value):
		count = value
		request_update()
@export var length := 0.2:
	set(value):
		length = value
		request_update()
## How much the tufts differ in length, in parts of it.
@export_range(0.0, 0.9) var uneven := 0.2:
	set(value):
		uneven = value
		request_update()
## Half of the width and of the height of a tuft.
@export var tuft_size := Vector2(0.06, 0.04):
	set(value):
		tuft_size = value
		request_update()
## How far from the middle of the hair they go, in degrees.
@export_range(1.0, 180.0) var angle := 80.0:
	set(value):
		angle = value
		request_update()
## How far back the middle of the hair is, in degrees from the top.
@export_range(0.0, 90.0) var lean := 42.0:
	set(value):
		lean = value
		request_update()
## 0 points out of the head, and 1 lies on it, away from the middle of the hair.
@export_range(0.0, 1.0) var lie := 0.4:
	set(value):
		lie = value
		request_update()
## How much the points fall, in parts of the length.
@export var fall := 0.0:
	set(value):
		fall = value
		request_update()
## Only a line from the front to the back, like in a mohawk.
@export var is_crest := false:
	set(value):
		is_crest = value
		request_update()
## No tuft starts above this, to leave room for a hat.
@export var highest := 1.0:
	set(value):
		highest = value
		request_update()


func _create_mesh_array() -> Array:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var random := RandomNumberGenerator.new()
	random.seed = count
	for direction in get_directions():
		var size := length * (1.0 + random.randf_range(-uneven, uneven))
		if is_crest:
			var place := direction.angle_to(_get_middle()) / deg_to_rad(angle)
			size *= lerpf(1.0, CREST_END, place * place)
		_add_tuft(direction, size, vertices, normals, uvs, indices)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays


## The way from the middle of the head to where each tuft starts.
func get_directions() -> PackedVector3Array:
	var directions := PackedVector3Array()
	for i in count:
		var direction: Vector3
		if is_crest:
			var turn := lerpf(-angle, angle, float(i) / (count - 1))
			direction = _get_middle().rotated(Vector3.RIGHT, deg_to_rad(turn))
		else:
			var height := 1.0 - 2.0 * (i + 0.5) / count
			var side := sqrt(1.0 - height * height)
			direction = Vector3(cos(i * GOLDEN_ANGLE) * side, height, sin(i * GOLDEN_ANGLE) * side)
			if direction.angle_to(_get_middle()) > deg_to_rad(angle):
				continue
		if direction.y * head_radius < highest:
			directions.append(direction)
	return directions


func _get_middle() -> Vector3:
	return Vector3.UP.rotated(Vector3.RIGHT, deg_to_rad(lean))


func _add_tuft(
	direction: Vector3,
	size: float,
	vertices: PackedVector3Array,
	normals: PackedVector3Array,
	uvs: PackedVector2Array,
	indices: PackedInt32Array
) -> void:
	var side := _get_middle().cross(direction)
	side = Vector3.RIGHT if side.length() < 0.01 else side.normalized()
	var away := side.cross(direction)
	var way := direction.lerp(away, lie).normalized()
	var start := direction * (head_radius - ROOT)
	var first := vertices.size()
	var rings := OUTLINE.size()
	for k in rings:
		var place := float(k) / rings
		var down := (way + Vector3.DOWN * fall * 2.0 * place).normalized()
		var across := side.slide(down).normalized()
		var out := down.cross(across)
		var middle := start + (way * place + Vector3.DOWN * fall * place * place) * size
		for s in SIDES:
			var turn := TAU * s / SIDES
			var section := Vector2(cos(turn), sin(turn))
			var spot := section * tuft_size * OUTLINE[k]
			vertices.append(middle + across * spot.x + out * spot.y)
			var normal := section / tuft_size
			normals.append((across * normal.x + out * normal.y).normalized())
			uvs.append(Vector2(float(s) / SIDES, place))
	for k in rings - 1:
		for s in SIDES:
			var a := first + k * SIDES + s
			var b := first + k * SIDES + (s + 1) % SIDES
			indices.append_array([b, a, a + SIDES, b, a + SIDES, b + SIDES])
	# The other end is inside the hair, so it stays open.
	var tip := vertices.size()
	vertices.append(start + (way + Vector3.DOWN * fall) * size)
	normals.append((way + Vector3.DOWN * fall * 2.0).normalized())
	uvs.append(Vector2(0.5, 1.0))
	for s in SIDES:
		var a := tip - SIDES + s
		var b := tip - SIDES + (s + 1) % SIDES
		indices.append_array([b, a, tip])
