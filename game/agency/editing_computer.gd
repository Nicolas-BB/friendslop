class_name EditingComputer
extends StaticBody3D
## The computer of the agency (M1-A): knows what the client asked for and keeps the clips
## chosen for each scene. The window to use it is the [EditingScreen] of the player.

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

## The clip of each scene, or null while it is empty.
var chosen: Array[Clip] = [null, null, null]


## Every clip recorded by the camcorders of the agency.
func get_clips() -> Array[Clip]:
	var clips: Array[Clip] = []
	for camcorder: Camcorder in get_tree().get_nodes_in_group(CAMCORDER_GROUP):
		clips.append_array(camcorder.recorder.clips)
	return clips


## Empties the scenes whose clip was erased in the camcorder.
func forget_erased_clips() -> void:
	var clips := get_clips()
	for i in chosen.size():
		if not chosen[i] in clips:
			chosen[i] = null


func is_complete() -> bool:
	return not null in chosen
