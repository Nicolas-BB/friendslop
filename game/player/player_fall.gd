class_name PlayerFall
extends Node
## Turns the player into a rag doll and back (T4-C). They fall with a key, with a hard hit
## from a prop or landing from high up (Q1-A, Q2-B), see from the rolling head (Q3-A) and
## get up with the same key (Q4-B).
##
## In a match, each PC works out the fall of its own player, and [RoomSync] shows the pose
## of the others with [method show_fallen]. Only the hits of the props are felt by the host.

## Host only: a prop hit the player of another PC, who has to fall there.
signal knocked
## Host only: someone threw the fallen player of another PC, who has to fly there.
signal thrown(direction: Vector3)
## Host only: a prop hit a player of any PC hard, but not enough to knock them down.
signal startled

enum State { STANDING, FALLEN, RISING }

const RAGDOLL_SCENE := preload("res://game/player/ragdoll.tscn")
## The least time on the floor before getting up, and how long getting up takes, in seconds.
const MIN_FALLEN_TIME := 1.0
const RISE_TIME := 0.5
## A prop knocks the player down when it is both fast (m/s) and has enough mass × speed.
## With these values a thrown crate does it, but the ball and the can do not.
const HIT_MIN_SPEED := 4.0
const HIT_MIN_MOMENTUM := 8.0
## Landing faster than this knocks down: about 2.3 m of fall. A normal jump lands at 4.5.
const LANDING_SPEED := 6.5
## How fast the body topples when it falls, in radians per second.
const TOPPLE_SPEED := 2.5
## The eyes, seen from the neck.
const EYES := Vector3(0.0, 0.46, 0.0)
const FLOOR_MASK := 5
## The body has landed when it gets slower than this, in meters per second, but not in the
## first moments, when it only starts to topple. After the longest time it always has.
const LANDED_SPEED := 1.0
const MIN_FLIGHT_TIME := 0.5
const MAX_FLIGHT_TIME := 2.0
## How fast a friend throws the body (K1-A). A light prop flies at 9.
const THROWN_SPEED := 5.0

var state := State.STANDING
## True from the start of the fall until the body lands. Only then it knocks the others down:
## a body lying on the floor is only pushed by who walks against it (X1-A, K4).
var is_flying := false
## Who held the fallen body last, even if they already let it go. Null when nobody did.
var last_holder: Player
var _time := 0.0
var _flight_time := 0.0
var _ragdoll: Ragdoll
## Who the body does not touch, because they hold it, or let it go with a part inside them.
var _held_by: Array[Player] = []
var _let_through: Array[Player] = []
var _last_vertical_speed := 0.0
## Where the head was when the player started to get up, in the space of the player.
var _rise_from: Transform3D
var _standing_head_position: Vector3

@onready var _player: Player = owner
@onready var _collision: CollisionShape3D = owner.get_node("Collision")
@onready var _head: Node3D = owner.get_node("Head")
@onready var _body: BodySway = owner.get_node("Body")
@onready var _grabber: Grabber = owner.get_node("%Grabber")
@onready var _hands: Node3D = owner.get_node("%Hands")
@onready var _hurtbox: Area3D = owner.get_node("Hurtbox")


func _ready() -> void:
	_standing_head_position = _head.position
	_hurtbox.body_entered.connect(_on_prop_near)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("fall"):
		if state == State.STANDING:
			fall()
		elif state == State.FALLEN and _time >= MIN_FALLEN_TIME:
			rise()


func _physics_process(delta: float) -> void:
	_time += delta
	_flight_time += delta
	match state:
		State.STANDING:
			var landed_hard := _player.is_on_floor() and _last_vertical_speed < -LANDING_SPEED
			_last_vertical_speed = _player.velocity.y
			if landed_hard:
				fall()
		State.FALLEN:
			_follow_ragdoll()
			_go_through_holders()
			if is_flying:
				_check_landing()
		State.RISING:
			_lift_head()


