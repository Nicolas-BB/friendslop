class_name PlayerList
extends CanvasLayer
## The names of who is in the room, while the key is held (S5). They show nowhere else (S3).

@onready var _text: Label = $Panel/Margin/Names
@onready var _sync: RoomSync = owner.get_node("RoomSync")
@onready var _player: Player = owner.get_node("Player")


func _process(_delta: float) -> void:
	visible = Input.is_action_pressed("show_players") and not _player.is_in_menu
	if not visible:
		return
	var lines: Array[String] = ["Jogadores: %d de %d" % [_sync.names.size(), Session.MAX_PLAYERS]]
	for id in _sync.names:
		var mark := "  (anfitrião)" if id == RoomSync.HOST_ID else ""
		lines.append(_sync.names[id] + mark)
	_text.text = "\n".join(lines)
