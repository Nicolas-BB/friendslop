class_name PlayerSounds
extends Node
## The sounds of a player: steps, jumps, falls, bumps, throws and drinking. They come from
## what is seen of the player, so it works the same for the ones of the other PCs.

const JUMP_SPEED := 2.0
## Landing on the feet slower than this is silent, and at the other speed it is the loudest.
const QUIET_LANDING := 2.0
const LOUD_LANDING := 7.0
## The same for the fallen body, which hits the floor more than once.
const QUIET_BODY_HIT := 1.5
const LOUD_BODY_HIT := 5.0
## The body has hit when it loses most of its falling speed with the torso this low. Up in
## the hands of a friend it only swings.
const STOPPED_SHARE := 0.4
const LYING_HEIGHT := 0.7
## In seconds. The can takes a moment to get to the mouth.
const FIRST_GULP := 0.3
const GULP_WAIT := 0.7

var _was_grounded := true
var _was_fallen := false
var _was_scared := false
## The fastest it has been falling, in meters per second.
var _falling_speed := 0.0
var _gulp_wait := FIRST_GULP

@onready var _player: Player = owner
@onready var _fall: PlayerFall = owner.get_node("Fall")
@onready var _grabber: Grabber = owner.get_node("%Grabber")
@onready var _sounds: RoomSounds = owner.get_parent().get_node("RoomSounds")


func _ready() -> void:
	(owner.get_node("Body") as BodySway).stepped.connect(_on_stepped)
	_grabber.let_go.connect(_on_let_go)


func _physics_process(delta: float) -> void:
	var is_fallen := _fall.state == PlayerFall.State.FALLEN
	if is_fallen != _was_fallen:
		_falling_speed = 0.0
	_was_fallen = is_fallen
	if is_fallen:
		_listen_to_body()
	elif _player.is_standing():
		_listen_to_feet()
	var is_scared := _player.face.mood == Face.Mood.SCARED
	if is_scared and not _was_scared:
		_sounds.play_varied(SoundBank.Sound.BUMP, _player.global_position + Vector3.UP * 0.7)
	_was_scared = is_scared
	_listen_to_mouth(delta)


func _listen_to_feet() -> void:
	var is_grounded := _player.is_grounded()
	var at := _player.global_position
	if not is_grounded:
		if _was_grounded and _player.velocity.y > JUMP_SPEED:
			_sounds.play_varied(SoundBank.Sound.JUMP, at)
		_falling_speed = maxf(_falling_speed, -_player.velocity.y)
	else:
		if not _was_grounded and _falling_speed > QUIET_LANDING:
			_sounds.play_varied(SoundBank.Sound.LAND, at, _falling_speed / LOUD_LANDING)
		_falling_speed = 0.0
	_was_grounded = is_grounded


func _listen_to_body() -> void:
	var speed := -_player.velocity.y
	_falling_speed = maxf(_falling_speed, speed)
	if speed > _falling_speed * STOPPED_SHARE:
		return
	var torso := _fall.get_pose()[0].origin
	if _falling_speed > QUIET_BODY_HIT and torso.y < LYING_HEIGHT:
		_sounds.play_varied(SoundBank.Sound.FALL, torso, _falling_speed / LOUD_BODY_HIT)
	_falling_speed = 0.0


func _listen_to_mouth(delta: float) -> void:
	if not _grabber.is_drinking():
		_gulp_wait = FIRST_GULP
		return
	_gulp_wait -= delta
	if _gulp_wait <= 0.0:
		_gulp_wait = GULP_WAIT
		_sounds.play_varied(SoundBank.Sound.DRINK, _player.face.global_position)


func _on_stepped() -> void:
	var speed := Vector2(_player.velocity.x, _player.velocity.z).length()
	_sounds.play_varied(SoundBank.Sound.STEP, _player.global_position, speed / Player.WALK_SPEED)


## Who only watches a throw does not know it was one, so the host tells them.
func _on_let_go(throw_direction: Vector3) -> void:
	if throw_direction.is_zero_approx():
		return
	var at := _grabber.global_position + throw_direction * 0.5
	_sounds.play_for_all(SoundBank.Sound.THROW, at, 1.0, RoomSounds.vary(1.0), _player)