func _exit_tree() -> void:
	# The rag doll lives beside the player, and would stay behind when they leave the room.
	if _ragdoll != null:
		_ragdoll.queue_free()


## Where each part of the fallen body is, or empty when not fallen.
func get_pose() -> Array[Transform3D]:
	if _ragdoll == null:
		return []
	return _ragdoll.get_pose()


## A part of the fallen body, or null when not fallen.
func get_part(index: int) -> RigidBody3D:
	if _ragdoll == null or index < 0 or index >= _ragdoll.parts.size():
		return null
	return _ragdoll.parts[index]


## A friend who held the body threw it to [param direction]. It flies again, so it can knock
## someone down.
func be_thrown(direction: Vector3) -> void:
	if not _player.is_local:
		if multiplayer.is_server():
			thrown.emit(direction)
		return
	if state != State.FALLEN:
		return
	is_flying = true
	_flight_time = 0.0
	_ragdoll.throw(direction * THROWN_SPEED)


## Shows a player of another PC on the floor.
func show_fallen(pose: Array[Transform3D]) -> void:
	if state == State.STANDING:
		state = State.FALLEN
		last_holder = null
		_ragdoll = RAGDOLL_SCENE.instantiate()
		_ragdoll.fall = self
		_ragdoll.become_copy(pose)
		_player.get_parent().add_child(_ragdoll)
		_collision.disabled = true
		_body.set_physics_process(false)
	_ragdoll.show_pose(pose)
	_body.follow(_ragdoll)


## Shows a player of another PC getting up, if they were on the floor.
func show_standing() -> void:
	if state == State.STANDING:
		return
	state = State.STANDING
	var torso := _ragdoll.parts[0].global_basis
	_ragdoll.queue_free()
	_ragdoll = null
	_collision.disabled = false
	_body.set_physics_process(true)
	_body.stand_up_from(torso)


func fall() -> void:
	if state != State.STANDING or _player.is_riding:
		return
	state = State.FALLEN
	is_flying = true
	_time = 0.0
	_flight_time = 0.0
	_held_by = []
	_let_through = []
	_grabber.release()
	_hands.visible = false

	# Topples to where the player was going, or to where they were looking.
	var direction := Vector3(_player.velocity.x, 0.0, _player.velocity.z)
	if direction.length() < 0.5:
		direction = Vector3.FORWARD.rotated(Vector3.UP, _player.look_rotation.y)
	var spin := Vector3.UP.cross(direction.normalized()) * TOPPLE_SPEED
	_ragdoll = RAGDOLL_SCENE.instantiate()
	_ragdoll.fall = self
	_ragdoll.position = _player.global_position
	_player.get_parent().add_child(_ragdoll)
	_ragdoll.start(_body.get_parts(), _player.velocity, spin, _player.global_position)

	_player.push_velocity = Vector3.ZERO
	_player.set_physics_process(false)
	_collision.disabled = true
	_body.set_physics_process(false)
	# Now the head moves with the physics, so it needs the interpolation that the mouse avoids.
	_head.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	_follow_ragdoll()
	_head.reset_physics_interpolation()


func rise() -> void:
	if state != State.FALLEN:
		return
	state = State.RISING
	is_flying = false
	_time = 0.0
	var torso := _ragdoll.parts[0].global_transform
	var head_transform := _head.global_transform
	_player.global_position = _find_floor(torso * Vector3(0.0, 0.17, 0.0))
	_player.look_rotation = Vector3(0.0, _facing(head_transform.basis), 0.0)
	_rise_from = _player.global_transform.affine_inverse() * head_transform
	_player.velocity = Vector3.ZERO
	_last_vertical_speed = 0.0
	_ragdoll.queue_free()
	_ragdoll = null

	_collision.disabled = false
	_player.set_physics_process(true)
	_body.set_physics_process(true)
	_body.stand_up_from(torso.basis)
	_head.transform = _rise_from
	_player.reset_physics_interpolation()


