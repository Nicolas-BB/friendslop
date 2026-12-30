class_name Wardrobe
extends StaticBody3D
## The wardrobe of the agency (L2). The window to use it is the [WardrobeScreen] of the player.
## What hangs inside is only for show (H4), in some of the colors that the window has.

## The places in [constant Outfit.COLORS], from left to right.
const HOODIE_COLORS: Array[int] = [0, 2, 3, 5, 6]
const SHOE_COLORS: Array[int] = [0, 4, 6]


func _ready() -> void:
	_paint_each($Hoodies, HOODIE_COLORS)
	_paint_each($Shoes, SHOE_COLORS)


func _paint_each(parent: Node, colors: Array[int]) -> void:
	for i in colors.size():
		Outfit.new(colors[i], 0).paint(parent.get_child(i))
