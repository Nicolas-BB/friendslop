class_name TimelineRuler
extends Control
## The seconds of the whole commercial, right above the scenes (EF1-A), and the line of the
## moment on the picture. A click or a drag goes to another moment.
##
## Each scene is as wide as its clip is long, but never too narrow to read. So the seconds may
## be closer together in one scene than in another, and an empty scene has none.

signal moment_chosen(time: float)
## The mouse took the line or let it go.
signal held(is_held: bool)

const LINE_COLOR := Color(0.62, 0.62, 0.69)
const HEAD_COLOR := Color(1.0, 0.85, 0.4)
const HEAD_WIDTH := 3.0
## Parts of the height of the ruler.
const FONT_SIZE := 0.52
const TICK_HEIGHT := 0.3
## The least room for a number, in heights of the ruler.
const NUMBER_ROOM := 1.3
## How wide an empty scene is, as if it had a clip of this many seconds.
const EMPTY_LENGTH := 5.0
const NO_HEAD := -1.0

## The [SceneSlot] of each scene, in order. It starts at the same place as the ruler.
@export var slots: HBoxContainer
## The line of the moment goes down to the end of this one.
@export var last_row: Control

## In seconds, 0 for the empty scenes.
var _lengths: Array[float] = []
var _head := NO_HEAD


func _ready() -> void:
	slots.sort_children.connect(queue_redraw)


func show_lengths(lengths: Array[float]) -> void:
	if lengths == _lengths:
		return
	_lengths = lengths
	for i in lengths.size():
		var slot: Control = slots.get_child(i)
		slot.size_flags_stretch_ratio = lengths[i] if lengths[i] > 0.0 else EMPTY_LENGTH
	queue_redraw()


## [param time] is a moment of the commercial, or [constant NO_HEAD] to hide the line.
func show_head(time: float) -> void:
	if _head != time:
		_head = time
		queue_redraw()


## Where [param time] of the commercial is, from the left of the ruler.
func get_x(time: float) -> float:
	var x := 0.0
	for i in _lengths.size():
		if _lengths[i] <= 0.0:
			continue
		var slot: Control = slots.get_child(i)
		if time < _lengths[i]:
			return slot.position.x + slot.size.x * time / _lengths[i]
		x = slot.position.x + slot.size.x
		time -= _lengths[i]
	return x


## The opposite of [method get_x]. Over an empty scene it is the start of the next one.
func get_time(x: float) -> float:
	var start := 0.0
	for i in _lengths.size():
		if _lengths[i] <= 0.0:
			continue
		var slot: Control = slots.get_child(i)
		var part := (x - slot.position.x) / slot.size.x
		if part < 1.0:
			return start + maxf(part, 0.0) * _lengths[i]
		start += _lengths[i]
	return start


func _get_total() -> float:
	var total := 0.0
	for length in _lengths:
		total += length
	return total


func _gui_input(event: InputEvent) -> void:
	if _get_total() <= 0.0:
		return
	var button := event as InputEventMouseButton
	var motion := event as InputEventMouseMotion
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		held.emit(button.pressed)
		if button.pressed:
			moment_chosen.emit(get_time(button.position.x))
	elif motion != null and motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
		moment_chosen.emit(get_time(motion.position.x))


func _draw() -> void:
	var font := get_theme_default_font()
	var font_size := maxi(roundi(size.y * FONT_SIZE), 1)
	var number_end := -INF
	for second in ceili(_get_total()):
		var x := get_x(second)
		draw_line(Vector2(x, size.y * (1.0 - TICK_HEIGHT)), Vector2(x, size.y), LINE_COLOR, 1.0)
		if x >= number_end:
			var at := Vector2(x, size.y * (1.0 - TICK_HEIGHT) - 1.0)
			draw_string(
				font, at, str(second), HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, LINE_COLOR
			)
			number_end = x + size.y * NUMBER_ROOM
	if _head >= 0.0:
		var x := get_x(_head)
		var bottom := last_row.position.y + last_row.size.y - position.y
		draw_line(Vector2(x, 0.0), Vector2(x, bottom), HEAD_COLOR, HEAD_WIDTH)
