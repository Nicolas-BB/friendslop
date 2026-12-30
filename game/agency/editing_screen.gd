class_name EditingScreen
extends CanvasLayer
## The window of the [EditingComputer]: shows the request of the client, takes a whole clip
## dragged to each scene of the script (D4-B, M2-A, TE1-B) and plays the finished commercial.

enum Mode { CLOSED, EDITING, PLAYING, END_CARD }

const CLIP_CARD := preload("res://game/agency/clip_card.tscn")
const PLAY_ICON := preload("res://game/agency/play.svg")
const PAUSE_ICON := preload("res://game/agency/pause.svg")
const END_CARD_TIME := 3.5
## Where the picture goes in the window while editing: left, top, right and bottom, from 0 to 1.
const PREVIEW_AREA: Array[float] = [0.395, 0.06, 0.965, 0.63]
const FULL_AREA: Array[float] = [0.0, 0.0, 1.0, 1.0]
const NO_SCENE := -1
## The size of the game window that the sizes of the texts were chosen for.
const DESIGN_SIZE := Vector2(1152.0, 648.0)
## Notes on each control with the sizes it has in that window.
const FONT_META := &"design_font_size"
const SIZE_META := &"design_minimum_size"
const HINT := "E: montar o comercial"

var mode := Mode.CLOSED
var _computer: EditingComputer
## The scene on the picture, or [constant NO_SCENE] while it shows a clip of the list.
var _scene := 0
## The clip on the picture, or null.
var _shown: Clip
var _time := 0.0
var _is_paused := false
## The mouse is holding the time bar.
var _is_seeking := false
var _thumbnails: Dictionary[Clip, ClipThumbnail] = {}

@onready var _hint: Label = $Hint
@onready var _window: Control = $Window
@onready var _briefing: Label = $Window/Note/Texts/Briefing
@onready var _status: Label = $Window/Status
@onready var _screen: SubViewportContainer = $Window/Screen
@onready var _viewport: SubViewport = $Window/Screen/Viewport
@onready var _stage: ClipStage = $Window/Screen/Viewport/Stage
@onready var _scene_slots: HBoxContainer = $Window/Scenes
@onready var _clip_cards: GridContainer = $Window/ClipsPanel/List/Scroll/Clips
@onready var _pause_button: Button = $Window/Controls/Pause
@onready var _bar: HSlider = $Window/Controls/Bar
@onready var _clock: Label = $Window/Controls/Clock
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
	_pause_button.pressed.connect(func() -> void: _set_paused(not _is_paused))
	_bar.drag_started.connect(func() -> void: _is_seeking = true)
	_bar.drag_ended.connect(func(_changed: bool) -> void: _is_seeking = false)
	_bar.value_changed.connect(_seek)
	_window.resized.connect(_fit_texts)
	for i in _scene_slots.get_child_count():
		var slot: SceneSlot = _scene_slots.get_child(i)
		slot.pressed.connect(_select_scene.bind(i))
		slot.clip_dropped.connect(_put_clip.bind(i))
	_window.visible = false
	_hint.visible = false


func _process(delta: float) -> void:
	_hint.visible = mode == Mode.CLOSED and _find_computer() != null
	_hint.text = Player.COMPANY_NOTICE if _player.has_company else HINT
	match mode:
		Mode.EDITING:
			if _shown != null and not _is_paused and not _is_seeking:
				_time = fmod(_time + delta, _shown.get_length())
				_stage.advance(_time)
				_show_clock()
		Mode.PLAYING:
			_time += delta
			if _time < _shown.get_length():
				_stage.advance(_time)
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
		if not event.is_action_pressed("use_computer") or _player.has_company:
			return
		var computer := _find_computer()
		if computer != null:
			get_viewport().set_input_as_handled()
			open(computer)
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
	_take_thumbnails()
	_make_clip_cards()
	_edit()


func close() -> void:
	mode = Mode.CLOSED
	_is_seeking = false
	_stage.silence()
	get_viewport().gui_cancel_drag()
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
	# Or a click would reach the buttons behind it.
	_screen.mouse_filter = Control.MOUSE_FILTER_STOP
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
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place_screen(PREVIEW_AREA)
	_select_scene(_find_empty_scene())


## The first scene with no clip, or the first of all when none is empty.
func _find_empty_scene() -> int:
	return maxi(_computer.chosen.find(null), 0)


func _select_scene(index: int) -> void:
	_scene = index
	_show_clip(_computer.chosen[index])
	_update_texts()


func _look_at_clip(clip: Clip) -> void:
	_scene = NO_SCENE
	_show_clip(clip)
	_update_texts()


func _put_clip(clip: Clip, index: int) -> void:
	_computer.chosen[index] = clip
	_select_scene(index)


