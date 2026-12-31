@tool
class_name Railing
extends StaticBody3D
## A guard rail that goes from the origin along x, climbing if it follows a staircase.
## The space between the bars is solid, so nothing small falls through.

const HEIGHT := 0.95
const HANDRAIL_RADIUS := 0.045
const BAR_RADIUS := 0.02
const POST_RADIUS := 0.03
const BAR_COUNT := 3
const MAX_POST_GAP := 1.2
const DEPTH := 0.08

@export var length := 2.0
## How much higher the end is than the origin.
@export var climb := 0.0
@export var material: Material


func _ready() -> void:
	var slope := Vector3(length, climb, 0.0)
	var gaps := maxi(ceili(length / MAX_POST_GAP), 1)
	for i in gaps + 1:
		var foot := slope * (i / float(gaps))
		_add_rod(foot, foot + Vector3.UP * HEIGHT, POST_RADIUS)
	for i in BAR_COUNT:
		var up := Vector3.UP * HEIGHT * (i + 1) / float(BAR_COUNT + 1)
		_add_rod(up, slope + up, BAR_RADIUS)
	_add_rod(Vector3.UP * HEIGHT, slope + Vector3.UP * HEIGHT, HANDRAIL_RADIUS)
	_add_shape(slope)


func _add_rod(from: Vector3, to: Vector3, radius: float) -> void:
	var rod := CapsuleMesh.new()
	rod.radius = radius
	rod.height = from.distance_to(to) + radius * 2.0
	rod.radial_segments = 10
	rod.rings = 2
	rod.material = material
	var mesh := MeshInstance3D.new()
	mesh.mesh = rod
	mesh.position = (from + to) / 2.0
	mesh.basis = Basis(Quaternion(Vector3.UP, from.direction_to(to)))
	add_child(mesh)


func _add_shape(slope: Vector3) -> void:
	var points := PackedVector3Array()
	for foot: Vector3 in [Vector3.ZERO, slope]:
		for up: float in [0.0, HEIGHT]:
			for side: float in [-0.5, 0.5]:
				points.append(foot + Vector3(0.0, up, side * DEPTH))
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	var collision := CollisionShape3D.new()
	collision.shape = shape
	add_child(collision)
