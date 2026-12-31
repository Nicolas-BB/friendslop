class_name Clip
extends RefCounted
## One recorded take. It is not a video: it is a note of where everything was on each
## physics tick, to act the scene again later (D3-B).
##
## It means the same on every PC (FR4-B): the props are known by their path in the room, and
## the players by their network id, together with the outfit they had. So a player is still in
## the clip after leaving the room.

## The nodes with this group are written down: the props and each part of the bodies.
const RECORDED_GROUP := &"recorded"
## The bytes of a clip start with the size it has when decompressed. More than the limit, which
## is far above a full clip, can only be a mistake.
const HEADER_SIZE := 4
const MAX_SIZE := 32 * 1024 * 1024


## The notes about one node.
class Track:
	var transforms: Array[Transform3D] = []
	## 1 when the node was visible, 0 when it was not.
	var visibility := PackedByteArray()
	## What was drawn on the node, if it is a piece of a face (I4-A): the place in
	## [constant Face.DRAWINGS], or [constant Face.NO_DRAWING].
	var drawings := PackedByteArray()

	func add(at: Transform3D, is_visible: bool, drawing: int) -> void:
		transforms.append(at)
		visibility.append(int(is_visible))
		drawings.append(drawing)


## One sound of the scene, to play it again at the same moment and place (SOM1-B).
class SoundNote:
	var frame: int
	var sound: SoundBank.Sound
	var at: Vector3
	var strength: float
	var pitch: float


## What one player said, from a frame on, as the [Microphone] gives it.
class Voice:
	var frame: int
	var samples := PackedByteArray()


## Given by the [Recorder] of the host.
var id := 0
## Where the lens was on each tick.
var lens: Array[Transform3D] = []
var sounds: Array[SoundNote] = []
## By the network id of each player (VZ2-A).
var voices: Dictionary[int, Voice] = {}
## One [Track] per recorded node, by its [method get_key].
var tracks: Dictionary[NodePath, Track] = {}
## The color and the skin of each player, by the first name in the keys of their tracks.
var outfits: Dictionary[StringName, Vector2i] = {}
## While recording: the track of each node, by its instance id.
var _open_tracks: Dictionary[int, Track] = {}


## How every PC calls this node of [param room]. The player of a PC has another name there.
static func get_key(node: Node, room: Node) -> NodePath:
	var player := _find_player(node)
	if player == null:
		return room.get_path_to(node)
	return NodePath("Player%d/%s" % [player.id, player.get_path_to(node)])


## Returns null when the bytes are not a clip.
static func from_bytes(bytes: PackedByteArray) -> Clip:
	if bytes.size() <= HEADER_SIZE or bytes.decode_u32(0) > MAX_SIZE:
		return null
	var packed := bytes.slice(HEADER_SIZE)
	var data: Variant = bytes_to_var(
		packed.decompress(bytes.decode_u32(0), FileAccess.COMPRESSION_ZSTD)
	)
	if not data is Array or data.size() != 6:
		return null
	var clip := Clip.new()
	clip.id = data[0]
	clip.lens.assign(data[1])
	clip.outfits.assign(data[2])
	for note: Array in data[3]:
		if note[1] in SoundBank.Sound.values():
			clip._add_note(note[0], note[1], note[2], note[3], note[4])
	for key: NodePath in data[4]:
		var track := Track.new()
		track.transforms.assign(data[4][key][0])
		track.visibility = data[4][key][1]
		track.drawings = data[4][key][2]
		var sizes := [track.transforms.size(), track.visibility.size(), track.drawings.size()]
		if sizes.count(clip.lens.size()) != sizes.size():
			return null
		clip.tracks[key] = track
	for player_id: int in data[5]:
		var voice := Voice.new()
		voice.frame = data[5][player_id][0]
		voice.samples = data[5][player_id][1]
		clip.voices[player_id] = voice
	return clip if not clip.lens.is_empty() else null


