class_name Grabber
extends RayCast3D
## Grabs the prop in the middle of the screen and holds it with an invisible spring (F2-A).
## The prop stays a free physics body: it swings, bumps into things and has weight.
## In a match the host pulls the real props (R1-A); [RoomSync] tells it what the others hold.
## The other PCs pull only what their own player holds, to show it on time ([PropsAhead]).
##
## A fallen friend is grabbed by any part of the body (W3-A, K2-A), and by more than one
## player (K3-A). The PC of who fell pulls the body, because the fall is worked out there.

## The player of this PC grabbed a prop by this point, in the space of the prop.
signal grabbed(prop: RigidBody3D, point: Vector3)
## The prop left the hands. The direction is zero when it was not thrown.
signal let_go(throw_direction: Vector3)

## Where the held point of the prop is pulled to, seen from the camera.
const HOLD_POINT := Vector3(0.0, -0.2, -1.3)
## Light props come close to the hands (O1-A). A small one goes in the right hand, a bigger
## one between the two. Crates stay far, or they would cover the view.
const LIGHT_MASS := 1.0
const SMALL_RADIUS := 0.1
const ONE_HAND_POINT := Vector3(0.2, -0.28, -0.5)
const TWO_HANDS_POINT := Vector3(0.0, -0.32, -0.67)
## How hard the spring pulls, and how fast its swing dies. Less damping = more wobble. While
## the player turns, the prop is late by damping / stiffness: 60 ms, enough to have weight but
## not to be left behind.
const SPRING_STIFFNESS := 500.0
const SPRING_DAMPING := 30.0
## A softer one, for what is dragged: the heavy crate and the fallen friends.
const SOFT_STIFFNESS := 60.0
const SOFT_DAMPING := 10.0
## The prop comes to the hands no faster than this, in m/s, or it would hit like a bullet.
const MAX_PULL_SPEED := 8.0
## The same for the spring that turns the prop.
const AIM_STIFFNESS := 500.0
const AIM_DAMPING := 30.0
## The strength of the arms, in newtons. A prop heavier than this can only be dragged.
const MAX_FORCE := 120.0
const HELD_ANGULAR_DAMP := 4.0
## The prop slips from the hands when it gets this far from [constant HOLD_POINT].
const MAX_STRETCH := 2.0
## The same for a fallen friend, whom one player can lift up high (K4). The spring feels the
## mass of the whole body in any part, because the rest comes along with it. It stretches
## enough to not slip when the holder turns around fast to swing it.
const BODY_FORCE := 300.0
const BODY_FELT_MASS := 14.0
const BODY_MAX_STRETCH := 3.5
## For how long, in seconds, a thrown friend does not knock down who threw them. With lag, who
## runs gets ahead of what they see of the body, and it would hit them from behind.
const THROWER_SAFE_TIME := 1.0
const THROW_SPEED := 9.0
## Limits the throw of heavy props, so they fall close.
const MAX_THROW_IMPULSE := 30.0
## A released prop only touches the player again after this distance, to not shove them.
const CLEAR_DISTANCE := 1.0

## Notes on the prop itself, because two players can hold the same one: how many do, and the
## angular damp it had when nobody did.
const HOLDERS_META := &"holders"
const FREE_DAMP_META := &"free_angular_damp"

var held: RigidBody3D
## Half the width of the held prop.
var held_radius := 0.0
## The grabbed point, in the space of the prop.
var grab_point: Vector3
## How the prop was turned when grabbed, as if the player looked straight ahead.
var _grab_basis: Basis
var _was_drinking := false
var _last_mouth_position: Vector3
var _released: Array[RigidBody3D] = []
## The last friend thrown, and how long they still cannot knock this player down.
var _thrown: PlayerFall
var _safe_time := 0.0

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
	_safe_time -= delta
	if held == null:
		_was_drinking = false
		return
	if not is_instance_valid(held):
		held = null
		return
	if get_held_body() != null:
		_pull_body()
		return
	# Only a copy: another PC pulls the real one.
	if held.freeze:
		return

	var arm := held.global_basis * grab_point
	var hold_position := global_transform * HOLD_POINT
	# What is too heavy to lift is only dragged, by the grabbed point.
	var is_firm := true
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
	elif not held is Door and held.mass * held.get_gravity().length() < MAX_FORCE:
		# A crate stays turned as it was grabbed, and is pulled by the middle, to where the
		# grabbed point is in front of the player. Hanging from it, the crate would never stop
		# swinging.
		var turned := Basis(Vector3.UP, _player.look_rotation.y) * _grab_basis
		hold_position -= turned * grab_point
		arm = Vector3.ZERO
		_aim_held(turned)
	else:
		is_firm = false
	var stretch := hold_position - (held.global_position + arm)
	if stretch.length() > MAX_STRETCH:
		release()
		return

	var point_velocity := held.linear_velocity + held.angular_velocity.cross(arm)
	if held is Door:
		point_velocity = held.get_velocity_at(held.global_position + arm)
	var target_velocity := _player.velocity
	if is_drinking():
		# The mouth also moves when the head turns, not only when the player walks.
		if _was_drinking:
			target_velocity = (hold_position - _last_mouth_position) / delta
		_last_mouth_position = hold_position
	_was_drinking = is_drinking()
	var stiffness := SPRING_STIFFNESS if is_firm else SOFT_STIFFNESS
	var damping := SPRING_DAMPING if is_firm else SOFT_DAMPING
	var pull := (stretch * stiffness / damping).limit_length(MAX_PULL_SPEED)
	var acceleration := (target_velocity + pull - point_velocity) * damping
	var force := (acceleration - held.get_gravity()) * held.mass
	if is_firm:
		force /= _count_holders()
	held.sleeping = false
	held.apply_force(force.limit_length(MAX_FORCE), arm)


