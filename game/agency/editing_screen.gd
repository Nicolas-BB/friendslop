class_name EditingScreen
extends CanvasLayer
## The window of the [EditingComputer]: shows the request of the client, takes a whole clip
## dragged to each scene of the script (D4-B, M2-A, TE1-B) and plays the finished commercial.
##
## In a match everyone edits together, each on their own screen (CR1-A), and the commercial
## opens for the whole room, also for who is far from the computer (CR2-A). [ComputerSync]
## takes the choices to the other PCs.
##
## While editing, the time bar and the [TimelineRuler] cover the whole commercial, and the
## video goes on from one scene to the next (EF1-A). A clip of the list plays alone.
##
## The effects are recorded over the video, which plays in silence meanwhile (EF2-A). The
## microphone is in [VoiceSync].

enum Mode { CLOSED, EDITING, PLAYING, END_CARD }

const CLIP_CARD := preload("res://game/agency/clip_card.tscn")
const PLAY_ICON := preload("res://game/agency/play.svg")
const PAUSE_ICON := preload("res://game/agency/pause.svg")
const END_CARD_TIME := 3.5
## Where the picture goes in the window while editing: left, top, right and bottom, from 0 to 1.
## It has the shape of the full screen, or the picture would not be the same there.
const PREVIEW_AREA: Array[float] = [0.4275, 0.06, 0.9325, 0.565]
const FULL_AREA: Array[float] = [0.0, 0.0, 1.0, 1.0]
const NO_SCENE := -1
## The size of the game window that the sizes of the texts were chosen for.
const DESIGN_SIZE := Vector2(1152.0, 648.0)
## Notes on each control with the sizes it has in that window.
const FONT_META := &"design_font_size"
const SIZE_META := &"design_minimum_size"

var mode := Mode.CLOSED
var _computer: EditingComputer
## The scene on the picture, or [constant NO_SCENE] while it shows a clip of the list.
var _scene := 0
## The clip on the picture, or null.
var _shown: Clip
## Of the clip on the picture, in seconds.
var _time := 0.0
var _is_paused := false
## The mouse is holding the time bar or the ruler.
var _is_seeking := false
## The mouse is holding the volume of the scene or of the effect.
var _is_mixing := false
## The effect whose volume is on the bar, or null when it is the one of the scene.
var _selected: RecordedEffect
## The effect being recorded, still with no sound, or null.
var _dub: RecordedEffect
var _dub_time := 0.0
## Something to tell the player, instead of what to do next.
var _notice := ""
## The clips or the choices changed, and the window still shows the old ones.
var _is_stale := false
var _was_recording := false
## The clips of the commercial that is playing. The others may already be changing it.
var _playing: Array[Clip] = []
var _playing_volumes: Array[float] = []
## The player was at the computer when the commercial started, and goes back there.
var _goes_back := false
var _thumbnails: Dictionary[Clip, ClipThumbnail] = {}
var _voice: VoiceSync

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
@onready var _volume_title: Label = $Window/Controls/VolumeTitle
@onready var _volume: HSlider = $Window/Controls/Volume
@onready var _erase_button: Button = $Window/Controls/Erase
@onready var _ruler: TimelineRuler = $Window/Ruler
@onready var _track: EffectsTrack = $Window/Effects
@onready var _dub_button: Button = $Window/Dub
@onready var _effects: EffectsPlayer = $Effects
@onready var _play_button: Button = $Window/Play
@onready var _end_card: Control = $Window/EndCard
@onready var _player: Player = owner
@onready var _grabber: Grabber = owner.get_node("%Grabber")
@onready var _operator: CameraOperator = owner.get_node("CameraOperator")
@onready var _clip_viewer: ClipViewer = owner.get_node("ClipViewer")
@onready var _wardrobe_screen: WardrobeScreen = owner.get_node("WardrobeScreen")


