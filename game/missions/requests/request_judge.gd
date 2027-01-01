class_name RequestJudge
extends RefCounted
## Tells if a [Clip] shows what a [ClientRequest] asks for (NV4-A), from the notes of the clip
## and the walls of the room where it was recorded. So it only works in that room.

## Looks at one in this many frames, which is enough and much faster.
const FRAME_STEP := 6
## The picture has to be the same on every PC, whatever the shape of the window.
const PICTURE_RATIO := 16.0 / 9.0
## Half of the 60° that the lens sees from top to bottom.
const HALF_VIEW := deg_to_rad(30.0)
## What is smaller than this in the picture, compared to its height, is only a dot. The can gets
## there some 12 m away: any closer, and who runs would cross the picture too soon.
const MIN_PICTURE_SIZE := 0.01
const WALLS_MASK := 1
const PERSON_SIZE := 1.0
const TORSO := "Body/Torso"
const HEAD := "Body/Torso/HeadBall"
## A torso that leans more than this is on the floor. Running and braking stay below it.
const LYING_ANGLE := deg_to_rad(50.0)
## The springs of the arms and of the head do not let the can be exactly at the mouth.
const MOUTH_DISTANCE := 0.2
## Of the middle of a fallen friend, above the feet of who carries: on the floor it is 0.2.
const CARRIED_HEIGHT := 0.5
const CARRIED_DISTANCE := 2.0
## In m/s. Walking is 4.5 and running is 7.
const RUN_SPEED := 5.5
const RUN_FRAMES := 6
## The fall of what nothing holds, in m/s², and how far from it still counts.
const FALL_RATE := 9.8
const FALL_MARGIN := 3.5
const FALL_FRAMES := 4
## How far below and above the top of a place still is the place, in meters.
const BELOW_TOP := 0.3
const ABOVE_TOP := 4.0
const AROUND_FOUNTAIN := 2.5
const ROOFS: Array[NodePath] = [
	^"Works/Unfinished",
	^"Towers/TowerA",
	^"Towers/TowerB",
	^"Towers/TowerC",
	^"Market/Shop",
	^"Alley/BlockA",
	^"Alley/BlockB",
	^"Houses/HouseA",
	^"Houses/HouseB",
	^"Houses/HouseC",
]
## The others are the top of a single block.
const TOPS: Dictionary[ClientRequest.Place, NodePath] = {
	ClientRequest.Place.WORKS_TOP: ^"Works/Unfinished",
	ClientRequest.Place.LAKE: ^"Park/Lake",
	ClientRequest.Place.COURT: ^"Court/Floor",
	ClientRequest.Place.GAZEBO: ^"Park/GazeboFloor",
	ClientRequest.Place.FOUNTAIN: ^"Plaza/Water",
	ClientRequest.Place.PARK: ^"Park/Ground",
	ClientRequest.Place.ALLEY: ^"Alley/Ground",
}
const SHOP := ^"Market/Shop"

var _clip: Clip
var _room: Node3D
var _map: Node3D
## The first name in the keys of each player.
var _people: Array[StringName] = []
## By the name of their scene file.
var _props: Dictionary[StringName, Array] = {}


func _init(clip: Clip, room: Node3D) -> void:
	_clip = clip
	_room = room
	_map = room.get_node_or_null("Map")
	_people.assign(clip.outfits.keys())


## The [enum ClientVerdict.Grade] of each request. Any order will do, but a scene is only worth
## one request (PE8-A), so it looks for the way to share them that gives the most points.
static func grade_all(
	requests: Array[ClientRequest], clips: Array[Clip], room: Node3D
) -> Array[int]:
	var judges: Array[RequestJudge] = []
	for clip in clips:
		if clip != null:
			judges.append(RequestJudge.new(clip, room))
	var table := []
	for request in requests:
		table.append(judges.map(func(judge: RequestJudge) -> int: return judge.grade(request)))
	return _share(table, 0, [])


func grade(request: ClientRequest) -> ClientVerdict.Grade:
	if is_shown(request):
		return ClientVerdict.Grade.RIGHT
	if _is_seen_for(ClientRequest.SEEN_TIME, _is_almost_at.bind(request)):
		return ClientVerdict.Grade.ALMOST
	return ClientVerdict.Grade.WRONG


func is_shown(request: ClientRequest) -> bool:
	return _is_seen_for(request.needed_time, _is_shown_at.bind(request))


