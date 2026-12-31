class_name BodySway
extends Node3D
## Makes the whole body wobble over the firm control of [Player] (F1-A): the torso, the head
## and the arms hang from springs. Only visual: the body touches nothing.
## It runs at the physics rate, so the replay can record exactly what was shown.

## A foot touched the floor in the walk.
signal stepped

## Slower than this, in meters per second, the legs barely move and the steps are silent.
const MIN_STEP_SPEED := 0.5
## How many radians the step walks per meter, and how far the legs and the arms swing.
const STEP_FREQUENCY := 2.6
const LEG_SWING := 0.7
const ARM_SWING := 0.6
## The body rocks to the sides on each step.
const STEP_ROCK := 0.1
## How much the torso tilts when the player speeds up, brakes or keeps walking.
const ACCELERATION_TILT := 0.012
const WALK_LEAN := 0.025
const MAX_TILT := 0.6
## The head is big and heavy: it tilts more than the torso and arrives later.
const HEAD_TILT := 1.2
## How much of the look up and down the head shows. The whole angle would break the neck.
const HEAD_PITCH := 0.5
## How open the arms are: resting, and how much more when turning and in the air.
const ARMS_OPEN := 0.45
const TURN_OPEN := 0.12
const AIR_OPEN := 1.1
const MAX_OPEN := 1.9
const HOLD_ANGLE := 1.4
## How far back the head goes while drinking.
const DRINK_HEAD_TILT := 0.3
## Typing: where the right hand goes, seen from the feet, how far the torso leans to get
## there, and how fast and how high the hands beat, in radians.
const TYPING_POINT := Vector3(0.13, 0.88, -0.55)
const TYPING_LEAN := 0.3
const TYPING_SPEED := 22.0
const TYPING_LIFT := 0.3
## From the shoulder to the middle of the hand, and from there to what it touches.
const ARM_LENGTH := 0.27
const HAND_GRIP := 0.07
## To reach a prop: how much the arm grows, how far the shoulder goes along, and how fast,
## in times per second.
const REACH_STRETCH := 1.3
const REACH_SHRUG := 0.1
const REACH_SPEED := 5.0
## How much a change of vertical speed squashes the body, and its limit.
const SQUASH_KICK := 0.6
const MAX_SQUASH := 0.3

var _yaw := WobbleSpring.new(120.0, 13.0)
var _torso_tilt := WobbleSpring.new(90.0, 6.0)
var _head_tilt := WobbleSpring.new(60.0, 5.0)
var _squash := WobbleSpring.new(180.0, 11.0)
## The arms differ a little, so they never move as one block.
var _arm_swings: Array[WobbleSpring] = [WobbleSpring.new(70.0, 5.0), WobbleSpring.new(80.0, 5.5)]
var _step_phase := 0.0
var _typing_phase := 0.0
var _last_velocity := Vector3.ZERO
## The yaw of the head with no jump from 180° to -180°, which would spin the body around.
var _target_yaw := 0.0
## Where each part is attached, in the order of [method get_parts].
var _joints: Array[Vector3] = []
## How much each arm is stretched to the mouth, from 0 to 1.
var _reach: Array[float] = [0.0, 0.0]

@onready var _torso: Node3D = $Torso
@onready var _head_ball: Node3D = $Torso/HeadBall
@onready var _arms: Array[Node3D] = [$Torso/LeftArm, $Torso/RightArm]
@onready var _legs: Array[Node3D] = [$LeftLeg, $RightLeg]
@onready var _player: Player = owner
@onready var _grabber: Grabber = owner.get_node("%Grabber")


func _ready() -> void:
	for part in get_parts():
		_joints.append(part.position)


