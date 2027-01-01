class_name Travel
extends Node
## Takes everyone in the room to another place, with the [TripScreen] over the game (L5). It
## lives in [Session], so it is still there while the scenes change.
##
## The host arrives first. Then the others change their scene and say hello to the new room,
## as when they joined. When nobody is missing, everyone sees the new place at once (VG7-B).

## They leave with the commercial sent. The last moment when the old place is still there.
signal commercial_sent

enum Place { AGENCY, NEIGHBORHOOD }

const SCENES: Dictionary[Place, String] = {
	Place.AGENCY: "res://game/main.tscn",
	Place.NEIGHBORHOOD: "res://game/missions/neighborhood/neighborhood.tscn",
}
const TRIP_SCENE := "res://game/menu/trip_screen.tscn"
## For how long, in seconds, the host waits for who is slow. After that they arrive later.
const MAX_WAIT := 20.0

var place := Place.AGENCY
## False in the first place of the match, where nobody came from another one.
var came_by_car := false
## Over the game while a place opens. It leaves by itself.
var screen: LoadingScreen
## The answer of the client, which waits here for the [ClientMessage] of the agency, or null.
var verdict: ClientVerdict
## The commercial for the [TvScene], or null.
var premiere: Premiere
## Host only: the work left in each place.
var _works: Dictionary[Place, RoomWork] = {}
## Host only: who is still on the way.
var _missing: Array[int] = []
## Host only: the room is there for who joins.
var _is_host_there := false
## Tells a trip from the next one, for the timer of the wait.
var _trip := 0


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)


## Forgets everything about the last room.
func reset() -> void:
	_close_screen()
	place = Place.AGENCY
	came_by_car = false
	verdict = null
	carry(null)
	_works.clear()
	_missing.clear()
	_is_host_there = false
	_trip += 1


## Keeps [param new_premiere] from one place to the other. With null, it only lets go of the
## last one.
func carry(new_premiere: Premiere) -> void:
	if premiere != null:
		premiere.queue_free()
	premiere = new_premiere
	if premiere != null:
		add_child(premiere)


func is_covering() -> bool:
	return is_instance_valid(screen)


## Host only: opens the first place of a new room.
func open_first_place() -> void:
	screen = LoadingScreen.open(get_tree(), SCENES[place])
	screen.opened.connect(_let_people_in)


## Host only: everyone leaves for [param destination], and [param work] stays here. They take
## [param new_verdict] along when they sent the commercial.
func start(destination: Place, work: RoomWork, new_verdict: ClientVerdict = null) -> void:
	_works[place] = work
	verdict = new_verdict
	# Who joined now would find no room to say hello to.
	multiplayer.multiplayer_peer.refuse_new_connections = true
	_is_host_there = false
	_missing.assign(multiplayer.get_peers())
	for id in _missing:
		_hear_start.rpc_id(id, destination, verdict.to_data() if verdict != null else [])
	_go(destination)
	screen.can_change = true


## Host only: the work left in the place where they are now, or null.
func get_work() -> RoomWork:
	return _works.get(place)


func _go(destination: Place) -> void:
	_close_screen()
	_trip += 1
	carry(null)
	if verdict != null:
		commercial_sent.emit()
	place = destination
	# After the TV they are in the lobby, and not beside the car.
	came_by_car = verdict == null
	screen = LoadingScreen.open(get_tree(), SCENES[destination], TRIP_SCENE)
	screen.can_change = false
	screen.can_open = false
	screen.changed.connect(_on_arrived)


func _on_arrived() -> void:
	if not multiplayer.is_server():
		_hear_arrived.rpc_id(RoomSync.HOST_ID)
		return
	_is_host_there = true
	for id in multiplayer.get_peers():
		if id in _missing:
			_hear_host_arrived.rpc_id(id)
		else:
			_hear_place.rpc_id(id, place)
	get_tree().create_timer(MAX_WAIT).timeout.connect(_stop_waiting.bind(_trip))
	_check_missing()


func _check_missing() -> void:
	if _is_host_there and _missing.is_empty() and is_covering() and not screen.can_open:
		screen.can_open = true
		for id in multiplayer.get_peers():
			_hear_everyone_arrived.rpc_id(id)
		_let_people_in()


func _stop_waiting(trip: int) -> void:
	if trip == _trip:
		_missing.clear()
		_check_missing()


func _let_people_in() -> void:
	_is_host_there = true
	multiplayer.multiplayer_peer.refuse_new_connections = false


func _on_peer_connected(id: int) -> void:
	if multiplayer.is_server() and _is_host_there:
		_hear_place.rpc_id(id, place)


func _on_peer_disconnected(id: int) -> void:
	_missing.erase(id)
	if multiplayer.is_server():
		_check_missing()


func _close_screen() -> void:
	if is_covering():
		screen.queue_free()
	screen = null


@rpc("any_peer", "call_remote", "reliable")
func _hear_arrived() -> void:
	if multiplayer.is_server():
		_missing.erase(multiplayer.get_remote_sender_id())
		_check_missing()


## Who joins goes to where the others are (MS6-B).
@rpc("authority", "call_remote", "reliable")
func _hear_place(new_place: int) -> void:
	if new_place in SCENES:
		place = new_place as Place
		_close_screen()
		screen = LoadingScreen.open(get_tree(), SCENES[place])


@rpc("authority", "call_remote", "reliable")
func _hear_start(destination: int, new_verdict: Array) -> void:
	if destination in SCENES:
		verdict = ClientVerdict.from_data(new_verdict)
		_go(destination as Place)


@rpc("authority", "call_remote", "reliable")
func _hear_host_arrived() -> void:
	if is_covering():
		screen.can_change = true


@rpc("authority", "call_remote", "reliable")
func _hear_everyone_arrived() -> void:
	if is_covering():
		screen.can_open = true
