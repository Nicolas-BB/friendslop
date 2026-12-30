extends Label
## Shows what the camcorder is doing, while the player holds it, looks through it or aims
## at it, or why it does not work.

@onready var _player: Player = owner
@onready var _operator: CameraOperator = owner.get_node("CameraOperator")


func _process(_delta: float) -> void:
	var camcorder := _operator.get_camcorder_in_reach()
	visible = camcorder != null
	if not visible:
		return
	if _player.has_company:
		text = Player.COMPANY_NOTICE
	else:
		text = camcorder.recorder.get_status_text()