func _physics_process(delta: float) -> void:
	var on_floor := _player.is_grounded()
	var head_rotation := _player.look_rotation
	_target_yaw += angle_difference(_target_yaw, head_rotation.y)
	rotation.y = _yaw.step(Vector3(0.0, _target_yaw, 0.0), delta).y

	var to_local := Basis(Vector3.UP, -rotation.y)
	var velocity := to_local * _player.velocity
	var acceleration := to_local * (_player.velocity - _last_velocity) / delta
	var vertical_kick := _player.velocity.y - _last_velocity.y
	_last_velocity = _player.velocity

	var walk := (
		Vector3(velocity.x, 0.0, velocity.z) / Player.WALK_SPEED if on_floor else Vector3.ZERO
	)
	var speed := walk.length() * Player.WALK_SPEED
	var last_swing := cos(_step_phase)
	_step_phase = wrapf(_step_phase + speed * STEP_FREQUENCY * delta, 0.0, TAU)
	var swing := sin(_step_phase)
	# The feet touch the floor when the legs are the most open, which is when they turn back.
	if speed > MIN_STEP_SPEED and last_swing * cos(_step_phase) < 0.0:
		stepped.emit()

	_tilt_torso_and_head(velocity, acceleration, swing * walk.length(), head_rotation.x, delta)
	# Walking sideways swings the arms too, so the length counts, not only the Z.
	var walk_direction := 1.0 if walk.z > 0.0 else -1.0
	_swing_arms(swing * walk.length() * walk_direction, on_floor, delta)
	for i in _legs.size():
		var side := -1.0 if i == 0 else 1.0
		var spread := 0.0 if on_floor else 0.3 * side
		_legs[i].rotation = Vector3(walk.z, 0.0, walk.x) * swing * side * LEG_SWING
		_legs[i].rotation.z += spread
	_squash_body(vertical_kick, delta)


## The parts in the order of [member Ragdoll.parts].
func get_parts() -> Array[Node3D]:
	return [_torso, _head_ball, _arms[0], _arms[1], _legs[0], _legs[1]]


## Shows the pose of a fallen player.
func follow(ragdoll: Ragdoll) -> void:
	# The shorts hang from the body itself, so the whole body goes with the torso.
	var torso_transform := ragdoll.parts[0].global_transform
	_torso.rotation = Vector3.ZERO
	global_transform = torso_transform * _torso.transform.affine_inverse()
	var parts := get_parts()
	for i in range(1, parts.size()):
		parts[i].global_transform = ragdoll.parts[i].global_transform


## Goes back under the player and swings up from the angle the fallen torso had.
func stand_up_from(torso_basis: Basis) -> void:
	_target_yaw = _player.look_rotation.y
	_yaw.value = Vector3(0.0, _target_yaw, 0.0)
	_yaw.speed = Vector3.ZERO
	var up := Basis(Vector3.UP, -_target_yaw) * torso_basis.y
	var side := Vector2(up.x, up.z).normalized()
	var angle := minf(up.angle_to(Vector3.UP), PI / 2.0)
	_torso_tilt.value = Vector3(side.y, 0.0, -side.x) * angle
	_torso_tilt.speed = Vector3.ZERO
	_last_velocity = Vector3.ZERO
	transform = Transform3D(Basis(Vector3.UP, _target_yaw), Vector3.ZERO)
	_torso.rotation = _torso_tilt.value
	_put_back_joints()


## The physics may stretch the joints a little during the fall.
func _put_back_joints() -> void:
	var parts := get_parts()
	for i in parts.size():
		parts[i].position = _joints[i]


## The top of the body stays behind when it speeds up, and goes ahead when it brakes.
func _tilt_torso_and_head(
	velocity: Vector3, acceleration: Vector3, rock: float, look_pitch: float, delta: float
) -> void:
	var inertia := Vector3(-acceleration.z, 0.0, acceleration.x) * ACCELERATION_TILT
	var lean := Vector3(velocity.z, 0.0, -velocity.x) * WALK_LEAN
	var tilt := (inertia + lean + Vector3(0.0, 0.0, rock * STEP_ROCK)).limit_length(MAX_TILT)
	# Only the torso: the head goes on facing the monitor.
	var typing_lean := Vector3(-TYPING_LEAN if _player.is_typing() else 0.0, 0.0, 0.0)
	_torso.rotation = _torso_tilt.step(tilt + typing_lean, delta)
	var head_target := tilt * HEAD_TILT + Vector3(look_pitch * HEAD_PITCH, 0.0, 0.0) - typing_lean
	if _grabber.is_drinking():
		head_target.x += DRINK_HEAD_TILT
	_head_ball.rotation = _head_tilt.step(head_target, delta)


