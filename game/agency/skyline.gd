@tool
class_name Skyline
extends Node3D
## The city around a place, only to be seen from far away. It is always the same, and
## everything of one kind is a single mesh, so it costs almost nothing to draw.

const SEED := 7
const BUILDING_COUNT := 56
const NEAR_COLOR := Color(0.6, 0.5, 0.72)
## What is far away fades into the color of the sky.
const FAR_COLOR := Color(0.88, 0.68, 0.72)
## How dark each side is: +x, -x, +z and -z. The sun comes from -x and +z.
const SIDE_LIGHTS: Array[float] = [0.8, 1.08, 1.0, 0.74]
## One window every so many meters.
const WINDOW_SIZE := 3.0

@export var building_material: Material
@export var tree_material: Material
## The nearest and the farthest from the middle, in meters. A bigger place pushes them away.
@export var building_range := Vector2(60.0, 120.0)
@export var tree_range := Vector2(22.0, 38.0)
@export var tree_count := 90


func _ready() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = SEED
	_add_mesh(_make_buildings(random), building_material)
	_add_mesh(_make_trees(random), tree_material)


func _make_buildings(random: RandomNumberGenerator) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in BUILDING_COUNT:
		var angle := TAU * (i + random.randf_range(-0.3, 0.3)) / BUILDING_COUNT
		var distance := random.randf_range(building_range.x, building_range.y)
		var at := Vector3(cos(angle), 0.0, sin(angle)) * distance
		var size := Vector3(
			random.randi_range(3, 5), random.randi_range(4, 10), random.randi_range(3, 5)
		)
		var fade := inverse_lerp(building_range.x, building_range.y, distance)
		_add_building(tool, at, size * WINDOW_SIZE, NEAR_COLOR.lerp(FAR_COLOR, fade))
	return tool.commit()


func _add_building(tool: SurfaceTool, at: Vector3, size: Vector3, color: Color) -> void:
	var half := size / 2.0
	var normals: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]
	for i in normals.size():
		var normal := normals[i]
		var along := Vector3.UP.cross(normal)
		var width := absf(along.dot(size))
		var middle := at + normal * absf(normal.dot(half))
		var from := middle - along * width / 2.0
		var to := middle + along * width / 2.0
		var up := Vector3.UP * size.y
		var across := width / WINDOW_SIZE
		var high := size.y / WINDOW_SIZE
		var corners: Array[Vector3] = [from, from + up, to + up, to]
		var uvs: Array[Vector2] = [
			Vector2.ZERO, Vector2(0.0, high), Vector2(across, high), Vector2(across, 0.0)
		]
		var side_color := color * SIDE_LIGHTS[i]
		side_color.a = 1.0
		for corner: int in [0, 1, 2, 0, 2, 3]:
			tool.set_color(side_color)
			tool.set_uv(uvs[corner])
			tool.add_vertex(corners[corner])


func _make_trees(random: RandomNumberGenerator) -> ArrayMesh:
	var ball := SphereMesh.new()
	ball.radial_segments = 14
	ball.rings = 7
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in tree_count:
		var angle := TAU * i / tree_count
		var distance := random.randf_range(tree_range.x, tree_range.y)
		var width := random.randf_range(3.0, 5.5)
		var at := Vector3(cos(angle) * distance, width * 0.25, sin(angle) * distance)
		tool.append_from(ball, 0, Transform3D(Basis.from_scale(Vector3.ONE * width), at))
	return tool.commit()


func _add_mesh(mesh: ArrayMesh, material: Material) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
