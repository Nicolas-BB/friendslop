@tool
class_name LeafyPlant
extends StaticBody3D
## A big plant in a pot, which stands still. All the leaves are a single mesh. Each
## [member variety] is a little different, and always the same on every PC.

const LEAF_STEPS := 8
## Up to where the leaf is only a stem, from 0 to 1.
const STEM := 0.28
const STEM_WIDTH := 0.012
const LIGHT_GREEN := Color(0.36, 0.7, 0.28)
const DARK_GREEN := Color(0.2, 0.52, 0.25)

## Of the leaves, above the pot, in meters.
@export var height := 0.9
@export var leaf_count := 15
@export var pot_radius := 0.24
@export var pot_height := 0.42
@export var variety := 1
@export var pot_material: Material
@export var leaf_material: Material


func _ready() -> void:
	var pot := CylinderMesh.new()
	pot.top_radius = pot_radius
	pot.bottom_radius = pot_radius * 0.76
	pot.height = pot_height
	pot.radial_segments = 28
	pot.rings = 1
	_add_mesh(pot, Vector3.UP * pot_height / 2.0, pot_material)
	_add_mesh(_make_leaves(), Vector3.UP * (pot_height - 0.02), leaf_material)
	var shape := CylinderShape3D.new()
	shape.radius = pot_radius
	shape.height = pot_height + height * 0.5
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = shape.height / 2.0
	add_child(collision)


func _add_mesh(mesh: Mesh, at: Vector3, material: Material) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	add_child(instance)


func _make_leaves() -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = variety
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# The soil, which is only seen between the leaves.
	for i in 12:
		tool.set_color(Color(0.28, 0.19, 0.16))
		tool.add_vertex(Vector3.ZERO)
		tool.add_vertex(Vector3(0.0, 0.0, pot_radius * 0.9).rotated(Vector3.UP, TAU * i / 12.0))
		tool.add_vertex(
			Vector3(0.0, 0.0, pot_radius * 0.9).rotated(Vector3.UP, TAU * (i + 1) / 12.0)
		)
	for i in leaf_count:
		# The first ones are in the middle and stand up; the last ones are low and lean out.
		var lean := (i + 0.5) / leaf_count
		var angle := i * 2.4 + random.randf_range(-0.25, 0.25)
		var length := height * random.randf_range(0.85, 1.05) * lerpf(1.0, 0.8, lean)
		_add_leaf(tool, angle, lean, length, LIGHT_GREEN.lerp(DARK_GREEN, random.randf()))
	tool.generate_normals()
	return tool.commit()


## A strip that bends out, with the two halves a little closed, like an open book.
func _add_leaf(tool: SurfaceTool, angle: float, lean: float, length: float, color: Color) -> void:
	var points: Array[Vector3] = []
	var edges: Array[Vector3] = []
	var at := Vector3.ZERO
	for i in LEAF_STEPS + 1:
		var t := i / float(LEAF_STEPS)
		var bend := lerpf(0.12, 0.75, lean) + t * t * lerpf(0.5, 1.25, lean)
		points.append(at)
		var blade := clampf((t - STEM) / (1.0 - STEM), 0.0, 1.0)
		var width := STEM_WIDTH + length * 0.17 * sin(PI * pow(blade, 0.75))
		if i == LEAF_STEPS:
			width = 0.0
		edges.append(Vector3(width, width * 0.35, 0.0))
		at += Vector3(0.0, cos(bend), sin(bend)) * length / LEAF_STEPS
	for i in LEAF_STEPS:
		for side: float in [-1.0, 1.0]:
			var out := Vector3(side, 1.0, 1.0)
			var quad: Array[Vector3] = [
				points[i],
				points[i] + edges[i] * out,
				points[i + 1] + edges[i + 1] * out,
				points[i + 1]
			]
			# Both halves face up.
			var order := [0, 1, 2, 0, 2, 3] if side < 0.0 else [0, 2, 1, 0, 3, 2]
			for corner: int in order:
				tool.set_color(color)
				tool.add_vertex(quad[corner].rotated(Vector3.UP, angle))
