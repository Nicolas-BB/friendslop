extends Node
## Takes the picture behind the loading screen (TC1-A) and saves it in game/menu. Run it again
## when the car or the dolls change, and import the project after it:
## <godot> --path . res://tools/loading_picture.tscn

const PICTURE := "res://game/menu/loading_picture.png"
const CAR := "res://game/agency/car.tscn"
const LOBBY := "res://game/agency/lobby.tscn"
const CONE := "res://game/props/traffic_cone.tscn"
const LETTERS := "res://game/agency/logo_letters.svg"
const LEAF := "res://game/agency/furniture/leaf.tres"
const GREEN := Color(0.05, 0.85, 0.52)
const SIZE := Vector2i(1920, 1080)

var _world: Node3D


func _ready() -> void:
	var view := SubViewport.new()
	view.size = SIZE
	view.msaa_3d = Viewport.MSAA_8X
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	_world = Node3D.new()
	view.add_child(_world)
	_add_light()
	_add_street()
	_add_agency()
	_add_car()
	var camera := Camera3D.new()
	camera.fov = 34.0
	_world.add_child(camera)
	camera.look_at_from_position(Vector3(-0.6, 1.25, 8.2), Vector3(-0.35, 1.35, 0.0))
	camera.make_current()
	for i in 20:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png(ProjectSettings.globalize_path(PICTURE))
	get_tree().quit()


func _add_light() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.2, 0.17, 0.5)
	sky_material.sky_horizon_color = Color(0.98, 0.52, 0.55)
	sky_material.sky_curve = 0.22
	sky_material.ground_horizon_color = sky_material.sky_horizon_color
	sky_material.ground_bottom_color = Color(0.2, 0.16, 0.28)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	environment.sky.sky_material = sky_material
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.68, 0.6, 0.9)
	environment.ambient_light_energy = 0.42
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var holder := WorldEnvironment.new()
	holder.environment = environment
	_world.add_child(holder)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28, 38, 0)
	sun.light_color = Color(1.0, 0.8, 0.68)
	sun.light_energy = 0.85
	sun.shadow_enabled = true
	_world.add_child(sun)
	# From behind, to cut the dolls out of the wall.
	_add_lamp(Vector3(3.6, 3.4, -2.2), Color(1.0, 0.5, 0.6), 2.2, 6.0)


func _add_street() -> void:
	var lobby: Node3D = (load(LOBBY) as PackedScene).instantiate()
	var city := lobby.get_node("City")
	lobby.remove_child(city)
	city.owner = null
	lobby.free()
	_world.add_child(city)
	# The city of the lobby is in the light of the afternoon.
	for mesh: MeshInstance3D in city.find_children("*", "MeshInstance3D", true, false):
		var material := mesh.get_active_material(0) as StandardMaterial3D
		if material != null:
			mesh.material_override = material.duplicate()
			mesh.material_override.albedo_color *= Color(0.4, 0.4, 0.52)
	_add_box(Vector3(60, 0.1, 40), Vector3(0, -0.05, -8), Color(0.2, 0.18, 0.25))
	_add_box(Vector3(12, 0.16, 2.6), Vector3(-5.2, 0.08, -3.6), Color(0.36, 0.33, 0.42))
	for i in 5:
		_add_box(
			Vector3(1.3, 0.02, 0.14), Vector3(-5.5 + i * 2.6, 0.01, 2.6), Color(0.8, 0.78, 0.8)
		)
	for place: Vector3 in [Vector3(-3.5, 0, 0.6), Vector3(-1.55, 0, -1.9)]:
		var cone: Node3D = (load(CONE) as PackedScene).instantiate()
		cone.set("freeze", true)
		_world.add_child(cone)
		cone.position = place


