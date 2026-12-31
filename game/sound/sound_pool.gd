class_name SoundPool
extends Node3D
## Plays the sounds of the [SoundBank] at a place of the scene: far ones are quieter, and it
## is possible to hear which side they come from (SJ3-A). Who hears is the camera.

## How many sounds play at the same time. One more takes the place of the oldest.
const VOICES := 16
## Up to this distance, in meters, a sound is as loud as it gets, and past the other it is gone.
const NEAR_DISTANCE := 3.0
const FAR_DISTANCE := 25.0
const MIN_STRENGTH := 0.05

## Of the next sounds, from 0 to 1.
var volume := 1.0
var _voices: Array[AudioStreamPlayer3D] = []
var _next := 0


func _ready() -> void:
	for i in VOICES:
		var voice := AudioStreamPlayer3D.new()
		voice.unit_size = NEAR_DISTANCE
		voice.max_distance = FAR_DISTANCE
		add_child(voice)
		_voices.append(voice)


## [param strength] goes from 0 to 1.
func play(sound: SoundBank.Sound, at: Vector3, strength := 1.0, pitch := 1.0) -> void:
	if volume <= 0.0:
		return
	var voice := _voices[_next]
	_next = (_next + 1) % VOICES
	voice.stream = SoundBank.STREAMS[sound]
	voice.global_position = at
	var level := SoundBank.VOLUMES[sound] + linear_to_db(clampf(strength, MIN_STRENGTH, 1.0))
	level += linear_to_db(volume)
	voice.volume_db = level
	# Or the engine would go on raising it from the near distance to the ear, and a light
	# knock in the hands would be as loud as a hard one.
	voice.max_db = level
	voice.pitch_scale = pitch
	voice.play()


func silence() -> void:
	for voice in _voices:
		voice.stop()
