class_name LobbyView
extends Node3D
## What is behind the main menu (UI4-A): the lobby at dusk, with the player in the clothes they
## chose and three friends dressed at random (ME6-A).

## How often a friend wears each kind of accessory, which [method Outfit.make_random] leaves out.
const ACCESSORY_CHANCE := 0.55
## Darker than in the room, so the menu stands out.
const SUN_ENERGY := 0.3
const LAMP_ENERGY := 0.38
const SWAY := deg_to_rad(2.0)
const SWAY_SPEED := 1.7
const WAVE := deg_to_rad(16.0)
const WAVE_SPEED := 6.0
## In seconds.
const BLINK_TIME := 0.12
const BLINK_EVERY := Vector2(1.5, 5.0)


## How a doll stands. The arms and the legs turn from the shoulder and the hip, in degrees.
class Pose:
	var mood: Face.Mood
	var left_arm: Vector3
	var right_arm: Vector3
	var left_leg: Vector3
	var right_leg: Vector3
	var waves := false

	func _init(new_mood: Face.Mood, left: Vector3, right: Vector3) -> void:
		mood = new_mood
		left_arm = left
		right_arm = right

	func sit(left: Vector3, right: Vector3) -> Pose:
		left_leg = left
		right_leg = right
		return self

	func wave() -> Pose:
		waves = true
		return self


## In the order of the places of the scene. The first is the player.
var _poses: Array[Pose] = [
	Pose.new(Face.Mood.HAPPY, Vector3(0, 0, -25), Vector3(0, 0, 145)).wave(),
	Pose.new(Face.Mood.CALM, Vector3(15, 0, -50), Vector3(15, 0, 50)),
	Pose.new(Face.Mood.HAPPY, Vector3(-30, 0, -35), Vector3(-30, 0, 35)).sit(
		Vector3(82, 18, 0), Vector3(82, -18, 0)
	),
	Pose.new(Face.Mood.EFFORT, Vector3(55, 0, -10), Vector3(55, 0, 10)),
]
var _dolls: Array[Node3D] = []
var _faces: Array[Face] = []
## When each face blinks next.
var _blinks: Array[float] = []
var _time := 0.0

@onready var _places: Node3D = $Stage/Places


func _ready() -> void:
	($Agency/Lobby/Lights/Sun as Light3D).light_energy = SUN_ENERGY
	for lamp: String in ["LampA", "LampB"]:
		($Agency/Lobby/Lights.get_node(lamp) as Light3D).light_energy = LAMP_ENERGY
	for i in _poses.size():
		_add_doll(_places.get_child(i), _poses[i])
		_make_friend().dress(_dolls[i])
	dress_player(Session.settings.outfit)


func _process(delta: float) -> void:
	_time += delta
	for i in _dolls.size():
		var sway := sin(_time * SWAY_SPEED + i * 1.9) * SWAY
		_dolls[i].get_node("Torso").rotation.z = sway
		_dolls[i].get_node("Torso/HeadBall").rotation.z = -sway * 2.0
		if _poses[i].waves:
			var arm: Node3D = _dolls[i].get_node("Torso/RightArm")
			arm.rotation.z = deg_to_rad(_poses[i].right_arm.z) + sin(_time * WAVE_SPEED) * WAVE
		_faces[i].is_blinking = _time > _blinks[i]
		if _time > _blinks[i] + BLINK_TIME:
			_blinks[i] = _time + randf_range(BLINK_EVERY.x, BLINK_EVERY.y)


func dress_player(outfit: Outfit) -> void:
	outfit.dress(_dolls[0])


func _add_doll(place: Node3D, pose: Pose) -> void:
	var doll := Doll.make()
	place.add_child(doll)
	(doll.get_node("Torso/LeftArm") as Node3D).rotation_degrees = pose.left_arm
	(doll.get_node("Torso/RightArm") as Node3D).rotation_degrees = pose.right_arm
	(doll.get_node("LeftLeg") as Node3D).rotation_degrees = pose.left_leg
	(doll.get_node("RightLeg") as Node3D).rotation_degrees = pose.right_leg
	var face: Face = doll.get_node("Torso/HeadBall/Face")
	face.mood = pose.mood
	_dolls.append(doll)
	_faces.append(face)
	_blinks.append(randf_range(BLINK_EVERY.x, BLINK_EVERY.y))


func _make_friend() -> Outfit:
	var outfit := Outfit.make_random()
	for kind in Outfit.ACCESSORIES:
		if randf() < ACCESSORY_CHANCE:
			outfit = outfit.change(kind, randi_range(1, Outfit.count(kind) - 1))
			var color := StringName(kind + "_color")
			outfit = outfit.change(color, randi_range(0, Outfit.count(color) - 1))
	return outfit
