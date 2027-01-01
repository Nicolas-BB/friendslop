class_name Player
extends CharacterBody3D
## The first-person player: walks, jumps, looks around and pushes the props it touches.
## The control is firm (F1-A); the wobble lives in [HandsSway] and is only visual.
## Grabbing and throwing live in [Grabber].
##
## In a match, the players of the other PCs are here too, as remote ones: they read no key,
## and [RoomSync] moves them with what their PC says.

## Esc, with no other screen open to close.
signal menu_asked
signal outfit_changed
## About to push a door, which on the PCs that are not the host is only a copy until then.
signal door_touched(door: Door)

const WALK_SPEED := 4.5
const RUN_SPEED := 7.0
## Running into something hard, at least this fast and straight, knocks down (CO2-A). Nobody
## gets there by walking.
const CRASH_SPEED := 5.5
## How much of the speed comes back from what the player crashed into.
const CRASH_BOUNCE := 0.3
## A prop that the arms cannot lift is as hard as a wall, in kg.
const HARD_MASS := 12.0
## The invisible walls at the end of a map. They only stop, because nobody sees what they hit.
const BARRIER := &"barrier"
## While holding a fallen friend, who would slip from the hands of who walks faster.
const CARRY_SPEED := 3.5
const GROUND_ACCELERATION := 30.0
const AIR_ACCELERATION := 8.0
const JUMP_SPEED := 4.5
const MOUSE_SENSITIVITY := 0.0025
const MAX_PITCH := deg_to_rad(85.0)
## The strongest push per physics tick: light props fly away, heavy ones barely slide.
const MAX_PUSH_IMPULSE := 3.0
## The same for who runs into it, and makes a crate fly too.
const MAX_RUN_IMPULSE := 24.0
## A contact pointing up more than this is a prop under the feet, which is not pushed.
const STANDING_NORMAL_Y := 0.7
## How close a remote player has to be to a prop to push it.
const REMOTE_PUSH_MARGIN := 0.08
const MAX_REMOTE_CONTACTS := 6
## The physics layer of the players of the other PCs, which only the rag dolls hit.
const OTHERS_LAYER := 8

## False for the player of another PC. Set before it enters the tree.
var is_local := true
## The network id of the PC of this player. Alone, it is the one of the host.
var id := 1
## The players of the other PCs. Only the one of this PC knows them.
var others: Array[Player] = []
var is_in_menu := false
## Inside the [Car], where nobody is seen and nothing touches them. [CarSync] changes it.
var is_riding := false:
	set(value):
		if is_riding == value:
			return
		is_riding = value
		velocity = Vector3.ZERO
		push_velocity = Vector3.ZERO
		$Body.visible = not is_riding
		($Collision as CollisionShape3D).disabled = is_riding
		if is_local:
			_grabber.release()
			$Interface.visible = not is_riding
## Changed with [method wear].
var outfit := Outfit.new(0, 1)
## The speed before the contacts took some of it away, which is what pushes the props.
var push_velocity := Vector3.ZERO
## What the other PC says about its player.
var remote_on_floor := true
var remote_drinks := false
var remote_types := false
## Where the player looks. The head shows it, except during a fall, when it rolls freely.
var look_rotation := Vector3.ZERO:
	set(value):
		look_rotation = value
		head.rotation = value

## Only the head turns, never the body, so the mouse stays instant with physics interpolation.
@onready var head: Node3D = $Head
@onready var face: Face = $Body/Torso/HeadBall/Face
@onready var _fall: PlayerFall = $Fall
@onready var _shove: PlayerShove = $Shove
@onready var _grabber: Grabber = %Grabber
@onready var _operator: CameraOperator = $CameraOperator
@onready var _viewer: ClipViewer = $ClipViewer
@onready var _editing: EditingScreen = $EditingScreen
@onready var _wardrobe: WardrobeScreen = $WardrobeScreen
@onready var _desk_work: DeskWork = $DeskWork


func _ready() -> void:
	if is_local:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		_become_remote()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		menu_asked.emit()
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if _operator.is_framing():
			_operator.frame(event.screen_relative)
		elif is_standing() and not is_riding:
			_look(event.screen_relative)


## False while fallen or getting up, when the player controls nothing.
func is_standing() -> bool:
	return _fall.state == PlayerFall.State.STANDING


## False also while framing with the camera on the tripod, watching the clips, using the
## computer or the wardrobe, in the car, in the pause menu or while a place opens, when the
## player stands still.
func can_act() -> bool:
	var has_window := _viewer.is_open() or _editing.is_open() or _wardrobe.is_open()
	var is_away := is_in_menu or is_riding or Session.travel.is_covering()
	var is_busy := _operator.is_framing() or has_window or is_away
	return is_standing() and not is_busy


func wear(new_outfit: Outfit) -> void:
	outfit = new_outfit
	outfit.dress($Body)
	outfit.dress_hands(%Hands)
	outfit_changed.emit()


## The same as is_on_floor(), but it knows about the remote players too.
func is_grounded() -> bool:
	return is_on_floor() if is_local else remote_on_floor


func is_pressing_drink() -> bool:
	return can_act() and Input.is_action_pressed("drink") if is_local else remote_drinks


