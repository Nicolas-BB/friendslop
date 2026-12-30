extends Label
## Shows what the camcorder is doing, while the player holds it, looks through it or aims
## at it.

@onready var _operator: CameraOperator = owner.get_node("CameraOperator")


func _process(_delta: float) -> void:
	var camcorder := _operator.get_camcorder_in_reach()
	visible = camcorder != null
	if visible:
		text = camcorder.recorder.get_status_text()
