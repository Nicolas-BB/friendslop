class_name PullBot
extends Node
## Test tool: plays as the player of this PC, always the same way. It walks to a crate,
## grabs it, pulls it for a while, lets go, rests and starts again. With it, a single
## person can fight over a crate with someone.

enum Step { APPROACH, PULL, REST }

const GRAB_DISTANCE := 1.7
## Farther than this the crate would slip from the hands.
const PULL_DISTANCE := 2.6
const PULL_TIME := 4.0
const REST_TIME := 2.0

var _player: Player
var _crate: RigidBody3D
var _step := Step.REST
var _time := 0.0


func _init(player: Player, crate: RigidBody3D) -> void:
	_player = player
	_crate = crate


func _physics_process(delta: float) -> void:
	_time += delta
	var to_crate := _crate.global_position - _player.head.global_position
	var direction := to_crate.normalized()
	_player.look_rotation = Vector3(asin(direction.y), atan2(-direction.x, -direction.z), 0.0)
	match _step:
		Step.APPROACH:
			Input.action_press("move_forward")
			if to_crate.length() < GRAB_DISTANCE:
				Input.action_release("move_forward")
				Input.action_press("move_back")
				_player.get_node("%Grabber").grab()
				_go_to(Step.PULL)
		Step.PULL:
			if to_crate.length() > PULL_DISTANCE:
				Input.action_release("move_back")
			else:
				Input.action_press("move_back")
			if _time > PULL_TIME:
				Input.action_release("move_back")
				_player.get_node("%Grabber").release()
				_go_to(Step.REST)
		Step.REST:
			if _time > REST_TIME:
				_go_to(Step.APPROACH)


func _go_to(step: Step) -> void:
	_step = step
	_time = 0.0
