class_name KeyTip
extends HBoxContainer
## Keys drawn as little buttons and what they do, with the theme of the menus (ED3-A, ED4-A).

const GAP := 8

@export var keys: PackedStringArray
@export var text := ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", GAP)
	for key in keys:
		_add_label(key).theme_type_variation = &"KeyLabel"
	_add_label(text)


func _add_label(content: String) -> Label:
	var label := Label.new()
	label.text = content
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(label)
	return label
