extends TwoRoomsTest
## Each sound plays once on each of the two PCs.

## The sounds that played on each side.
var on_host: Array[SoundBank.Sound] = []
var on_guest: Array[SoundBank.Sound] = []


func before_each() -> void:
	await super()
	await connect_both()
	on_host.clear()
	on_guest.clear()
	_listen(host_room, on_host)
	_listen(guest_room, on_guest)


func _listen(in_room: Node3D, heard: Array[SoundBank.Sound]) -> void:
	(in_room.get_node("RoomSounds") as RoomSounds).played.connect(
		func(sound: SoundBank.Sound, _at: Vector3, _strength: float, _pitch: float) -> void:
			heard.append(sound)
	)


func test_the_guest_hears_the_hits_of_the_props() -> void:
	put_prop(get_prop_in(host_room, "Mug"), Vector3(3.0, 1.5, 0.0))
	await play(90)
	var count := on_host.count(SoundBank.Sound.CERAMIC)
	assert_gt(count, 0)
	assert_eq(on_guest.count(SoundBank.Sound.CERAMIC), count)


func test_no_sound_is_thrown_away_on_a_good_connection() -> void:
	for i in 300:
		(host_room.get_node("RoomSounds") as RoomSounds).play_for_all(
			SoundBank.Sound.WOOD, Vector3.ZERO, 0.5, 1.0
		)
		await play(1)
	await play(30)
	assert_eq(on_guest.count(SoundBank.Sound.WOOD), 300)


func test_both_hear_the_steps_and_the_jumps_of_the_other() -> void:
	guest_player.position = Vector3(3.5, 0.0, 3.0)
	await play(30)
	on_host.clear()
	on_guest.clear()
	guest_player.velocity.y = 4.5
	await play(90)
	for heard: Array[SoundBank.Sound] in [on_host, on_guest]:
		assert_eq(heard.count(SoundBank.Sound.JUMP), 1)
		assert_eq(heard.count(SoundBank.Sound.LAND), 1)


func test_a_throw_sounds_once_on_each_side(is_guest: bool = use_parameters([false, true])) -> void:
	var thrower := guest_player if is_guest else host_player
	var in_room := guest_room if is_guest else host_room
	thrower.position = Vector3(3.5, 0.0, 3.0)
	thrower.look_rotation = Vector3.ZERO
	put_prop(get_prop_in(host_room, "CrateA"), Vector3(3.5, 0.3, 1.6))
	await play(60)
	var crate := get_prop_in(in_room, "CrateA")
	var eyes := thrower.head.global_position
	var direction := (crate.global_position - eyes).normalized()
	thrower.look_rotation = Vector3(asin(direction.y), atan2(-direction.x, -direction.z), 0.0)
	await play(3)
	var hands: Grabber = thrower.get_node("%Grabber")
	hands.grab()
	assert_not_null(hands.held)
	await play(30)
	hands.throw()
	await play(30)
	assert_eq(on_host.count(SoundBank.Sound.THROW), 1)
	assert_eq(on_guest.count(SoundBank.Sound.THROW), 1)
