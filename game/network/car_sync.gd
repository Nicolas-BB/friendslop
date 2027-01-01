class_name CarSync
extends Node
## Who is in the [Car], the same on every PC (VG2-A). The host decides and tells everyone. With
## everyone in (MS3-A) the countdown starts, and it goes back when someone gets out (VG3-A).

## In seconds.
const COUNTDOWN := 3.0
## From the car, in meters. The arms reach 2.5.
const MAX_DISTANCE := 5.0

## The network ids of the players in the car.
var riders: Array[int] = []
var time_left := COUNTDOWN
## Host only: takes everyone away. The tests change it, to stay where they are.
var depart: Callable = Session.travel.start

@onready var car := Car.find_in(owner)
@onready var _room_sync: RoomSync = owner.get_node("RoomSync")
@onready var _computer_sync: ComputerSync = owner.get_node("ComputerSync")
@onready var _player: Player = owner.get_node("Player")
@onready var _operator: CameraOperator = owner.get_node("Player/CameraOperator")
@onready var _view: OutsideView = owner.get_node("Player/Head/OutsideView")


func _ready() -> void:
	_room_sync.joined.connect(func(_id: int) -> void: _tell_riders())
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.server_disconnected.connect(set_physics_process.bind(false))


func _physics_process(delta: float) -> void:
	_show_riders()
	if not is_full():
		time_left = COUNTDOWN
		return
	time_left = maxf(time_left - delta, 0.0)
	if time_left <= 0.0 and multiplayer.is_server():
		set_physics_process(false)
		depart.call(car.destination, _computer_sync.pack())


## The player of this PC wants to get in or out.
func ask(is_in: bool) -> void:
	if multiplayer.is_server():
		_set_rider(_player, is_in)
	else:
		_room_sync.send(RoomSync.HOST_ID, _hear_ask.rpc_id.bind(RoomSync.HOST_ID, is_in), true)


func is_full() -> bool:
	return not riders.is_empty() and riders.size() >= _room_sync.names.size()


func _show_riders() -> void:
	for id in _room_sync.remotes:
		_room_sync.remotes[id].is_riding = id in riders
	var is_in := _player.id in riders
	# They were knocked down before the answer of the host arrived.
	if is_in and not _player.is_standing():
		ask(false)
	elif _player.is_riding != is_in:
		_ride(is_in)


## The player of this PC sees the car from outside while in it.
func _ride(is_in: bool) -> void:
	if is_in and _operator.viewing != null:
		_operator.stop_viewing()
	_player.is_riding = is_in
	if is_in:
		car.camera.make_current()
	else:
		_view.show_view(_view.view)


func _on_peer_disconnected(id: int) -> void:
	if multiplayer.is_server() and id in riders:
		riders.erase(id)
		_tell_riders()


func _set_rider(player: Player, is_in: bool) -> void:
	if is_in == (player.id in riders):
		return
	if is_in:
		var distance := player.global_position.distance_to(car.global_position)
		if not player.is_standing() or distance > MAX_DISTANCE:
			return
		riders.append(player.id)
	else:
		riders.erase(player.id)
	_tell_riders()


func _tell_riders() -> void:
	for id in _room_sync.remotes:
		_room_sync.send(id, _hear_riders.rpc_id.bind(id, riders.duplicate()), true)


@rpc("any_peer", "call_remote", "reliable")
func _hear_ask(is_in: bool) -> void:
	var id := multiplayer.get_remote_sender_id()
	if multiplayer.is_server() and _room_sync.remotes.has(id):
		_set_rider(_room_sync.remotes[id], is_in)


@rpc("authority", "call_remote", "reliable")
func _hear_riders(new_riders: Array) -> void:
	riders.assign(new_riders)