## True with the hands on the desk of the computer.
func is_typing() -> bool:
	return _desk_work.is_typing() if is_local else remote_types


## Host only: pushes the props that a remote player walks into. Their PC only has copies
## of the props, which cannot be pushed.
func push_ahead(delta: float) -> void:
	var motion := Vector3(push_velocity.x, 0.0, push_velocity.z) * delta
	if motion.is_zero_approx():
		return
	var collision := move_and_collide(motion, true, REMOTE_PUSH_MARGIN, true, MAX_REMOTE_CONTACTS)
	if collision == null:
		return
	for i in collision.get_collision_count():
		_push(collision.get_collider(i), collision.get_normal(i), collision.get_position(i))


func _physics_process(delta: float) -> void:
	if is_riding:
		return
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
	var walk := direction * _get_speed() + _desk_work.step(delta)
	horizontal = horizontal.move_toward(walk, acceleration * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	_shove.step()
	if _fall.state == PlayerFall.State.FALLEN:
		return

	# move_and_slide() removes the speed lost in the contacts, and the push needs it.
	push_velocity = velocity
	move_and_slide()
	_push_props()
	_check_crash()


func _get_speed() -> float:
	if _grabber.get_held_body() != null:
		return CARRY_SPEED
	var runs := Input.is_action_pressed("run") and _grabber.has_light_hands()
	return RUN_SPEED if runs else WALK_SPEED


func _look(motion: Vector2) -> void:
	var yaw := wrapf(look_rotation.y - motion.x * MOUSE_SENSITIVITY, -PI, PI)
	var pitch := clampf(look_rotation.x - motion.y * MOUSE_SENSITIVITY, -MAX_PITCH, MAX_PITCH)
	look_rotation = Vector3(pitch, yaw, 0.0)


func _push_props() -> void:
	for i in get_slide_collision_count():
		var collision := get_slide_collision(i)
		_push(collision.get_collider(), collision.get_normal(), collision.get_position())


## Falls back from a wall, a piece of furniture or a heavy prop met at a run.
func _check_crash() -> void:
	for i in get_slide_collision_count():
		var collision := get_slide_collision(i)
		var away := collision.get_normal()
		if absf(away.y) > STANDING_NORMAL_Y or not _is_hard(collision.get_collider()):
			continue
		away = away.slide(Vector3.UP).normalized()
		if -push_velocity.dot(away) >= CRASH_SPEED:
			velocity = push_velocity.slide(Vector3.UP).bounce(away) * CRASH_BOUNCE
			_fall.fall()
			return


func _is_hard(touched: Object) -> bool:
	var prop := touched as RigidBody3D
	if prop != null:
		return prop.mass >= HARD_MASS and not prop is Door
	return touched is StaticBody3D and not (touched as Node).is_in_group(BARRIER)


## Gives the touched prop the speed it lacks to keep up with the player.
func _push(touched: Object, normal: Vector3, at: Vector3) -> void:
	var prop := touched as RigidBody3D
	if prop == null or normal.y > STANDING_NORMAL_Y:
		return
	var push_direction := -normal
	push_direction.y = 0.0
	push_direction = push_direction.normalized()
	if prop is Door:
		_push_door(prop, push_direction, at)
		return
	# On the other PCs the props are only copies, and the host does the pushing.
	if not multiplayer.is_server():
		return
	var missing_speed := (push_velocity - prop.linear_velocity).dot(push_direction)
	if missing_speed > 0.0:
		var is_running := push_velocity.slide(Vector3.UP).length() >= CRASH_SPEED
		var max_impulse := MAX_RUN_IMPULSE if is_running else MAX_PUSH_IMPULSE
		var impulse := minf(missing_speed * prop.mass, max_impulse)
		prop.apply_impulse(push_direction * impulse, at - prop.global_position)


## The doors open at once on every PC, or who is not the host would bump into them.
func _push_door(door: Door, direction: Vector3, at: Vector3) -> void:
	var speed := push_velocity.dot(direction)
	if speed > 0.0:
		door_touched.emit(door)
		door.push(at, direction, speed)
		# It gives way, so it takes no speed from who walks.
		velocity.x = push_velocity.x
		velocity.z = push_velocity.z


## Turns off what only the player of this PC uses: the keys, the screens and the hands of
## the first person.
func _become_remote() -> void:
	collision_layer |= OTHERS_LAYER
	set_physics_process(false)
	set_process_unhandled_input(false)
	$Head/Camera/Grabber.set_process_unhandled_input(false)
	# Only the host knows the real speed of the props, so it feels the hits for everyone.
	$Hurtbox.monitoring = multiplayer.is_server()
	var unused: Array[Node] = [
		_fall, _operator, _viewer, _editing, _wardrobe, $FaceReactions, $Head/OutsideView, %Hands
	]
	for node in unused:
		node.process_mode = Node.PROCESS_MODE_DISABLED
	$Interface.process_mode = Node.PROCESS_MODE_DISABLED
	$Interface.visible = false
	_editing.visible = false
	_wardrobe.visible = false
	%Hands.visible = false
	# The body of who plays is hidden from their own eyes, but this one is of someone else.
	for mesh: MeshInstance3D in $Body.find_children("*", "MeshInstance3D"):
		mesh.layers = 1
