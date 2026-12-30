class_name ClipThumbnail
extends SubViewport
## A small still picture of a [Clip]. It is drawn only once, and then the copies of the scene
## that were needed for it go away.

const SIZE := Vector2i(240, 135)
## How many frames to wait until the picture is surely drawn.
const DRAWING_FRAMES := 3

var _frames := 0
var _stage: ClipStage


func _init() -> void:
	size = SIZE
	own_world_3d = true
	handle_input_locally = false
	# Small, but not zero: with no place for its shadow, a lamp gives no light at all.
	positional_shadow_atlas_size = 1024
	msaa_3d = Viewport.MSAA_4X
	_stage = ClipStage.new()
	_stage.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var camera := Camera3D.new()
	camera.name = "Camera"
	camera.fov = 60.0
	camera.near = 0.03
	_stage.add_child(camera)
	add_child(_stage)


## The middle of the clip, because at the start nothing has happened yet. It has to be in the
## tree already.
func take(clip: Clip, environment: Environment) -> void:
	_stage.load_clip(clip, environment)
	_stage.show_time(clip.get_length() / 2.0)
	render_target_update_mode = SubViewport.UPDATE_ONCE


func _process(_delta: float) -> void:
	_frames += 1
	if _frames > DRAWING_FRAMES:
		_stage.queue_free()
		# The shadows take more memory than the picture.
		positional_shadow_atlas_size = 0
		set_process(false)
