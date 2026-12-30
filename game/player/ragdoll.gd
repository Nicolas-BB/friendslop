class_name Ragdoll
extends Node3D
## The invisible physics skeleton of a fallen player: six bodies tied by joints. It exists
## only during the fall, and [BodySway] copies its pose to the visible body.
## The origin of each body is the joint of that part, the same as in body.tscn.

## How fast [method drag] gives the speed that is missing, in times per second.
const DRAG_RATE := 30.0

## Whose body this is.
var fall: PlayerFall

## The parts in the order of [method BodySway.get_parts].
@onready
var parts: Array[RigidBody3D] = [$Torso, $HeadBall, $LeftArm, $RightArm, $LeftLeg, $RightLeg]


## For the player of another PC: the bodies stop obeying the physics here and only go where
## [method show_pose] puts them. They still push the props and the fallen players around.
##
## Called before it enters the room, already in place: moving a copy sweeps everything in
## the way. The parts are the first children, in the same order.
func become_copy(pose: Array[Transform3D]) -> void:
	for i in pose.size():
		var part: RigidBody3D = get_child(i)
		part.transform = pose[i]
		part.collision_layer |= Player.OTHERS_LAYER
		part.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		part.freeze = true


func get_pose() -> Array[Transform3D]:
	var pose: Array[Transform3D] = []
	for part in parts:
		pose.append(part.global_transform)
	return pose


func show_pose(pose: Array[Transform3D]) -> void:
	for i in parts.size():
		parts[i].global_transform = pose[i]


## Drags the whole body along, up to about [param velocity]: the friction takes some of it.
func drag(velocity: Vector3) -> void:
	var missing := velocity - parts[0].linear_velocity
	missing.y = 0.0
	if missing.dot(velocity) <= 0.0:
		return
	for part in parts:
		part.apply_central_force(missing * DRAG_RATE * part.mass)


## Gives [param velocity] to the whole body, on top of the one it has.
func throw(velocity: Vector3) -> void:
	for part in parts:
		part.apply_central_impulse(velocity * part.mass)


## Starts from the pose and the speed the player had. [param spin] makes the body topple
## around the feet, at [param feet], instead of folding in place.
func start(pose: Array[Node3D], velocity: Vector3, spin: Vector3, feet: Vector3) -> void:
	for i in parts.size():
		parts[i].global_transform = pose[i].global_transform.orthonormalized()
		parts[i].angular_velocity = spin
		parts[i].linear_velocity = velocity + spin.cross(parts[i].global_position - feet)