## The best grades from the request number [param index] on, with the scenes not
## [param taken] yet. The table has a row for each request and a column for each scene.
static func _share(table: Array, index: int, taken: Array) -> Array[int]:
	var best: Array[int] = []
	if index == table.size():
		return best
	var best_points := -1
	for scene in range(-1, table[index].size()):
		if scene in taken:
			continue
		var is_free := scene == -1
		var grades: Array[int] = [0 if is_free else table[index][scene]]
		grades.append_array(_share(table, index + 1, taken if is_free else taken + [scene]))
		var points: int = grades.reduce(func(sum: int, each: int) -> int: return sum + each)
		if points > best_points:
			best_points = points
			best = grades
	return best


## Adds up every moment of the clip when [param test] is true.
func _is_seen_for(seconds: float, test: Callable) -> bool:
	var seen := 0.0
	for frame in range(0, _clip.lens.size(), FRAME_STEP):
		if test.call(frame):
			seen += FRAME_STEP / float(Engine.physics_ticks_per_second)
			if seen >= seconds - 0.01:
				return true
	return false


## The right prop, with no place and no action. The request with no prop is its action, done
## anywhere (EN4-A).
func _is_almost_at(frame: int, request: ClientRequest) -> bool:
	for key in _find_props(request.prop):
		if _clip.tracks[key].visibility[frame] == 1:
			var size := _get_size(_room.get_node(key))
			if _is_in_picture(_get_place(key, frame).origin, size, frame):
				return true
	if not request.prop.is_empty():
		return false
	for person in _people:
		if _is_person_seen(person, frame) and _does(person, request.action, frame):
			return true
	return false


func _is_shown_at(frame: int, request: ClientRequest) -> bool:
	var props: Array[Vector3] = []
	for key in _find_props(request.prop):
		if _is_prop_shown(request, key, frame):
			props.append(_get_place(key, frame).origin)
	if request.action == ClientRequest.Action.NONE:
		return not props.is_empty()
	for person in _people:
		var at := _get_part(person, TORSO, frame).origin
		if not _is_in(request.place, at) or not _is_person_seen(person, frame):
			continue
		if not _does(person, request.action, frame):
			continue
		if request.prop.is_empty():
			return true
		for prop_at in props:
			if prop_at.distance_to(at) <= request.max_distance:
				return true
	return false


## Who is in the car or already left is not seen.
func _is_person_seen(person: StringName, frame: int) -> bool:
	if _clip.tracks[_get_key(person, TORSO)].visibility[frame] == 0:
		return false
	return _is_in_picture(_get_part(person, TORSO, frame).origin, PERSON_SIZE, frame)


## The keys of every prop of this kind.
func _find_props(kind: StringName) -> Array[NodePath]:
	if not _props.has(kind):
		var found: Array[NodePath] = []
		for key in _clip.tracks:
			if kind.is_empty() or key.get_name(0) in _people:
				continue
			var node := _room.get_node_or_null(key)
			if node != null and node.scene_file_path.get_file().get_basename() == kind:
				found.append(key)
		_props[kind] = found
	return _props[kind]


## The place counts for the prop only when nobody has to act: then it counts for them.
func _is_prop_shown(request: ClientRequest, key: NodePath, frame: int) -> bool:
	var at := _get_place(key, frame).origin
	if _clip.tracks[key].visibility[frame] == 0:
		return false
	if request.prop_flies:
		if not _falls(key, frame) or not _was_in(request.place, key, frame):
			return false
	elif request.action == ClientRequest.Action.NONE and not _is_in(request.place, at):
		return false
	return _is_in_picture(at, _get_size(_room.get_node(key)), frame)


func _get_size(prop: Node) -> float:
	var mesh := prop.get_node_or_null("Mesh") as MeshInstance3D
	return mesh.get_aabb().get_longest_axis_size() if mesh != null else 0.5


#region What someone does


func _does(person: StringName, action: ClientRequest.Action, frame: int) -> bool:
	if _is_lying(person, frame):
		return action == ClientRequest.Action.LIE
	var does := false
	match action:
		ClientRequest.Action.DRINK:
			does = _drinks(person, frame)
		ClientRequest.Action.RUN:
			does = _runs(person, frame)
		ClientRequest.Action.JUMP:
			does = _falls(_get_key(person, "Body"), frame)
		ClientRequest.Action.CARRY_FRIEND:
			does = _carries_friend(person, frame)
	return does


func _is_lying(person: StringName, frame: int) -> bool:
	return _get_part(person, TORSO, frame).basis.y.angle_to(Vector3.UP) > LYING_ANGLE


