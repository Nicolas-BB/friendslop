class_name Car
extends StaticBody3D
## The car of the agency, which takes everyone to the mission and back (L5). [CarSync] knows
## who is in it. Its front is +Z.

const GROUP := &"car"
## Where each player gets out after a trip, in a row along the car.
const ARRIVAL_SPOTS: Array[Vector3] = [
	Vector3(1.6, 0.0, 0.6), Vector3(1.6, 0.0, -0.6), Vector3(1.6, 0.0, 1.8), Vector3(1.6, 0.0, -1.8)
]

@export var destination := Travel.Place.NEIGHBORHOOD
## The side where the players get out, looking away from the car: 1 is its left and -1 its right.
@export var arrival_side := 1.0

## What who is in the car sees.
@onready var camera: Camera3D = $Camera


## The car of [param room]. The tests have more than one room.
static func find_in(room: Node) -> Car:
	for car: Car in room.get_tree().get_nodes_in_group(GROUP):
		if room.is_ancestor_of(car):
			return car
	return null


func get_arrival_spot(index: int) -> Vector3:
	return to_global(ARRIVAL_SPOTS[index] * Vector3(arrival_side, 1.0, 1.0))


func get_arrival_turn() -> float:
	var away := global_basis.x * arrival_side
	return atan2(-away.x, -away.z)