## True while the player holds the can and the drink key.
func is_drinking() -> bool:
	return held is SodaCan and _player.is_pressing_drink()


## True while the hands touch the held prop, and not only pull it from afar.
func is_holding_near() -> bool:
	return held != null and not held is Camcorder and held.mass < LIGHT_MASS


## True with nothing that is too heavy to run with (CO5-A).
func has_light_hands() -> bool:
	return held == null or held is Camcorder or is_holding_near()


func uses_one_hand() -> bool:
	return is_holding_near() and held_radius < SMALL_RADIUS


## The fallen friend being held, or null.
func get_held_body() -> Ragdoll:
	return held.get_parent() as Ragdoll if held != null else null


func has_just_thrown(friend: PlayerFall) -> bool:
	return _safe_time > 0.0 and _thrown == friend


func grab() -> void:
	force_raycast_update()
	var prop := get_collider() as RigidBody3D
	if held != null or prop == null:
		return
	var body := prop.get_parent() as Ragdoll
	if body != null and body.fall.is_flying:
		return
	var point := prop.to_local(get_collision_point())
	hold(prop, point)
	grabbed.emit(prop, point)


## Holds [param prop] by [param point], in the space of the prop.
func hold(prop: RigidBody3D, point: Vector3) -> void:
	held = prop
	# The camcorder and the light props are held by the middle; crates, by the grabbed point.
	var by_the_middle := prop is Camcorder or is_holding_near()
	grab_point = Vector3.ZERO if by_the_middle else point
	_grab_basis = Basis(Vector3.UP, -_player.look_rotation.y) * prop.global_basis
	var mesh := prop.get_node_or_null("Mesh") as MeshInstance3D
	held_radius = mesh.get_aabb().get_shortest_axis_size() / 2.0 if mesh != null else 0.0
	var holders: int = prop.get_meta(HOLDERS_META, 0)
	if holders == 0:
		prop.set_meta(FREE_DAMP_META, prop.angular_damp)
	prop.set_meta(HOLDERS_META, holders + 1)
	prop.angular_damp = HELD_ANGULAR_DAMP
	if get_held_body() != null:
		get_held_body().fall.last_holder = _player
		# The body goes away when the friend gets up. What it touches is up to [PlayerFall].
		prop.tree_exiting.connect(release)
		return
	# Without this, the player could stand on the held prop and fly.
	_released.erase(prop)
	_player.add_collision_exception_with(prop)
	prop.add_collision_exception_with(_player)


## [param is_clear] means the prop is already out of the way, so it is solid at once.
func release(is_clear := false) -> void:
	if held == null:
		return
	_open_hands(is_clear)
	let_go.emit(Vector3.ZERO)


func throw() -> void:
	throw_to(-global_basis.z)


func throw_to(direction: Vector3) -> void:
	if held == null:
		return
	var prop := held
	var point := prop.to_global(grab_point)
	var body := get_held_body()
	_open_hands(false)
	if body != null:
		_thrown = body.fall
		_safe_time = THROWER_SAFE_TIME
		body.fall.be_thrown(direction)
		let_go.emit(direction)
		return
	# On the other PCs this only moves what this player sees: the host throws the real one.
	if prop is Door:
		prop.slam(point, direction)
		let_go.emit(direction)
		return
	var impulse := minf(prop.mass * THROW_SPEED, MAX_THROW_IMPULSE)
	prop.apply_central_impulse(direction * impulse)
	let_go.emit(direction)


func _open_hands(is_clear: bool) -> void:
	if is_instance_valid(held):
		var holders: int = held.get_meta(HOLDERS_META) - 1
		held.set_meta(HOLDERS_META, holders)
		if holders == 0:
			held.angular_damp = held.get_meta(FREE_DAMP_META)
		if get_held_body() != null:
			held.tree_exiting.disconnect(release)
		elif is_clear:
			_make_solid(held)
		else:
			_released.append(held)
	held = null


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


func _pull_body() -> void:
	var arm := held.global_basis * grab_point
	var stretch := global_transform * HOLD_POINT - (held.global_position + arm)
	if held.freeze:
		# Only a copy: the PC of who fell pulls the real body. Who holds it feels it slip.
		if _player.is_local and stretch.length() > BODY_MAX_STRETCH:
			release()
		return
	# Just thrown: the message that the hands opened is still on the way.
	if get_held_body().fall.is_flying:
		return
	var point_velocity := held.linear_velocity + held.angular_velocity.cross(arm)
	var relative_velocity := point_velocity - _player.velocity
	var acceleration := stretch * SOFT_STIFFNESS - relative_velocity * SOFT_DAMPING
	var force := (acceleration - held.get_gravity()) * BODY_FELT_MASS
	held.sleeping = false
	held.apply_force(force.limit_length(BODY_FORCE), arm)


## A second spring, which turns the held prop to [param target]. It wobbles too.
func _aim_held(target: Basis) -> void:
	var turn := (target * held.global_basis.inverse()).get_rotation_quaternion()
	# The same turn has two quaternions: this picks the short way.
	if turn.w < 0.0:
		turn = -turn
	var acceleration := -held.angular_velocity * AIM_DAMPING
	if turn.get_angle() > 0.001:
		acceleration += turn.get_axis() * turn.get_angle() * AIM_STIFFNESS
	var inertia := held.get_inverse_inertia_tensor().inverse()
	held.apply_torque(inertia * acceleration / _count_holders())


## They share the work, or the firm springs of several players would add up and shake the prop.
func _count_holders() -> int:
	return held.get_meta(HOLDERS_META)
