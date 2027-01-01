class_name ClientDelivery
extends Node
## Sends the commercial to the client. There is only one chance (NV6-B), so everyone has to
## confirm (FI2-A, EN2-A), also who asked for it. The host counts, gives the grades and takes
## everyone back to the agency, where the client answers.

signal canceled(reason: Reason, who: int)

enum Reason { REFUSED, TIME_OVER, CHANGED }

const NOBODY := 0
## In seconds.
const TIME_TO_ANSWER := 30.0

var is_asking := false
## The network ids of who confirmed.
var votes: Array[int] = []
var time_left := 0.0
## Host only: takes everyone away. The tests change it, to stay where they are.
var depart: Callable = Session.travel.start
## Host only: what everyone is confirming.
var _asked: Array[Clip] = []

@onready var _room_sync: RoomSync = owner.get_node("RoomSync")
@onready var _car_sync: CarSync = owner.get_node("CarSync")
@onready var _computer: EditingComputer = owner.get_node("EditingComputer")
@onready var _requests: ClientRequests = owner.get_node("ClientRequests")
@onready var _player: Player = owner.get_node("Player")


func _ready() -> void:
	_computer.takes_delivery = true
	_computer.delivery_asked.connect(ask)
	_room_sync.joined.connect(_tell)
	multiplayer.peer_disconnected.connect(func(id: int) -> void: votes.erase(id))
	multiplayer.server_disconnected.connect(set_physics_process.bind(false))
	Session.travel.commercial_sent.connect(_pack_premiere)


func _physics_process(delta: float) -> void:
	if not is_asking:
		return
	time_left = maxf(time_left - delta, 0.0)
	if not multiplayer.is_server():
		return
	if _computer.chosen != _asked:
		_cancel(Reason.CHANGED, NOBODY)
	elif not votes.is_empty() and votes.size() >= _room_sync.names.size():
		_deliver()
	elif time_left <= 0.0:
		_cancel(Reason.TIME_OVER, NOBODY)


## The player of this PC wants to send it.
func ask() -> void:
	if multiplayer.is_server():
		_start()
	else:
		_room_sync.send(RoomSync.HOST_ID, _hear_ask.rpc_id.bind(RoomSync.HOST_ID), true)


## The player of this PC confirms or refuses.
func answer(is_yes: bool) -> void:
	if multiplayer.is_server():
		_take_answer(_player.id, is_yes)
	else:
		_room_sync.send(RoomSync.HOST_ID, _hear_answer.rpc_id.bind(RoomSync.HOST_ID, is_yes), true)


func has_confirmed() -> bool:
	return _player.id in votes


## On every PC, just before leaving. Who has just joined may not have the clips yet, and then
## goes straight to the answer of the client.
func _pack_premiere() -> void:
	if not _computer.is_complete():
		return
	var premiere := Premiere.make()
	Session.travel.carry(premiere)
	premiere.pack(_computer, owner)


#region Host


func _start() -> void:
	# The room may already be leaving, or things changed while the message was on the way.
	if is_asking or not _computer.can_play() or Session.travel.is_covering():
		return
	is_asking = true
	votes.clear()
	time_left = TIME_TO_ANSWER
	_asked = _computer.chosen.duplicate()
	_tell_everyone()


func _take_answer(id: int, is_yes: bool) -> void:
	if not is_asking or id in votes and is_yes:
		return
	if is_yes:
		votes.append(id)
		_tell_everyone()
	else:
		_cancel(Reason.REFUSED, id)


func _cancel(reason: Reason, who: int) -> void:
	is_asking = false
	for id in _room_sync.remotes:
		_room_sync.send(id, _hear_cancel.rpc_id.bind(id, reason, who), true)
	canceled.emit(reason, who)


func _deliver() -> void:
	is_asking = false
	# The car could leave at the same time.
	_car_sync.set_physics_process(false)
	var grades := RequestJudge.grade_all(_requests.get_requests(), _asked, owner)
	var verdict := ClientVerdict.new(_requests.drawn, grades)
	# Nothing stays here: the next trip is another mission (EN7-A).
	depart.call(Travel.Place.AGENCY, null, verdict)


func _tell_everyone() -> void:
	for id in _room_sync.remotes:
		_tell(id)


func _tell(id: int) -> void:
	if multiplayer.is_server() and is_asking:
		_room_sync.send(id, _hear_votes.rpc_id.bind(id, votes.duplicate(), time_left), true)


@rpc("any_peer", "call_remote", "reliable")
func _hear_ask() -> void:
	if multiplayer.is_server() and _room_sync.remotes.has(multiplayer.get_remote_sender_id()):
		_start()


@rpc("any_peer", "call_remote", "reliable")
func _hear_answer(is_yes: bool) -> void:
	var id := multiplayer.get_remote_sender_id()
	if multiplayer.is_server() and _room_sync.remotes.has(id):
		_take_answer(id, is_yes)


#endregion

@rpc("authority", "call_remote", "reliable")
func _hear_votes(new_votes: Array, new_time_left: float) -> void:
	is_asking = true
	votes.assign(new_votes)
	time_left = new_time_left


@rpc("authority", "call_remote", "reliable")
func _hear_cancel(reason: int, who: int) -> void:
	is_asking = false
	if reason in Reason.values():
		canceled.emit(reason as Reason, who)
