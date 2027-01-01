class_name Premiere
extends SubViewport
## The commercial on its way to the TV of the agency (FI1-A). A clip can only be acted again
## with the things of the place where it was recorded, and that place closes when everyone
## leaves. So this takes the looks of each scene before the trip, and lives in [Travel].

signal finished

const SCENE := "res://game/missions/delivery/premiere.tscn"
const DESIGN_HEIGHT := 648

var is_playing := false
var _clips: Array[Clip] = []
## Of the whole commercial, in seconds.
var _time := 0.0
## The one on the picture.
var _scene := -1

@onready var _effects: EffectsPlayer = $Effects
@onready var _end_card: Control = $EndCard
@onready var _stages: Array[ClipStage] = [$Scene1, $Scene2, $Scene3]


static func make() -> Premiere:
	return (load(SCENE) as PackedScene).instantiate()


func _ready() -> void:
	_fit()
	get_tree().root.size_changed.connect(_fit)


func _process(delta: float) -> void:
	if not is_playing:
		return
	_time += delta
	_effects.advance(_time)
	var time := _time
	for i in _clips.size():
		if time < _clips[i].get_length():
			_show_scene(i)
			_stages[i].advance(time)
			return
		time -= _clips[i].get_length()
	if not _end_card.visible:
		_stages[-1].silence()
		_end_card.visible = true
	if time >= EndCard.TIME:
		stop()
		finished.emit()


## Takes the commercial of [param computer], recorded in [param room]. It has to be in the tree.
func pack(computer: EditingComputer, room: Node3D) -> void:
	_clips = computer.chosen.duplicate()
	for i in _clips.size():
		_stages[i].load_clip(_clips[i], room)
		_stages[i].volume = computer.volumes[i]
	_effects.load_effects(computer)
	_show_scene(0)


## Before this, the first picture stays still.
func play() -> void:
	_time = 0.0
	is_playing = true


func stop() -> void:
	is_playing = false
	_effects.silence()
	for stage in _stages:
		stage.silence()


## They are all in the same world, so the lights of the others have to go away too.
func _show_scene(index: int) -> void:
	if index == _scene:
		return
	_scene = index
	for i in _stages.size():
		_stages[i].visible = i == index
		if i != index:
			_stages[i].silence()
	(_stages[index].get_node("Camera") as Camera3D).make_current()


## As many pixels as the window, with the texts always the same size in the picture.
func _fit() -> void:
	size = get_tree().root.size
	size_2d_override = Vector2i(roundi(DESIGN_HEIGHT * size.x / float(size.y)), DESIGN_HEIGHT)
