class_name ClipStage
extends Node3D
## Acts a [Clip] again: copies only the looks of the scene and moves the copies as the clip
## says, seen from where the lens was. It lives in a world of its own, so the real scene
## goes on untouched.

## The nodes with this group never move: the room and the lamps.
const SCENERY_GROUP := &"scenery"
const BODY := preload("res://game/player/body.tscn")
## How many names come before the ones inside the body, in the key of a part of a player.
const NAMES_BEFORE_PART := 2
## Where the voice of a player comes from.
const HEAD_KEY := "Player%d/Body/Torso/HeadBall"
## Only farther than this from the right moment, in seconds, a voice jumps there. Each jump
## can be heard.
const MAX_VOICE_DRIFT := 0.15
## As good as silence, because a volume of 0 has no number in decibels.
const MIN_VOLUME := 0.0001

## Of everything heard in the clip, from 0 to 1 (SOM3-A).
var volume := 1.0:
	set(value):
		volume = value
		if _sounds != null:
			_sounds.volume = volume
		for id in _voices:
			_set_voice_volume(_voices[id])
var _clip: Clip
## The copy of each recorded node, by the same key as in [member Clip.tracks].
var _copies: Dictionary[NodePath, Node3D] = {}
var _scenery: Array[Node3D] = []
## One for each of the [constant Face.DRAWINGS] already shown.
var _drawings: Dictionary[int, StandardMaterial3D] = {}
## Made only when there is something to play.
var _sounds: SoundPool
## One on the head of each player who said something, by their network id.
var _voices: Dictionary[int, AudioStreamPlayer3D] = {}
## Up to where the sounds were played, in seconds.
var _heard_time := -1.0

@onready var _camera: Camera3D = $Camera


## Prepares the stage with the looks of [param room]. The players are made again with the
## outfit they had, because some may have changed clothes or left.
func load_clip(clip: Clip, room: Node3D) -> void:
	_clear()
	_clip = clip
	_camera.environment = room.get_world_3d().environment
	for node: Node3D in get_tree().get_nodes_in_group(SCENERY_GROUP):
		if room.is_ancestor_of(node):
			var copy := _copy_looks(node)
			copy.transform = node.global_transform
			_scenery.append(copy)
	var bodies: Dictionary[StringName, Node3D] = {}
	for player_name in clip.outfits:
		var outfit := clip.outfits[player_name]
		bodies[player_name] = BODY.instantiate()
		Outfit.new(outfit.x, outfit.y).paint(bodies[player_name])
	for key in clip.tracks:
		var source: Node3D
		if not bodies.has(key.get_name(0)):
			source = room.get_node_or_null(key) as Node3D
		elif key.get_name_count() == NAMES_BEFORE_PART:
			source = bodies[key.get_name(0)]
		else:
			source = bodies[key.get_name(0)].get_node_or_null(key.slice(NAMES_BEFORE_PART))
		if source != null:
			_copies[key] = _copy_looks(source)
	for player_name in bodies:
		bodies[player_name].free()
	for id in clip.voices:
		var key := NodePath(HEAD_KEY % id)
		if _copies.has(key):
			_voices[id] = _make_voice(clip.voices[id])
			_copies[key].add_child(_voices[id])
	show_time(0.0)
	_heard_time = -1.0


## Goes on to [param time], playing the sounds on the way. Going back starts the clip again.
func advance(time: float) -> void:
	var from := _heard_time if time >= _heard_time else -1.0
	_place(time)
	for id in _voices:
		_follow_voice(_voices[id], time - _get_moment(_clip.voices[id].frame))
	for note in _clip.sounds:
		var moment := _get_moment(note.frame)
		if moment <= from or moment > time:
			continue
		if _sounds == null:
			_sounds = SoundPool.new()
			_sounds.volume = volume
			add_child(_sounds)
		_sounds.play(note.sound, note.at, note.strength, note.pitch)


func silence() -> void:
	if _sounds != null:
		_sounds.silence()
	stop_voices()


## For a pause: the other sounds are short and end by themselves.
func stop_voices() -> void:
	for id in _voices:
		_voices[id].stop()


## Puts everything where it was at [param time], in seconds, in silence.
func show_time(time: float) -> void:
	stop_voices()
	_place(time)


func _place(time: float) -> void:
	_heard_time = time
	var last := _clip.lens.size() - 1
	var position_in_frames := clampf(time * Engine.physics_ticks_per_second, 0.0, last)
	var frame := int(position_in_frames)
	var next := mini(frame + 1, last)
	# Between two notes, so it is smooth on any screen.
	var weight := position_in_frames - frame
	_camera.transform = _clip.lens[frame].interpolate_with(_clip.lens[next], weight)
	for path in _copies:
		var track := _clip.tracks[path]
		var copy := _copies[path]
		copy.transform = track.transforms[frame].interpolate_with(track.transforms[next], weight)
		copy.visible = track.visibility[frame] == 1
		var drawing := track.drawings[frame]
		if drawing < Face.DRAWINGS.size():
			if not _drawings.has(drawing):
				_drawings[drawing] = Face.make_material(Face.DRAWINGS[drawing])
			# The first part is the mesh of the node itself.
			(copy.get_child(0) as MeshInstance3D).material_override = _drawings[drawing]


func _get_moment(frame: int) -> float:
	return frame / float(Engine.physics_ticks_per_second)


func _make_voice(voice: Clip.Voice) -> AudioStreamPlayer3D:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = Microphone.RATE
	stream.data = voice.samples
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.unit_size = SoundPool.NEAR_DISTANCE
	player.max_distance = SoundPool.FAR_DISTANCE
	_set_voice_volume(player)
	return player


func _set_voice_volume(voice: AudioStreamPlayer3D) -> void:
	voice.volume_db = linear_to_db(maxf(volume, MIN_VOLUME))
	# Close to the lens it does not get any louder than it was recorded.
	voice.max_db = voice.volume_db


## Keeps a voice at [param time] of its own recording, in seconds.
func _follow_voice(voice: AudioStreamPlayer3D, time: float) -> void:
	if time < 0.0 or time >= voice.stream.get_length():
		voice.stop()
	elif not voice.playing or absf(voice.get_playback_position() - time) > MAX_VOICE_DRIFT:
		voice.play(time)


func _clear() -> void:
	silence()
	# They go away together with the heads.
	_voices.clear()
	for copy in _scenery:
		copy.queue_free()
	for path in _copies:
		_copies[path].queue_free()
	_scenery.clear()
	_copies.clear()


func _copy_looks(source: Node3D) -> Node3D:
	var copy := Node3D.new()
	add_child(copy)
	_copy_parts(source, Transform3D.IDENTITY, copy)
	return copy


## Copies the meshes, the lights and what is written or drawn on [param node] and on its
## children, except the children that have their own track.
func _copy_parts(node: Node3D, offset: Transform3D, copy: Node3D) -> void:
	var part: Node3D = null
	var source := node as MeshInstance3D
	if source != null:
		var mesh := MeshInstance3D.new()
		mesh.mesh = source.mesh
		mesh.material_override = source.material_override
		part = mesh
	elif node is Light3D or node is SpriteBase3D or node is Label3D:
		part = node.duplicate(0) as Node3D
	if part != null:
		part.transform = offset
		copy.add_child(part)
	for child in node.get_children():
		if child is Node3D and not child.is_in_group(Clip.RECORDED_GROUP):
			_copy_parts(child, offset * child.transform, copy)
