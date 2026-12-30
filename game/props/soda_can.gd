class_name SodaCan
extends RigidBody3D
## The product of the client. The player can drink from it (M3-A).

## Where the middle of the can goes, seen from the neck of the body: right at the mouth.
const MOUTH_POINT := Vector3(0.0, 0.25, -0.46)
## How much the can turns, with its top to the mouth and its bottom a little up.
const POUR_ANGLE := deg_to_rad(105.0)


## Where the can is while someone with this [param head] drinks from it.
func get_drink_transform(head: Transform3D) -> Transform3D:
	return head.orthonormalized() * Transform3D(Basis(Vector3.RIGHT, POUR_ANGLE), MOUTH_POINT)
