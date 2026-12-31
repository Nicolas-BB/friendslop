class_name PropSounds
extends Node
## Host only: makes the props sound when they hit something, louder the harder they hit.
## What each one is made of is written on the prop itself, in the "sound" metadata.

const MATERIAL_META := &"sound"
## How much the hit has to change the speed of the prop to be heard, and to be the loudest,
## in meters per second.
const QUIET_HIT := 0.8
const LOUD_HIT := 7.0
## A prop that shakes against something does not sound on every tick. In seconds.
const MIN_WAIT := 0.1
## Heavier props sound deeper: how much per kilo, and the limits.
const LIGHT_PITCH := 1.15
const PITCH_PER_KILO := 0.03
const MIN_PITCH := 0.6

## The speed of each prop just before the hit.
var _speeds: Dictionary[RigidBody3D, Vector3] = {}
var _waits: Dictionary[RigidBody3D, float] = {}

@onready var _sounds: RoomSounds = owner.get_node("RoomSounds")


func _ready() -> void:
	for prop: RigidBody3D in owner.get_node("Props").get_children():
		prop.contact_monitor = true
		prop.max_contacts_reported = 4
		prop.body_entered.connect(_on_hit.bind(prop))
		_speeds[prop] = Vector3.ZERO
		_waits[prop] = 0.0


func _physics_process(delta: float) -> void:
	for prop in _speeds:
		_speeds[prop] = _get_velocity(prop)
		_waits[prop] -= delta


## A door only turns, so what counts is its tip.
func _get_velocity(prop: RigidBody3D) -> Vector3:
	return prop.get_tip_velocity() if prop is Door else prop.linear_velocity


## The other props that take part in the hit get their own call.
func _on_hit(_other: Node, prop: RigidBody3D) -> void:
	if not multiplayer.is_server() or _waits[prop] > 0.0:
		return
	var change := _get_velocity(prop).distance_to(_speeds[prop])
	if change < QUIET_HIT:
		return
	_waits[prop] = MIN_WAIT
	var strength := clampf(change / LOUD_HIT, 0.0, 1.0)
	var pitch := maxf(LIGHT_PITCH - prop.mass * PITCH_PER_KILO, MIN_PITCH)
	var sound: SoundBank.Sound = SoundBank.Sound[prop.get_meta(MATERIAL_META, "PLASTIC")]
	_sounds.play_for_all(sound, prop.global_position, strength, RoomSounds.vary(pitch))
