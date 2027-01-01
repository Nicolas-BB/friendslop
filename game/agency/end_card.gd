class_name EndCard
extends ColorRect
## The brand, at the end of the commercial (N2-B).

## In seconds.
const TIME := 3.5


func _ready() -> void:
	$Brand.text = EditingComputer.BRAND
	$Slogan.text = EditingComputer.SLOGAN
	$Client.text = EditingComputer.CLIENT
