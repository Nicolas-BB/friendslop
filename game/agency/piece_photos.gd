class_name PiecePhotos
extends SubViewport
## The pictures of every piece of one kind, for the cards of the [WardrobeScreen] (TP4-A). The
## pieces stand side by side in a grid, each in its cell, and one render takes all of them, so
## a new piece gets its picture with no file to make. They have the color that the player chose.

## In pixels, enough for the biggest card in full screen.
const CELL := 160
const COLUMNS := 5
## From above and from the side, to show the volume.
const TILT := deg_to_rad(12.0)
const TURN := deg_to_rad(-28.0)
## The bags hide their straps when seen from behind.
const BACK_TURN := deg_to_rad(-10.0)
## How much of the cell the piece takes.
const FILL := 0.92
## To measure a piece, one in each of these points of the meshes is enough.
const POINT_STEP := 5
## A head always has the same size, with room for the long hairs. In cells for each meter.
const HEAD_SCALE := 0.98
const HEAD_CENTER := Vector3(0.0, 1.2, 0.0)
const DEPTH := 10.0

var _kind: StringName
var _color_choice: StringName
var _outfit: Outfit
## One for each piece, or null where there is nothing to show.
var _dolls: Array[Node3D] = []


func _init(kind: StringName, color_choice: StringName, outfit: Outfit) -> void:
	_kind = kind
	_color_choice = color_choice
	_outfit = outfit
	var rows := ceili(float(Outfit.count(kind)) / COLUMNS)
	size = Vector2i(COLUMNS, rows) * CELL
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_4X
	# The faces would blink.
	process_mode = Node.PROCESS_MODE_DISABLED
	_add_camera(rows)


func _ready() -> void:
	for i in Outfit.count(_kind):
		_dolls.append(_make_doll(i))
	render_target_update_mode = SubViewport.UPDATE_ONCE


## Null for the option to wear none, except in the hairs, where it is a head with no hair.
func get_photo(piece: int) -> Texture2D:
	if _dolls[piece] == null:
		return null
	var photo := AtlasTexture.new()
	photo.atlas = get_texture()
	photo.region = Rect2(_get_cell(piece) * CELL, Vector2.ONE * CELL)
	return photo


## Takes the pictures again if [param outfit] has another color for these pieces.
func show_colors(outfit: Outfit) -> void:
	var is_same_skin := _outfit.skin == outfit.skin or _kind != &"hair"
	if is_same_skin and _outfit.get(_color_choice) == outfit.get(_color_choice):
		return
	_outfit = outfit
	for doll in _dolls:
		if doll != null:
			Outfit.paint_piece(doll, Outfit.PALETTES[_color_choice][outfit.get(_color_choice)])
			outfit.paint(doll)
	render_target_update_mode = SubViewport.UPDATE_ONCE


static func _get_cell(piece: int) -> Vector2:
	return Vector2(piece % COLUMNS, floori(float(piece) / COLUMNS))


func _add_camera(rows: int) -> void:
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = rows
	camera.position = Vector3(COLUMNS / 2.0, -rows / 2.0, DEPTH)
	camera.far = DEPTH * 2.0
	var environment := Environment.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.86, 0.88, 1.0)
	environment.ambient_light_energy = 0.7
	camera.environment = environment
	add_child(camera)
	var lamp := DirectionalLight3D.new()
	lamp.rotation = Vector3(deg_to_rad(-40.0), deg_to_rad(-30.0), 0.0)
	lamp.light_color = Color(1.0, 0.95, 0.88)
	lamp.light_energy = 0.9
	lamp.light_specular = 0.4
	add_child(lamp)


## A body that wears only this piece, with everything else hidden, in the middle of its cell.
func _make_doll(piece: int) -> Node3D:
	if _kind != &"hair" and Outfit.PIECES[_kind][piece] == null:
		return null
	var looks := Outfit.new(_outfit.color, _outfit.skin).change(_kind, piece)
	looks = looks.change(_color_choice, _outfit.get(_color_choice))
	var doll := Doll.make()
	var place := Node3D.new()
	var cell := _get_cell(piece)
	place.position = Vector3(cell.x + 0.5, -cell.y - 0.5, 0.0)
	# The body looks to the back, and the bags are on its back.
	var turn := BACK_TURN if _kind == &"back" else TURN + PI
	doll.basis = Basis(Vector3.RIGHT, TILT) * Basis(Vector3.UP, turn)
	place.add_child(doll)
	add_child(place)
	looks.dress(doll)
	var shown := _get_shown(doll, Outfit.PIECES[_kind][piece])
	for mesh: MeshInstance3D in doll.find_children("*", "MeshInstance3D", true, false):
		mesh.visible = mesh in shown
	if _kind == &"hair":
		_center(place, doll, doll.basis * HEAD_CENTER, HEAD_SCALE)
	else:
		var bounds := _get_bounds(place, shown)
		_center(place, doll, bounds.get_center(), FILL / maxf(bounds.size.x, bounds.size.y))
	return doll


func _center(place: Node3D, doll: Node3D, center: Vector3, new_scale: float) -> void:
	doll.position = -center
	place.scale = Vector3.ONE * new_scale


## The meshes of the piece, which may be in more than one part of the body.
func _get_shown(doll: Node3D, scene: PackedScene) -> Array[Node]:
	var roots: Array[Node] = []
	match _kind:
		&"hair":
			roots = [doll.get_node(Outfit.HEAD)]
		&"shoes":
			roots = [doll.get_node(Outfit.FEET[0])]
		&"bottom":
			roots = [doll.get_node(Outfit.WORN)]
			for leg in Outfit.LEGS:
				roots.append(doll.get_node(leg + "/" + Outfit.WORN))
		_:
			for place: String in [Outfit.HEAD, Outfit.TORSO]:
				for worn in doll.get_node(place + "/" + Outfit.WORN).get_children():
					if worn.scene_file_path == scene.resource_path:
						roots.append(worn)
			if _kind == &"top":
				for arm in Outfit.ARMS:
					roots.append(doll.get_node(arm + "/" + Outfit.WORN))
	var shown: Array[Node] = []
	for root in roots:
		shown.append_array(root.find_children("*", "MeshInstance3D", true, false))
	if _kind == &"hair":
		return shown
	# A shirt has the arms of who wears it.
	return shown.filter(func(mesh: Node) -> bool: return str(mesh.name) not in Outfit.SKIN_MESHES)


## Around the points of the meshes. The boxes that Godot has for each mesh get too big when they
## turn, and the pictures would be small.
func _get_bounds(place: Node3D, meshes: Array[Node]) -> AABB:
	var to_place := place.global_transform.affine_inverse()
	var low := Vector3.INF
	var high := -Vector3.INF
	for mesh: MeshInstance3D in meshes:
		var to_mesh := to_place * mesh.global_transform
		for surface in mesh.mesh.get_surface_count():
			var arrays := mesh.mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = to_mesh * arrays[Mesh.ARRAY_VERTEX]
			for i in range(0, points.size(), POINT_STEP):
				low = low.min(points[i])
				high = high.max(points[i])
	return AABB(low, high - low)
