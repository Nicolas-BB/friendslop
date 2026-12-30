extends TwoRoomsTest
## Grabbing, dragging and throwing a fallen friend (W3-A, W4-A, K1 to K3).

const TORSO := 0
const HEAD := 1
const RIGHT_LEG := 5

## A second guest, only in the tests that ask for it.
var third_room: Node3D
var third: RoomSync


func after_each() -> void:
	if third_room != null:
		var path := get_node("ThirdSide").get_path()
		get_tree().get_multiplayer(path).multiplayer_peer.close()
		get_tree().set_multiplayer(null, path)
		third_room = null
	super()


func test_drags_a_fallen_friend(
	params: Array = use_parameters([[true, 0], [false, 0], [true, 6], [false, 6]])
) -> void:
	await connect_both(params[1])
	var holder := host_player if params[0] else guest_player
	var fallen := guest_player if params[0] else host_player
	await _lay_down(fallen)
	await _grab_part(holder, _get_copy(fallen, params[0]), RIGHT_LEG)
	var from := _get_fall(fallen).get_part(TORSO).global_position
	# Both rooms hear the key, but who fell does not walk.
	Input.action_press("move_right")
	await play(120)
	Input.action_release("move_right")
	assert_not_null(_get_grabber(holder).get_held_body(), "still in the hands")
	var moved := _get_fall(fallen).get_part(TORSO).global_position.distance_to(from)
	assert_gt(moved, 2.0)
	assert_false(_get_fall(fallen).is_flying)
	# Everyone sees the arms of who holds.
	var holder_copy := get_host_on_guest() if params[0] else get_guest_on_host()
	assert_eq(_get_grabber(holder_copy).held, _get_fall(fallen).get_part(RIGHT_LEG))
	_get_grabber(holder).release()
	await play(20)
	assert_null(_get_grabber(holder_copy).held)


func test_a_standing_friend_cannot_be_grabbed() -> void:
	await connect_both()
	host_player.position = Vector3(0.0, 0.0, 3.0)
	guest_player.position = Vector3(1.3, 0.0, 3.0)
	guest_player.look_rotation = Vector3(-0.3, PI / 2.0, 0.0)
	await play(20)
	_get_grabber(guest_player).grab()
	assert_eq(_get_grabber(guest_player).get_collider(), get_host_on_guest(), "in the way")
	assert_null(_get_grabber(guest_player).held)


func test_getting_up_frees_from_the_hands(
	params: Array = use_parameters([[true, 0], [false, 0], [true, 6], [false, 6]])
) -> void:
	await connect_both(params[1])
	var holder := host_player if params[0] else guest_player
	var fallen := guest_player if params[0] else host_player
	await _lay_down(fallen)
	await _grab_part(holder, _get_copy(fallen, params[0]), TORSO)
	await play(20)
	_get_fall(fallen).rise()
	await play(60)
	assert_true(fallen.is_standing())
	for sync: RoomSync in [host, guest]:
		assert_null(_get_grabber(sync._player).held)
		assert_null(_get_grabber(sync.remotes.values()[0]).held)
	assert_true(host._grabs.is_empty())


func test_throws_a_fallen_friend(
	params: Array = use_parameters([[true, 0], [false, 0], [true, 6], [false, 6]])
) -> void:
	await connect_both(params[1])
	var holder := host_player if params[0] else guest_player
	var fallen := guest_player if params[0] else host_player
	await _lay_down(fallen)
	await _grab_part(holder, _get_copy(fallen, params[0]), TORSO)
	await play(40)
	var from := _get_fall(fallen).get_part(TORSO).global_position
	holder.look_rotation = Vector3(0.3, PI / 2.0, 0.0)
	await play(1)
	_get_grabber(holder).throw()
	var fastest := 0.0
	var flew := false
	for i in 90:
		await play(1)
		flew = flew or _get_fall(fallen).is_flying
		fastest = maxf(fastest, fallen.velocity.length())
	assert_true(flew)
	assert_between(fastest, 3.0, 8.0)
	assert_lt(_get_fall(fallen).get_part(TORSO).global_position.x, from.x - 1.0)
	assert_true(holder.is_standing(), "does not hit who threw")
	assert_null(_get_grabber(holder).held)


func test_throwing_a_friend_on_the_run_does_not_knock_down_who_throws(
	lag: int = use_parameters([0, 3, 6])
) -> void:
	await connect_both(lag)
	await _lay_down(guest_player)
	guest_player.is_in_menu = true
	await _grab_part(host_player, get_guest_on_host(), TORSO)
	host_player.look_rotation = Vector3(0.2, PI / 2.0, 0.0)
	await play(40)
	Input.action_press("move_forward")
	await play(25)
	_get_grabber(host_player).throw()
	# With lag, who runs gets ahead of what they see of the body, which then comes from behind.
	await play(60)
	Input.action_release("move_forward")
	assert_true(host_player.is_standing())


