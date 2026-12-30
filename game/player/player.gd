class_name Player
extends CharacterBody3D
## The first-person player: walks, jumps, looks around and pushes the props it touches.
## The control is firm (F1-A); the wobble lives in [HandsSway] and is only visual.
## Grabbing and throwing live in [Grabber].

const WALK_SPEED := 4.5
const GROUND_ACCELERATION := 30.0
const AIR_ACCELERATION := 8.0
const JUMP_SPEED := 4.5
const MOUSE_SENSITIVITY := 0.0025
const MAX_PITCH := deg_to_rad(85.0)
## The strongest push per physics tick: light props fly away, heavy ones barely slide.
const MAX_PUSH_IMPULSE := 3.0
## A contact pointing up more than this is a prop under the feet, which is not pushed.
const STANDING_NORMAL_Y := 0.7

## Where the player looks. The head shows it, except during a fall, when it rolls freely.
var look_rotation := Vector3.ZERO:
	set(value):
		look_rotation = value
		head.rotation = value

## Only the head turns, never the body, so the mouse stays instant with physics interpolation.
@onready var head: Node3D = $Head
@onready var _fall: PlayerFall = $Fall
@onready var _operator: CameraOperator = $CameraOperator
@onready var _viewer: ClipViewer = $ClipViewer
@onready var _editing: EditingScreen = $EditingScreen


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if _operator.is_framing():
			_operator.frame(event.screen_relative)
		elif is_standing():
			_look(event.screen_relative)


## False while fallen or getting up, when the player controls nothing.
func is_standing() -> bool:
	return _fall.state == PlayerFall.State.STANDING


## False also while framing with the camera on the tripod, watching the clips or using the
## computer, when the player stands still.
func can_act() -> bool:
	var is_busy := _operator.is_framing() or _viewer.is_open() or _editing.is_open()
	return is_standing() and not is_busy


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	elif can_act() and Input.is_action_just_pressed("jump"):
		velocity.y = JUMP_SPEED

	var input := Vector2.ZERO
	if can_act():
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, look_rotation.y)
	var acceleration := GROUND_ACCELERATION if is_on_floor() else AIR_ACCELERATION
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	horizontal = horizontal.move_toward(direction * WALK_SPEED, acceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z

	# move_and_slide() removes the speed lost in the contacts, and the push needs it.
	var velocity_before := velocity
	move_and_slide()
	_push_props(velocity_before)


func _look(motion: Vector2) -> void:
	var yaw := wrapf(look_rotation.y - motion.x * MOUSE_SENSITIVITY, -PI, PI)
	var pitch := clampf(look_rotation.x - motion.y * MOUSE_SENSITIVITY, -MAX_PITCH, MAX_PITCH)
	look_rotation = Vector3(pitch, yaw, 0.0)


## Gives each touched prop the speed it lacks to keep up with the player.
func _push_props(velocity_before: Vector3) -> void:
	for i in get_slide_collision_count():
		var collision := get_slide_collision(i)
		var prop := collision.get_collider() as RigidBody3D
		if prop == null or collision.get_normal().y > STANDING_NORMAL_Y:
			continue
		var push_direction := -collision.get_normal()
		push_direction.y = 0.0
		push_direction = push_direction.normalized()
		var missing_speed := (velocity_before - prop.linear_velocity).dot(push_direction)
		if missing_speed > 0.0:
			var impulse := minf(missing_speed * prop.mass, MAX_PUSH_IMPULSE)
			prop.apply_impulse(
				push_direction * impulse, collision.get_position() - prop.global_position
			)
