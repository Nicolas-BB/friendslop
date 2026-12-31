@tool
class_name LocksMesh
extends PrimitiveMesh
## Hair made of thick locks, all in one mesh, because each mesh costs a drawing. They leave the
## top of the head, go around the face, follow the head down and then hang straight. The head is
## a ball around the origin, its top is in the +Y and the face is in the -Z. The locks can be
## straight, wavy or curly.

## Every other lock is this much further out, in meters, to show where each one is.
const RELIEF := 0.016
## How many sides each lock has.
const SIDES := 6
## The distance between two rings of a lock, in meters, for each kind of hair.
const STRAIGHT_STEP := 0.06
## In parts of a wave.
const WAVE_STEP := 0.14
## In radians, between two wavy locks.
const MAX_WAVE_DELAY := 1.4
## Where the locks start, away from the top, so they do not all meet in a point.
const START_ANGLE := deg_to_rad(5.0)
## How much the edge of a hat goes up for each meter to the front.
const HAT_SLOPE := 0.35
## How much of the lock, in each end, gets thinner.
const ROUND_START := 0.05
const THIN_END := 0.35

## From the middle of the head to the middle of the locks.
@export var head_radius := 0.335:
	set(value):
		head_radius = value
		request_update()
## How much higher the hair is at the top, in meters.
@export var lift := 0.0:
	set(value):
		lift = value
		request_update()
@export_range(3, 80) var count := 24:
	set(value):
		count = value
		request_update()
## Half of the width and of the height of a lock.
@export var lock_size := Vector2(0.062, 0.034):
	set(value):
		lock_size = value
		request_update()
## How thick the end of a lock is, in parts of its middle.
@export_range(0.05, 1.0) var end_size := 0.3:
	set(value):
		end_size = value
		request_update()
## The height where the locks next to the face and the ones in the back end, from the middle of
## the head.
@export var side_end := -0.3:
	set(value):
		side_end = value
		request_update()
@export var back_end := -0.3:
	set(value):
		back_end = value
		request_update()
## How much the locks differ in length, in meters.
@export var uneven := 0.03:
	set(value):
		uneven = value
		request_update()
## Where the hair parts, in degrees to the right of the face of who wears it.
@export_range(-90.0, 90.0) var part := 0.0:
	set(value):
		part = value
		request_update()
## The face is free from here to the same angle on the other side, in degrees.
@export_range(0.0, 120.0) var face := 55.0:
	set(value):
		face = value
		request_update()
## How fast the locks get out of the front. With more, the forehead shows more.
@export_range(0.2, 4.0) var sweep := 1.0:
	set(value):
		sweep = value
		request_update()
## How far the locks go to each side, in meters, and the length of each wave.
@export var wave := 0.0:
	set(value):
		wave = value
		request_update()
@export var wave_length := 0.2:
	set(value):
		wave_length = value
		request_update()
## A curl goes around, and a wave only to the sides.
@export var is_curly := false:
	set(value):
		is_curly = value
		request_update()
## How much the hair opens as it hangs, in meters to the side for each one down.
@export var flare := 0.0:
	set(value):
		flare = value
		request_update()
## Nothing is above this, to leave room for a hat, which is higher in the front.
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
	for i in count:
		# The waves go together, or they would look like a net.
		var phase := random.randf() * (TAU if is_curly else MAX_WAVE_DELAY)
		var longer := random.randf_range(-uneven, uneven)
		var path := _bend(get_path_of(i, longer), phase)
		_add_lock(path, vertices, normals, uvs, indices)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays


