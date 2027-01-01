class_name ClientMessage
extends CanvasLayer
## The answer of the client, back at the agency: the stars, the message and a comment on each
## request (NV6-A, EN5-A). It comes after the [TvScene], and each player closes their own.

signal closed

const STAR := preload("res://game/menu/icons/star.svg")
const STAR_SIZE := Vector2(52, 52)
const STAR_COLOR := Color(1.0, 0.8, 0.25)
const NO_STAR_COLOR := Color(1.0, 1.0, 1.0, 0.15)
const MAX_STARS := 5
const GRADE_NAMES: Array[String] = ["Errado", "Quase", "Certo"]
const GRADE_COLORS: Array[Color] = [
	Color(1.0, 0.45, 0.42), Color(1.0, 0.8, 0.25), Color(0.3, 0.88, 0.6)
]
const GRADE_WIDTH := 76.0

@onready var _stars: Control = %Stars
@onready var _message: Label = %Message
@onready var _comments: Control = %Comments
@onready var _close_button: Button = %Close
@onready var _player: Player = owner.get_node("Player")
@onready var _tv_scene: TvScene = owner.get_node("TvScene")


func _ready() -> void:
	visible = false
	%Client.text = EditingComputer.CLIENT
	_close_button.pressed.connect(close)


func _process(_delta: float) -> void:
	if visible or Session.travel.verdict == null:
		return
	if not Session.travel.is_covering() and not _tv_scene.is_busy():
		_open(Session.travel.verdict)
		Session.travel.verdict = null


## Comes after the player in the tree, so it gets the keys first.
func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed("ui_cancel"):
		close()


func close() -> void:
	visible = false
	_player.is_in_menu = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	closed.emit()


func _open(verdict: ClientVerdict) -> void:
	visible = true
	_player.is_in_menu = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for i in MAX_STARS:
		var star := TextureRect.new()
		star.texture = STAR
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.custom_minimum_size = STAR_SIZE
		star.self_modulate = STAR_COLOR if i < verdict.get_stars() else NO_STAR_COLOR
		_stars.add_child(star)
	_message.text = "“%s”" % verdict.get_message()
	for i in verdict.requests.size():
		_add_comment(verdict, i)


func _add_comment(verdict: ClientVerdict, index: int) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var grade := Label.new()
	grade.text = GRADE_NAMES[verdict.grades[index]]
	grade.custom_minimum_size.x = GRADE_WIDTH
	grade.add_theme_color_override("font_color", GRADE_COLORS[verdict.grades[index]])
	row.add_child(grade)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 2)
	row.add_child(texts)
	var clue := Label.new()
	clue.text = "“%s”" % ClientRequest.get_all()[verdict.requests[index]].clue
	clue.theme_type_variation = &"MutedLabel"
	texts.add_child(clue)
	var comment := Label.new()
	comment.text = verdict.get_comment(index)
	comment.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(comment)
	_comments.add_child(row)
