class_name ClipCard
extends Button
## A clip in the list of the [EditingScreen]. A click shows it, and it goes to a scene by
## being dragged there (TE1-B).

const DRAG_PICTURE_SIZE := Vector2(144.0, 81.0)

var clip: Clip


func setup(new_clip: Clip, title: String, picture: Texture2D) -> void:
	clip = new_clip
	$Picture.texture = picture
	$Title.text = title


func _get_drag_data(_at: Vector2) -> Variant:
	var picture := TextureRect.new()
	picture.texture = $Picture.texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.size = DRAG_PICTURE_SIZE
	picture.position = -DRAG_PICTURE_SIZE / 2.0
	# Godot puts the corner of the preview on the mouse, and this one goes in the middle.
	var preview := Control.new()
	preview.modulate.a = 0.85
	preview.add_child(picture)
	set_drag_preview(preview)
	return clip
