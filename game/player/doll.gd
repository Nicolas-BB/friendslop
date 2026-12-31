class_name Doll
extends Object
## A body only to be looked at, in the wardrobe and in the menu: nothing makes it move, and
## the camcorders do not record it.

## Loaded only when used: the body knows the player, who has the wardrobe, which uses this.
const BODY := "res://game/player/body.tscn"


static func make() -> Node3D:
	var doll: Node3D = (load(BODY) as PackedScene).instantiate()
	doll.set_script(null)
	doll.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	doll.remove_from_group(Clip.RECORDED_GROUP)
	for part in doll.find_children("*"):
		part.remove_from_group(Clip.RECORDED_GROUP)
	return doll
