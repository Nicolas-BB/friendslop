class_name RoomFinder
extends Node
## Finds the open rooms of the local network (R2-A): asks everyone every second, and each
## [RoomBeacon] answers.

signal changed

## In seconds.
const ASK_INTERVAL := 1.0
const FORGET_TIME := 3.5
const MAX_ROOMS := 20


class FoundRoom:
	var address: String
	var host: String
	var players: int
	var version: String
	var heard_at: float


## By the id each room gave itself.
var rooms: Dictionary[String, FoundRoom] = {}
var _socket := PacketPeerUDP.new()
var _port := RoomBeacon.PORT
var _targets: Array[String] = []
var _time := 0.0
var _next_ask := 0.0


func _ready() -> void:
	set_process(false)


## [param targets] are the addresses to ask. By default, everyone in the local network.
func start(targets: Array[String] = [], port := RoomBeacon.PORT) -> void:
	_targets = targets if not targets.is_empty() else _get_everyone()
	_port = port
	_next_ask = 0.0
	_socket.set_broadcast_enabled(true)
	# Any free port: the answers come back to it.
	_socket.bind(0)
	set_process(true)


func stop() -> void:
	set_process(false)
	_socket.close()
	rooms.clear()


func _process(delta: float) -> void:
	_time += delta
	if _time >= _next_ask:
		_next_ask = _time + ASK_INTERVAL
		for target in _targets:
			_socket.set_dest_address(target, _port)
			_socket.put_packet(RoomBeacon.QUESTION.to_utf8_buffer())
	var is_different := false
	while _socket.get_available_packet_count() > 0:
		var text := _socket.get_packet().get_string_from_utf8()
		is_different = _hear(_socket.get_packet_ip(), text) or is_different
	for id: String in rooms.keys():
		if _time - rooms[id].heard_at > FORGET_TIME:
			rooms.erase(id)
			is_different = true
	if is_different:
		changed.emit()


## Anything can arrive from the network, so nothing here is trusted. Returns true when the
## list changed.
func _hear(address: String, text: String) -> bool:
	var parser := JSON.new()
	if parser.parse(text) != OK or not parser.data is Dictionary:
		return false
	var answer: Dictionary = parser.data
	var id := str(answer.get("id", "")).left(16)
	var players: Variant = answer.get("players")
	if id.is_empty() or not players is float:
		return false
	var is_new := not rooms.has(id)
	if is_new:
		if rooms.size() >= MAX_ROOMS:
			return false
		rooms[id] = FoundRoom.new()
		rooms[id].address = address
	var found := rooms[id]
	found.heard_at = _time
	var is_different := is_new or found.players != int(players)
	found.players = clampi(int(players), 1, Session.MAX_PLAYERS)
	found.host = PlayerSettings.clean_name(str(answer.get("host", "")))
	found.version = str(answer.get("version", "")).left(20)
	return is_different


## This PC, and the last address of each network it is in, which reaches everyone there.
func _get_everyone() -> Array[String]:
	var everyone: Array[String] = ["127.0.0.1", "255.255.255.255"]
	for address in IP.get_local_addresses():
		if address.count(".") == 3 and not address.begins_with("127."):
			everyone.append(address.get_slice(".", 0) + "." + address.get_slice(".", 1))
			everyone[-1] += "." + address.get_slice(".", 2) + ".255"
	return everyone
