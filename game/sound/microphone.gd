class_name Microphone
extends RefCounted
## The microphone of this PC. It is only on between [method open] and [method close] (SOM4-A).

## Enough for a clear voice, in samples per second. Each sample takes 2 bytes.
const RATE := 16000
const BYTES_PER_SAMPLE := 2
const MAX_SAMPLE := 32767.0
## In decibels: quieter than the first is only the noise of the room, and the second is a
## shout.
const QUIET_LEVEL := -42.0
const LOUD_LEVEL := -14.0

var is_open := false
## The sum of what was heard since the last sample, how many times, and how much of the next
## sample is ready, from 0 to 1.
var _sum := 0.0
var _count := 0
var _ready_part := 0.0


## Stays closed when there is no microphone, or when Windows does not allow it.
func open() -> void:
	is_open = AudioServer.set_input_device_active(true) == OK
	_sum = 0.0
	_count = 0
	_ready_part = 0.0


func close() -> void:
	if is_open:
		AudioServer.set_input_device_active(false)
	is_open = false


## What was heard since the last time, as [method convert_frames] makes it.
func read() -> PackedByteArray:
	var heard := AudioServer.get_input_frames(AudioServer.get_input_frames_available())
	return convert_frames(heard, AudioServer.get_input_mix_rate())


## To play [param samples] again.
static func make_stream(samples: PackedByteArray) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = samples
	return stream


## How loud [param samples] are, from 0 to 1.
static func get_loudness(samples: PackedByteArray) -> float:
	if samples.is_empty():
		return 0.0
	var power := 0.0
	for i in range(0, samples.size(), BYTES_PER_SAMPLE):
		var sample := samples.decode_s16(i) / MAX_SAMPLE
		power += sample * sample
	var level := linear_to_db(sqrt(power * BYTES_PER_SAMPLE / samples.size()))
	return clampf(inverse_lerp(QUIET_LEVEL, LOUD_LEVEL, level), 0.0, 1.0)


## Turns the two sides of [param heard] into a single one, with only [constant RATE] samples
## per second: each one is the average of what came since the one before.
func convert_frames(heard: PackedVector2Array, heard_rate: float) -> PackedByteArray:
	var samples := PackedByteArray()
	samples.resize((int(heard.size() * RATE / heard_rate) + 1) * BYTES_PER_SAMPLE)
	var size := 0
	var step := minf(RATE / heard_rate, 1.0)
	for frame in heard:
		_sum += (frame.x + frame.y) / 2.0
		_count += 1
		_ready_part += step
		if _ready_part >= 1.0:
			_ready_part -= 1.0
			samples.encode_s16(size, roundi(clampf(_sum / _count, -1.0, 1.0) * MAX_SAMPLE))
			size += BYTES_PER_SAMPLE
			_sum = 0.0
			_count = 0
	samples.resize(size)
	return samples
