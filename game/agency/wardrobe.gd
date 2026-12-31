class_name Wardrobe
extends StaticBody3D
## The wardrobe of the agency (L2). The window to use it is the [WardrobeScreen] of the player.
## What hangs inside is only for show (H4), in some of the colors that the window has.

## The places in [constant Outfit.COLORS], from left to right.
const HOODIE_COLORS: Array[int] = [0, 2, 3, 5, 6]
const SHOE_COLORS: Array[int] = [0, 4, 6]


func _ready() -> void:
	for i in HOODIE_COLORS.size():
		Outfit.new(HOODIE_COLORS[i], 0).paint($Hoodies.get_child(i))
	for i in SHOE_COLORS.size():
		for shoe in $Shoes.get_child(i).get_children():
			Outfit.paint_piece(shoe, Outfit.COLORS[SHOE_COLORS[i]])
