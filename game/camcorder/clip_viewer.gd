class_name ClipViewer
extends CanvasLayer
## Shows the clips of a camcorder on the full screen, one at a time and repeating (V1-A),
## and erases the bad ones (V2-A).

var _recorder: Recorder
## The clip on the screen, its place in the list and how many there were.
var _clip: Clip
var _index := 0
var _count := 0
var _time := 0.0
## Erasing asks for the key twice, because it cannot be undone.
var _confirming_erase := false

@onready var _stage: ClipStage = $Screen/Viewport/Stage
@onready var _title: Label = $Title
@onready var _help: Label = $Help
@onready var _progress: ProgressBar = $Progress
@onready var _player: Player = owner


func _ready() -> void:
	close()


func _process(delta: float) -> void:
	_follow_clips()
	if not is_open():
		return
	var length := _clip.get_length()
	_time = fmod(_time + delta, length)
	_stage.advance(_time)
	_progress.value = _time / length


func _physics_process(_delta: float) -> void:
	# Someone knocked the player down while they were watching.
	if not _player.is_standing():
		close()


func _unhandled_input(event: InputEvent) -> void:
	# The mouse buttons still hold the camcorder, and Esc still frees the mouse.
	if event is InputEventMouseButton or event.is_action("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed("watch_clips"):
		close()
	elif event.is_action_pressed("move_left"):
		_show_clip(_index - 1)
	elif event.is_action_pressed("move_right"):
		_show_clip(_index + 1)
	elif event.is_action_pressed("erase_clip"):
		_erase()


func is_open() -> bool:
	return visible


## Starts with the newest clip, the one the player wants to check.
func open(recorder: Recorder) -> void:
	_recorder = recorder
	_set_active(true)
	_show_clip(recorder.clips.size() - 1)


func close() -> void:
	_stage.silence()
	_set_active(false)


func _set_active(active: bool) -> void:
	visible = active
	set_process(active)
	set_physics_process(active)
	set_process_unhandled_input(active)
	# The real scene is covered, so drawing it would be a waste.
	get_viewport().disable_3d = active
	$Screen/Viewport.render_target_update_mode = (
		SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED
	)


func _show_clip(index: int) -> void:
	_count = _recorder.clips.size()
	_index = wrapi(index, 0, _count)
	_clip = _recorder.clips[_index]
	_time = 0.0
	_confirming_erase = false
	_stage.load_clip(_clip, _player.get_parent())
	_update_texts()


## The others may record and erase while this player watches.
func _follow_clips() -> void:
	var clips := _recorder.clips
	if clips.size() == _count and clips[_index] == _clip:
		return
	var place := clips.find(_clip)
	if clips.is_empty():
		close()
	elif place < 0:
		_show_clip(mini(_index, clips.size() - 1))
	else:
		_count = clips.size()
		_index = place
		_update_texts()


func _erase() -> void:
	if not _confirming_erase:
		_confirming_erase = true
		_update_texts()
		return
	_confirming_erase = false
	_update_texts()
	_recorder.erase(_clip)
	_follow_clips()


func _update_texts() -> void:
	_title.text = "Trecho %d de %d  ·  %.1f s" % [_index + 1, _count, _clip.get_length()]
	_title.text = _title.text.replace(".", ",")
	if _confirming_erase:
		_help.text = "Apagar este trecho?  X: apagar de vez   A / D: cancelar"
	else:
		_help.text = "A / D: trocar de trecho   X: apagar   R: fechar"
