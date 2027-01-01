class_name ClientRequests
extends Node
## The three requests of this trip, the same on every PC (NV5-A). The host draws them when the
## place opens, so each trip has its own (PE5-A).

signal changed

const COUNT := 3
const SCENE_NAME := "Um dos pedidos"

## The place of each one in [method ClientRequest.get_all].
var drawn: Array[int] = []

@onready var _room_sync: RoomSync = owner.get_node("RoomSync")
@onready var _computer: EditingComputer = owner.get_node("EditingComputer")


func _ready() -> void:
	_computer.scene_names.assign([SCENE_NAME, SCENE_NAME, SCENE_NAME])
	if multiplayer.is_server():
		_room_sync.joined.connect(_tell)
		_show(draw(multiplayer.get_peers().size() + 1))


## Some requests need more than one player.
static func draw(players: int) -> Array[int]:
	var all := ClientRequest.get_all()
	var possible: Array[int] = []
	for i in all.size():
		if all[i].min_players <= players:
			possible.append(i)
	possible.shuffle()
	return possible.slice(0, COUNT)


func get_requests() -> Array[ClientRequest]:
	var requests: Array[ClientRequest] = []
	for i in drawn:
		requests.append(ClientRequest.get_all()[i])
	return requests


## The clues, one below the other.
func get_text() -> String:
	var lines: Array[String] = []
	for request in get_requests():
		lines.append("%d. “%s”" % [lines.size() + 1, request.clue])
	return "\n\n".join(lines)


func _show(new_drawn: Array[int]) -> void:
	drawn = new_drawn
	_computer.briefing = get_text()
	changed.emit()


func _tell(id: int) -> void:
	_room_sync.send(id, _hear_requests.rpc_id.bind(id, PackedInt32Array(drawn)), true)


@rpc("authority", "call_remote", "reliable")
func _hear_requests(numbers: PackedInt32Array) -> void:
	var known: Array[int] = []
	for number in numbers:
		if number >= 0 and number < ClientRequest.get_all().size():
			known.append(number)
	_show(known)
