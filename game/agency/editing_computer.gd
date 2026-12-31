class_name EditingComputer
extends StaticBody3D
## The computer of the agency (M1-A): knows what the client asked for and keeps the clips
## chosen for each scene. The window to use it is the [EditingScreen] of the player.

## The clips or the choices are not the same anymore, here or on another PC.
signal changed
## The player of this PC put a clip in a scene.
signal clip_chosen(scene: int, clip: Clip)
## The player of this PC wants to show the commercial to the whole room (CR2-A).
signal premiere_asked

const CAMCORDER_GROUP := &"camcorder"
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
