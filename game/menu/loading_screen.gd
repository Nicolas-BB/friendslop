class_name LoadingScreen
extends CanvasLayer
## Covers the game while a scene loads (UI7, ME7-A), with a tip (TC3-A). The scene loads in
## another thread, so the bar keeps moving. It stays over everything until the new scene had
## time to draw, because the first frames of a scene are the slowest.

## The new scene is there, still covered.
signal changed
## The new scene is on the screen, and this is about to leave.
signal opened

const SCENE := "res://game/menu/loading_screen.tscn"
## In seconds. With less, it would only blink (TC2-A).
const MIN_TIME := 1.5
## Of the new scene, still covered.
const HIDDEN_FRAMES := 4
const GREEN := "#0dcc8c"
## What goes between the asterisks is green.
const TIPS: Array[String] = [
	"Explore o mapa para encontrar o *melhor ângulo* de gravação!",
	"Ponha a filmadora no *tripé* para aparecer na cena.",
	"Um colega caiu? Dá para *agarrar e arremessar*.",
	"Aperte *TAB* para ver quem está na sala.",
	"Segure *SHIFT* para correr, mas cuidado com as paredes.",
	"Na montagem, grave *efeitos sonoros* com o seu microfone.",
	"Passe no *guarda-roupa* antes de gravar.",
]
const WAITING := "Esperando os colegas…"

## In a trip, [Travel] holds each of these until it is time.
var can_change := true
var can_open := true
var _min_time := MIN_TIME
var _path := ""
var _time := 0.0

@onready var _tip: RichTextLabel = %Tip
@onready var _bar: ProgressBar = %Bar
@onready var _percent: Label = %Percent
@onready var _doing: Label = %Doing


## Covers the game and changes to the scene in [param path] when it is ready.
static func open(tree: SceneTree, path: String, scene := SCENE) -> LoadingScreen:
	var screen: LoadingScreen = (load(scene) as PackedScene).instantiate()
	screen._path = path
	# The root cannot take anyone while the first scene is still coming in.
	tree.root.add_child.call_deferred(screen)
	return screen


## With each part between asterisks in green.
static func paint_tip(tip: String) -> String:
	var parts := tip.split("*")
	var painted := ""
	for i in parts.size():
		painted += parts[i] if i % 2 == 0 else "[color=%s]%s[/color]" % [GREEN, parts[i]]
	return painted


func _ready() -> void:
	_tip.text = paint_tip(TIPS.pick_random())
	_show_progress(0.0)
	ResourceLoader.load_threaded_request(_path)


func _process(delta: float) -> void:
	_time += delta
	var progress := []
	var status := ResourceLoader.load_threaded_get_status(_path, progress)
	_show_progress(minf(progress[0], _time / _min_time))
	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS or _time < _min_time:
		return
	if can_change:
		_change_scene()
	else:
		_doing.text = WAITING


## The keys and the mouse would still reach what is below.
func _input(_event: InputEvent) -> void:
	get_viewport().set_input_as_handled()


func _show_progress(progress: float) -> void:
	_bar.value = progress
	_percent.text = "%d%%" % roundi(progress * 100.0)


func _change_scene() -> void:
	set_process(false)
	get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(_path))
	for i in HIDDEN_FRAMES:
		await get_tree().process_frame
	changed.emit()
	if not can_open:
		_doing.text = WAITING
	while not can_open:
		await get_tree().process_frame
	await _finish()
	opened.emit()
	queue_free()


## What still has to be seen before the new scene.
func _finish() -> void:
	pass
