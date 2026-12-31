class_name Face
extends Node3D
## The face drawn on the head (H3-A, I2-A): the eyes, the brows and the mouth are separate
## drawings that slide over the sphere. It only shows what it is told: [FaceReactions] decides
## on the PC of the player, and [RoomSync] tells the others (I4-A).
## It runs at the physics rate, so the replay can record exactly what was shown.

enum Mood { CALM, SCARED, PANIC, DIZZY, EFFORT, HAPPY }

const EYE_OPEN := preload("res://game/player/face/eye_open.svg")
const EYE_PANIC := preload("res://game/player/face/eye_panic.svg")
const EYE_HAPPY := preload("res://game/player/face/eye_happy.svg")
const EYE_DIZZY := preload("res://game/player/face/eye_dizzy.svg")
const BROW := preload("res://game/player/face/brow.svg")
const MOUTH_CALM := preload("res://game/player/face/mouth_calm.svg")
const MOUTH_SCARED := preload("res://game/player/face/mouth_scared.svg")
const MOUTH_PANIC := preload("res://game/player/face/mouth_panic.svg")
const MOUTH_DIZZY := preload("res://game/player/face/mouth_dizzy.svg")
const MOUTH_EFFORT := preload("res://game/player/face/mouth_effort.svg")
const MOUTH_HAPPY := preload("res://game/player/face/mouth_happy.svg")
const MOUTH_TALK := preload("res://game/player/face/mouth_talk.svg")
## The clips keep only the place of each drawing in this list.
const DRAWINGS: Array[Texture2D] = [
	EYE_OPEN,
	EYE_PANIC,
	EYE_HAPPY,
	EYE_DIZZY,
	BROW,
	MOUTH_CALM,
	MOUTH_SCARED,
	MOUTH_PANIC,
	MOUTH_DIZZY,
	MOUTH_EFFORT,
	MOUTH_HAPPY,
	MOUTH_TALK,
]
const NO_DRAWING := 255

## Where each piece rests: how far to the side and up, in radians from the middle.
const EYE_PLACE := Vector2(0.33, 0.12)
const BROW_PLACE := Vector2(0.36, 0.52)
const MOUTH_PLACE := Vector2(0.0, -0.3)
## How much of the angle of the gaze the eyes slide, and how far they go.
const GAZE_SLIDE := 0.4
const MAX_SLIDE := Vector2(0.24, 0.16)
## How flat a blink makes the eyes.
const BLINK_HEIGHT := 0.14
## How fast the pieces get to their place, and the lids to theirs, in times per second.
const MOVE_SPEED := 14.0
const LID_SPEED := 40.0
## A new mouth starts smaller and pops open.
const MOUTH_POP := 0.6
## The mouth of who talks opens like a puppet, from one size to the other, the louder the more
## (BC2-A). It opens at once and closes slower, in times per second, or it would tremble.
const QUIET_MOUTH := Vector2(0.85, 0.25)
const LOUD_MOUTH := Vector2(1.1, 1.2)
## The upper lip stays here, below the eyes, and only the chin goes down. The second is half
## the height of the drawing. Both in radians.
const UPPER_LIP := -0.2
const HALF_MOUTH := 0.25
## A flat drawing bends less than the head and its edges would sink, so it comes forward.
const FLAT_DEPTH := 1.05
const OPEN_SPEED := 40.0
const CLOSE_SPEED := 14.0
## Below this the player is not talking.
const MIN_VOICE := 0.06


## What each mood changes.
class Look:
	var eye: Texture2D
	var eye_size: Vector2
	var mouth: Texture2D
	## How far the brows go up, and how much the inner ends go up, in radians.
	var brow_lift: float
	var brow_turn: float

	func _init(
		new_eye: Texture2D, new_size: Vector2, new_mouth: Texture2D, lift: float, turn: float
	) -> void:
		eye = new_eye
		eye_size = new_size
		mouth = new_mouth
		brow_lift = lift
		brow_turn = turn


var mood := Mood.CALM
## Where the player looks at, in radians to the left and up, seen from the head.
var gaze := Vector2.ZERO
var is_blinking := false
## How loud the player talks now, from 0 to 1. It covers the mouth of any mood, and the eyes
## and the brows go on with it (BC3-A).
var voice := 0.0
## In the order of [enum Mood].
var _looks: Array[Look] = [
	Look.new(EYE_OPEN, Vector2.ONE, MOUTH_CALM, 0.0, 0.12),
	Look.new(EYE_OPEN, Vector2(1.2, 1.2), MOUTH_SCARED, 0.16, 0.3),
	Look.new(EYE_PANIC, Vector2(1.25, 1.2), MOUTH_PANIC, 0.18, 0.5),
	Look.new(EYE_DIZZY, Vector2(1.15, 1.15), MOUTH_DIZZY, 0.06, 0.25),
	Look.new(EYE_OPEN, Vector2(1.0, 0.62), MOUTH_EFFORT, -0.13, -0.4),
	Look.new(EYE_HAPPY, Vector2.ONE, MOUTH_HAPPY, 0.06, 0.1),
]
var _materials: Dictionary[Texture2D, StandardMaterial3D] = {}
var _slide := Vector2.ZERO
var _eye_size := Vector2.ONE
var _brow_lift := 0.0
var _brow_turn := 0.0
var _mouth_size := 1.0
var _shown_voice := 0.0

