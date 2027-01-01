@tool
class_name StreetSign
extends StaticBody3D
## A post on a corner with the name of each place on a board that points to it (BA3-A).

const HEIGHT := 2.9
const BOARD := Vector3(1.9, 0.34, 0.06)
## Between one board and the next, from the top.
const STEP := 0.42
const TEXT_SIZE := 48
const PIXEL := 0.0046

## The names, and the way to each one in degrees: 0 is north (-z), 90 is east, 180 is south.
@export var places: Dictionary[String, float] = {}
@export var post_material: Material
@export var board_material: Material


func _ready() -> void:
	_add_box(self, Vector3(0.1, HEIGHT, 0.1), Vector3.UP * HEIGHT / 2.0, post_material)
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.16, HEIGHT, 0.16)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = HEIGHT / 2.0
	add_child(collision)
	var y := HEIGHT - BOARD.y / 2.0
	for place in places:
		var board := Node3D.new()
		# The boards come out of the post along +x.
		board.rotation.y = PI / 2.0 - deg_to_rad(places[place])
		board.position.y = y
		add_child(board)
		_add_box(board, BOARD, Vector3.RIGHT * BOARD.x / 2.0, board_material)
		for side: float in [0.0, PI]:
			var label := Label3D.new()
			label.text = place
			label.font_size = TEXT_SIZE
			label.pixel_size = PIXEL
			label.outline_size = 0
			label.rotation.y = side
			label.position = Vector3(BOARD.x / 2.0, 0.0, cos(side) * (BOARD.z / 2.0 + 0.01))
			board.add_child(label)
		y -= STEP


func _add_box(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> void:
	var box := BoxMesh.new()
	box.size = size
	var mesh := MeshInstance3D.new()
	mesh.mesh = box
	mesh.material_override = material
	mesh.position = at
	parent.add_child(mesh)
