class_name WobbleSpring
extends RefCounted
## A value that chases a target like something hanging from a spring: it arrives late,
## passes the point and swings until it stops.

var value := Vector3.ZERO
var speed := Vector3.ZERO
var _stiffness: float
var _damping: float


## Less [param damping] = more wobble. Less [param stiffness] = slower and softer.
func _init(stiffness: float, damping: float) -> void:
	_stiffness = stiffness
	_damping = damping


func step(target: Vector3, delta: float) -> Vector3:
	speed += ((target - value) * _stiffness - speed * _damping) * delta
	value += speed * delta
	return value
