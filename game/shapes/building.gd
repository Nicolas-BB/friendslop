@tool
class_name Building
extends StaticBody3D
## A whole building to walk into: walls with doors and open windows, floors, and stairs up to
## the roof. The origin is in the middle of the ground, and the front is +z. Everything of one
## material is a single mesh, so a street full of them is still quick to draw.

const WALL := 0.25
const SLAB := 0.25
## The paint on the ground inside, which nobody trips over.
const PAINT := 0.03
const PILLAR := 0.4
const DOOR := Vector2(1.6, 2.3)
const WINDOW_WIDTH := 1.3
const WINDOW_BOTTOM := 0.9
const WINDOW_TOP := 2.1
## The space that each window takes along the wall.
const WINDOW_GAP := 3.0
const PARAPET := 0.45
const STAIR_WIDTH := 1.4
const STAIR_LENGTH := 4.2
## Between the top of the stairs and the back wall, to turn around.
const LANDING := 1.4

## Width, height of each floor and depth, in meters. The stairs need a depth of 7.5.
@export var size := Vector3(10.0, 3.0, 9.0)
@export var floors := 1
## Which sides have a door on the ground: "front", "back", "left" (-x) and "right" (+x).
@export var doors: PackedStringArray = ["front"]
## Without it there is no way up to the roof from inside.
@export var has_roof_stairs := true
## Only the pillars and the floors, like a building that is not finished.
@export var is_bare := false
@export var wall_material: Material
@export var floor_material: Material
@export var roof_material: Material

var _tools: Dictionary[Material, SurfaceTool] = {}


func _ready() -> void:
	_add_box(Vector3(size.x, PAINT, size.z), Vector3.UP * PAINT / 2.0, floor_material, false)
	for level in floors:
		var ground := size.y * level
		if is_bare:
			_add_pillars(ground)
		else:
			_add_walls(level)
		var is_last := level == floors - 1
		var has_stairs := has_roof_stairs or not is_last
		_add_slab(level, roof_material if is_last else floor_material, has_stairs)
		if has_stairs:
			_add_stairs(level)
	if not is_bare:
		_add_parapet()
	for material in _tools:
		var mesh := MeshInstance3D.new()
		mesh.mesh = _tools[material].commit()
		mesh.material_override = material
		add_child(mesh)
	_tools.clear()


## The stairs change sides on every floor, or they would be one under the other.
func _get_stair_side(level: int) -> float:
	return -1.0 if level % 2 == 0 else 1.0


func _get_stair_hole(level: int) -> Rect2:
	var x := _get_stair_side(level) * (size.x / 2.0 - WALL - STAIR_WIDTH / 2.0)
	var z := -size.z / 2.0 + WALL + LANDING
	return Rect2(x - STAIR_WIDTH / 2.0, z, STAIR_WIDTH, STAIR_LENGTH)


func _add_stairs(level: int) -> void:
	var hole := _get_stair_hole(level)
	var stairs := Stairs.new()
	stairs.size = Vector3(STAIR_WIDTH, size.y, STAIR_LENGTH)
	stairs.tread = floor_material
	stairs.body = wall_material
	stairs.position = Vector3(hole.get_center().x, size.y * level, hole.end.y)
	add_child(stairs)


## The ceiling of a floor, with a hole for the stairs.
func _add_slab(level: int, material: Material, has_hole: bool) -> void:
	var y := size.y * (level + 1) - SLAB / 2.0
	var whole := Rect2(-size.x / 2.0, -size.z / 2.0, size.x, size.z)
	if not has_hole:
		_add_plate(whole, y, material)
		return
	var hole := _get_stair_hole(level)
	_add_plate(
		Rect2(whole.position, Vector2(size.x, hole.position.y - whole.position.y)), y, material
	)
	_add_plate(Rect2(whole.position.x, hole.end.y, size.x, whole.end.y - hole.end.y), y, material)
	var left := hole.position.x - whole.position.x
	_add_plate(Rect2(whole.position.x, hole.position.y, left, hole.size.y), y, material)
	var right := whole.end.x - hole.end.x
	_add_plate(Rect2(hole.end.x, hole.position.y, right, hole.size.y), y, material)


func _add_plate(area: Rect2, y: float, material: Material) -> void:
	var middle := area.get_center()
	_add_box(Vector3(area.size.x, SLAB, area.size.y), Vector3(middle.x, y, middle.y), material)


func _add_pillars(ground: float) -> void:
	var height := size.y - SLAB
	for x: float in [-1.0, 0.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var at := Vector3(x * (size.x - PILLAR), 0.0, z * (size.z - PILLAR)) / 2.0
			at.y = ground + height / 2.0
			_add_box(Vector3(PILLAR, height, PILLAR), at, wall_material)


func _add_walls(level: int) -> void:
	var sides: Array[String] = ["front", "right", "back", "left"]
	for i in sides.size():
		var is_across := i % 2 == 0
		var length := size.x if is_across else size.z - WALL * 2.0
		var out := (size.z if is_across else size.x) / 2.0 - WALL / 2.0
		var turn := Basis(Vector3.UP, i * PI / 2.0)
		var place := Transform3D(turn, turn * Vector3(0.0, size.y * level, out))
		_add_wall(place, length, level == 0 and sides[i] in doors)


## A wall along the x of [param place], made of the pieces around its holes.
func _add_wall(place: Transform3D, length: float, has_door: bool) -> void:
	var height := size.y - SLAB
	var count := maxi(floori(length / WINDOW_GAP), 1)
	var gap := length / count
	var from := -length / 2.0
	for i in count:
		var middle := -length / 2.0 + gap * (i + 0.5)
		# With an even number of windows, the door takes the place of the one right after the middle.
		var is_door := has_door and i == floori(count / 2.0)
		var half := (DOOR.x if is_door else WINDOW_WIDTH) / 2.0
		_add_wall_piece(place, from, middle - half, 0.0, height)
		if not is_door:
			_add_wall_piece(place, middle - half, middle + half, 0.0, WINDOW_BOTTOM)
		var top := DOOR.y if is_door else WINDOW_TOP
		_add_wall_piece(place, middle - half, middle + half, top, height)
		from = middle + half
	_add_wall_piece(place, from, length / 2.0, 0.0, height)


func _add_wall_piece(place: Transform3D, from: float, to: float, bottom: float, top: float) -> void:
	var at := place * Vector3((from + to) / 2.0, (bottom + top) / 2.0, 0.0)
	var piece := (place.basis * Vector3(to - from, top - bottom, WALL)).abs()
	_add_box(piece, at, wall_material)


func _add_parapet() -> void:
	var y := size.y * floors + PARAPET / 2.0
	for side: float in [-1.0, 1.0]:
		var z := side * (size.z - WALL) / 2.0
		_add_box(Vector3(size.x, PARAPET, WALL), Vector3(0.0, y, z), wall_material)
		var x := side * (size.x - WALL) / 2.0
		_add_box(Vector3(WALL, PARAPET, size.z - WALL * 2.0), Vector3(x, y, 0.0), wall_material)


func _add_box(box_size: Vector3, at: Vector3, material: Material, is_solid := true) -> void:
	if box_size.x < 0.01 or box_size.y < 0.01 or box_size.z < 0.01:
		return
	if not _tools.has(material):
		_tools[material] = SurfaceTool.new()
		_tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
	var box := BoxMesh.new()
	box.size = box_size
	_tools[material].append_from(box, 0, Transform3D(Basis.IDENTITY, at))
	if is_solid:
		var shape := BoxShape3D.new()
		shape.size = box_size
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.position = at
		add_child(collision)
