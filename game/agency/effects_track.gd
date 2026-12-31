class_name EffectsTrack
extends Control
## The recorded effects as blocks below the scenes, in the same places as the seconds of the
## [TimelineRuler]. A click selects a block and a drag takes it to another moment (SOM2-A).

## Null when the click was on no block.
signal effect_selected(effect: RecordedEffect)
signal effect_moved(effect: RecordedEffect, time: float)

const BACK_COLOR := Color(0.055, 0.055, 0.07)
const BLOCK_COLOR := Color(0.78, 0.27, 0.4)
const WAVE_COLOR := Color(1.0, 0.86, 0.88)
const HINT_COLOR := Color(0.62, 0.62, 0.69)
const RADIUS := 6
const HINT := "Os efeitos que vocês gravarem aparecem aqui"
## Blocks at the same moment go one below the other, up to this many. More than that overlap.
const MAX_LANES := 4
const LANE_GAP := 2.0
const MIN_WIDTH := 8.0

## It starts at the same place as this track.
@export var ruler: TimelineRuler

var selected: RecordedEffect:
	set(value):
		selected = value
		queue_redraw()
var _computer: EditingComputer
## The block under the mouse button, how far from its left side, and where it is now.
var _held: RecordedEffect
var _held_from := 0.0
var _held_x := 0.0
var _has_moved := false


func _ready() -> void:
	ruler.draw.connect(queue_redraw)


func show_effects(computer: EditingComputer) -> void:
	_computer = computer
	if _held not in computer.effects:
		_held = null
	queue_redraw()


func let_go() -> void:
	_held = null
	queue_redraw()


## The place of each block. The effects of an empty scene have none.
func get_blocks() -> Dictionary[RecordedEffect, Rect2]:
	var blocks: Dictionary[RecordedEffect, Rect2] = {}
	if _computer == null:
		return blocks
	var effects := _computer.effects.filter(
		func(effect: RecordedEffect) -> bool: return _computer.get_moment(effect) >= 0.0
	)
	effects.sort_custom(
		func(a: RecordedEffect, b: RecordedEffect) -> bool:
			return _computer.get_moment(a) < _computer.get_moment(b)
	)
	# Where each lane is free again.
	var ends: Array[float] = []
	var lanes: Dictionary[RecordedEffect, int] = {}
	for effect: RecordedEffect in effects:
		var moment := _computer.get_moment(effect)
		var left := ruler.get_x(moment)
		var right := maxf(ruler.get_x(moment + effect.get_length()), left + MIN_WIDTH)
		var lane := 0
		while lane < ends.size() and ends[lane] > left:
			lane += 1
		lane = mini(lane, MAX_LANES - 1)
		if lane == ends.size():
			ends.append(right)
		ends[lane] = maxf(ends[lane], right)
		lanes[effect] = lane
		blocks[effect] = Rect2(left, 0.0, right - left, 0.0)
	for effect in blocks:
		var height := size.y / ends.size()
		blocks[effect].position.y = lanes[effect] * height
		blocks[effect].size.y = height - LANE_GAP
	if _held != null and _has_moved and blocks.has(_held):
		blocks[_held].position.x = _held_x
	return blocks


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	var motion := event as InputEventMouseMotion
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			_take(button.position)
		elif _held != null:
			var effect := _held
			_held = null
			if _has_moved:
				effect_moved.emit(effect, ruler.get_time(_held_x))
			queue_redraw()
	elif motion != null and _held != null and motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_held_x = clampf(motion.position.x - _held_from, 0.0, size.x)
		_has_moved = true
		queue_redraw()


func _take(at: Vector2) -> void:
	_held = null
	_has_moved = false
	var blocks := get_blocks()
	for effect in blocks:
		# The last ones are drawn above the others.
		if blocks[effect].has_point(at):
			_held = effect
			_held_x = blocks[effect].position.x
			_held_from = at.x - _held_x
	effect_selected.emit(_held)


func _draw() -> void:
	draw_style_box(_make_box(BACK_COLOR), Rect2(Vector2.ZERO, size))
	var blocks := get_blocks()
	if blocks.is_empty():
		var font_size := maxi(roundi(size.y * 0.36), 1)
		var at := Vector2(size.y * 0.3, size.y * 0.62)
		draw_string(
			get_theme_default_font(),
			at,
			HINT,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1.0,
			font_size,
			HINT_COLOR
		)
	for effect in blocks:
		var block := blocks[effect]
		var box := _make_box(BLOCK_COLOR)
		if effect == selected:
			box.border_color = Color.WHITE
			box.set_border_width_all(2)
		draw_style_box(box, block)
		_draw_wave(effect, block)


## The louder the volume, the taller the drawing.
func _draw_wave(effect: RecordedEffect, block: Rect2) -> void:
	var peaks := effect.get_peaks()
	var step := block.size.x / peaks.size()
	for i in peaks.size():
		var height := maxf(peaks[i] * effect.volume * block.size.y * 0.8, 1.0)
		var at := block.position + Vector2(i * step + step * 0.25, (block.size.y - height) / 2.0)
		draw_rect(Rect2(at, Vector2(step * 0.5, height)), WAVE_COLOR)


func _make_box(color: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(RADIUS)
	return box
