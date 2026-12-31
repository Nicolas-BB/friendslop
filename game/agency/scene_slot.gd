class_name SceneSlot
extends Button
## The place of a scene of the script in the timeline of the [EditingScreen]. It takes the
## clip that is dropped on it, and a click shows what is there.

signal clip_dropped(clip: Clip)

const RADIUS := 12
const LINE_WIDTH := 3.0
const DASH := 9.0
const EMPTY_COLOR := Color(0.055, 0.055, 0.07)
const EMPTY_LINE := Color(0.36, 0.36, 0.43)
const SELECTED_LINE := Color(0.05, 0.8, 0.55)
## Narrower than this, in heights of the slot, only the texts fit, with no picture.
const PICTURE_ROOM := 2.8

## The color of the scene while it has a clip.
@export var color := Color.WHITE

var _is_filled := false
## A clip is being dragged right over it.
var _is_target := false


func _ready() -> void:
	toggled.connect(func(_on: bool) -> void: queue_redraw())
	mouse_exited.connect(_set_target.bind(false))
	resized.connect(_fit_picture)


## Shows the clip of the scene. With no [param picture] the scene is empty.
func show_content(title: String, content: String, picture: Texture2D) -> void:
	_is_filled = picture != null
	$Row/Picture.texture = picture
	$Row/Texts/Title.text = title
	$Row/Texts/Content.text = content
	_fit_picture()
	queue_redraw()


func _fit_picture() -> void:
	$Row/Picture.visible = _is_filled and size.x >= size.y * PICTURE_ROOM


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	var fits := data is Clip
	_set_target(fits)
	return fits


func _drop_data(_at: Vector2, data: Variant) -> void:
	_set_target(false)
	clip_dropped.emit(data as Clip)


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END:
		_set_target(false)


func _draw() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color if _is_filled else EMPTY_COLOR
	if _is_target:
		box.bg_color = box.bg_color.lightened(0.25)
	box.set_corner_radius_all(RADIUS)
	if button_pressed or _is_target:
		box.border_color = SELECTED_LINE
		box.set_border_width_all(int(LINE_WIDTH))
	draw_style_box(box, Rect2(Vector2.ZERO, size))
	if not _is_filled and not button_pressed and not _is_target:
		_draw_dashes()


func _draw_dashes() -> void:
	var edge := LINE_WIDTH / 2.0
	var end := size - Vector2(edge, edge)
	var right := size.x - RADIUS
	var bottom := size.y - RADIUS
	for y: float in [edge, end.y]:
		draw_dashed_line(Vector2(RADIUS, y), Vector2(right, y), EMPTY_LINE, LINE_WIDTH, DASH)
	for x: float in [edge, end.x]:
		draw_dashed_line(Vector2(x, RADIUS), Vector2(x, bottom), EMPTY_LINE, LINE_WIDTH, DASH)


func _set_target(is_target: bool) -> void:
	if _is_target != is_target:
		_is_target = is_target
		queue_redraw()
