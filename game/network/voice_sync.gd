class_name VoiceSync
extends Node
## Puts the voices of everyone in the clip (VZ1-A, VZ2-A). It is not a chat: the voices are
## only heard in the clip.
##
## While the camcorder records, each PC opens its microphone and sends what it hears to the
## host, a bit on every tick. The host writes it down as it arrives, which is also when it
## sees that player move, so the voice matches the body. The finished clip takes the voices to
## everyone.
##
## The mouth moves with the voice, also for the others in the room (BC1-B): [RoomSync] tells
## them about it, like the rest of the face.

const VOICE_CHANNEL := 3
## More than this in a single message, in seconds, is not a voice.
const MAX_PIECE_TIME := 1.0

var microphone := Microphone.new()

@onready var _room_sync: RoomSync = owner.get_node("RoomSync")
@onready var _recorder: Recorder = (owner.get_node("Props/Camcorder") as Camcorder).recorder
@onready var _player: Player = owner.get_node("Player")
## Above every other screen, because it has to be seen whenever the microphone is on (VZ4-B).
@onready var _icon: CanvasLayer = $Icon


func _ready() -> void:
	_icon.visible = false
	multiplayer.server_disconnected.connect(_stop)


func _exit_tree() -> void:
	microphone.close()


func _physics_process(_delta: float) -> void:
	var is_recording := _recorder.state == Recorder.State.RECORDING
	var should_listen := is_recording and Session.settings.uses_microphone
	var has_just_opened := should_listen and not microphone.is_open
	if has_just_opened:
		microphone.open()
	elif not should_listen and microphone.is_open:
		microphone.close()
	_icon.visible = microphone.is_open
	if not microphone.is_open:
		_player.face.voice = 0.0
		return
	var samples := microphone.read()
	# The microphone gives nothing on some ticks, and the mouth stays as it was.
	if not samples.is_empty():
		_player.face.voice = Microphone.get_loudness(samples)
	if multiplayer.is_server():
		_recorder.add_voice(_player.id, samples, has_just_opened, 0)
	else:
		_room_sync.send(
			RoomSync.HOST_ID,
			_hear_voice.rpc_id.bind(RoomSync.HOST_ID, samples, has_just_opened),
			true
		)


func _stop() -> void:
	microphone.close()
	_player.face.voice = 0.0
	_icon.visible = false
	set_physics_process(false)


@rpc("any_peer", "call_remote", "reliable", VOICE_CHANNEL)
func _hear_voice(samples: PackedByteArray, is_start: bool) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or not _room_sync.remotes.has(id):
		return
	var max_size := int(MAX_PIECE_TIME * Microphone.RATE) * Microphone.BYTES_PER_SAMPLE
	if samples.size() > max_size or samples.size() % Microphone.BYTES_PER_SAMPLE != 0:
		return
	# The host shows the others a little in the past, and the voice waits for the body.
	_recorder.add_voice(id, samples, is_start, int(SnapshotBuffer.DELAY))
