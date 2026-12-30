extends Label
## Shows what the camcorder is doing, while the player holds it, looks through it or aims
## at it, and who else is looking through it.

@onready var _player: Player = owner
@onready var _operator: CameraOperator = owner.get_node("CameraOperator")
@onready var _room_sync: RoomSync = owner.get_parent().get_node("RoomSync")


func _process(_delta: float) -> void:
	var camcorder := _operator.get_camcorder_in_reach()
	visible = camcorder != null
	if not visible:
		return
	text = camcorder.recorder.get_status_text()
	if camcorder.viewer != Camcorder.NOBODY and camcorder.viewer != _player.id:
		var viewer_name: String = _room_sync.names.get(camcorder.viewer, "Alguém")
		text += "  ·  %s está olhando pela câmera" % viewer_name