func to_bytes() -> PackedByteArray:
	var notes := []
	for note in sounds:
		notes.append([note.frame, note.sound, note.at, note.strength, note.pitch])
	var parts := {}
	for key in tracks:
		var track := tracks[key]
		parts[key] = [track.transforms, track.visibility, track.drawings]
	var said := {}
	for player_id in voices:
		said[player_id] = [voices[player_id].frame, voices[player_id].samples]
	var data := var_to_bytes([id, lens, outfits, notes, parts, said])
	var bytes := PackedByteArray()
	bytes.resize(HEADER_SIZE)
	bytes.encode_u32(0, data.size())
	return bytes + data.compress(FileAccess.COMPRESSION_ZSTD)


## Writes down the whole [param room] as it is now.
func add_frame(lens_transform: Transform3D, room: Node3D) -> void:
	lens.append(lens_transform)
	for node: Node3D in room.get_tree().get_nodes_in_group(RECORDED_GROUP):
		var instance := node.get_instance_id()
		if not _open_tracks.has(instance):
			_open_tracks[instance] = _start_track(node, room)
		var track := _open_tracks[instance]
		if track != null:
			track.add(node.global_transform, node.is_visible_in_tree(), Face.find_drawing(node))
	# Who left in the middle is not seen from here on.
	for key in tracks:
		if tracks[key].transforms.size() < lens.size():
			tracks[key].add(tracks[key].transforms[-1], false, Face.NO_DRAWING)


func add_sound(sound: SoundBank.Sound, at: Vector3, strength: float, pitch: float) -> void:
	_add_note(lens.size(), sound, at, strength, pitch)


## Goes on with the voice of a player. With [param is_start] the microphone has just been
## turned on, so the voice goes [param delay] frames after the last one, with silence before.
## Otherwise it follows what came before, even if the message took longer to arrive.
func add_voice(player_id: int, samples: PackedByteArray, is_start: bool, delay: int) -> void:
	if not voices.has(player_id):
		voices[player_id] = Voice.new()
		voices[player_id].frame = lens.size() + delay
	var voice := voices[player_id]
	if is_start:
		var silence_end := _get_voice_size(lens.size() + delay - voice.frame)
		if silence_end > voice.samples.size():
			voice.samples.resize(silence_end)
	voice.samples.append_array(samples)


## Cuts what was said after the end.
func trim_voices() -> void:
	for player_id: int in voices.keys():
		var voice := voices[player_id]
		var size := _get_voice_size(lens.size() - voice.frame)
		voice.samples = voice.samples.slice(0, maxi(size, 0))
		if voice.samples.is_empty():
			voices.erase(player_id)


## The length in seconds.
func get_length() -> float:
	return lens.size() / float(Engine.physics_ticks_per_second)


## Returns null for what is out of the room. Who arrives in the middle was not seen before.
func _start_track(node: Node3D, room: Node3D) -> Track:
	if not room.is_ancestor_of(node):
		return null
	var track := Track.new()
	for i in lens.size() - 1:
		track.add(node.global_transform, false, Face.NO_DRAWING)
	var key := get_key(node, room)
	tracks[key] = track
	var player := _find_player(node)
	if player != null:
		outfits[key.get_name(0)] = Vector2i(player.outfit.color, player.outfit.skin)
	return track


func _add_note(
	frame: int, sound: SoundBank.Sound, at: Vector3, strength: float, pitch: float
) -> void:
	var note := SoundNote.new()
	note.frame = frame
	note.sound = sound
	note.at = at
	note.strength = strength
	note.pitch = pitch
	sounds.append(note)


## How many bytes of voice fit in [param frames].
static func _get_voice_size(frames: int) -> int:
	var seconds := frames / float(Engine.physics_ticks_per_second)
	return int(seconds * Microphone.RATE) * Microphone.BYTES_PER_SAMPLE


static func _find_player(node: Node) -> Player:
	var parent := node
	while parent != null and not parent is Player:
		parent = parent.get_parent()
	return parent as Player
