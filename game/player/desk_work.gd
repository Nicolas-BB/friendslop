class_name DeskWork
extends Node
## Takes the player of this PC to the front of the desk while the [EditingScreen] is open
## (MT2-A). There, the body types without stopping (MT1-A), and [BodySway] moves the arms.
##
## Each player gets a place of their own along the desk. Whoever finds no place, or cannot get
## there, uses the computer from where they are, with the arms down.

## In m/s, slower than what scares the others in a bump.
const WALK_SPEED := 3.0
## How fast the player slows down close to the place, in m/s for each meter.
const ARRIVE_RATE := 8.0
## In radians per second.
const TURN_SPEED := 6.0
## Looking at the monitor.
const LOOK_PITCH := -0.1
## This close to the place, in meters, the hands reach the desk.
const ARRIVED_DISTANCE := 0.15
## Someone closer than this to a place already has it.
const TAKEN_DISTANCE := 0.5

var _has_arrived := false

@onready var _player: Player = owner
@onready var _screen: EditingScreen = owner.get_node("EditingScreen")


func is_typing() -> bool:
	return _has_arrived and _screen.mode == EditingScreen.Mode.EDITING


## Turns the player to the monitor and tells which way to walk, in m/s.
func step(delta: float) -> Vector3:
	_has_arrived = false
	var computer := _screen.get_computer_in_use()
	if computer == null or not _player.is_standing():
		return Vector3.ZERO
	var place := _find_place(computer)
	if not place.is_finite():
		return Vector3.ZERO
	var look := _player.look_rotation
	look.x = move_toward(look.x, LOOK_PITCH, TURN_SPEED * delta)
	look.y = rotate_toward(look.y, computer.global_rotation.y, TURN_SPEED * delta)
	_player.look_rotation = look
	var missing := _get_missing(place)
	_has_arrived = missing.length() < ARRIVED_DISTANCE
	return (missing * ARRIVE_RATE).limit_length(WALK_SPEED)


## The first place that nobody else is closer to, or infinite when there is none.
func _find_place(computer: EditingComputer) -> Vector3:
	for spot in EditingComputer.PLACES:
		var place := computer.to_global(spot)
		if not _is_taken(place):
			return place
	return Vector3.INF


func _is_taken(place: Vector3) -> bool:
	var own_distance := _get_missing(place).length()
	for other in _player.others:
		var distance := other.global_position.distance_to(place)
		if other.is_standing() and distance < TAKEN_DISTANCE and distance < own_distance:
			return true
	return false


func _get_missing(place: Vector3) -> Vector3:
	var missing := place - _player.global_position
	missing.y = 0.0
	return missing
