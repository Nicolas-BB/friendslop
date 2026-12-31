class_name ComputerSync
extends Node
## Shares the editing computer: everyone edits the same commercial at once (CR1-A), and it
## opens for the whole room when someone plays it (CR2-A).
##
## The host keeps the right version. A choice shows at once on the PC of who made it, and goes
## to the host, who tells everyone. When two choose for the same scene, the last one to reach
## the host stays. These messages wait in the same line as the clips, so nobody hears about a
## clip that they do not have yet.

const NO_CLIP := 0

@onready var _room_sync: RoomSync = owner.get_node("RoomSync")
@onready var _camcorder_sync: CamcorderSync = owner.get_node("CamcorderSync")
@onready var _recorder: Recorder = (owner.get_node("Props/Camcorder") as Camcorder).recorder
@onready var _computer: EditingComputer = owner.get_node("EditingComputer")
@onready var _screen: EditingScreen = owner.get_node("Player/EditingScreen")


func _ready() -> void:
	# After [CamcorderSync], which is above in the room and sends the clips first.
	_room_sync.joined.connect(_tell_choices)
	_recorder.clip_added.connect(_on_clips_changed)
	_recorder.clip_erased.connect(_on_clips_changed)
	_computer.clip_chosen.connect(_on_clip_chosen)
	_computer.volume_chosen.connect(_on_volume_chosen)
	_computer.premiere_asked.connect(_on_premiere_asked)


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


func _on_premiere_asked() -> void:
	if multiplayer.is_server():
		_start_premiere()
	else:
		_room_sync.send(RoomSync.HOST_ID, _hear_ask_premiere.rpc_id.bind(RoomSync.HOST_ID), true)


#region Host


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
func _hear_premiere(ids: PackedInt32Array, volumes: PackedFloat32Array) -> void:
	_hear_choices(ids, volumes)
	if _computer.is_complete():
		_screen.play_for_all(_computer)

#endregion