func test_the_body_slips_when_it_gets_stuck_far_away() -> void:
	await connect_both()
	await _lay_down(host_player)
	await _grab_part(guest_player, get_host_on_guest(), TORSO)
	guest_player.position.x += 4.0
	await play(30)
	assert_null(_get_grabber(guest_player).held)
	assert_null(_get_grabber(get_guest_on_host()).held)


func test_who_holds_leaves_the_room() -> void:
	await connect_both()
	await _lay_down(host_player)
	await _grab_part(guest_player, get_host_on_guest(), TORSO)
	await leave_as_guest()
	await play(30)
	assert_engine_error_count(0)
	assert_lt(_get_height(host_player, TORSO), 0.5, "back on the floor")


func test_who_holds_leaves_while_a_third_player_watches() -> void:
	await connect_both()
	await _connect_third()
	var fallen: Player = third_room.get_node("Player")
	await _lay_down(fallen)
	await _grab_part(guest_player, guest.remotes[third.multiplayer.get_unique_id()], TORSO)
	await leave_as_guest()
	assert_eq(host.remotes.size(), 1)
	assert_eq(third.remotes.size(), 1)
	assert_engine_error_count(0)
	assert_true(host_player.is_standing())


func test_a_guest_throws_another_guest_at_the_host() -> void:
	await connect_both()
	await _connect_third()
	var fallen: Player = third_room.get_node("Player")
	await _lay_down(fallen)
	var copy: Player = guest.remotes[third.multiplayer.get_unique_id()]
	await _grab_part(guest_player, copy, TORSO)
	host_player.position = guest_player.position + Vector3(-3.0, 0.0, 0.0)
	await play(40)
	guest_player.look_rotation = Vector3(0.25, PI / 2.0, 0.0)
	await play(1)
	_get_grabber(guest_player).throw()
	await play(90)
	assert_false(host_player.is_standing(), "hit by the body")
	assert_true(guest_player.is_standing())


func test_one_player_lifts_a_friend_up_high(
	params: Array = use_parameters([[true, 0], [false, 0], [true, 6], [false, 6]])
) -> void:
	await connect_both(params[1])
	var holder := host_player if params[0] else guest_player
	var fallen := guest_player if params[0] else host_player
	await _lay_down(fallen)
	await _grab_part(holder, _get_copy(fallen, params[0]), TORSO)
	holder.look_rotation.x = 1.0
	await play(120)
	assert_gt(_get_height(fallen, TORSO), 1.7)
	for i in 6:
		assert_gt(_get_height(fallen, i), 1.0, "off the floor")


func test_a_friend_dropped_from_high_up_knocks_down_who_held_them(
	params: Array = use_parameters([[true, 0], [false, 0], [true, 6], [false, 6]])
) -> void:
	await connect_both(params[1])
	var holder := host_player if params[0] else guest_player
	var fallen := guest_player if params[0] else host_player
	await _lay_down(fallen)
	await _grab_part(holder, _get_copy(fallen, params[0]), TORSO)
	holder.look_rotation.x = Player.MAX_PITCH
	await play(120)
	assert_true(holder.is_standing(), "not while holding")
	_get_grabber(holder).release()
	var fastest := 0.0
	for i in 90:
		await play(1)
		for who: Player in [holder, fallen]:
			for index in 6:
				var part := _get_fall(who).get_part(index)
				fastest = maxf(fastest, part.linear_velocity.length() if part != null else 0.0)
	assert_false(holder.is_standing())
	assert_lt(fastest, 12.0, "the bodies do not explode")


func test_a_held_friend_knocks_down_when_swung_but_not_when_carried(
	params: Array = use_parameters([[true, 0], [false, 0], [true, 6], [false, 6]])
) -> void:
	await connect_both(params[1])
	await _connect_third()
	var is_swung: bool = params[0]
	var fallen: Player = third_room.get_node("Player")
	await _lay_down(fallen)
	await _grab_part(guest_player, guest.remotes[third.multiplayer.get_unique_id()], TORSO)
	guest_player.look_rotation = Vector3(0.2, PI if is_swung else PI / 2.0, 0.0)
	host_player.position = Vector3(-4.0, 0.0, -3.0)
	host_player.is_in_menu = true
	# Turning around at once swings the body too, so the host only comes after it calms down.
	await play(60)
	host_player.position = guest_player.position + Vector3(-1.5 if is_swung else -3.0, 0.0, 0.0)
	await play(20)
	assert_true(host_player.is_standing())
	if is_swung:
		# Half a turn in half a second: faster than this, the body slips from the hands.
		for i in 30:
			guest_player.look_rotation.y -= PI / 30.0
			await play(1)
		await play(40)
	else:
		Input.action_press("move_forward")
		await play(60)
		Input.action_release("move_forward")
		assert_lt(host_player.position.x, guest_player.position.x + 1.0)
	assert_eq(host_player.is_standing(), not is_swung)


