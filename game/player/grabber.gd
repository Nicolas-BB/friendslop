class_name Grabber
extends RayCast3D
## Grabs the prop in the middle of the screen and holds it with an invisible spring (F2-A).
## The prop stays a free physics body: it swings, bumps into things and has weight.

## Where the held point of the prop is pulled to, seen from the camera.
const HOLD_POINT := Vector3(0.0, -0.2, -1.3)
## Light props come close to the hands (O1-A). A small one goes in the right hand, a bigger
## one between the two. Crates stay far, or they would cover the view.
const LIGHT_MASS := 1.0
const SMALL_RADIUS := 0.1
const ONE_HAND_POINT := Vector3(0.2, -0.28, -0.5)
const TWO_HANDS_POINT := Vector3(0.0, -0.32, -0.67)
## How hard the spring pulls, and how fast its swing dies. Less damping = more wobble.
const SPRING_STIFFNESS := 60.0
const SPRING_DAMPING := 10.0
## Firmer while drinking, or the can would miss the mouth of who walks.
const DRINK_STIFFNESS := 300.0
const DRINK_DAMPING := 24.0
## The same for the spring that points the camcorder.
const AIM_STIFFNESS := 120.0
const AIM_DAMPING := 9.0
## The strength of the arms, in newtons. A prop heavier than this can only be dragged.
const MAX_FORCE := 120.0
const HELD_ANGULAR_DAMP := 4.0
## The prop slips from the hands when it gets this far from [constant HOLD_POINT].
const MAX_STRETCH := 2.0
const THROW_SPEED := 9.0
## Limits the throw of heavy props, so they fall close.
const MAX_THROW_IMPULSE := 30.0
## A released prop only touches the player again after this distance, to not shove them.
const CLEAR_DISTANCE := 1.0

var held: RigidBody3D
## Half the width of the held prop.
var held_radius := 0.0
## The grabbed point, in the space of the prop.
var _grab_point: Vector3
var _original_angular_damp: float
var _was_drinking := false
var _last_mouth_position: Vector3
var _released: Array[RigidBody3D] = []

@onready var _player: Player = owner
@onready var _body_head: Node3D = owner.get_node("Body/Torso/HeadBall")


func _ready() -> void:
	add_exception(_player)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_released("grab"):
		release()
	elif Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or not _player.can_act():
		return
	elif event.is_action_pressed("grab"):
		grab()
	elif event.is_action_pressed("throw"):
		throw()


func _physics_process(delta: float) -> void:
	_restore_collisions()
	if held == null:
		_was_drinking = false
		return
	if not is_instance_valid(held):
		held = null
		return

	var arm := held.global_basis * _grab_point
	var hold_position := global_transform * HOLD_POINT
	if held is Camcorder:
		var hold: Transform3D = held.get_hold_transform(global_transform)
		hold_position = hold.origin
		_aim_held(hold.basis)
	elif is_drinking():
		# The mouth of the visible body, because that is what the camcorder films.
		var drink: Transform3D = held.get_drink_transform(_body_head.global_transform)
		hold_position = drink.origin
		_aim_held(drink.basis)
	elif is_holding_near():
		hold_position = global_transform * (ONE_HAND_POINT if uses_one_hand() else TWO_HANDS_POINT)
		# Standing, to show the product well.
		_aim_held(Basis(Vector3.UP, _player.look_rotation.y))
	var stretch := hold_position - (held.global_position + arm)
	if stretch.length() > MAX_STRETCH:
		release()
		return

	var point_velocity := held.linear_velocity + held.angular_velocity.cross(arm)
	var target_velocity := _player.velocity
	var stiffness := SPRING_STIFFNESS
	var damping := SPRING_DAMPING
	if is_drinking():
		stiffness = DRINK_STIFFNESS
		damping = DRINK_DAMPING
		# The mouth also moves when the head turns, not only when the player walks.
		if _was_drinking:
			target_velocity = (hold_position - _last_mouth_position) / delta
		_last_mouth_position = hold_position
	_was_drinking = is_drinking()
	var relative_velocity := point_velocity - target_velocity
	var acceleration := stretch * stiffness - relative_velocity * damping
	var force := (acceleration - held.get_gravity()) * held.mass
	held.sleeping = false
	held.apply_force(force.limit_length(MAX_FORCE), arm)


## True while the player holds the can and the drink key.
func is_drinking() -> bool:
	return held is SodaCan and _player.can_act() and Input.is_action_pressed("drink")


## True while the hands touch the held prop, and not only pull it from afar.
func is_holding_near() -> bool:
	return held != null and not held is Camcorder and held.mass < LIGHT_MASS


func uses_one_hand() -> bool:
	return is_holding_near() and held_radius < SMALL_RADIUS


func grab() -> void:
	force_raycast_update()
	var prop := get_collider() as RigidBody3D
	if held != null or prop == null:
		return
	held = prop
	# The camcorder and the light props are held by the middle; crates hang from the grabbed point.
	var by_the_middle := prop is Camcorder or is_holding_near()
	_grab_point = Vector3.ZERO if by_the_middle else prop.to_local(get_collision_point())
	var mesh := prop.get_node_or_null("Mesh") as MeshInstance3D
	held_radius = mesh.get_aabb().get_shortest_axis_size() / 2.0 if mesh != null else 0.0
	_original_angular_damp = prop.angular_damp
	prop.angular_damp = HELD_ANGULAR_DAMP
	# Without this, the player could stand on the held prop and fly.
	_released.erase(prop)
	_player.add_collision_exception_with(prop)
	prop.add_collision_exception_with(_player)


## [param is_clear] means the prop is already out of the way, so it is solid at once.
func release(is_clear := false) -> void:
	if held == null:
		return
	if is_instance_valid(held):
		held.angular_damp = _original_angular_damp
		if is_clear:
			_make_solid(held)
		else:
			_released.append(held)
	held = null


func throw() -> void:
	if held == null:
		return
	var prop := held
	release()
	var impulse := minf(prop.mass * THROW_SPEED, MAX_THROW_IMPULSE)
	prop.apply_central_impulse(-global_basis.z * impulse)


## Lets the released props touch the player again once they are out of the way.
func _restore_collisions() -> void:
	for i in range(_released.size() - 1, -1, -1):
		var prop := _released[i]
		var body_center := _player.global_position + Vector3.UP * 0.7
		if prop.global_position.distance_to(body_center) < CLEAR_DISTANCE:
			continue
		_make_solid(prop)
		_released.remove_at(i)


func _make_solid(prop: RigidBody3D) -> void:
	_player.remove_collision_exception_with(prop)
	prop.remove_collision_exception_with(_player)


## A second spring, which turns the held prop to [param target]. It wobbles too.
func _aim_held(target: Basis) -> void:
	var turn := (target * held.global_basis.inverse()).get_rotation_quaternion()
	# The same turn has two quaternions: this picks the short way.
	if turn.w < 0.0:
		turn = -turn
	var acceleration := -held.angular_velocity * AIM_DAMPING
	if turn.get_angle() > 0.001:
		acceleration += turn.get_axis() * turn.get_angle() * AIM_STIFFNESS
	held.apply_torque(held.get_inverse_inertia_tensor().inverse() * acceleration)