@onready var _eyes: Array[MeshInstance3D] = [$LeftEye, $RightEye]
@onready var _brows: Array[MeshInstance3D] = [$LeftBrow, $RightBrow]
@onready var _mouth: MeshInstance3D = $Mouth


## Which of the [constant DRAWINGS] is on [param node], or [constant NO_DRAWING].
static func find_drawing(node: Node3D) -> int:
	if not node.get_parent() is Face:
		return NO_DRAWING
	var material := (node as MeshInstance3D).material_override as StandardMaterial3D
	var place := DRAWINGS.find(material.albedo_texture) if material != null else -1
	return place if place >= 0 else NO_DRAWING


static func make_material(drawing: Texture2D) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = drawing
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 0.9
	return material


func _ready() -> void:
	for brow in _brows:
		brow.material_override = _get_material(BROW)
	_move_to(_looks[mood], 1.0, 1.0)


func _physics_process(delta: float) -> void:
	var voice_speed := OPEN_SPEED if voice > _shown_voice else CLOSE_SPEED
	_shown_voice = lerpf(_shown_voice, voice, 1.0 - exp(-voice_speed * delta))
	_move_to(_looks[mood], 1.0 - exp(-MOVE_SPEED * delta), 1.0 - exp(-LID_SPEED * delta))


## [param weight] and [param lid_weight] say how much of the way is done now, from 0 to 1.
func _move_to(look: Look, weight: float, lid_weight: float) -> void:
	var slide := (gaze * GAZE_SLIDE).clamp(-MAX_SLIDE, MAX_SLIDE)
	_slide = _slide.lerp(slide, weight)
	_brow_lift = lerpf(_brow_lift, look.brow_lift, weight)
	_brow_turn = lerpf(_brow_turn, look.brow_turn, weight)
	_mouth_size = lerpf(_mouth_size, 1.0, weight)
	var eye_size := look.eye_size
	# Only the open eyes have lids.
	if is_blinking and look.eye == EYE_OPEN:
		eye_size.y = BLINK_HEIGHT
	_eye_size = _eye_size.lerp(eye_size, lid_weight)

	for i in _eyes.size():
		var side := 1.0 if i == 0 else -1.0
		_eyes[i].material_override = _get_material(look.eye)
		_place(_eyes[i], EYE_PLACE * Vector2(side, 1.0) + _slide, 0.0, _eye_size)
		var brow_place := BROW_PLACE * Vector2(side, 1.0) + Vector2(0.0, _brow_lift)
		_place(_brows[i], brow_place + _slide / 2.0, _brow_turn * side, Vector2.ONE)
	_show_mouth(look)


func _show_mouth(look: Look) -> void:
	var is_talking := _shown_voice > MIN_VOICE
	var mouth := _get_material(MOUTH_TALK if is_talking else look.mouth)
	if _mouth.material_override != mouth:
		# Between two words there is no pop, or the mouth would jump all the time.
		var was_talking := _mouth.material_override == _get_material(MOUTH_TALK)
		_mouth_size = 1.0 if is_talking or was_talking else MOUTH_POP
		_mouth.material_override = mouth
	if not is_talking:
		_place(_mouth, MOUTH_PLACE + _slide / 2.0, 0.0, Vector2.ONE * _mouth_size)
		return
	var size := QUIET_MOUTH.lerp(LOUD_MOUTH, _shown_voice)
	var place := Vector2(MOUTH_PLACE.x, UPPER_LIP - HALF_MOUTH * size.y)
	_place(_mouth, place + _slide / 2.0, 0.0, size, lerpf(FLAT_DEPTH, 1.0, _shown_voice))


func _place(
	piece: MeshInstance3D, angles: Vector2, turn: float, size: Vector2, depth: float = 1.0
) -> void:
	var basis_there := Basis(Vector3.UP, angles.x) * Basis(Vector3.RIGHT, angles.y)
	basis_there *= Basis(Vector3.BACK, turn)
	piece.basis = basis_there * Basis.from_scale(Vector3(size.x, size.y, depth))


func _get_material(drawing: Texture2D) -> StandardMaterial3D:
	if not _materials.has(drawing):
		_materials[drawing] = make_material(drawing)
	return _materials[drawing]
