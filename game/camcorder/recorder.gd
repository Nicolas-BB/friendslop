class_name Recorder
extends Node
## Records the clips of its [Camcorder] and shows the state with the red light: blinking
## during the countdown, lit while recording.

enum State { IDLE, COUNTDOWN, RECORDING }

## Out of the hands there is time to run to the scene (T1-A, C5-B).
const COUNTDOWN_TIME := 3.0
## The first limits, to adjust while playing (P4-A).
const MAX_CLIP_TIME := 10.0
const MAX_CLIPS := 6
## A shorter clip is a slip of the key and is thrown away.
const MIN_CLIP_TIME := 0.5
const BLINKS_PER_SECOND := 2.0
const LIGHT_ON := Color(1.0, 0.05, 0.05)
const LIGHT_OFF := Color(0.25, 0.03, 0.03)

var state := State.IDLE
var clips: Array[Clip] = []
var _time := 0.0
var _current: Clip

@onready var _camcorder: Camcorder = owner
@onready var _light: MeshInstance3D = owner.get_node("PanTilt/RecordLight")
@onready var _sounds: RoomSounds = _camcorder.owner.get_node("RoomSounds")


func _ready() -> void:
	# After everything has moved in this tick.
	process_physics_priority = 100
	_sounds.played.connect(_on_sound_played)
	_show_light(false)


func _physics_process(delta: float) -> void:
	if state == State.IDLE:
		return
	if state == State.COUNTDOWN:
		if int(_time + delta) > int(_time) and _time + delta < COUNTDOWN_TIME:
			_beep()
		_time += delta
		_show_light(fmod(_time * BLINKS_PER_SECOND, 1.0) < 0.5)
		if _time >= COUNTDOWN_TIME:
			_start_recording()
		return
	_current.add_frame(
		_camcorder.lens.global_transform, get_tree().get_nodes_in_group(Clip.RECORDED_GROUP)
	)
	if _current.get_length() >= MAX_CLIP_TIME:
		stop()


## The record button: starts, cancels the countdown, or stops (C4-B). [param in_hands]
## skips the countdown.
func press(in_hands: bool) -> void:
	if state != State.IDLE:
		stop()
	elif is_full():
		return
	elif in_hands:
		_start_recording()
	else:
		state = State.COUNTDOWN
		_time = 0.0
		_beep()


func stop() -> void:
	var was_recording := state == State.RECORDING
	if was_recording and _current.get_length() >= MIN_CLIP_TIME:
		clips.append(_current)
	_current = null
	state = State.IDLE
	_show_light(false)
	if was_recording:
		_beep()


func is_full() -> bool:
	return clips.size() >= MAX_CLIPS


## What the screen of the camera says.
func get_status_text() -> String:
	match state:
		State.COUNTDOWN:
			return "Grava em %d" % ceili(COUNTDOWN_TIME - _time)
		State.RECORDING:
			return "● GRAVANDO  %d s" % ceili(MAX_CLIP_TIME - _current.get_length())
	if is_full():
		return "Memória cheia: %d de %d trechos" % [clips.size(), MAX_CLIPS]
	return "Trechos: %d de %d" % [clips.size(), MAX_CLIPS]


func _on_sound_played(sound: SoundBank.Sound, at: Vector3, strength: float, pitch: float) -> void:
	if state == State.RECORDING:
		_current.add_sound(sound, at, strength, pitch)


## Only outside the clips: before they start and after they end.
func _beep() -> void:
	_sounds.play(SoundBank.Sound.BEEP, _camcorder.global_position)


func _start_recording() -> void:
	_beep()
	_current = Clip.new()
	state = State.RECORDING
	_show_light(true)


func _show_light(on: bool) -> void:
	var material: StandardMaterial3D = _light.material_override
	material.albedo_color = LIGHT_ON if on else LIGHT_OFF
	material.emission_enabled = on
