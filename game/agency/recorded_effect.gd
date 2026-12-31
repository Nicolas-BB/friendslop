class_name RecordedEffect
extends RefCounted
## A sound that someone recorded over the commercial with the microphone (SOM2-A). It belongs
## to the scene where it starts, so it follows that scene when the ones before change (EF3-A).

## In seconds (EF4-A). Shorter than the first is only a click by mistake.
const MIN_TIME := 0.2
const MAX_TIME := 5.0
const MAX_SIZE := int(MAX_TIME * Microphone.RATE) * Microphone.BYTES_PER_SAMPLE
## How many columns the drawing of the sound has, and how many samples are looked at in each.
const PEAKS := 32
const LOOKS_PER_PEAK := 50

## Given by the host.
var id := 0
var scene := 0
## Seconds from the beginning of the scene.
var start := 0.0
## From 0 to 1 (SOM3-A).
var volume := 1.0
## As the [Microphone] gives them.
var samples := PackedByteArray()
var _peaks := PackedFloat32Array()


static func is_sound(bytes: PackedByteArray) -> bool:
	return (
		bytes.size() >= int(MIN_TIME * Microphone.RATE) * Microphone.BYTES_PER_SAMPLE
		and bytes.size() <= MAX_SIZE
		and bytes.size() % Microphone.BYTES_PER_SAMPLE == 0
	)


## In seconds.
func get_length() -> float:
	return samples.size() / float(Microphone.BYTES_PER_SAMPLE * Microphone.RATE)


func is_silent() -> bool:
	return samples.count(0) == samples.size()


## The loudest of each part of the sound, from 0 to 1, to draw it.
func get_peaks() -> PackedFloat32Array:
	if _peaks.is_empty():
		var count := samples.size() / Microphone.BYTES_PER_SAMPLE
		for i in PEAKS:
			var peak := 0
			for k in LOOKS_PER_PEAK:
				var place := int((i + k / float(LOOKS_PER_PEAK)) * count / PEAKS)
				peak = maxi(peak, absi(samples.decode_s16(place * Microphone.BYTES_PER_SAMPLE)))
			# The root makes a low voice visible too.
			_peaks.append(sqrt(peak / Microphone.MAX_SAMPLE))
	return _peaks