func test_a_friend_let_go_on_who_held_them_hits_them(
	params: Array = use_parameters([[true, 0], [false, 0], [true, 6], [false, 6]])
) -> void:
	await connect_both(params[1])
	var holder := host_player if params[0] else guest_player
	var fallen := guest_player if params[0] else host_player
	await _lay_down(fallen)
	await _grab_part(holder, _get_copy(fallen, params[0]), TORSO)
	holder.look_rotation.x = Player.MAX_PITCH
	await play(120)
	# Stays up, to be sure that the body stops at them.
	holder.others.clear()
	_get_grabber(holder).release()
	var deepest := 1.0
	for i in 90:
		await play(1)
		for index: int in [TORSO, HEAD]:
			var shape: Node3D = _get_fall(fallen).get_part(index).get_node("Shape")
			var gap := shape.global_position - holder.position
			if gap.y < 1.2:
				deepest = minf(deepest, Vector2(gap.x, gap.z).length())
	assert_gt(deepest, 0.35, "slides off, and does not go through")
	assert_true(holder.is_standing())


func test_two_players_hold_the_same_friend() -> void:
	await connect_both()
	await _connect_third()
	var fallen: Player = third_room.get_node("Player")
	await _lay_down(fallen)
	var id := third.multiplayer.get_unique_id()
	await _grab_part(guest_player, guest.remotes[id], TORSO)
	await play(60)
	var leg := _get_fall(fallen).get_part(RIGHT_LEG).global_position
	host_player.position = Vector3(leg.x, 0.0, leg.z - 1.3)
	await _grab_part(host_player, host.remotes[id], RIGHT_LEG, false)
	await play(100)
	assert_not_null(_get_grabber(guest_player).get_held_body())
	assert_not_null(_get_grabber(host_player).get_held_body())
	assert_gt(_get_height(fallen, TORSO), 0.5)
	assert_gt(_get_height(fallen, RIGHT_LEG), 0.5)


func _get_fall(who: Player) -> PlayerFall:
	return who.get_node("Fall")


func _get_grabber(who: Player) -> Grabber:
	return who.get_node("%Grabber")


## The fallen player as seen from the PC of who holds.
func _get_copy(_fallen: Player, host_holds: bool) -> Player:
	return get_guest_on_host() if host_holds else get_host_on_guest()


func _get_height(who: Player, index: int) -> float:
	return (_get_fall(who).get_part(index).get_node("Shape") as Node3D).global_position.y


## Falls along the room, to the left, and waits for the body to land.
func _lay_down(who: Player) -> void:
	for other: Player in [host_player, guest_player]:
		other.position = Vector3(4.0, 0.0, 4.5)
	who.position = Vector3(0.0, 0.0, 3.0)
	who.look_rotation = Vector3(0.0, PI / 2.0, 0.0)
	await play(20)
	_get_fall(who).fall()
	await play(150)


func _grab_part(holder: Player, copy: Player, index: int, comes_closer := true) -> void:
	var part := _get_fall(copy).get_part(index)
	var shape: Node3D = part.get_node("Shape")
	if comes_closer:
		holder.position = Vector3(shape.global_position.x + 1.2, 0.0, shape.global_position.z)
	await play(15)
	var direction := (shape.global_position - holder.head.global_position).normalized()
	holder.look_rotation = Vector3(asin(direction.y), atan2(-direction.x, -direction.z), 0.0)
	await play(2)
	_get_grabber(holder).grab()
	assert_eq(_get_grabber(holder).held, part)
	# Looks ahead again, which lifts what it holds.
	holder.look_rotation.x = -0.2
	await play(15)


func _connect_third() -> void:
	third_room = _add_room("ThirdSide")
	third = third_room.get_node("RoomSync")
	await ticks(60)
	third.player_name = "Leo"
	third.multiplayer.connected_to_server.connect(third.enter)
	var client := ENetMultiplayerPeer.new()
	var server: ENetMultiplayerPeer = host.multiplayer.multiplayer_peer
	assert_eq(client.create_client("127.0.0.1", server.host.get_local_port()), OK)
	third.multiplayer.multiplayer_peer = client
	for i in 2000:
		if guest.remotes.size() == 2 and third.remotes.size() == 2:
			break
		OS.delay_msec(1)
		await ticks(1)
	assert_eq(third.remotes.size(), 2)
	await play(60)