func _show_clip(clip: Clip) -> void:
	_shown = clip
	_time = 0.0
	_screen.visible = clip != null
	_pause_button.disabled = clip == null
	_bar.editable = clip != null
	_bar.set_value_no_signal(0.0)
	if clip != null:
		_bar.max_value = clip.get_length()
		_stage.load_clip(clip, _player.get_world_3d().environment)
	_set_paused(false)
	_show_clock()


func _set_paused(is_paused: bool) -> void:
	_is_paused = is_paused
	_pause_button.icon = PLAY_ICON if is_paused else PAUSE_ICON


## Goes to the moment chosen on the time bar.
func _seek(time: float) -> void:
	_time = time
	_stage.show_time(time)
	_show_clock()


func _show_clock() -> void:
	var length := _shown.get_length() if _shown != null else 0.0
	_bar.set_value_no_signal(_time)
	_clock.text = "00:%02d / 00:%02d" % [floori(_time), roundi(length)]


func _place_screen(area: Array[float]) -> void:
	_screen.anchor_left = area[0]
	_screen.anchor_top = area[1]
	_screen.anchor_right = area[2]
	_screen.anchor_bottom = area[3]


## A clip never changes, so each one is drawn only the first time it is needed.
func _take_thumbnails() -> void:
	var clips := _computer.get_clips()
	for clip: Clip in _thumbnails.keys():
		if clip not in clips:
			_thumbnails[clip].queue_free()
			_thumbnails.erase(clip)
	for clip in clips:
		if not _thumbnails.has(clip):
			var thumbnail := ClipThumbnail.new()
			$Thumbnails.add_child(thumbnail)
			thumbnail.take(clip, _player.get_world_3d().environment)
			_thumbnails[clip] = thumbnail


func _make_clip_cards() -> void:
	for card in _clip_cards.get_children():
		_clip_cards.remove_child(card)
		card.queue_free()
	var clips := _computer.get_clips()
	for i in clips.size():
		var card: ClipCard = CLIP_CARD.instantiate()
		var title := "%d · %s" % [i + 1, _format_length(clips[i])]
		card.setup(clips[i], title, _thumbnails[clips[i]].get_texture())
		card.pressed.connect(_look_at_clip.bind(clips[i]))
		_clip_cards.add_child(card)
	_fit_texts()


## The places follow the size of the window by themselves, but not the texts.
func _fit_texts() -> void:
	var ratio := _window.size / DESIGN_SIZE
	var factor := minf(ratio.x, ratio.y)
	for control: Control in _window.find_children("*", "Control", true, false):
		if not control.has_meta(SIZE_META):
			control.set_meta(SIZE_META, control.custom_minimum_size)
			if control.has_theme_font_size_override("font_size"):
				control.set_meta(FONT_META, control.get_theme_font_size("font_size"))
		control.custom_minimum_size = control.get_meta(SIZE_META) * factor
		if control.has_meta(FONT_META):
			var font_size := maxi(roundi(control.get_meta(FONT_META) * factor), 1)
			control.add_theme_font_size_override("font_size", font_size)


func _update_texts() -> void:
	var clips := _computer.get_clips()
	for card: ClipCard in _clip_cards.get_children():
		card.button_pressed = card.clip == _shown
	for i in _scene_slots.get_child_count():
		var slot: SceneSlot = _scene_slots.get_child(i)
		var clip := _computer.chosen[i]
		var content := "Arraste um trecho aqui"
		var picture: Texture2D = null
		if clip != null:
			content = "Trecho %d · %s" % [clips.find(clip) + 1, _format_length(clip)]
			picture = _thumbnails[clip].get_texture()
		slot.show_content("%d. %s" % [i + 1, EditingComputer.SCENES[i]], content, picture)
		slot.button_pressed = i == _scene
	_play_button.disabled = not _computer.is_complete()
	if clips.is_empty():
		_status.text = "Nenhum trecho gravado. Grave as cenas com a filmadora e volte aqui."
	elif _computer.is_complete():
		_status.text = "Tudo pronto! Assista ao comercial, ou arraste outro trecho para trocar."
	else:
		var empty := _find_empty_scene()
		_status.text = (
			"Arraste um trecho até a cena %d: %s" % [empty + 1, EditingComputer.SCENES[empty]]
		)


func _get_briefing_text() -> String:
	return (
		"Cliente: %s\n\nProduto: %s\n\n“%s”"
		% [EditingComputer.CLIENT, EditingComputer.PRODUCT, EditingComputer.REQUEST]
	)


func _format_length(clip: Clip) -> String:
	return ("%.1f s" % clip.get_length()).replace(".", ",")


## The computer in the middle of the screen. With the camcorder in the hands, the same key
## records.
func _find_computer() -> EditingComputer:
	if not _player.can_act() or _grabber.held is Camcorder:
		return null
	return _grabber.get_collider() as EditingComputer
