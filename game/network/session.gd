extends Node
## Opens, joins and leaves the rooms, and goes between the title screen and the room.
## An autoload: it is born with the game and stays alive when the scene changes.
##
## Joining: connect → both PCs swap their versions, before entering (U6-A) → open the room
## → [RoomSync] says hello to the host, which adds the player.

## Joining did not work.
signal failed(message: String)

const TITLE_SCREEN := "res://game/menu/title_screen.tscn"
const ROOM := "res://game/main.tscn"
const PORT := 7778
const MAX_PLAYERS := 4  # R3-A
## In seconds.
const CONNECT_TIMEOUT := 5.0
const HOST_LEFT := "O anfitrião fechou a sala."

var settings := PlayerSettings.new()
var is_hosting := false
## Test tool: "-- --lag=50" in the command line delays what this PC sends by 50 ms.
var lag := 0
var _version: String = ProjectSettings.get_setting("application/config/version")
## Where it is joining, or empty.
var _joining := ""
var _message := ""
## Over the game while the room opens. It leaves by itself.
var _loading: LoadingScreen


func _ready() -> void:
	settings.apply_volume()
	settings.apply_fullscreen()
	var api := multiplayer as SceneMultiplayer
	api.auth_callback = _on_version_received
	api.peer_authenticating.connect(_on_peer_authenticating)
	api.peer_authentication_failed.connect(_on_authentication_failed)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_fail)
	multiplayer.server_disconnected.connect(leave.bind(HOST_LEFT))
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--lag="):
			var milliseconds := argument.get_slice("=", 1).to_float()
			lag = roundi(milliseconds * Engine.physics_ticks_per_second / 1000.0)


## Opens a room on this PC. Who plays alone does it too. Returns what went wrong, or "".
func create_room() -> String:
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(PORT, MAX_PLAYERS - 1) != OK:
		return "Não foi possível criar a sala: a porta %d já está em uso neste PC." % PORT
	# Who enters says hello to the room, so nobody can come in before it is there.
	peer.refuse_new_connections = true
	multiplayer.multiplayer_peer = peer
	is_hosting = true
	settings.save()
	_open_room()
	_loading.opened.connect(func() -> void: peer.refuse_new_connections = false)
	return ""


## The answer comes later: the room opens, or [signal failed] says why it did not.
func join(address: String) -> void:
	_joining = address
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(address, PORT) != OK:
		_fail()
		return
	multiplayer.multiplayer_peer = peer
	settings.save()
	get_tree().create_timer(CONNECT_TIMEOUT).timeout.connect(_on_timeout.bind(peer))


## Back to the title screen, which shows [param message].
func leave(message := "") -> void:
	_message = message
	_close_connection()
	# The host may leave while the room still loads here.
	if is_instance_valid(_loading):
		_loading.queue_free()
	get_tree().change_scene_to_file(TITLE_SCREEN)


## The message left by [method leave], only once.
func take_message() -> String:
	var message := _message
	_message = ""
	return message


func is_same_version(other: String) -> bool:
	return other == _version


func get_version() -> String:
	return _version


func _close_connection() -> void:
	_joining = ""
	is_hosting = false
	multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()


func _open_room() -> void:
	_loading = LoadingScreen.open(get_tree(), ROOM)


func _on_connected() -> void:
	_joining = ""
	_open_room()


func _on_peer_authenticating(id: int) -> void:
	(multiplayer as SceneMultiplayer).send_auth(id, _version.to_utf8_buffer())


## With another version, who joins gives up and says why. The host just does not let it in.
func _on_version_received(id: int, data: PackedByteArray) -> void:
	var other := data.get_string_from_utf8()
	if is_same_version(other):
		(multiplayer as SceneMultiplayer).complete_auth(id)
	elif not multiplayer.is_server():
		# The connection cannot be closed in the middle of its own message.
		_fail.call_deferred(
			"As versões são diferentes. A sua é %s e a da sala é %s." % [_version, other.left(20)]
		)


func _on_authentication_failed(_id: int) -> void:
	if not multiplayer.is_server():
		_fail()


func _on_timeout(peer: ENetMultiplayerPeer) -> void:
	if multiplayer.multiplayer_peer == peer:
		_fail()


## Only the first reason counts: after it, nothing is being joined.
func _fail(message := "") -> void:
	if _joining.is_empty():
		return
	if message.is_empty():
		message = (
			"Não foi possível entrar em %s. Confira o IP e se a sala está aberta e com vaga."
			% _joining
		)
	_close_connection()
	failed.emit(message)
