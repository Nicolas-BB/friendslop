class_name EditingScreen
extends CanvasLayer
## The window of the [EditingComputer]: shows the request of the client, puts a whole clip
## in each scene of the script (D4-B, M2-A) and plays the finished commercial.

enum Mode { CLOSED, EDITING, PLAYING, END_CARD }

const END_CARD_TIME := 3.5
## Where the picture goes in the window while editing: left, top, right and bottom, from 0 to 1.
const PREVIEW_AREA: Array[float] = [0.4, 0.05, 0.97, 0.62]
const FULL_AREA: Array[float] = [0.0, 0.0, 1.0, 1.0]

var mode := Mode.CLOSED
var _computer: EditingComputer
## The scene that receives the next clip.
var _scene := 0
## The clip on the picture, or null.
var _shown: Clip
var _time := 0.0

@onready var _hint: Label = $Hint
@onready var _window: Control = $Window
@onready var _briefing: Label = $Window/Briefing
@onready var _status: Label = $Window/Status
@onready var _screen: SubViewportContainer = $Window/Screen
@onready var _viewport: SubViewport = $Window/Screen/Viewport
@onready var _stage: ClipStage = $Window/Screen/Viewport/Stage
@onready var _scene_buttons: HBoxContainer = $Window/Scenes
@onready var _clip_buttons: HBoxContainer = $Window/Clips
@onready var _play_button: Button = $Window/Play
@onready var _end_card: Control = $Window/EndCard
@onready var _player: Player = owner
@onready var _grabber: Grabber = owner.get_node("%Grabber")


func _ready() -> void:
	$Window/EndCard/Brand.text = EditingComputer.BRAND
	$Window/EndCard/Slogan.text = EditingComputer.SLOGAN
	$Window/EndCard/Client.text = EditingComputer.CLIENT
	_briefing.text = _get_briefing_text()
	_play_button.pressed.connect(play)
	for i in _scene_buttons.get_child_count():
		var button: Button = _scene_buttons.get_child(i)
		button.pressed.connect(_select_scene.bind(i))
	_window.visible = false
	_hint.visible = false


func _process(delta: float) -> void:
	_hint.visible = mode == Mode.CLOSED and _find_computer() != null
	match mode:
		Mode.EDITING:
			if _shown != null:
				_time = fmod(_time + delta, _shown.get_length())
				_stage.show_time(_time)
		Mode.PLAYING:
			_time += delta
			if _time < _shown.get_length():
				_stage.show_time(_time)
			elif _scene + 1 < _computer.chosen.size():
				_play_scene(_scene + 1)
			else:
				_show_end_card()
		Mode.END_CARD:
			_time += delta
			if _time >= END_CARD_TIME:
				_edit()


func _physics_process(_delta: float) -> void:
	# Someone knocked the player down.
	if is_open() and not _player.is_standing():
		close()


func _unhandled_input(event: InputEvent) -> void:
	if mode == Mode.CLOSED:
		if event.is_action_pressed("use_computer") and _find_computer() != null:
			get_viewport().set_input_as_handled()
			open(_find_computer())
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed("ui_cancel"):
		if mode == Mode.EDITING:
			close()
		else:
			_edit()


func is_open() -> bool:
	return mode != Mode.CLOSED


func open(computer: EditingComputer) -> void:
	_computer = computer
	_computer.forget_erased_clips()
	# The window takes the mouse, so the player would never let go.
	_grabber.release()
	_window.visible = true
	get_viewport().disable_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_edit()


func close() -> void:
	mode = Mode.CLOSED
	_window.visible = false
	get_viewport().disable_3d = false
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Shows the whole commercial: the scenes in order and the end card (N2-B).
func play() -> void:
	if not _computer.is_complete():
		return
	mode = Mode.PLAYING
	_place_screen(FULL_AREA)
	_screen.move_to_front()
	_play_scene(0)


func _play_scene(index: int) -> void:
	_scene = index
	_show_clip(_computer.chosen[index])


func _show_end_card() -> void:
	mode = Mode.END_CARD
	_time = 0.0
	_end_card.visible = true
	_end_card.move_to_front()


func _edit() -> void:
	mode = Mode.EDITING
	_end_card.visible = false
	_place_screen(PREVIEW_AREA)
	_make_clip_buttons()
	_select_scene(_find_empty_scene())


## The first scene with no clip, or the first of all when none is empty.
func _find_empty_scene() -> int:
	return maxi(_computer.chosen.find(null), 0)


func _select_scene(index: int) -> void:
	_scene = index
	_show_clip(_computer.chosen[index])
	_update_texts()


func _choose_clip(clip: Clip) -> void:
	_computer.chosen[_scene] = clip
	if _computer.is_complete():
		_show_clip(clip)
	else:
		# Goes on to the next scene, but the picture keeps the clip just chosen.
		_scene = _find_empty_scene()
		_show_clip(clip)
	_update_texts()


func _show_clip(clip: Clip) -> void:
	_shown = clip
	_time = 0.0
	_screen.visible = clip != null
	if clip != null:
		_stage.load_clip(clip, _player.get_world_3d().environment)


func _place_screen(area: Array[float]) -> void:
	_screen.anchor_left = area[0]
	_screen.anchor_top = area[1]
	_screen.anchor_right = area[2]
	_screen.anchor_bottom = area[3]


func _make_clip_buttons() -> void:
	for button in _clip_buttons.get_children():
		_clip_buttons.remove_child(button)
		button.queue_free()
	var clips := _computer.get_clips()
	for i in clips.size():
		var button := Button.new()
		button.text = "Trecho %d\n%s" % [i + 1, _format_length(clips[i])]
		button.focus_mode = Control.FOCUS_NONE
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_choose_clip.bind(clips[i]))
		_clip_buttons.add_child(button)


func _update_texts() -> void:
	var clips := _computer.get_clips()
	for i in _scene_buttons.get_child_count():
		var button: Button = _scene_buttons.get_child(i)
		var clip := _computer.chosen[i]
		var content := "vazia" if clip == null else "Trecho %d" % (clips.find(clip) + 1)
		button.text = "Cena %d: %s\n%s" % [i + 1, EditingComputer.SCENES[i], content]
		button.button_pressed = i == _scene
	_play_button.disabled = not _computer.is_complete()
	if clips.is_empty():
		_status.text = "Nenhum trecho gravado. Grave as cenas com a filmadora e volte aqui."
	elif _computer.is_complete():
		_status.text = "Tudo pronto! Assista ao comercial, ou clique numa cena para trocar o trecho."
	else:
		_status.text = (
			"Escolha o trecho da cena %d: %s" % [_scene + 1, EditingComputer.SCENES[_scene]]
		)


func _get_briefing_text() -> String:
	return (
		"PEDIDO DO CLIENTE\n\nCliente: %s\nProduto: %s\n\n“%s”"
		% [EditingComputer.CLIENT, EditingComputer.PRODUCT, EditingComputer.REQUEST]
	)


func _format_length(clip: Clip) -> String:
	return ("%.1f s" % clip.get_length()).replace(".", ",")


## The computer in the middle of the screen. With the camcorder in the hands, the same key
## records.
func _find_computer() -> EditingComputer:
	if not _player.can_act() or _grabber.held is Camcorder or _player.has_company():
		return null
	return _grabber.get_collider() as EditingComputer
