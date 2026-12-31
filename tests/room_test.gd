class_name RoomTest
extends GutTest
## Base of the tests that play in the real room. Each test gets a new room, so none depends
## on what another one left behind.

const ROOM := preload("res://game/main.tscn")
## A stretch of floor with nothing on it.
const LANE := Vector3(3.5, 0.0, 3.0)
const SCREEN_SIZE := Vector2i(1152, 648)
const FULL_QUEUE_WARNING := "Jolt Physics job system exceeded the maximum number of jobs"

var room: Node3D
var player: Player
var head: Node3D
var body: BodySway
var fall: PlayerFall
var grabber: Grabber
var operator: CameraOperator
var camcorder: Camcorder
var recorder: Recorder


func before_all() -> void:
	# The panel of GUT covers the middle of the screen and would take the clicks.
	(get_tree().root.find_child("GutScene", true, false) as CanvasItem).hide()


func before_each() -> void:
	# With no window the screen has 64 pixels, and the buttons would be on top of each other.
	get_tree().root.size = SCREEN_SIZE
	room = ROOM.instantiate()
	add_child_autofree(room)
	player = room.get_node("Player")
	head = player.head
	body = player.get_node("Body")
	fall = player.get_node("Fall")
	grabber = player.get_node("Head/Camera/Grabber")
	operator = player.get_node("CameraOperator")
	camcorder = room.get_node("Props/Camcorder")
	recorder = camcorder.recorder


func after_each() -> void:
	for action in InputMap.get_actions():
		Input.action_release(action)
	get_tree().root.disable_3d = false


func ticks(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
	# The tests run much faster than the game, and at times the queue of the physics engine
	# fills up. It waits and goes on, so nothing is lost. Any other error still fails the test.
	# This cannot wait for after_each(), because GUT looks for errors before it.
	for error: GutTrackedError in get_errors():
		if error.contains_text(FULL_QUEUE_WARNING):
			error.handled = true


func hold_action(action: String, count: int) -> void:
	Input.action_press(action)
	await ticks(count)
	Input.action_release(action)


## One press of an action, delivered like a real key.
func press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	get_tree().root.push_input(event)


## A real key, through the whole input path.
func key(code: Key) -> void:
	for is_down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = is_down
		get_tree().root.push_input(event)
	await ticks(2)


## A real click in the middle of a control.
func click(control: Control) -> void:
	var at := control.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	get_tree().root.push_input(move)
	for is_down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.global_position = at
		event.pressed = is_down
		get_tree().root.push_input(event)
	await ticks(2)


func get_prop(prop_name: String) -> RigidBody3D:
	return room.get_node("Props/" + prop_name)


func put_player(at: Vector3) -> void:
	player.position = at
	player.velocity = Vector3.ZERO
	player.look_rotation = Vector3.ZERO


func put_prop(prop: RigidBody3D, at: Vector3, turn := Basis.IDENTITY) -> void:
	prop.linear_velocity = Vector3.ZERO
	prop.angular_velocity = Vector3.ZERO
	prop.global_transform = Transform3D(turn, at)


func aim(target: Vector3) -> void:
	var direction := (target - head.global_position).normalized()
	player.look_rotation = Vector3(asin(direction.y), atan2(-direction.x, -direction.z), 0.0)


func aim_and_grab(prop: RigidBody3D) -> void:
	aim(prop.global_position)
	await ticks(2)
	grabber.grab()


## Puts the player on the spot with the prop on the floor ahead, and grabs it.
func pick_up(prop: RigidBody3D, spot := LANE, turn := Basis.IDENTITY) -> void:
	put_player(spot)
	put_prop(prop, spot + Vector3(0.0, 0.4, -1.35), turn)
	await ticks(60)
	await aim_and_grab(prop)


## Records a clip with no countdown.
func record(count: int) -> void:
	recorder.press(true)
	await ticks(count)
	recorder.press(true)


func get_tilt(node: Node3D) -> float:
	return rad_to_deg(node.global_basis.y.angle_to(Vector3.UP))


func assert_inside_room(node: Node3D) -> void:
	var at := node.global_position
	var is_inside := absf(at.x) < 6.0 and absf(at.z) < 6.0 and at.y > 0.0 and at.y < 4.0
	assert_true(is_inside, "%s inside the room, at %s" % [node.name, at])
