extends GutTest
## Smoothing the messages of the network. Each snapshot here is just the tick it was sent.


func _get_shown(buffer: SnapshotBuffer) -> float:
	return lerpf(buffer.from, buffer.to, buffer.weight)


func test_shows_nothing_before_the_first_message() -> void:
	assert_false(SnapshotBuffer.new().step())


func test_goes_evenly_with_messages_late_lost_and_out_of_order() -> void:
	seed(1)
	var buffer := SnapshotBuffer.new()
	var arrivals: Dictionary[int, Array] = {}
	for tick in 300:
		if randf() < 0.1:
			continue
		var at := tick + randi_range(0, 2)
		arrivals.get_or_add(at, []).append(tick)
	var last := -INF
	for now in 295:
		for tick: int in arrivals.get(now, []):
			buffer.add(tick, float(tick))
		if not buffer.step():
			continue
		var shown := _get_shown(buffer)
		if now > 60:
			assert_between(shown - last, 0.7, 1.3, "step at %d" % now)
			assert_between(now - shown, 3.0, 7.0, "delay at %d" % now)
		last = shown


func test_jumps_to_the_present_after_a_long_silence() -> void:
	var buffer := SnapshotBuffer.new()
	for tick in 10:
		buffer.add(tick, float(tick))
		buffer.step()
	buffer.add(500, 500.0)
	buffer.add(501, 501.0)
	buffer.step()
	buffer.add(502, 502.0)
	for i in 10:
		buffer.step()
	assert_almost_eq(_get_shown(buffer), 502.0, 1.0)
