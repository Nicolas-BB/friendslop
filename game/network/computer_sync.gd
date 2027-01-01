class_name ComputerSync
extends Node
## Shares the editing computer: everyone edits the same commercial at once (CR1-A), and it
## opens for the whole room when someone plays it (CR2-A).
##
## The host keeps the right version. A choice shows at once on the PC of who made it, and goes
## to the host, who tells everyone. When two choose for the same scene, the last one to reach
## the host stays. These messages wait in the same line as the clips, so nobody hears about a
## clip that they do not have yet.
##
## A recorded effect goes to the host in small pieces, and from there to everyone, also to who
## recorded it. Only then it is part of the commercial, with the same id on every PC.

const NO_CLIP := 0

## Not host: what still has to go to the host, one message per tick.
var _uploads: Array[Callable] = []
## Host only: the pieces of the effect that is arriving from each PC.
var _incoming: Dictionary[int, PackedByteArray] = {}
var _last_effect_id := 0
## The other PCs only: the pieces of the effect that is arriving.
var _pieces := PackedByteArray()

@onready var _room_sync: RoomSync = owner.get_node("RoomSync")
@onready var _camcorder_sync: CamcorderSync = owner.get_node("CamcorderSync")
@onready var _recorder: Recorder = (owner.get_node("Props/Camcorder") as Camcorder).recorder
@onready var _computer: EditingComputer = owner.get_node("EditingComputer")
@onready var _screen: EditingScreen = owner.get_node("Player/EditingScreen")


func _ready() -> void:
	# After [CamcorderSync], which is above in the room and sends the clips first.
	_room_sync.joined.connect(_on_joined)
	multiplayer.peer_disconnected.connect(func(id: int) -> void: _incoming.erase(id))
	multiplayer.server_disconnected.connect(set_physics_process.bind(false))
	_recorder.clip_added.connect(_on_clips_changed)
	_recorder.clip_erased.connect(_on_clips_changed)
	_computer.clip_chosen.connect(_on_clip_chosen)
	_computer.volume_chosen.connect(_on_volume_chosen)
	_computer.effect_recorded.connect(_on_effect_recorded)
	_computer.effect_changed.connect(_on_effect_changed)
	_computer.effect_erased.connect(_on_effect_erased)
	_computer.premiere_asked.connect(_on_premiere_asked)
	if multiplayer.is_server():
		_unpack(Session.travel.get_work())


## Host only: what was made in this place, to be here again when everyone comes back. A
## recording ends now.
func pack() -> RoomWork:
	_recorder.stop()
	var work := RoomWork.new()
	work.clips = _recorder.clips
	work.last_clip_id = _recorder.last_id
	work.chosen = _computer.chosen
	work.volumes = _computer.volumes
	work.effects = _computer.effects
	work.last_effect_id = _last_effect_id
	return work


func _unpack(work: RoomWork) -> void:
	if work == null:
		return
	_recorder.clips = work.clips
	_recorder.last_id = work.last_clip_id
	_computer.chosen = work.chosen
	_computer.volumes = work.volumes
	_computer.effects = work.effects
	_last_effect_id = work.last_effect_id


func _physics_process(_delta: float) -> void:
	if not _uploads.is_empty():
		_room_sync.send(RoomSync.HOST_ID, _uploads.pop_front(), true)


func _on_clips_changed(_clip: Clip) -> void:
	_computer.forget_erased_clips()
	_computer.changed.emit()


func _on_clip_chosen(scene: int, clip: Clip) -> void:
	if multiplayer.is_server():
		_tell_everyone_the_choices()
	else:
		_room_sync.send(
			RoomSync.HOST_ID, _hear_choice.rpc_id.bind(RoomSync.HOST_ID, scene, clip.id), true
		)


func _on_volume_chosen(scene: int, volume: float) -> void:
	if multiplayer.is_server():
		_tell_everyone_the_choices()
	else:
		_room_sync.send(
			RoomSync.HOST_ID, _hear_volume.rpc_id.bind(RoomSync.HOST_ID, scene, volume), true
		)