func _ready() -> void:
	$Window/EndCard/Brand.text = EditingComputer.BRAND
	$Window/EndCard/Slogan.text = EditingComputer.SLOGAN
	$Window/EndCard/Client.text = EditingComputer.CLIENT
	_briefing.text = _get_briefing_text()
	_play_button.pressed.connect(play)
	_pause_button.pressed.connect(_toggle_pause)
	_bar.drag_started.connect(_hold_time.bind(true))
	_bar.drag_ended.connect(func(_changed: bool) -> void: _hold_time(false))
	_bar.value_changed.connect(_seek)
	_ruler.held.connect(_hold_time)
	_ruler.moment_chosen.connect(_seek_commercial)
	_volume.drag_started.connect(func() -> void: _is_mixing = true)
	_volume.drag_ended.connect(_finish_mixing)
	_volume.value_changed.connect(_hear_volume)
	_track.effect_selected.connect(_select_effect)
	_track.effect_moved.connect(_move_effect)
	_erase_button.pressed.connect(func() -> void: _computer.erase_effect(_selected))
	_dub_button.pressed.connect(_toggle_dub)
	_window.resized.connect(_fit_texts)
	for i in _scene_slots.get_child_count():
		var slot: SceneSlot = _scene_slots.get_child(i)
		slot.pressed.connect(_look_at_scene.bind(i))
		slot.clip_dropped.connect(_put_clip.bind(i))
	_window.visible = false
	_hint.visible = false


func _process(delta: float) -> void:
	_hint.visible = mode == Mode.CLOSED and _find_computer() != null
	match mode:
		Mode.EDITING:
			_follow_changes()
			if _shown != null and not _is_paused and not _is_seeking:
				_go_on(delta)
			else:
				_effects.silence()
		Mode.PLAYING:
			_time += delta
			_effects.advance(_get_commercial_time())
			if _time < _shown.get_length():
				_stage.advance(_time)
			elif _scene + 1 < _playing.size():
				_play_scene(_scene + 1)
			else:
				_show_end_card()
		Mode.END_CARD:
			_time += delta
			if _time >= END_CARD_TIME:
				_leave_commercial()


func _physics_process(_delta: float) -> void:
	# Someone knocked the player down. The commercial goes on, because the fallen ones watch
	# it too.
	if mode == Mode.EDITING and not _player.is_standing():
		close()


func _exit_tree() -> void:
	# The host may close the room with this open, and the next room needs the 3D again.
	if is_open():
		get_viewport().disable_3d = false


func _unhandled_input(event: InputEvent) -> void:
	if mode == Mode.CLOSED:
		if not event.is_action_pressed("use_computer"):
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
			# Only here: the others go on watching (CR3-A).
			_leave_commercial()


func is_open() -> bool:
	return mode != Mode.CLOSED


## The computer the player is at, also while the commercial plays, or null.
func get_computer_in_use() -> EditingComputer:
	return _computer if mode == Mode.EDITING or _goes_back else null


func open(computer: EditingComputer) -> void:
	_show_window(computer)
	_computer.forget_erased_clips()
	_edit()


func _show_window(computer: EditingComputer) -> void:
	_computer = computer
	_voice = computer.owner.get_node("VoiceSync")
	if not _computer.changed.is_connected(_on_computer_changed):
		_computer.changed.connect(_on_computer_changed)
	# The window takes the mouse, so the player would never let go.
	_grabber.release()
	_window.visible = true
	get_viewport().disable_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_fit_texts()


func close() -> void:
	_let_go_of_everything()
	mode = Mode.CLOSED
	_goes_back = false
	_stage.silence()
	_effects.silence()
	get_viewport().gui_cancel_drag()
	_window.visible = false
	get_viewport().disable_3d = false
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	# The menu of Esc may be open over the commercial, and it still needs the mouse.
	if not _player.is_in_menu:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## What was being done with the mouse or the microphone ends here.
func _let_go_of_everything() -> void:
	_finish_dub()
	_is_seeking = false
	_is_mixing = false
	_selected = null
	_notice = ""
	_track.let_go()


## The play button. The commercial starts when the host says so, for everyone.
func play() -> void:
	if _computer.can_play() and _dub == null:
		_computer.premiere_asked.emit()


