class_name SnapshotBuffer
extends RefCounted
## Smooths what comes through the network. The messages arrive late, unevenly and at times
## out of order, so they wait here a moment and are shown a little in the past, always
## sliding from one to the next.

## How far in the past, in physics ticks: 4 are 67 ms. Less = more recent, but jumpy.
const DELAY := 4.0
## How much faster or slower time runs here to get back to that delay.
const MAX_CORRECTION := 0.25
const CORRECTION_RATE := 0.05
## Farther than this from the right moment, it jumps there at once.
const MAX_DRIFT := 30.0

## The snapshot being left behind, the next one, and how far between them, from 0 to 1.
var from: Variant
var to: Variant
var weight := 0.0
var _ticks: Array[int] = []
var _snapshots: Array = []
var _clock := 0.0
var _started := false


## [param tick] is the clock of who sent it.
func add(tick: int, snapshot: Variant) -> void:
	var i := _ticks.size()
	while i > 0 and _ticks[i - 1] >= tick:
		if _ticks[i - 1] == tick:
			return
		i -= 1
	if i == 0 and _started:
		return
	_ticks.insert(i, tick)
	_snapshots.insert(i, snapshot)


## Goes one physics tick ahead. Returns false while there is nothing to show.
func step() -> bool:
	if _ticks.is_empty():
		return false
	var goal := _ticks[-1] - DELAY
	if not _started or absf(goal - _clock) > MAX_DRIFT:
		_started = true
		_clock = goal
	else:
		# The goal walks one tick per tick too, so only the difference is corrected.
		var drift := (goal - _clock - 1.0) * CORRECTION_RATE
		_clock += 1.0 + clampf(drift, -MAX_CORRECTION, MAX_CORRECTION)
		_clock = minf(_clock, _ticks[-1])
	while _ticks.size() > 1 and _ticks[1] <= _clock:
		_ticks.pop_front()
		_snapshots.pop_front()
	from = _snapshots[0]
	to = _snapshots[mini(1, _snapshots.size() - 1)]
	var gap := _ticks[1] - _ticks[0] if _ticks.size() > 1 else 1
	weight = clampf((_clock - _ticks[0]) / gap, 0.0, 1.0)
	return true
