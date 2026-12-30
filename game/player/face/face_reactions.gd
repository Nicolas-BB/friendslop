class_name FaceReactions
extends Node
## Decides the [Face] of the player of this PC: what happens to them, who is near and what is
## in their hands (I3). The others see the same face, which goes through the network (I4-A).

## How long a scare lasts, in seconds.
const SCARE_TIME := 1.0
## Falling faster than this is panic. A normal jump lands at 4.5 m/s.
const PANIC_SPEED := 5.0
## A prop at least this heavy takes effort: the big crate, but not the small ones.
const HEAVY_MASS := 10.0
## The eyes follow whoever is closer than this, in meters, and ahead: up to this angle from
## where the player looks.
const NEAR_DISTANCE := 4.0
const MAX_ANGLE := deg_to_rad(75.0)
const BLINK_TIME := 0.12
const MIN_BLINK_WAIT := 2.0
const MAX_BLINK_WAIT := 5.0

var _scare_left := 0.0
var _blink_wait := MIN_BLINK_WAIT

@onready var _player: Player = owner
@onready var _fall: PlayerFall = owner.get_node("Fall")
@onready var _grabber: Grabber = owner.get_node("%Grabber")


func _ready() -> void:
	# For the players of the other PCs, [RoomSync] tells their PC.
	if _player.is_local:
		_fall.startled.connect(get_scared)


func _physics_process(delta: float) -> void:
	_scare_left = maxf(_scare_left - delta, 0.0)
	var face := _player.face
	face.mood = _choose_mood()
	face.gaze = _find_gaze()
	_blink_wait -= delta
	face.is_blinking = _blink_wait <= 0.0
	if _blink_wait <= -BLINK_TIME:
		_blink_wait = randf_range(MIN_BLINK_WAIT, MAX_BLINK_WAIT)


## A hard hit or bump that did not knock the player down.
func get_scared() -> void:
	_scare_left = SCARE_TIME


## The first one that fits.
func _choose_mood() -> Face.Mood:
	if _fall.state == PlayerFall.State.FALLEN:
		return Face.Mood.DIZZY
	if not _player.is_grounded() and _player.velocity.y < -PANIC_SPEED:
		return Face.Mood.PANIC
	if _scare_left > 0.0:
		return Face.Mood.SCARED
	if _grabber.is_drinking():
		return Face.Mood.HAPPY
	if _grabber.held != null and _grabber.held.mass >= HEAVY_MASS:
		return Face.Mood.EFFORT
	return Face.Mood.CALM


## The angles to the head of the closest player ahead, or zero with nobody there.
func _find_gaze() -> Vector2:
	var middle := _player.face.global_position
	var ahead := Basis.from_euler(_player.look_rotation) * Vector3.FORWARD
	var closest := NEAR_DISTANCE
	var gaze := Vector2.ZERO
	for other in _player.others:
		var to_other := other.face.global_position - middle
		if to_other.length() > closest or ahead.angle_to(to_other) > MAX_ANGLE:
			continue
		closest = to_other.length()
		var seen := _player.face.global_basis.orthonormalized().inverse() * to_other
		var pitch := atan2(seen.y, Vector2(seen.x, seen.z).length())
		gaze = Vector2(atan2(-seen.x, -seen.z), pitch)
	return gaze
