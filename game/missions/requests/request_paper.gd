class_name RequestPaper
extends CanvasLayer
## The paper with the clues of the client, which each player opens anywhere with a key (PE3-A,
## PE7-A). It does not stop the game: who reads can still walk.

var is_open := false

@onready var _paper: Control = $Paper
@onready var _hint: Control = $Hint
@onready var _clues: Label = %Clues
@onready var _requests: ClientRequests = owner.get_node("ClientRequests")
@onready var _player: Player = owner.get_node("Player")


func _ready() -> void:
	_requests.changed.connect(_show_clues)
	_show_clues()


func _process(_delta: float) -> void:
	# A fallen player can still read.
	visible = _player.can_act() or not _player.is_standing() and not _player.is_in_menu
	_paper.visible = is_open
	_hint.visible = not is_open


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("show_requests"):
		is_open = not is_open


func _show_clues() -> void:
	_clues.text = _requests.get_text()
