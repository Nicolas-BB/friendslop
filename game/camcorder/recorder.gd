class_name Recorder
extends Node
## Records the clips of its [Camcorder] and shows the state with the red light: blinking
## during the countdown, lit while recording.
##
## In a match only the host records (FR4-B). [CamcorderSync] sends the clips to the others and
## shows them the state.

signal clip_added(clip: Clip)
signal clip_erased(clip: Clip)
## On the other PCs: the player wants to erase a clip, and the host has to know.
signal erase_asked(clip: Clip)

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
## How long the countdown or the recording has been going, in seconds.
var time := 0.0
var clips: Array[Clip] = []
## Of the clips, to never repeat one.
var last_id := 0
var _current: Clip

@onready var _camcorder: Camcorder = owner
@onready var _light: MeshInstance3D = owner.get_node("PanTilt/RecordLight")
@onready var _room: Node3D = _camcorder.owner
@onready var _sounds: RoomSounds = _room.get_node("RoomSounds")


func _ready() -> void:
	# After everything has moved in this tick.
	process_physics_priority = 100
	_sounds.played.connect(_on_sound_played)
	_update_light()


func _physics_process(delta: float) -> void:
	if state == State.IDLE or not multiplayer.is_server():
		return
	if state == State.COUNTDOWN:
		if int(time + delta) > int(time) and time + delta < COUNTDOWN_TIME:
			_beep()
		time += delta
		if time >= COUNTDOWN_TIME:
			_start_recording()
		_update_light()
		return
	# The connection was lost while the host was recording: there is no clip on this PC.
	if _current == null:
		stop()
		return
	_current.add_frame(_camcorder.lens.global_transform, _room)
	time = _current.get_length()
	if time >= MAX_CLIP_TIME:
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
		time = 0.0
		_beep()
	_update_light()


func stop() -> void:
	var clip := _current
	_current = null
	state = State.IDLE
	_update_light()
	if clip != null:
		_beep()
		clip.trim_voices()
		if clip.get_length() >= MIN_CLIP_TIME:
			last_id += 1
			clip.id = last_id
			add(clip)


func add(clip: Clip) -> void:
	clips.append(clip)
	clip_added.emit(clip)


## The player of this PC erases a clip. On the other PCs, it only goes when the host says so.
func erase(clip: Clip) -> void:
	if multiplayer.is_server():
		remove(clip)
	else:
		erase_asked.emit(clip)


func remove(clip: Clip) -> void:
	clips.erase(clip)
	clip_erased.emit(clip)


## Returns null when it was already erased.
func find_clip(id: int) -> Clip:
	for clip in clips:
		if clip.id == id:
			return clip
	return null


## The other PCs only: what the host said.
func show_state(new_state: State, new_time: float) -> void:
	state = new_state
	time = new_time
	_update_light()


func is_full() -> bool:
	return clips.size() >= MAX_CLIPS


## What the screen of the camera says.
func get_status_text() -> String:
	match state:
		State.COUNTDOWN:
			return "Grava em %d" % ceili(COUNTDOWN_TIME - time)
		State.RECORDING:
			return "● GRAVANDO  %d s" % ceili(MAX_CLIP_TIME - time)
	if is_full():
		return "Memória cheia: %d de %d trechos" % [clips.size(), MAX_CLIPS]
	return "Trechos: %d de %d" % [clips.size(), MAX_CLIPS]


func _on_sound_played(sound: SoundBank.Sound, at: Vector3, strength: float, pitch: float) -> void:
	if _current != null:
		_current.add_sound(sound, at, strength, pitch)


## Host only: what a player said, to be heard [param delay] ticks from now. What arrives after
## the end of the recording is forgotten.
func add_voice(player_id: int, samples: PackedByteArray, is_start: bool, delay: int) -> void:
	if _current != null:
		_current.add_voice(player_id, samples, is_start, delay)


## Only outside the clips: before they start and after they end.
func _beep() -> void:
	_sounds.play_for_all(SoundBank.Sound.BEEP, _camcorder.global_position, 1.0, 1.0)


func _start_recording() -> void:
	_beep()
	_current = Clip.new()
	state = State.RECORDING
	time = 0.0


func _update_light() -> void:
	var is_on := state == State.RECORDING
	if state == State.COUNTDOWN:
		is_on = fmod(time * BLINKS_PER_SECOND, 1.0) < 0.5
	var material: StandardMaterial3D = _light.material_override
	material.albedo_color = LIGHT_ON if is_on else LIGHT_OFF
	material.emission_enabled = is_on
