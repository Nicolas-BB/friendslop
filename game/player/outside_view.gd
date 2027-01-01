class_name OutsideView
extends SpringArm3D
## Test tool, not part of the game: a key shows the player from behind, then from the front,
## then goes back to first person. Without it, who plays alone never sees the body wobble.

enum View { FIRST_PERSON, BEHIND, FRONT }

var view := View.FIRST_PERSON

@onready var _outside_camera: Camera3D = $OutsideCamera
@onready var _first_person_camera: Camera3D = %Camera
@onready var _player: Player = owner
@onready var _operator: CameraOperator = owner.get_node("CameraOperator")


## The head rolls during a fall, but the outside camera must stay level to show it.
func _physics_process(_delta: float) -> void:
	var turn := Basis(Vector3.UP, PI if view == View.FRONT else 0.0)
	if _player.is_standing():
		transform = Transform3D(turn, Vector3.ZERO)
	else:
		global_basis = Basis.from_euler(_player.look_rotation) * turn


func _unhandled_input(event: InputEvent) -> void:
	if _operator.viewing != null or _player.is_riding:
		return
	if event.is_action_pressed("toggle_view"):
		show_view((view + 1) % View.size() as View)


func show_view(new_view: View) -> void:
	view = new_view
	if view == View.FIRST_PERSON:
		_first_person_camera.make_current()
	else:
		_outside_camera.make_current()