func _on_effect_recorded(effect: RecordedEffect) -> void:
	if multiplayer.is_server():
		_add_effect(effect)
		return
	for start in range(0, effect.samples.size(), CamcorderSync.PIECE_SIZE):
		var piece := effect.samples.slice(start, start + CamcorderSync.PIECE_SIZE)
		var is_last := start + CamcorderSync.PIECE_SIZE >= effect.samples.size()
		_uploads.append(
			_hear_recording.rpc_id.bind(
				RoomSync.HOST_ID, piece, is_last, effect.scene, effect.start
			)
		)


func _on_effect_changed(effect: RecordedEffect) -> void:
	if multiplayer.is_server():
		_tell_everyone_the_effects()
		return
	var message := _hear_effect_change.rpc_id.bind(
		RoomSync.HOST_ID, effect.id, effect.scene, effect.start, effect.volume
	)
	_room_sync.send(RoomSync.HOST_ID, message, true)


func _on_effect_erased(effect: RecordedEffect) -> void:
	if multiplayer.is_server():
		_tell_everyone_the_effects()
	else:
		_room_sync.send(
			RoomSync.HOST_ID, _hear_effect_erase.rpc_id.bind(RoomSync.HOST_ID, effect.id), true
		)


func _on_premiere_asked() -> void:
	if multiplayer.is_server():
		_start_premiere()
	else:
		# After an effect that is still on the way.
		_uploads.append(_hear_ask_premiere.rpc_id.bind(RoomSync.HOST_ID))


#region Host


func _on_joined(id: int) -> void:
	_tell_choices(id)
	for effect in _computer.effects:
		_send_effect(id, effect)
	_tell_effects(id)


func _add_effect(effect: RecordedEffect) -> void:
	if _computer.effects.size() >= EditingComputer.MAX_EFFECTS:
		return
	_last_effect_id += 1
	effect.id = _last_effect_id
	_computer.effects.append(effect)
	_computer.changed.emit()
	for id in _room_sync.remotes:
		_send_effect(id, effect)
		_tell_effects(id)


## Only the sound. The rest comes with [method _tell_effects].
func _send_effect(id: int, effect: RecordedEffect) -> void:
	for start in range(0, effect.samples.size(), CamcorderSync.PIECE_SIZE):
		var piece := effect.samples.slice(start, start + CamcorderSync.PIECE_SIZE)
		var is_last := start + CamcorderSync.PIECE_SIZE >= effect.samples.size()
		_camcorder_sync.post(id, _hear_effect_piece.rpc_id.bind(id, piece, is_last, effect.id))


func _tell_everyone_the_effects() -> void:
	for id in _room_sync.remotes:
		_tell_effects(id)


## Where every effect is. The ones that are not here were erased.
func _tell_effects(id: int) -> void:
	var notes := []
	for effect in _computer.effects:
		notes.append([effect.id, effect.scene, effect.start, effect.volume])
	_camcorder_sync.post(id, _hear_effects.rpc_id.bind(id, notes))


## Returns false when it makes no sense.
func _place_effect(effect: RecordedEffect, scene: int, start: float) -> bool:
	if scene < 0 or scene >= _computer.chosen.size() or not is_finite(start):
		return false
	effect.scene = scene
	effect.start = clampf(start, 0.0, Recorder.MAX_CLIP_TIME)
	return true


@rpc("any_peer", "call_remote", "reliable", CamcorderSync.CLIPS_CHANNEL)
func _hear_recording(piece: PackedByteArray, is_last: bool, scene: int, start: float) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or not _room_sync.remotes.has(id):
		return
	var samples: PackedByteArray = _incoming.get(id, PackedByteArray())
	# One that is too long stops growing here, and is refused at the end.
	if samples.size() <= RecordedEffect.MAX_SIZE:
		samples.append_array(piece.slice(0, CamcorderSync.PIECE_SIZE))
	_incoming[id] = samples
	if not is_last:
		return
	_incoming.erase(id)
	var effect := RecordedEffect.new()
	effect.samples = samples
	if RecordedEffect.is_sound(samples) and _place_effect(effect, scene, start):
		_add_effect(effect)


@rpc("any_peer", "call_remote", "reliable")
func _hear_effect_change(effect_id: int, scene: int, start: float, volume: float) -> void:
	if not multiplayer.is_server():
		return
	if not _room_sync.remotes.has(multiplayer.get_remote_sender_id()):
		return
	var effect := _computer.find_effect(effect_id)
	if effect != null and is_finite(volume) and _place_effect(effect, scene, start):
		effect.volume = clampf(volume, 0.0, 1.0)
		_computer.changed.emit()
	_tell_everyone_the_effects()