## The middle of the lock [param i], from the top to the end, before the waves.
func get_path_of(i: int, longer := 0.0) -> PackedVector3Array:
	var place := (i + 0.5) / count
	# All around the head at the top, and only outside the face at the end.
	var from := deg_to_rad(part) + TAU * place
	var to := deg_to_rad(face) + (TAU - 2.0 * deg_to_rad(face)) * place
	# 0 next to the face, 1 in the back.
	var backness := sin(PI * place)
	var end := lerpf(side_end, back_end, backness) + longer
	var end_angle := acos(clampf(end / head_radius, 0.0, 1.0))
	var on_head := head_radius * (end_angle - START_ANGLE)
	var length := on_head + maxf(-end, 0.0)
	var step := STRAIGHT_STEP if wave == 0.0 else wave_length * WAVE_STEP
	var points := PackedVector3Array()
	var steps := ceili(length / step)
	for k in steps + 1:
		var gone := length * k / steps
		var angle := START_ANGLE + minf(gone, on_head) / head_radius
		var around := lerpf(from, to, 1.0 - pow(1.0 - minf(angle / (PI / 2.0), 1.0), sweep))
		var below := maxf(gone - on_head, 0.0)
		var radius := head_radius + RELIEF * (i % 2) + lift * maxf(cos(angle), 0.0)
		var side := sin(angle) * radius + below * flare
		var point := Vector3(sin(around) * side, cos(angle) * radius - below, -cos(around) * side)
		if point.y <= highest - point.z * HAT_SLOPE:
			points.append(point)
	return points


## Gives the waves or the curls to a lock. They grow from the top.
func _bend(path: PackedVector3Array, phase: float) -> PackedVector3Array:
	if wave == 0.0 or path.size() < 2:
		return path
	var bent := PackedVector3Array()
	var gone := 0.0
	for k in path.size():
		if k > 0:
			gone += path[k].distance_to(path[k - 1])
		var frame := _get_frame(path, k)
		var turn := phase + TAU * gone / wave_length
		var size := wave * smoothstep(0.0, 0.25, gone)
		var out := cos(turn) if is_curly else cos(turn * 2.0) * 0.25
		bent.append(path[k] + frame.x * sin(turn) * size + frame.y * out * size)
	return bent


## The side of the lock in the X, the way out of the head in the Y, and the way down in the Z.
func _get_frame(path: PackedVector3Array, k: int) -> Basis:
	var down := (path[mini(k + 1, path.size() - 1)] - path[maxi(k - 1, 0)]).normalized()
	var out := path[k] if path[k].y > 0.0 else Vector3(path[k].x, 0.0, path[k].z)
	var side := out.cross(down).normalized()
	return Basis(side, down.cross(side).normalized(), down)


func _add_lock(
	path: PackedVector3Array,
	vertices: PackedVector3Array,
	normals: PackedVector3Array,
	uvs: PackedVector2Array,
	indices: PackedInt32Array
) -> void:
	if path.size() < 2:
		return
	var first := vertices.size()
	var last := path.size() - 1
	for k in path.size():
		var frame := _get_frame(path, k)
		var place := float(k) / last
		var size := lerpf(1.0, end_size, smoothstep(1.0 - THIN_END, 1.0, place))
		size *= lerpf(0.5, 1.0, minf(place / ROUND_START, 1.0))
		for s in SIDES:
			var turn := TAU * s / SIDES
			var section := Vector2(cos(turn), sin(turn))
			var spot := section * lock_size * size
			vertices.append(path[k] + frame.x * spot.x + frame.y * spot.y)
			var normal := section / lock_size
			normals.append((frame.x * normal.x + frame.y * normal.y).normalized())
			uvs.append(Vector2(float(s) / SIDES, place))
	for k in last:
		for s in SIDES:
			var a := first + k * SIDES + s
			var b := first + k * SIDES + (s + 1) % SIDES
			indices.append_array([b, a, a + SIDES, b, a + SIDES, b + SIDES])
	# The round tips close the lock.
	for end: int in [0, last]:
		var down := _get_frame(path, end).z * (-1.0 if end == 0 else 1.0)
		var tip := vertices.size()
		vertices.append(path[end] + down * lock_size.y * (0.5 if end == 0 else end_size))
		normals.append(down)
		uvs.append(Vector2(0.5, float(end) / last))
		for s in SIDES:
			var a := first + end * SIDES + s
			var b := first + end * SIDES + (s + 1) % SIDES
			indices.append_array([a, b, tip] if end == 0 else [b, a, tip])