func _add_agency() -> void:
	var graphite := Color(0.17, 0.17, 0.22)
	_add_box(Vector3(9.4, 7, 1), Vector3(-5.6, 3.5, -5.5), graphite)
	_add_box(Vector3(3.6, 0.85, 1.1), Vector3(-1.75, 2.95, -4.65), Color(0.12, 0.12, 0.16))
	_add_box(Vector3(3.4, 0.07, 0.1), Vector3(-1.75, 2.5, -4.1), GREEN, true)
	# Behind the glass the lights are on.
	_add_box(Vector3(2.9, 2.2, 0.1), Vector3(-1.75, 1.26, -5.0), Color(1.0, 0.78, 0.5), true)
	for i in 4:
		_add_box(Vector3(0.1, 2.3, 0.14), Vector3(-3.2 + i * 0.967, 1.26, -4.95), graphite)
	_add_box(Vector3(3.0, 0.1, 0.14), Vector3(-1.75, 1.75, -4.95), graphite)
	for row in 2:
		for column in 4:
			var is_on := (row + column) % 3 == 0
			var color := Color(1.0, 0.8, 0.55) if is_on else Color(0.27, 0.27, 0.4)
			var at := Vector3(-7.4 + column * 1.75, 4.4 + row * 1.6, -4.98)
			_add_box(Vector3(1.2, 1.0, 0.06), at, color, is_on)
	var letters := Sprite3D.new()
	letters.texture = load(LETTERS)
	letters.pixel_size = 0.62 / letters.texture.get_height()
	letters.position = Vector3(-1.75, 2.97, -4.08)
	_world.add_child(letters)
	_add_lamp(Vector3(-1.75, 2.2, -3.4), GREEN, 1.2, 4.0)
	_add_lamp(Vector3(-1.75, 1.2, -3.8), Color(1.0, 0.75, 0.5), 1.0, 4.0)
	for x: float in [-3.75, 0.3]:
		var plant := LeafyPlant.new()
		plant.variety = 2 if x < 0.0 else 5
		plant.pot_material = _make_material(Color(0.75, 0.73, 0.78))
		plant.leaf_material = load(LEAF)
		plant.position = Vector3(x, 0.16, -4.1)
		_world.add_child(plant)


func _add_car() -> void:
	var car: Node3D = (load(CAR) as PackedScene).instantiate()
	_world.add_child(car)
	car.position = Vector3(1.25, 0, 0.7)
	car.rotation_degrees.y = -32
	for x: float in [-0.54, 0.54]:
		var beam := OmniLight3D.new()
		beam.position = Vector3(x, 0.62, 1.95)
		beam.light_color = Color(1.0, 0.92, 0.7)
		beam.light_energy = 1.3
		beam.omni_range = 1.8
		car.add_child(beam)
	# Two come out of the roof, one sits on the hood and one leans out of the window.
	var curly := Outfit.new(3, 2).change(&"hair", 2).change(&"hair_color", 1)
	curly = curly.change(&"top", 1)
	_add_doll(car, curly, Vector3(-0.22, 0.95, -0.35), 172, Vector3(0, 0, -150), Vector3(0, 0, 140))
	var headphones := Outfit.new(6, 1).change(&"hair", 5).change(&"hair_color", 2)
	headphones = headphones.change(&"hat", 5).change(&"hat_color", 8).change(&"top", 1)
	_add_doll(
		car, headphones, Vector3(0.5, 0.72, -0.3), 186, Vector3(0, 0, -125), Vector3(0, 0, 40)
	)
	var spiky := Outfit.new(1, 3).change(&"hair", 16).change(&"hair_color", 0)
	spiky = spiky.change(&"top", 17)
	var leaning := _add_doll(
		car, spiky, Vector3(0.28, 0.5, 0.2), 180, Vector3(0, 0, -110), Vector3(0, 0, 30)
	)
	leaning.basis = Basis(Vector3.BACK, deg_to_rad(-62)) * leaning.basis
	var cap := Outfit.new(9, 1).change(&"hat", 2).change(&"hat_color", 9)
	cap = cap.change(&"glasses", 2).change(&"glasses_color", 8).change(&"neck", 1)
	cap = cap.change(&"top", 9).change(&"bottom", 13)
	var sitting := _add_doll(
		car, cap, Vector3(-0.42, 0.6, 1.2), 176, Vector3(0, 0, -35), Vector3(0, 0, 140)
	)
	for leg: String in ["LeftLeg", "RightLeg"]:
		(sitting.get_node(leg) as Node3D).rotation_degrees.x = 82


func _add_doll(
	car: Node3D, outfit: Outfit, at: Vector3, turn: float, left: Vector3, right: Vector3
) -> Node3D:
	var doll := Doll.make()
	car.add_child(doll)
	doll.position = at
	doll.rotation_degrees.y = turn
	(doll.get_node("Torso/LeftArm") as Node3D).rotation_degrees = left
	(doll.get_node("Torso/RightArm") as Node3D).rotation_degrees = right
	outfit.dress(doll)
	(doll.get_node("Torso/HeadBall/Face") as Face).mood = Face.Mood.HAPPY
	return doll


func _add_lamp(at: Vector3, color: Color, energy: float, reach: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = reach
	_world.add_child(lamp)


func _add_box(size: Vector3, at: Vector3, color: Color, is_lit := false) -> void:
	var box := RoundedBoxMesh.new()
	box.size = size
	box.radius = minf(0.04, minf(size.x, minf(size.y, size.z)) * 0.3)
	var mesh := MeshInstance3D.new()
	mesh.mesh = box
	mesh.position = at
	mesh.material_override = _make_material(color)
	if is_lit:
		mesh.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_world.add_child(mesh)


func _make_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	return material