func _swing_arms(swing: float, on_floor: bool, delta: float) -> void:
	var open := ARMS_OPEN + absf(_yaw.speed.y) * TURN_OPEN + (0.0 if on_floor else AIR_OPEN)
	open = minf(open, MAX_OPEN)
	var is_typing := _player.is_typing()
	_typing_phase = wrapf(_typing_phase + TYPING_SPEED * delta, 0.0, TAU)
	for i in _arms.size():
		var side := -1.0 if i == 0 else 1.0
		# The arms go against the legs of the same side.
		var target := Vector3(-swing * side * ARM_SWING, 0.0, open * side)
		var stretch := 0.0
		if is_typing:
			var to_desk := _get_typing_point(side) - _joints[2 + i]
			target = _get_reach_angles(to_desk.normalized())
			stretch = _get_needed_stretch(to_desk.length())
		elif _grabber.is_holding_near():
			# A small prop leaves the left arm free.
			if i == 1 or not _grabber.uses_one_hand():
				var to_grip := _get_grip(side) - _joints[2 + i]
				target = _get_reach_angles(to_grip.normalized())
				var small_radius := _grabber.held_radius if _grabber.uses_one_hand() else 0.0
				stretch = _get_needed_stretch(to_grip.length() - small_radius - HAND_GRIP)
		elif _grabber.held != null:
			target = Vector3(HOLD_ANGLE, 0.0, 0.0)
		_arms[i].rotation = _arm_swings[i].step(target, delta)
		if is_typing:
			# Over the spring, which is too soft to beat this fast. One hand and then the other.
			_arms[i].rotation.x += maxf(sin(_typing_phase) * side, 0.0) * TYPING_LIFT
		_stretch_arm(i, stretch, delta)


## Where a hand beats the desk, in the space of the torso. It does not depend on the keyboard,
## which may be anywhere (MT3-A).
func _get_typing_point(side: float) -> Vector3:
	var point := TYPING_POINT * Vector3(side, 1.0, 1.0)
	var turned := point.rotated(Vector3.UP, _player.look_rotation.y)
	return _torso.to_local(_player.global_position + turned)


## Where a hand touches the held prop, in the space of the torso: the side of a big one, or
## just short of the middle of a small one.
func _get_grip(side: float) -> Vector3:
	var middle := _torso.to_local(_grabber.held.global_position)
	if _grabber.uses_one_hand():
		return middle
	return middle + Vector3(side * _grabber.held_radius, 0.0, 0.0)


## The angles that point an arm, which hangs along its -Y, to [param direction].
func _get_reach_angles(direction: Vector3) -> Vector3:
	return Vector3(atan2(-direction.z, -direction.y), 0.0, asin(direction.x))


## How much an arm has to stretch, from 0 to 1, for the middle of the hand to get to
## [param distance] from the shoulder.
func _get_needed_stretch(distance: float) -> float:
	var missing := distance - ARM_LENGTH
	return clampf(missing / (ARM_LENGTH * (REACH_STRETCH - 1.0) + REACH_SHRUG), 0.0, 1.0)


## The arms are too short for such a big head: they grow a little, like in a cartoon, and
## the shoulder goes along.
func _stretch_arm(i: int, stretch: float, delta: float) -> void:
	_reach[i] = move_toward(_reach[i], stretch, delta * REACH_SPEED)
	_arms[i].scale = Vector3(1.0, lerpf(1.0, REACH_STRETCH, _reach[i]), 1.0)
	_arms[i].position = _joints[2 + i] - _arms[i].basis.y.normalized() * REACH_SHRUG * _reach[i]


## Landing flattens the body and jumping stretches it, always with the same volume.
func _squash_body(vertical_kick: float, delta: float) -> void:
	# Gravity changes the speed a little on every tick: only real kicks count.
	if absf(vertical_kick) > 1.0:
		var jumped := _player.velocity.y > 0.5
		_squash.speed.y += absf(vertical_kick) * SQUASH_KICK * (1.0 if jumped else -1.0)
	var height := 1.0 + clampf(_squash.step(Vector3.ZERO, delta).y, -MAX_SQUASH, MAX_SQUASH)
	var width := 1.0 / sqrt(height)
	scale = Vector3(width, height, width)
