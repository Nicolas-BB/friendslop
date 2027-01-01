class_name EditingComputer
extends StaticBody3D
## The computer of the agency (M1-A): knows what the client asked for and keeps the clips
## chosen for each scene. The window to use it is the [EditingScreen] of the player.

## The clips or the choices are not the same anymore, here or on another PC.
signal changed
## The player of this PC put a clip in a scene.
signal clip_chosen(scene: int, clip: Clip)
## The player of this PC changed the volume of a scene.
signal volume_chosen(scene: int, volume: float)
## The player of this PC recorded an effect, still with no id. It is only in the commercial
## when the host puts it there.
signal effect_recorded(effect: RecordedEffect)
## The player of this PC moved an effect or changed its volume.
signal effect_changed(effect: RecordedEffect)
signal effect_erased(effect: RecordedEffect)
## The player of this PC wants to show the commercial to the whole room (CR2-A).
signal premiere_asked
## The player of this PC wants to send the commercial to the client (EN2-A).
signal delivery_asked

const CAMCORDER_GROUP := &"camcorder"
## Of recorded effects (EF4-A).
const MAX_EFFECTS := 12
const CLIENT := "Bubbly Beverages"
const PRODUCT := "Refrigerante Bubbly"
const BRAND := "Bubbly"
const SLOGAN := "O sabor da aventura!"
const REQUEST := (
	"Queremos um comercial divertido, com aventura e momentos inesquecíveis. "
	+ "Nosso refrigerante precisa ser o protagonista!"
)
## The scenes of the script, in order (P2-A).
const SCENES: Array[String] = ["Mostrar o produto", "Alguém bebendo", "Algo dando errado"]
## Where the players stand to use it: in front of the keyboard first, then on each side.
const PLACES: Array[Vector3] = [
	Vector3(-0.05, 0.0, 0.8), Vector3(0.75, 0.0, 0.8), Vector3(-0.85, 0.0, 0.8)
]

## The clip of each scene, or null while it is empty.
var chosen: Array[Clip] = [null, null, null]
## How loud the clip of each scene is, from 0 to 1 (SOM3-A). It belongs to the scene, so it
## stays when the clip is changed.
var volumes: Array[float] = [1.0, 1.0, 1.0]
var effects: Array[RecordedEffect] = []
## What the note of the client says. Each mission writes its own.
var briefing := "Cliente: %s\n\nProduto: %s\n\n“%s”" % [CLIENT, PRODUCT, REQUEST]
var scene_names: Array[String] = SCENES.duplicate()
## In a mission, where a [ClientDelivery] sends the commercial.
var takes_delivery := false


## Every clip recorded by the camcorders of the agency.
func get_clips() -> Array[Clip]:
	var clips: Array[Clip] = []
	for camcorder in _get_camcorders():
		clips.append_array(camcorder.recorder.clips)
	return clips


## Empties the scenes whose clip was erased in the camcorder.
func forget_erased_clips() -> void:
	var clips := get_clips()
	for i in chosen.size():
		if not chosen[i] in clips:
			chosen[i] = null


func choose(scene: int, clip: Clip) -> void:
	chosen[scene] = clip
	changed.emit()
	clip_chosen.emit(scene, clip)


func choose_volume(scene: int, volume: float) -> void:
	volumes[scene] = volume
	changed.emit()
	volume_chosen.emit(scene, volume)


## How long each scene is, in seconds, and 0 for the empty ones.
func get_lengths() -> Array[float]:
	var lengths: Array[float] = []
	for clip in chosen:
		lengths.append(clip.get_length() if clip != null else 0.0)
	return lengths


## When a scene starts, in seconds of the commercial. After the last one it is the end.
func get_scene_start(scene: int) -> float:
	var lengths := get_lengths()
	var start := 0.0
	for i in scene:
		start += lengths[i]
	return start


## The scene at [param time] of the commercial, or -1 when all of them are empty. Past the end
## it is the last one.
func find_scene(time: float) -> int:
	var lengths := get_lengths()
	var scene := -1
	for i in lengths.size():
		if lengths[i] <= 0.0:
			continue
		scene = i
		if time < lengths[i]:
			break
		time -= lengths[i]
	return scene


## When [param effect] starts, in seconds of the commercial, or -1 while its scene is empty.
## If the new clip of the scene is too short for it, it waits at the end (EF3-A).
func get_moment(effect: RecordedEffect) -> float:
	if chosen[effect.scene] == null:
		return -1.0
	var length := chosen[effect.scene].get_length()
	return get_scene_start(effect.scene) + minf(effect.start, length)


func move_effect(effect: RecordedEffect, time: float) -> void:
	var scene := find_scene(time)
	if scene < 0:
		return
	effect.scene = scene
	effect.start = time - get_scene_start(scene)
	changed.emit()
	effect_changed.emit(effect)


func choose_effect_volume(effect: RecordedEffect, volume: float) -> void:
	effect.volume = volume
	changed.emit()
	effect_changed.emit(effect)


func erase_effect(effect: RecordedEffect) -> void:
	effects.erase(effect)
	changed.emit()
	effect_erased.emit(effect)


func find_effect(id: int) -> RecordedEffect:
	for effect in effects:
		if effect.id == id:
			return effect
	return null


func is_complete() -> bool:
	return not null in chosen


## The countdown counts too.
func is_recording() -> bool:
	for camcorder in _get_camcorders():
		if camcorder.recorder.state != Recorder.State.IDLE:
			return true
	return false


## The commercial covers the screen of everyone, so it waits for the end of a recording
## (CR4-A).
func can_play() -> bool:
	return is_complete() and not is_recording()


## The ones in the same room as the computer.
func _get_camcorders() -> Array[Camcorder]:
	var camcorders: Array[Camcorder] = []
	for camcorder: Camcorder in get_tree().get_nodes_in_group(CAMCORDER_GROUP):
		if camcorder.owner == owner:
			camcorders.append(camcorder)
	return camcorders