## Shows the whole commercial: the scenes in order and the end card (N2-B). It opens over
## whatever the player is doing.
func play_for_all(computer: EditingComputer) -> void:
	if mode == Mode.CLOSED:
		_close_the_rest()
		_show_window(computer)
	elif mode == Mode.EDITING:
		_goes_back = true
		_let_go_of_everything()
		get_viewport().gui_cancel_drag()
	mode = Mode.PLAYING
	_playing = computer.chosen.duplicate()
	_playing_volumes = computer.volumes.duplicate()
	_effects.load_effects(computer)
	_end_card.visible = false
	_place_screen(FULL_AREA)
	_screen.move_to_front()
	# Or a click would reach the buttons behind it.
	_screen.mouse_filter = Control.MOUSE_FILTER_STOP
	_play_scene(0)


## The other screens of the player, which would stay under the commercial taking the keys.
func _close_the_rest() -> void:
	if _operator.viewing != null:
		_operator.stop_viewing()
	if _clip_viewer.is_open():
		_clip_viewer.close()
	if _wardrobe_screen.is_open():
		_wardrobe_screen.close()


func _leave_commercial() -> void:
	if _goes_back and _player.is_standing():
		_goes_back = false
		_edit()
	else:
		close()


func _play_scene(index: int) -> void:
	_scene = index
	_show_clip(_playing[index])


## An effect that did not finish goes on over the card.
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
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_show_clip_list()
	_select_scene(_find_empty_scene())


func _on_computer_changed() -> void:
	_is_stale = true


## Shows what the others did. While a clip is being dragged it waits, or the clip would be
## lost from the mouse.
func _follow_changes() -> void:
	if _was_recording != _computer.is_recording():
		_was_recording = not _was_recording
		_update_texts()
	if not _is_stale or get_viewport().gui_is_dragging():
		return
	_show_clip_list()
	if _selected not in _computer.effects:
		_selected = null
	if _scene == NO_SCENE:
		if not _shown in _computer.get_clips():
			_select_scene(_find_empty_scene())
	elif _shown != _computer.chosen[_scene]:
		_finish_dub()
		_show_clip(_computer.chosen[_scene])
	_update_texts()


func _show_clip_list() -> void:
	_is_stale = false
	_effects.load_effects(_computer)
	_take_thumbnails()
	var on_cards: Array[Clip] = []
	for card: ClipCard in _clip_cards.get_children():
		on_cards.append(card.clip)
	if on_cards != _computer.get_clips():
		_make_clip_cards()


## The first scene with no clip, or the first of all when none is empty.
func _find_empty_scene() -> int:
	return maxi(_computer.chosen.find(null), 0)


func _select_scene(index: int) -> void:
	_scene = index
	_show_clip(_computer.chosen[index])
	_update_texts()


## A click on the scene.
func _look_at_scene(index: int) -> void:
	_let_go_of_everything()
	_select_scene(index)


func _look_at_clip(clip: Clip) -> void:
	_let_go_of_everything()
	_scene = NO_SCENE
	_show_clip(clip)
	_update_texts()


func _put_clip(clip: Clip, index: int) -> void:
	# Someone erased it while it was being dragged.
	if not clip in _computer.get_clips():
		return
	_let_go_of_everything()
	_computer.choose(index, clip)
	_show_clip_list()
	_select_scene(index)


func _show_clip(clip: Clip) -> void:
	_shown = clip
	_time = 0.0
	_screen.visible = clip != null
	_pause_button.disabled = clip == null
	_bar.editable = clip != null
	_stage.volume = _get_volume()
	if clip != null:
		_stage.load_clip(clip, _player.get_parent())
	_set_paused(false)
	_show_clock()


