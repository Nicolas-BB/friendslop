class_name TripStage
extends Node3D
## The street of the trip (VG4-A): the car leaves one place, drives for as long as it takes to
## load the other one, and arrives. What is along the street repeats, so it never ends.

signal arrived

## In m/s and m/s².
const TOP_SPEED := 14.0
const SPEED_UP := 6.0
const BRAKE := 9.0
## The other place shows up this far ahead of the car, still out of the picture.
const ARRIVE_DISTANCE := 27.0
## In seconds: the key turns before the car starts to move, and the handbrake comes after it
## stops (PR5-A).
const START_REST := 1.15
const STOP_REST := 0.8
## The tires squeal when the car brakes and gets slower than this, in m/s.
const SKID_SPEED := 4.0
## The engine when the car is almost stopped and at [constant TOP_SPEED].
const ENGINE_PITCH := Vector2(0.7, 1.15)
const ENGINE_VOLUME := Vector2(0.06, 0.2)
## How much of the volume can change in a second.
const ENGINE_FADE := 0.25
## The picture follows the car, a little late. Bigger is closer.
const FOLLOW_RATE := 2.5
## After this many meters the street is the same again.
const STREET_LENGTH := 48.0
## Nothing of the street is this close to the middle of a place.
const CLEARANCE := 8.5
const WHEEL_RADIUS := 0.32
const WHEELS: Array[String] = ["FR", "FL", "BR", "BL"]
## How much the car leans back when it speeds up, in radians for each m/s².
const LEAN := 0.006
## The first frames of a place can take long, and the car would jump.
const MAX_DELTA := 0.05

var _speed := 0.0
var _lean := 0.0
var _rest := START_REST
var _has_skidded := false
## Where the car stops. Infinite while the other place is not ready.
var _stop := INF
var _destination: Node3D
var _has_arrived := false

@onready var _car: Node3D = $Car
@onready var _camera: Node3D = $View
@onready var _ground: Node3D = $Ground
@onready var _start_sound: AudioStreamPlayer = $StartSound
@onready var _engine_sound: AudioStreamPlayer = $EngineSound
@onready var _skid_sound: AudioStreamPlayer = $SkidSound
@onready var _handbrake_sound: AudioStreamPlayer = $HandbrakeSound
@onready var _fronts: Dictionary[Travel.Place, Node3D] = {
	Travel.Place.AGENCY: $Agency, Travel.Place.NEIGHBORHOOD: $Plaza
}


func _ready() -> void:
	for place in _fronts:
		_fronts[place].visible = false
	(_engine_sound.stream as AudioStreamOggVorbis).loop = true
	_engine_sound.volume_linear = 0.0
	_place_street()


func _process(delta: float) -> void:
	if _destination == null or _has_arrived:
		return
	var step := minf(delta, MAX_DELTA)
	if _rest > 0.0:
		_rest -= step
		_fade_engine(0.0, step)
		if _rest > 0.0:
			return
		if _is_at_the_stop():
			_has_arrived = true
			arrived.emit()
		else:
			_engine_sound.play()
		return
	_drive(step)
	_place_street()
	if _is_at_the_stop():
		_rest = STOP_REST
		_handbrake_sound.play()


## Starts to drive from one place to the other.
func leave(from: Travel.Place, to: Travel.Place) -> void:
	_destination = _fronts[to]
	_fronts[from].visible = true
	_start_sound.play()


## The place is ready. Emits [signal arrived] when the car is there.
func arrive() -> void:
	_stop = _car.position.x + ARRIVE_DISTANCE
	_destination.position.x = _stop
	_destination.visible = true


func _is_at_the_stop() -> bool:
	# The position is rounded, so it may never be exactly there.
	return _stop - _car.position.x < 0.01


func _drive(step: float) -> void:
	var left := _stop - _car.position.x
	# The fastest that still stops in time.
	var limit := maxf(sqrt(2.0 * BRAKE * left), 0.3) if is_finite(_stop) else TOP_SPEED
	var new_speed := minf(minf(_speed + SPEED_UP * step, TOP_SPEED), limit)
	var acceleration := (new_speed - _speed) / step
	_speed = new_speed
	var effort := _speed / TOP_SPEED
	_engine_sound.pitch_scale = lerpf(ENGINE_PITCH.x, ENGINE_PITCH.y, effort)
	_fade_engine(lerpf(ENGINE_VOLUME.x, ENGINE_VOLUME.y, effort), step)
	if acceleration < 0.0 and _speed < SKID_SPEED and not _has_skidded:
		_has_skidded = true
		_skid_sound.play()
	var distance := minf(_speed * step, left)
	_car.position.x += distance
	_lean = lerpf(_lean, -acceleration * LEAN, 1.0 - exp(-8.0 * step))
	_car.rotation.x = _lean
	for wheel in WHEELS:
		for part: String in ["Wheel", "Rim"]:
			var node: Node3D = _car.get_node(part + wheel)
			node.rotate_object_local(Vector3.UP, distance / WHEEL_RADIUS)
	# At a steady speed the car stays in the middle.
	var target := _car.position.x + _speed / FOLLOW_RATE
	_camera.position.x = lerpf(target, _camera.position.x, exp(-FOLLOW_RATE * step))


func _fade_engine(volume: float, step: float) -> void:
	_engine_sound.volume_linear = move_toward(
		_engine_sound.volume_linear, volume, ENGINE_FADE * step
	)


func _place_street() -> void:
	var middle := _camera.position.x
	_ground.position.x = middle
	for piece: Node3D in $Street.get_children():
		var half := STREET_LENGTH / 2.0
		piece.position.x = middle + wrapf(piece.position.x - middle, -half, half)
		piece.visible = piece.is_in_group(&"road") or not _is_in_a_place(piece.position.x)


func _is_in_a_place(x: float) -> bool:
	for place in _fronts:
		var front := _fronts[place]
		if front.visible and absf(x - front.position.x) < CLEARANCE:
			return true
	return false