@rpc("any_peer", "call_remote", "reliable")
func _hear_effect_erase(effect_id: int) -> void:
	if not multiplayer.is_server():
		return
	if not _room_sync.remotes.has(multiplayer.get_remote_sender_id()):
		return
	var effect := _computer.find_effect(effect_id)
	if effect != null:
		_computer.effects.erase(effect)
		_computer.changed.emit()
		_tell_everyone_the_effects()


func _tell_everyone_the_choices() -> void:
	for id in _room_sync.remotes:
		_tell_choices(id)


func _tell_choices(id: int) -> void:
	_camcorder_sync.post(
		id, _hear_choices.rpc_id.bind(id, _get_ids(), PackedFloat32Array(_computer.volumes))
	)


func _get_ids() -> PackedInt32Array:
	var ids := PackedInt32Array()
	for clip in _computer.chosen:
		ids.append(clip.id if clip != null else NO_CLIP)
	return ids


func _start_premiere() -> void:
	# Things may have changed while the message was on the way.
	if not _computer.can_play():
		return
	var volumes := PackedFloat32Array(_computer.volumes)
	for id in _room_sync.remotes:
		_camcorder_sync.post(id, _hear_premiere.rpc_id.bind(id, _get_ids(), volumes))
	_screen.play_for_all(_computer)


@rpc("any_peer", "call_remote", "reliable")
func _hear_choice(scene: int, clip_id: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or not _room_sync.remotes.has(id):
		return
	var clip := _recorder.find_clip(clip_id)
	if clip != null and scene >= 0 and scene < _computer.chosen.size():
		_computer.chosen[scene] = clip
		_computer.changed.emit()
	# Also when it was refused, because who chose is already seeing it.
	_tell_everyone_the_choices()


@rpc("any_peer", "call_remote", "reliable")
func _hear_volume(scene: int, volume: float) -> void:
	if not multiplayer.is_server():
		return
	if not _room_sync.remotes.has(multiplayer.get_remote_sender_id()):
		return
	if is_finite(volume) and scene >= 0 and scene < _computer.volumes.size():
		_computer.volumes[scene] = clampf(volume, 0.0, 1.0)
		_computer.changed.emit()
	_tell_everyone_the_choices()


@rpc("any_peer", "call_remote", "reliable")
func _hear_ask_premiere() -> void:
	if multiplayer.is_server() and _room_sync.remotes.has(multiplayer.get_remote_sender_id()):
		_start_premiere()


#endregion
#region Other PCs

@rpc("authority", "call_remote", "reliable", CamcorderSync.CLIPS_CHANNEL)
func _hear_choices(ids: PackedInt32Array, volumes: PackedFloat32Array) -> void:
	for i in mini(ids.size(), _computer.chosen.size()):
		_computer.chosen[i] = _recorder.find_clip(ids[i])
	for i in mini(volumes.size(), _computer.volumes.size()):
		_computer.volumes[i] = volumes[i]
	_computer.changed.emit()


@rpc("authority", "call_remote", "reliable", CamcorderSync.CLIPS_CHANNEL)
func _hear_effect_piece(piece: PackedByteArray, is_last: bool, effect_id: int) -> void:
	_pieces.append_array(piece)
	if not is_last:
		return
	var effect := RecordedEffect.new()
	effect.id = effect_id
	effect.samples = _pieces
	_pieces = PackedByteArray()
	_computer.effects.append(effect)


@rpc("authority", "call_remote", "reliable", CamcorderSync.CLIPS_CHANNEL)
func _hear_effects(notes: Array) -> void:
	var effects: Array[RecordedEffect] = []
	for note: Array in notes:
		var effect := _computer.find_effect(note[0])
		if effect != null:
			effect.scene = note[1]
			effect.start = note[2]
			effect.volume = note[3]
			effects.append(effect)
	_computer.effects = effects
	_computer.changed.emit()


@rpc("authority", "call_remote", "reliable", CamcorderSync.CLIPS_CHANNEL)
func _hear_premiere(ids: PackedInt32Array, volumes: PackedFloat32Array) -> void:
	_hear_choices(ids, volumes)
	if _computer.is_complete():
		_screen.play_for_all(_computer)

#endregion