## The video while editing. After the last scene it starts again, and the empty ones are
## skipped.
func _go_on(delta: float) -> void:
	_time += delta
	var is_over := _time >= _shown.get_length()
	var next := _find_next_scene()
	if _dub != null:
		_dub_time += delta
		var is_at_the_end := is_over and next <= _scene
		var is_dragging := get_viewport().gui_is_dragging()
		if is_at_the_end or is_dragging or _dub_time >= RecordedEffect.MAX_TIME:
			_stop_dub()
			return
	if is_over:
		# It waits here while the volume of this scene is being changed, and while a clip is
		# being dragged and the window does not have the changes of the others yet.
		if next == _scene or _is_mixing or _is_stale:
			_time = fmod(_time, _shown.get_length())
		else:
			_select_scene(next)
	_stage.advance(_time)
	if _scene == NO_SCENE or _dub != null:
		_effects.silence()
	else:
		_effects.advance(_get_commercial_time())
	_show_clock()


## The next scene with a clip, which may be the same one, also when a clip plays alone.
func _find_next_scene() -> int:
	if _scene == NO_SCENE:
		return NO_SCENE
	var count := _computer.chosen.size()
	for i in range(1, count):
		var next := (_scene + i) % count
		if _computer.chosen[next] != null:
			return next
	return _scene


## Of the clip on the picture.
func _get_volume() -> float:
	# While an effect is recorded, or the microphone would hear the clip too.
	if _dub != null:
		return 0.0
	if _scene == NO_SCENE:
		return 1.0
	return _playing_volumes[_scene] if mode == Mode.PLAYING else _computer.volumes[_scene]


## Where the picture is in the commercial. The clip that plays alone is not in it.
func _get_commercial_time() -> float:
	if mode != Mode.PLAYING:
		return _computer.get_scene_start(_scene) + _time
	var time := _time
	for i in _scene:
		time += _playing[i].get_length()
	return time


## While the mouse still holds the bar.
func _hear_volume(volume: float) -> void:
	if _selected != null:
		_effects.set_volume(_selected, volume)
	else:
		_stage.volume = volume


func _finish_mixing(has_changed: bool) -> void:
	_is_mixing = false
	if not has_changed or mode != Mode.EDITING:
		return
	if _selected != null:
		_computer.choose_effect_volume(_selected, _volume.value)
	elif _scene != NO_SCENE:
		_computer.choose_volume(_scene, _volume.value)


func _select_effect(effect: RecordedEffect) -> void:
	_selected = effect
	_update_texts()


func _move_effect(effect: RecordedEffect, time: float) -> void:
	# At the very end nobody would hear it.
	var end := _computer.get_scene_start(_computer.chosen.size())
	_computer.move_effect(effect, minf(time, end - RecordedEffect.MIN_TIME))


func _toggle_dub() -> void:
	if _dub != null:
		_stop_dub()
	else:
		_start_dub()


func _start_dub() -> void:
	_let_go_of_everything()
	if _scene == NO_SCENE or _shown == null:
		_select_scene(maxi(_computer.find_scene(0.0), 0))
	if not _voice.start_effect():
		_notice = "Nenhum microfone encontrado. Ligue um e tente de novo."
		_update_texts()
		return
	_dub = RecordedEffect.new()
	_dub.scene = _scene
	_dub.start = _time
	_dub_time = 0.0
	_set_paused(false)
	_stage.silence()
	_update_texts()


## Ends the effect and goes back to where it starts, to hear how it was.
func _stop_dub() -> void:
	var start := _computer.get_moment(_dub)
	_finish_dub()
	# Or it would not go anywhere, because the window does not have the new effect yet.
	_follow_changes()
	_seek_commercial(start)
	_set_paused(true)
	_update_texts()


func _finish_dub() -> void:
	if _dub == null:
		return
	var effect := _dub
	_dub = null
	effect.samples = _voice.finish_effect()
	if not RecordedEffect.is_sound(effect.samples):
		_notice = "O som ficou curto demais e não foi guardado."
	elif effect.is_silent():
		_notice = "O microfone não ouviu nada. Confira se o Windows deixa o jogo usar."
	else:
		_computer.effect_recorded.emit(effect)


func _set_paused(is_paused: bool) -> void:
	_is_paused = is_paused
	if is_paused:
		_stage.stop_voices()
	_pause_button.icon = PLAY_ICON if is_paused else PAUSE_ICON