func _drinks(person: StringName, frame: int) -> bool:
	var mouth := _get_part(person, HEAD, frame).orthonormalized() * SodaCan.MOUTH_POINT
	for key in _find_props(&"soda_can"):
		if _get_place(key, frame).origin.distance_to(mouth) < MOUTH_DISTANCE:
			return true
	return false


func _runs(person: StringName, frame: int) -> bool:
	var from := maxi(frame - RUN_FRAMES, 0)
	var to := mini(frame + RUN_FRAMES, _clip.lens.size() - 1)
	var key := _get_key(person, "Body")
	var way := _get_place(key, to).origin - _get_place(key, from).origin
	var time := (to - from) / float(Engine.physics_ticks_per_second)
	return time > 0.0 and way.slide(Vector3.UP).length() / time >= RUN_SPEED


func _carries_friend(person: StringName, frame: int) -> bool:
	var feet := _get_part(person, "Body", frame).origin
	for friend in _people:
		if friend == person or not _is_lying(friend, frame):
			continue
		var at := _get_part(friend, TORSO, frame).origin
		var is_lifted := at.y - feet.y >= CARRIED_HEIGHT
		if is_lifted and at.distance_to(feet + Vector3.UP) <= CARRIED_DISTANCE:
			if _is_in_picture(at, PERSON_SIZE, frame):
				return true
	return false


## Going up after a jump or a throw counts too: nothing holds it.
func _falls(key: NodePath, frame: int) -> bool:
	if frame < FALL_FRAMES or frame + FALL_FRAMES >= _clip.lens.size():
		return false
	var before := _get_place(key, frame - FALL_FRAMES).origin.y
	var now := _get_place(key, frame).origin.y
	var after := _get_place(key, frame + FALL_FRAMES).origin.y
	var time := FALL_FRAMES / float(Engine.physics_ticks_per_second)
	return absf((after - 2.0 * now + before) / (time * time) + FALL_RATE) < FALL_MARGIN


#endregion
#region Where it is


func _was_in(place: ClientRequest.Place, key: NodePath, frame: int) -> bool:
	for earlier in range(0, frame + 1, FRAME_STEP):
		if _is_in(place, _get_place(key, earlier).origin):
			return true
	return false


func _is_in(place: ClientRequest.Place, at: Vector3) -> bool:
	if _map == null:
		return false
	match place:
		ClientRequest.Place.ROOFS:
			return ROOFS.any(_is_on_top.bind(at, 0.0))
		ClientRequest.Place.MARKET:
			var shop: Building = _map.get_node(SHOP)
			var inside := shop.to_local(at)
			return _is_over(inside, shop.size) and inside.y > 0.0 and inside.y < shop.size.y
		ClientRequest.Place.FOUNTAIN:
			return _is_on_top(TOPS[place], at, AROUND_FOUNTAIN)
	return _is_on_top(TOPS[place], at, 0.0)


func _is_on_top(path: NodePath, at: Vector3, margin: float) -> bool:
	var node: Node3D = _map.get_node(path)
	var inside := node.to_local(at)
	var size: Vector3 = node.size
	var top: float = size.y * node.floors if node is Building else size.y / 2.0
	var is_level := inside.y > top - BELOW_TOP and inside.y < top + ABOVE_TOP
	return is_level and _is_over(inside, size + Vector3.ONE * margin * 2.0)


func _is_over(inside: Vector3, size: Vector3) -> bool:
	return absf(inside.x) <= size.x / 2.0 and absf(inside.z) <= size.z / 2.0


## Inside of the picture, big enough to be seen and with no wall ahead.
func _is_in_picture(at: Vector3, size: float, frame: int) -> bool:
	var lens := _clip.lens[frame]
	var seen := lens.affine_inverse() * at
	var half_height := -seen.z * tan(HALF_VIEW)
	if half_height <= 0.0 or size / (half_height * 2.0) < MIN_PICTURE_SIZE:
		return false
	if absf(seen.y) > half_height or absf(seen.x) > half_height * PICTURE_RATIO:
		return false
	var query := PhysicsRayQueryParameters3D.create(lens.origin, at, WALLS_MASK)
	return _room.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


#endregion


func _get_key(person: StringName, part: String) -> NodePath:
	return NodePath("%s/%s" % [person, part])


func _get_part(person: StringName, part: String, frame: int) -> Transform3D:
	return _get_place(_get_key(person, part), frame)


func _get_place(key: NodePath, frame: int) -> Transform3D:
	return _clip.tracks[key].transforms[frame]
