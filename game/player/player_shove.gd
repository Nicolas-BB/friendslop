class_name PlayerShove
extends Node
## What happens to the player of this PC when someone else bumps into them (B1-A). Walking
## against them only pushes. Jumping on them, or throwing a fallen body at them, knocks
## them down (W2-A, W6).
##
## Each PC only moves its own player, so each one works out only its own half of a bump.

## The players touch when they are this close, in meters: the width of the body.
const TOUCH_DISTANCE := 0.7
## A jump is noticed a little before the touch, which already slows down who jumps.
const JUMP_DISTANCE := 0.9
## With the feet farther than this from each other, one is above the other.
const BODY_HEIGHT := 1.5
## How fast someone in the air has to come to knock down. The walk goes up to 4.5 m/s, so
## it takes a jump with a run-up.
const JUMP_SPEED := 3.8
## How close a part of a fallen body gets when it hits, and how fast the body has to come.
## Just toppling over next to someone stays below it.
const BODY_DISTANCE := 0.85
const BODY_SPEED := 2.8
## The middle of the head, seen from the neck.
const HEAD_MIDDLE := Vector3(0.0, 0.32, 0.0)
## How much of the speed of the other one the fallen body takes.
const KNOCK_CARRY := 0.8
## How fast two players inside each other are pushed apart: meters per second for each meter
## of overlap, and the most.
const SPREAD_RATE := 8.0
const MAX_SPREAD := 2.0
## How much of the push each one takes: who is pushed gives way more than who walks against
## the other, or the friction of the feet would hold both in place.
const PUSHED_SHARE := 0.8
const PUSHING_SHARE := 0.2

## Who was already close in the last step. They can push, but only an arrival knocks down:
## with lag, who pushes falls behind and catches up again at full speed.
var _close: Array[Player] = []

@onready var _player: Player = owner
@onready var _fall: PlayerFall = owner.get_node("Fall")
@onready var _grabber: Grabber = owner.get_node("%Grabber")


## Changes the speed of the player before they move.
func step() -> void:
	var were_close := _close
	_close = []
	for other in _player.others:
		var gap := _player.position - other.position
		var apart := Vector3(gap.x, 0.0, gap.z)
		var distance := apart.length()
		var is_close := distance <= JUMP_DISTANCE and absf(gap.y) <= BODY_HEIGHT
		var is_hit := false
		if not other.is_standing():
			is_hit = _is_hit_by_body(other)
		elif is_close:
			_close.append(other)
			var is_arriving := other not in were_close and not other.is_grounded()
			is_hit = is_arriving and _get_hit_speed(other, apart.normalized()) >= JUMP_SPEED
		if is_hit and _player.is_standing():
			_player.velocity += other.velocity * KNOCK_CARRY
			_fall.fall()
			return
		if is_close and other.is_standing() and distance < TOUCH_DISTANCE:
			_push_apart(other, apart, distance)


## True when a part of the falling body of [param other] arrives fast. Once on the floor, it
## knocks nobody down (X1-A).
func _is_hit_by_body(other: Player) -> bool:
	var fall: PlayerFall = other.get_node("Fall")
	if not fall.is_flying or _grabber.has_just_thrown(fall):
		return false
	var points: Array[Vector3] = []
	for part in fall.get_pose():
		points.append(part.origin)
	# The head is so big that it touches while the neck is still far.
	points.append(fall.get_part(1).global_transform * HEAD_MIDDLE)
	for point in points:
		var gap := _player.position - point
		if gap.y > 0.0 or gap.y < -BODY_HEIGHT:
			continue
		gap.y = 0.0
		if gap.length() < BODY_DISTANCE and _get_hit_speed(other, gap.normalized()) >= BODY_SPEED:
			return true
	return false


## How fast the other one comes. Being pushed along at the same speed is not a hit, and
## neither is running into someone who stands still.
func _get_hit_speed(other: Player, direction: Vector3) -> float:
	var speed := other.velocity.dot(direction)
	return minf(speed, speed - _player.velocity.dot(direction))


func _push_apart(other: Player, apart: Vector3, distance: float) -> void:
	var away := apart / distance if distance > 0.01 else _get_any_side()
	var wanted := minf((TOUCH_DISTANCE - distance) * SPREAD_RATE, MAX_SPREAD)
	var missing := wanted - (_player.velocity - other.velocity).dot(away)
	if missing > 0.0:
		var is_pushing := _player.velocity.dot(away) < 0.0
		_player.velocity += away * missing * (PUSHING_SHARE if is_pushing else PUSHED_SHARE)


## For two players in the very same place: each PC has to pick a different side.
func _get_any_side() -> Vector3:
	return Vector3.RIGHT if multiplayer.is_server() else Vector3.LEFT
