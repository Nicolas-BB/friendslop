@tool
extends Node3D
## Puts the rods and the little players on the foosball table. For now nobody can play it.

const ROD_COUNT := 6
const PLAYERS_PER_ROD := 3
const LENGTH := 1.3
const DEPTH := 0.7
const ROD_HEIGHT := 0.86

@export var rod_material: Material
## The rods take turns between the two teams.
@export var team_materials: Array[Material] = []


func _ready() -> void:
	var rod := CylinderMesh.new()
	rod.top_radius = 0.012
	rod.bottom_radius = 0.012
	rod.height = DEPTH + 0.42
	rod.radial_segments = 8
	rod.rings = 1
	var grip := CylinderMesh.new()
	grip.top_radius = 0.026
	grip.bottom_radius = 0.026
	grip.height = 0.12
	grip.radial_segments = 12
	grip.rings = 1
	var doll := RoundedBoxMesh.new()
	doll.size = Vector3(0.045, 0.15, 0.055)
	doll.radius = 0.02
	for i in ROD_COUNT:
		var x := LENGTH * ((i + 0.5) / ROD_COUNT - 0.5) * 0.92
		var team := team_materials[i % 2]
		_add(rod, Vector3(x, ROD_HEIGHT, 0.0), rod_material, true)
		var side := 1.0 if i % 2 == 0 else -1.0
		_add(grip, Vector3(x, ROD_HEIGHT, side * rod.height / 2.0), team, true)
		for k in PLAYERS_PER_ROD:
			var z := DEPTH * ((k + 0.5) / PLAYERS_PER_ROD - 0.5)
			_add(doll, Vector3(x, ROD_HEIGHT - 0.03, z), team, false)


func _add(mesh: Mesh, at: Vector3, material: Material, is_lying: bool) -> void:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	if is_lying:
		instance.rotation.x = PI / 2.0
	add_child(instance)
