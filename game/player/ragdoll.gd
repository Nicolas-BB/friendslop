class_name Ragdoll
extends Node3D
## The invisible physics skeleton of a fallen player: six bodies tied by joints. It exists
## only during the fall, and [BodySway] copies its pose to the visible body.
## The origin of each body is the joint of that part, the same as in body.tscn.

## The parts in the order of [method BodySway.get_parts].
@onready var parts: Array[RigidBody3D] = [$Torso, $HeadBall, $LeftArm, $RightArm, $LeftLeg, $RightLeg]


## Starts from the pose and the speed the player had. [param spin] makes the body topple
## around the feet, at [param feet], instead of folding in place.
func start(pose: Array[Node3D], velocity: Vector3, spin: Vector3, feet: Vector3) -> void:
	for i in parts.size():
		parts[i].global_transform = pose[i].global_transform.orthonormalized()
		parts[i].angular_velocity = spin
		parts[i].linear_velocity = velocity + spin.cross(parts[i].global_position - feet)
