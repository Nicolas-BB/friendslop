class_name Door
extends RigidBody3D
## A leaf of the swing doors of the agency (AG6-B). It opens to both sides when pushed, and a
## weak spring closes it again. It is a prop like the others: the host decides where it is.
##
## The middle of its mass is on the hinge and cannot leave the place, so all that is left for
## it to do is to turn around the hinge.

## From the hinge to the tip, in meters.
const WIDTH := 0.87
const MAX_ANGLE := deg_to_rad(100.0)
## How fast the spring swings the door, in radians per second, and how soon it calms down:
## with 1 it would close without swinging past.
const SPRING_SPEED := 2.0
const SPRING_CALM := 0.35
## How much of the speed is left when it hits the end of the way.
const BOUNCE := 0.3
## Who walks opens it with the tip no faster than the first, in m/s, and only from the second
## on it knocks someone down: that takes a slam, by throwing the door.
const MAX_WALK_SPEED := 5.0
const KNOCK_SPEED := 6.5
const SLAM_SPEED := 9.0

## How it is turned while closed.
var _closed: Basis


func _ready() -> void:
	_closed = global_basis


## From the closed place, in radians, positive to the left seen from above.
func get_angle() -> float:
	return _closed.x.signed_angle_to(global_basis.x, Vector3.UP)


func get_hinge() -> Vector3:
	return to_global(center_of_mass)


func get_velocity_at(point: Vector3) -> Vector3:
	return angular_velocity.cross(point - get_hinge())


func get_tip_velocity() -> Vector3:
	return get_velocity_at(get_hinge() + global_basis.x * WIDTH)


## How fast it comes to who stands at [param point], in m/s. Negative when it goes away.
func get_speed_towards(point: Vector3) -> float:
	var side := signf(to_local(point).z)
	return get_velocity_at(point).dot(global_basis.z) * side


## Someone walks against it at [param at], with [param speed] to [param direction].
func push(at: Vector3, direction: Vector3, speed: float) -> void:
	_turn_towards(at, direction * speed, MAX_WALK_SPEED)


func slam(at: Vector3, direction: Vector3) -> void:
	_turn_towards(at, direction * SLAM_SPEED, SLAM_SPEED)


## Makes [param at] move with [param velocity], if it was slower than that.
func _turn_towards(at: Vector3, velocity: Vector3, max_tip_speed: float) -> void:
	var arm := at - get_hinge()
	arm.y = 0.0
	if arm.is_zero_approx():
		return
	var limit := max_tip_speed / WIDTH
	var turn := clampf(arm.cross(velocity).y / arm.length_squared(), -limit, limit)
	var is_faster := signf(turn) == signf(angular_velocity.y)
	if not is_faster or absf(turn) > absf(angular_velocity.y):
		angular_velocity = Vector3.UP * turn


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	var angle := get_angle()
	var speed := state.angular_velocity.y
	speed -= (SPRING_SPEED * angle + 2.0 * SPRING_CALM * speed) * SPRING_SPEED * state.step
	if absf(angle) > MAX_ANGLE and signf(speed) == signf(angle):
		speed *= -BOUNCE
	state.angular_velocity = Vector3.UP * speed