func _follow_ragdoll() -> void:
	# The others need it to know how hard this body hits them.
	_player.velocity = _ragdoll.parts[0].linear_velocity
	_body.follow(_ragdoll)
	var neck := _ragdoll.parts[1].global_transform
	_head.global_transform = Transform3D(neck.basis, neck * EYES)


func _check_landing() -> void:
	var is_slow := _player.velocity.length() < LANDED_SPEED
	if _flight_time < MIN_FLIGHT_TIME or (not is_slow and _flight_time < MAX_FLIGHT_TIME):
		return
	is_flying = false


## Everyone pushes the body they walk against, except who carries it: they would kick it
## out of their own hands. Once let go, each part is solid as soon as it is out of them, so
## a body dropped from above lands on who held it.
func _go_through_holders() -> void:
	var held_by := _held_by
	var let_through := _let_through
	_held_by = []
	_let_through = []
	for other in _player.others:
		if (other.get_node("%Grabber") as Grabber).get_held_body() == _ragdoll:
			_held_by.append(other)
			if other not in held_by:
				for part in _ragdoll.parts:
					# Some parts may still go through them, from the last time.
					part.remove_collision_exception_with(other)
					part.add_collision_exception_with(other)
		elif other in held_by or other in let_through:
			var inside := _get_bodies_inside(other)
			for part in _ragdoll.parts:
				if part in inside:
					if other not in _let_through:
						_let_through.append(other)
				else:
					part.remove_collision_exception_with(other)


func _get_bodies_inside(other: Player) -> Array:
	var collision: CollisionShape3D = other.get_node("Collision")
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = collision.shape
	query.transform = collision.global_transform
	query.collision_mask = _ragdoll.parts[0].collision_layer
	var hits := _player.get_world_3d().direct_space_state.intersect_shape(query)
	return hits.map(func(hit: Dictionary) -> Object: return hit.collider)


func _lift_head() -> void:
	var standing := Transform3D(Basis.from_euler(_player.look_rotation), _standing_head_position)
	var progress := smoothstep(0.0, 1.0, _time / RISE_TIME)
	_head.transform = _rise_from.interpolate_with(standing, progress)
	if _time < RISE_TIME:
		return
	state = State.STANDING
	_hands.visible = true
	_head.position = _standing_head_position
	_player.look_rotation = _player.look_rotation
	_head.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## The floor, or the prop, under the fallen body.
func _find_floor(from: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 5.0, FLOOR_MASK)
	var hit := _player.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position if hit else from


## The yaw of where the fallen head looks, or the last one when it looks up or down.
func _facing(basis: Basis) -> float:
	var forward := -basis.z
	if Vector2(forward.x, forward.z).length() < 0.3:
		return _player.look_rotation.y
	return atan2(-forward.x, -forward.z)


## The hurtbox is bigger than the player, so it sees the props just before they hit.
func _on_prop_near(body: Node3D) -> void:
	var prop := body as RigidBody3D
	if state != State.STANDING or prop == null or not multiplayer.is_server():
		return
	# The prop being held, or just released, never counts.
	if prop in _player.get_collision_exceptions():
		return
	var closest := _player.global_position
	closest.y = clampf(prop.global_position.y, closest.y, closest.y + 1.5)
	var hit_speed := prop.linear_velocity.dot((closest - prop.global_position).normalized())
	var is_strong := hit_speed * prop.mass >= HIT_MIN_MOMENTUM
	if prop is Door:
		hit_speed = prop.get_speed_towards(closest)
		is_strong = hit_speed >= Door.KNOCK_SPEED
	if hit_speed < HIT_MIN_SPEED:
		return
	if not is_strong:
		startled.emit()
	elif not _player.is_local:
		knocked.emit()
	else:
		# The physics is busy during this signal: bodies can only be created after it.
		fall.call_deferred()
