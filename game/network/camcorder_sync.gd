class_name CamcorderSync
extends Node
## Shares the camcorder with the other PCs. Where it is comes from [RoomSync], like any prop.
##
## The host does everything with it. On every tick it tells the others the state, and they ask
## for what their players want to do. The clips go to everyone in small pieces, one per tick,
## to not hold back the messages of the match (FR4-B).

## The clips have a channel of their own, where a clip and its erasing arrive in order.
const CLIPS_CHANNEL := 1
const STATE_CHANNEL := 2
const PIECE_SIZE := 16 * 1024

## Host only: the messages about the clips still to send to each PC, one per tick.
var _waiting: Dictionary[int, Array] = {}
## The other PCs only: the pieces of the clip that is arriving.
var _pieces := PackedByteArray()

@onready var _room_sync: RoomSync = owner.get_node("RoomSync")
@onready var _camcorder: Camcorder = owner.get_node("Props/Camcorder")
@onready var _recorder: Recorder = _camcorder.recorder
@onready var _operator: CameraOperator = owner.get_node("Player/CameraOperator")


func _ready() -> void:
	_room_sync.joined.connect(_on_joined)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.server_disconnected.connect(set_physics_process.bind(false))
	_recorder.clip_added.connect(_on_clip_added)
	_recorder.clip_erased.connect(_on_clip_erased)
	_recorder.erase_asked.connect(_on_erase_asked)
	_operator.asked.connect(_on_asked)


func _physics_process(_delta: float) -> void:
	if _room_sync.remotes.is_empty():
		return
	var turn := _camcorder.pan_tilt.rotation
	if not multiplayer.is_server():
		if _operator.is_framing():
			_room_sync.send(
				RoomSync.HOST_ID, _hear_turn.rpc_id.bind(RoomSync.HOST_ID, turn.y, turn.x)
			)
		return
	var state := [_camcorder.is_open, turn.y, turn.x, _camcorder.viewer]
	state.append_array([_recorder.state, _recorder.time])
	for id in _room_sync.remotes:
		_room_sync.send(id, _hear_state.rpc_id.bindv([id] + state))
		if _waiting.has(id) and not _waiting[id].is_empty():
			_room_sync.send(id, _waiting[id].pop_front(), true)


#region Host


## Sends a message to a PC after the clips that are still on the way there.
func post(id: int, message: Callable) -> void:
	if _waiting.has(id):
		_waiting[id].append(message)


## Who arrives gets the clips recorded before too.
func _on_joined(id: int) -> void:
	_waiting[id] = []
	for clip in _recorder.clips:
		_send_clip(id, clip.to_bytes())


func _on_peer_disconnected(id: int) -> void:
	_waiting.erase(id)
	if _camcorder.viewer == id:
		_camcorder.viewer = Camcorder.NOBODY


func _on_clip_added(clip: Clip) -> void:
	if _waiting.is_empty():
		return
	var bytes := clip.to_bytes()
	for id in _waiting:
		_send_clip(id, bytes)


func _send_clip(id: int, bytes: PackedByteArray) -> void:
	for start in range(0, bytes.size(), PIECE_SIZE):
		var piece := bytes.slice(start, start + PIECE_SIZE)
		var is_last := start + PIECE_SIZE >= bytes.size()
		_waiting[id].append(_hear_piece.rpc_id.bind(id, piece, is_last))


func _on_clip_erased(clip: Clip) -> void:
	for id in _waiting:
		_waiting[id].append(_hear_erased.rpc_id.bind(id, clip.id))


@rpc("any_peer", "call_remote", "reliable")
func _hear_ask(action: CameraOperator.Action) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or not _room_sync.remotes.has(id):
		return
	var operator: CameraOperator = _room_sync.remotes[id].get_node("CameraOperator")
	match action:
		CameraOperator.Action.TRIPOD:
			operator.toggle_tripod()
		CameraOperator.Action.RECORD:
			operator.press_record()
		CameraOperator.Action.VIEW:
			if _camcorder.viewer == Camcorder.NOBODY:
				_camcorder.viewer = id
				operator.viewing = _camcorder
		CameraOperator.Action.STOP_VIEWING:
			operator.viewing = null
			if _camcorder.viewer == id:
				_camcorder.viewer = Camcorder.NOBODY


@rpc("any_peer", "call_remote", "unreliable_ordered", STATE_CHANNEL)
func _hear_turn(yaw: float, tilt: float) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or _camcorder.viewer != id or not _camcorder.is_open:
		return
	if is_finite(yaw) and is_finite(tilt):
		var turn := _camcorder.pan_tilt.rotation
		_camcorder.turn(yaw - turn.y, tilt - turn.x)


@rpc("any_peer", "call_remote", "reliable")
func _hear_ask_erase(clip_id: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or not _room_sync.remotes.has(id):
		return
	var clip := _recorder.find_clip(clip_id)
	if clip != null:
		_recorder.remove(clip)


#endregion
#region Other PCs


func _on_asked(action: CameraOperator.Action) -> void:
	_room_sync.send(RoomSync.HOST_ID, _hear_ask.rpc_id.bind(RoomSync.HOST_ID, action), true)


func _on_erase_asked(clip: Clip) -> void:
	_room_sync.send(RoomSync.HOST_ID, _hear_ask_erase.rpc_id.bind(RoomSync.HOST_ID, clip.id), true)


@rpc("authority", "call_remote", "unreliable_ordered", STATE_CHANNEL)
func _hear_state(
	is_open: bool, yaw: float, tilt: float, viewer: int, state: Recorder.State, time: float
) -> void:
	_camcorder.show_open(is_open)
	_camcorder.viewer = viewer
	_recorder.show_state(state, time)
	# Who frames sees their own mouse at once, without waiting for the host.
	if not _operator.is_framing():
		_camcorder.pan_tilt.rotation = Vector3(tilt, yaw, 0.0)


@rpc("authority", "call_remote", "reliable", CLIPS_CHANNEL)
func _hear_piece(piece: PackedByteArray, is_last: bool) -> void:
	_pieces.append_array(piece)
	if not is_last:
		return
	var clip := Clip.from_bytes(_pieces)
	_pieces.clear()
	if clip != null:
		_recorder.add(clip)


@rpc("authority", "call_remote", "reliable", CLIPS_CHANNEL)
func _hear_erased(clip_id: int) -> void:
	var clip := _recorder.find_clip(clip_id)
	if clip != null:
		_recorder.remove(clip)

#endregion
