class_name RoomBeacon
extends Node
## Answers the [RoomFinder] of the other PCs in the local network, so the room shows in
## their list (R2-A).

const PORT := 7779
const QUESTION := "friendslop?"
## A PC that asks too much in a single frame has to wait.
const MAX_ANSWERS_PER_FRAME := 16

var _socket := PacketPeerUDP.new()
## The same room is heard by more than one address, and this tells that it is one.
var _id := "%x" % randi()

@onready var _sync: RoomSync = owner.get_node("RoomSync")


func _ready() -> void:
	set_process(false)
	if Session.is_hosting:
		start()


## Without it the room still works, but only for who types the address.
func start(port := PORT) -> void:
	if _socket.bind(port) == OK:
		set_process(true)
	else:
		push_warning("The room will not show in the lists: port %d is busy" % port)


func _process(_delta: float) -> void:
	for i in MAX_ANSWERS_PER_FRAME:
		if _socket.get_available_packet_count() == 0:
			return
		var question := _socket.get_packet().get_string_from_utf8()
		if question != QUESTION:
			continue
		_socket.set_dest_address(_socket.get_packet_ip(), _socket.get_packet_port())
		_socket.put_packet(JSON.stringify(_describe_room()).to_utf8_buffer())


func _describe_room() -> Dictionary:
	return {
		"id": _id,
		"host": _sync.player_name,
		"players": _sync.names.size(),
		"version": Session.get_version(),
	}
