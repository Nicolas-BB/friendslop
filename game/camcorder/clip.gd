class_name Clip
extends RefCounted
## One recorded take. It is not a video: it is a note of where everything was on each
## physics tick, to act the scene again later (D3-B).

## The nodes with this group are written down: the props and each part of the bodies.
const RECORDED_GROUP := &"recorded"


## The notes about one node.
class Track:
	var transforms: Array[Transform3D] = []
	## 1 when the node was visible, 0 when it was not.
	var visibility := PackedByteArray()
	## What was painted on the node, if it is a mesh: the drawings of a face change (I4-A).
	var materials: Array[Material] = []


## One sound of the scene, to play it again at the same moment and place (SOM1-B).
class SoundNote:
	var frame: int
	var sound: SoundBank.Sound
	var at: Vector3
	var strength: float
	var pitch: float


## Where the lens was on each tick.
var lens: Array[Transform3D] = []
var sounds: Array[SoundNote] = []
## One [Track] per recorded node, by its path from the root of the tree.
var tracks: Dictionary[NodePath, Track] = {}


func add_frame(lens_transform: Transform3D, nodes: Array[Node]) -> void:
	lens.append(lens_transform)
	for node: Node3D in nodes:
		var path := node.get_path()
		if not tracks.has(path):
			tracks[path] = Track.new()
		tracks[path].transforms.append(node.global_transform)
		tracks[path].visibility.append(1 if node.is_visible_in_tree() else 0)
		if node is MeshInstance3D:
			tracks[path].materials.append(node.material_override)


func add_sound(sound: SoundBank.Sound, at: Vector3, strength: float, pitch: float) -> void:
	var note := SoundNote.new()
	note.frame = lens.size()
	note.sound = sound
	note.at = at
	note.strength = strength
	note.pitch = pitch
	sounds.append(note)


## The length in seconds.
func get_length() -> float:
	return lens.size() / float(Engine.physics_ticks_per_second)
