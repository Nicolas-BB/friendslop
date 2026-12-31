class_name FakeMicrophone
extends Microphone
## Always hears the same number, and never touches the real microphone.

var said := 0


static func make_samples(value: int, count: int) -> PackedByteArray:
	var samples := PackedByteArray()
	samples.resize(count * BYTES_PER_SAMPLE)
	for i in count:
		samples.encode_s16(i * BYTES_PER_SAMPLE, value)
	return samples


func open() -> void:
	is_open = true


func close() -> void:
	is_open = false


## As much as fits in one physics tick.
func read() -> PackedByteArray:
	return make_samples(said, RATE / Engine.physics_ticks_per_second)
