@tool
class_name DomeMesh
extends PrimitiveMesh
## The top of a hollow ball, with a round edge: what covers a head, like hair or a hat. The
## ball is around the origin, and the top is in the +Y.

## In how many strips the round edge is cut.
const EDGE_STRIPS := 6

## The outside radius.
@export var radius := 0.36:
	set(value):
		radius = value
		request_update()
@export var thickness := 0.04:
	set(value):
		thickness = value
		request_update()
## How far down it goes, in degrees from the top: 90 is half of the ball.
@export_range(1.0, 170.0) var angle := 90.0:
	set(value):
		angle = value
		request_update()
## How many ribs go down the sides, like in a knitted hat, and how far out each one goes, as
## a part of the radius. Each rib needs at least 4 of the sides to look round.
@export_range(0, 48) var ribs := 0:
	set(value):
		ribs = value
		request_update()
@export_range(0.0, 0.1) var rib_depth := 0.015:
	set(value):
		rib_depth = value
		request_update()
@export_range(8, 192) var sides := 40:
	set(value):
		sides = value
		request_update()
## In how many strips the way from the top to the edge is cut.
@export_range(2, 48) var strips := 14:
	set(value):
		strips = value
		request_update()


func _create_mesh_array() -> Array:
	# The outline from the top to the inside of the edge, which then goes around the Y.
	var outline := PackedVector2Array()
	var directions := PackedVector2Array()
	var end := deg_to_rad(angle)
	for i in strips + 1:
		var direction := _get_direction(end * i / strips)
		outline.append(direction * radius)
		directions.append(direction)
	var middle := _get_direction(end) * (radius - thickness / 2.0)
	for i in range(1, EDGE_STRIPS + 1):
		var direction := _get_direction(end + PI * i / EDGE_STRIPS)
		outline.append(middle + direction * thickness / 2.0)
		directions.append(direction)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for row in outline.size():
		for column in sides + 1:
			var turn := TAU * column / sides
			var around := Vector3(sin(turn), 0.0, cos(turn))
			var out := 1.0 + rib_depth * cos(ribs * turn) if ribs > 0 else 1.0
			vertices.append(around * outline[row].x * out + Vector3.UP * outline[row].y)
			var normal := around * directions[row].x + Vector3.UP * directions[row].y
			var along := Vector3(cos(turn), 0.0, -sin(turn))
			# The side of a rib leans along the circle.
			normal += along * directions[row].x * rib_depth * ribs * sin(ribs * turn)
			normals.append(normal.normalized())
			uvs.append(Vector2(float(column) / sides, float(row) / (outline.size() - 1)))
	var count := sides + 1
	for row in outline.size() - 1:
		for column in sides:
			var at := row * count + column
			indices.append_array([at, at + 1, at + count])
			indices.append_array([at + 1, at + count + 1, at + count])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays


## How far to the side and up it points, at this angle from the top.
func _get_direction(from_top: float) -> Vector2:
	return Vector2(sin(from_top), cos(from_top))
