class_name HandsSway
extends Node3D
## Makes the first-person hands wobble: each one hangs from its own spring, which is pulled
## by walking, turning, jumping and landing. Only visual: the hands touch nothing.

## Less damping = more wobble. The hands differ a little, so they never move as one block.
const STIFFNESS: Array[float] = [110.0, 130.0]
const DAMPING: Array[float] = [7.0, 8.0]
## How far the hands swing on each step, and how many radians the swing walks per meter.
const STEP_SWING := Vector3(0.02, 0.05, 0.07)
const STEP_FREQUENCY := 2.6
## How much the hands stay behind when the player moves or turns.
const MOVE_LAG := 0.012
const TURN_LAG := 0.02
const MAX_LAG := 0.16
## How much the hands tilt when they are away from their rest position.
const TILT := 2.5
## Where the hands go while holding a prop. The left hand mirrors the X.
const REACH_POSITION := Vector3(0.2, -0.22, -0.65)
## Where the right hand goes with a small prop, and while drinking.
const ONE_HAND_POSITION := Vector3(0.28, -0.34, -0.45)
const DRINK_POSITION := Vector3(0.1, -0.26, -0.55)

var _rest: Array[Vector3] = []
var _speed: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _step_phase := 0.0
var _last_rotation := Vector3.ZERO

@onready var _hands: Array[Node3D] = [$LeftHand, $RightHand]
@onready var _player: Player = owner
@onready var _grabber: Grabber = %Grabber


func _ready() -> void:
	for hand in _hands:
		_rest.append(hand.position)


func _process(delta: float) -> void:
	# A long frame would make the springs explode.
	delta = minf(delta, 1.0 / 30.0)
	var lag := _lag(delta)
	var walk_speed := Vector2(_player.velocity.x, _player.velocity.z).length()
	if _player.is_on_floor():
		_step_phase = wrapf(_step_phase + walk_speed * STEP_FREQUENCY * delta, 0.0, TAU)
	var walk_amount := walk_speed / Player.WALK_SPEED if _player.is_on_floor() else 0.0

	for i in _hands.size():
		var side := -1.0 if i == 0 else 1.0
		var rest := _rest[i]
		if _grabber.is_drinking():
			# Only the right hand goes with the can.
			rest = DRINK_POSITION if i == 1 else rest
		elif _grabber.uses_one_hand():
			rest = ONE_HAND_POSITION if i == 1 else rest
		elif _grabber.held != null:
			rest = REACH_POSITION * Vector3(side, 1.0, 1.0)
		# The arms alternate: while one goes forward, the other goes back.
		var swing := sin(_step_phase) * side
		var step := Vector3(swing, absf(swing), swing) * STEP_SWING * walk_amount
		_move_hand(i, rest + step + lag, delta)
		var offset := _hands[i].position - rest
		_hands[i].rotation = Vector3(offset.y, 0.0, -offset.x) * TILT


## The offset of hands that are late to follow the body and the head.
func _lag(delta: float) -> Vector3:
	var head_rotation := _player.look_rotation
	var turn_y := angle_difference(_last_rotation.y, head_rotation.y) / delta
	var turn_x := angle_difference(_last_rotation.x, head_rotation.x) / delta
	_last_rotation = head_rotation
	var local_velocity := global_basis.inverse() * _player.velocity
	var lag := -local_velocity * MOVE_LAG + Vector3(turn_y, -turn_x, 0.0) * TURN_LAG
	return lag.limit_length(MAX_LAG)


func _move_hand(i: int, target: Vector3, delta: float) -> void:
	var pull := (target - _hands[i].position) * STIFFNESS[i] - _speed[i] * DAMPING[i]
	_speed[i] += pull * delta
	_hands[i].position += _speed[i] * delta