func _toggle_pause() -> void:
	if _dub != null:
		_stop_dub()
	else:
		_set_paused(not _is_paused)


## The mouse took the time bar or the ruler, or let it go.
func _hold_time(is_held: bool) -> void:
	if _dub != null:
		_finish_dub()
		_follow_changes()
		_update_texts()
	_is_seeking = is_held


## Goes to the moment chosen on the time bar.
func _seek(time: float) -> void:
	if _scene != NO_SCENE:
		_seek_commercial(time)
		return
	_time = time
	_stage.show_time(time)
	_show_clock()


func _seek_commercial(time: float) -> void:
	# The changes of the others show up in the next frame.
	if _is_stale:
		return
	var scene := _computer.find_scene(time)
	if scene == NO_SCENE:
		return
	if scene != _scene or _shown != _computer.chosen[scene]:
		var was_paused := _is_paused
		_select_scene(scene)
		_set_paused(was_paused)
	_time = clampf(time - _computer.get_scene_start(scene), 0.0, _shown.get_length())
	_stage.show_time(_time)
	_show_clock()


## The bar and the clock are of the whole commercial, or of the clip that plays alone.
func _show_clock() -> void:
	var time := _time
	var length := _shown.get_length() if _shown != null else 0.0
	if _scene != NO_SCENE:
		time += _computer.get_scene_start(_scene)
		length = _computer.get_scene_start(_computer.chosen.size())
	_ruler.show_lengths(_computer.get_lengths())
	var has_head := _scene != NO_SCENE and _shown != null
	_ruler.show_head(time if has_head else TimelineRuler.NO_HEAD)
	if not is_equal_approx(_bar.max_value, length) and length > 0.0:
		# A smaller maximum would push the value, as if the mouse had moved it.
		_bar.set_value_no_signal(0.0)
		_bar.max_value = length
	_bar.set_value_no_signal(time)
	_clock.text = "00:%02d / 00:%02d" % [floori(time), roundi(length)]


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
			thumbnail.take(clip, _player.get_parent())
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
			if _computer.volumes[i] <= 0.0:
				content += " · mudo"
			elif _computer.volumes[i] < 1.0:
				content += " · %d%%" % roundi(_computer.volumes[i] * 100.0)
		slot.show_content("%d. %s" % [i + 1, EditingComputer.SCENES[i]], content, picture)
		slot.button_pressed = i == _scene
	_update_volume()
	_show_clock()
	_track.selected = _selected
	_track.show_effects(_computer)
	_erase_button.visible = _selected != null
	_play_button.disabled = not _computer.can_play() or _dub != null
	var is_full := _computer.effects.size() >= EditingComputer.MAX_EFFECTS
	var has_scene := _computer.find_scene(0.0) != NO_SCENE
	_dub_button.disabled = (_dub == null and (is_full or not has_scene or _computer.is_recording()))
	_dub_button.text = "Parar" if _dub != null else "Gravar efeito"
	if _dub != null:
		_status.text = "Gravando o efeito, com o vídeo mudo. Para sozinho em 5 segundos."
	elif not _notice.is_empty():
		_status.text = _notice
	elif clips.is_empty():
		_status.text = "Nenhum trecho gravado. Grave as cenas com a filmadora e volte aqui."
	elif _computer.is_complete() and _computer.is_recording():
		_status.text = "A filmadora está gravando. Dá para assistir quando ela parar."
	elif _computer.is_complete():
		_status.text = "Tudo pronto! Assista ao comercial, ou arraste outro trecho para trocar."
	else:
		var empty := _find_empty_scene()
		_status.text = (
			"Arraste um trecho até a cena %d: %s" % [empty + 1, EditingComputer.SCENES[empty]]
		)


func _update_volume() -> void:
	_volume_title.text = "Volume da cena" if _selected == null else "Volume do efeito"
	_volume.editable = _dub == null and (_selected != null or _scene != NO_SCENE and _shown != null)
	if _is_mixing:
		return
	_stage.volume = _get_volume()
	_volume.set_value_no_signal(_get_volume() if _selected == null else _selected.volume)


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
