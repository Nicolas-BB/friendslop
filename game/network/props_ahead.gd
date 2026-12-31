class_name PropsAhead
extends RefCounted
## Shows the props on the PCs that are not the host. All of them are copies placed where the
## host said, a little late, except the one in the hands of the player of this PC: that one
## is moved right here, or it would come after the hands. So are the doors this player pushes.
##
## The host still decides where it really is (R1-A). After the prop is let go, it goes on by
## itself until it calms down, and then slides to the place the host tells.

## For how long, in seconds, a thrown prop goes on by itself, and the most it waits for the
## host to know that it was let go.
const FREE_TIME := 1.0
const MAX_WAIT := 2.0
## Slower than this, in m/s, it has calmed down.
const CALM_SPEED := 1.0
## How long the slide to the place of the host takes: after this, a third is left.
const SLIDE_TIME := 0.12
## Closer than this, in meters, the slide is over.
const SLIDE_END := 0.001

var _props: Array[Node]
## The props moved here, and for how long each one has been out of the hands.
var _free: Dictionary[int, float] = {}
## The props sliding, and how far each one still is from the place of the host.
var _slides: Dictionary[int, Transform3D] = {}


func _init(props: Array[Node]) -> void:
	_props = props


## Moves everything one tick. [param held] is the prop in the hands of the player of this PC,
## [param held_on_host] is the one the host thinks it is, and [param taken] are the ones in
## the hands of the others, which only the host can move.
func show(
	places: Array[Transform3D], held: int, held_on_host: int, taken: Array[int], delta: float
) -> void:
	for i in _props.size():
		var prop: RigidBody3D = _props[i]
		if i == held and not i in taken:
			_set_free(i, prop)
		elif _free.has(i):
			_free[i] += delta
			if i in taken or _is_over(prop, _free[i], i == held_on_host):
				_give_back(i, prop, places[i])
		if not _free.has(i):
			prop.global_transform = _slide(i, places[i], delta)


## The player of this PC pushes a door: it opens right here, as if it was let go now.
func touch(door: Door) -> void:
	_set_free(_props.find(door), door)


func _set_free(i: int, prop: RigidBody3D) -> void:
	if not _free.has(i):
		prop.freeze = false
		prop.linear_velocity = Vector3.ZERO
		prop.angular_velocity = Vector3.ZERO
		_slides.erase(i)
	_free[i] = 0.0


func _is_over(prop: RigidBody3D, time: float, host_still_holds: bool) -> bool:
	if host_still_holds:
		return time > MAX_WAIT
	var velocity := prop.linear_velocity
	if prop is Door:
		velocity = prop.get_tip_velocity()
	return time > FREE_TIME or velocity.length() < CALM_SPEED


func _give_back(i: int, prop: RigidBody3D, place: Transform3D) -> void:
	prop.freeze = true
	_free.erase(i)
	var turn := prop.global_basis * place.basis.inverse()
	_slides[i] = Transform3D(turn.orthonormalized(), prop.global_position - place.origin)


## The place of the host, plus what is still missing to get there.
func _slide(i: int, place: Transform3D, delta: float) -> Transform3D:
	if not _slides.has(i):
		return place
	var left := _slides[i].interpolate_with(Transform3D.IDENTITY, 1.0 - exp(-delta / SLIDE_TIME))
	_slides[i] = left
	if left.origin.length() < SLIDE_END and left.basis.is_equal_approx(Basis.IDENTITY):
		_slides.erase(i)
	return Transform3D(left.basis * place.basis, place.origin + left.origin)
