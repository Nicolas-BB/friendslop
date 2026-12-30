extends TwoRoomsTest
## The players and the props seen from each of the two PCs (R1-A).


func test_each_one_sees_the_other_in_the_right_place() -> void:
	await connect_both()
	assert_almost_eq(guest_player.position.x, RoomSync.SPOTS[1].x, 0.01, "a spot of its own")
	guest_player.position = Vector3(4.0, 0.0, 2.0)
	guest_player.look_rotation = Vector3(0.3, 1.0, 0.0)
	host_player.position = Vector3(-4.0, 0.0, 4.0)
	await play(40)
	assert_lt(get_guest_on_host().position.distance_to(guest_player.position), 0.05)
	assert_almost_eq(get_guest_on_host().look_rotation, Vector3(0.3, 1.0, 0.0), Vector3.ONE * 0.01)
	assert_lt(get_host_on_guest().position.distance_to(host_player.position), 0.05)


func test_everyone_knows_the_names() -> void:
	await connect_both()
	for side: RoomSync in [host, guest]:
		assert_eq(side.names.values(), ["Ana", "Bia"])


func test_everyone_sees_the_outfits_and_their_changes(lag: int = use_parameters([0, 6])) -> void:
	# Before joining, like who chose it on another day.
	guest_player.wear(Outfit.new(5, 4))
	host_player.wear(Outfit.new(2, 0))
	await connect_both(lag)
	assert_eq(_read_outfit(get_guest_on_host()), [5, 4])
	assert_eq(_read_outfit(get_host_on_guest()), [2, 0])
	guest_player.wear(Outfit.new(7, 3))
	host_player.wear(Outfit.new(7, 5))
	await play(30)
	assert_eq(_read_outfit(get_guest_on_host()), [7, 3])
	assert_eq(_read_outfit(get_host_on_guest()), [7, 5], "two can wear the same color")
	assert_eq(_read_outfit(guest_player), [7, 3])
	var hoodie: MeshInstance3D = get_guest_on_host().get_node("Body/Torso/Hoodie")
	assert_eq((hoodie.material_override as StandardMaterial3D).albedo_color, Outfit.COLORS[7])


func test_the_view_stays_with_the_own_player() -> void:
	await connect_both()
	for in_room: Node3D in [host_room, guest_room]:
		var camera := in_room.get_viewport().get_camera_3d()
		assert_eq(camera, in_room.get_node("Player/Head/Camera"))


func test_the_host_moves_the_props_of_everyone() -> void:
	await connect_both()
	get_prop_in(host_room, "Ball").linear_velocity = Vector3(2.0, 3.0, 2.0)
	await play(200)
	for prop: Node3D in host_room.get_node("Props").get_children():
		var copy: Node3D = guest_room.get_node("Props").get_node(NodePath(prop.name))
		# The ball still rolls, and the copies are a little in the past.
		assert_lt(copy.global_position.distance_to(prop.global_position), 0.15, str(prop.name))


func test_a_place_arrives_almost_the_same() -> void:
	await connect_both()
	var turn := Basis.from_euler(Vector3(0.4, -2.1, 1.3))
	var sent: Array[Transform3D] = [Transform3D(turn, Vector3(-5.4321, 1.2345, 6.0))]
	var bytes := host._write_places(sent)
	var place := guest._read_places(bytes, bytes, 0.0)[0]
	assert_lt(place.origin.distance_to(sent[0].origin), 0.001)
	assert_lt(place.basis.get_rotation_quaternion().angle_to(turn.get_rotation_quaternion()), 0.001)


## A bigger message is cut in pieces, and losing any of them loses all of it.
func test_the_whole_room_fits_in_one_message_with_everyone_fallen() -> void:
	await connect_both()
	(host_player.get_node("Fall") as PlayerFall).fall()
	await play(5)
	var players := {}
	for id in Session.MAX_PLAYERS:
		players[id] = host._read_player(host_player)
	var message := var_to_bytes([1, host._read_props(), players])
	assert_lt(message.size(), 1300)


func test_the_guest_carries_and_throws_a_prop() -> void:
	await connect_both()
	guest_player.position = Vector3(2.0, 0.0, 0.4)
	await play(20)
	await _grab(guest_player, guest_room, "Ball")
	guest_player.look_rotation = Vector3(0.0, PI / 2.0, 0.0)
	await play(120)
	var ball := get_prop_in(host_room, "Ball")
	assert_gt(ball.global_position.y, 0.7, "the host sees it in the hands")
	assert_eq((get_guest_on_host().get_node("%Grabber") as Grabber).held, ball)
	(guest_player.get_node("%Grabber") as Grabber).throw()
	await play(6)
	assert_lt(ball.linear_velocity.x, -5.0)
	assert_null((get_guest_on_host().get_node("%Grabber") as Grabber).held)


func test_the_guest_pushes_the_heavy_crate() -> void:
	await connect_both()
	host_player.position = Vector3(4.0, 0.0, 4.0)
	host_player.set_physics_process(false)
	guest_player.position = Vector3(0.0, 0.0, 1.0)
	var from := get_prop_in(host_room, "HeavyCrate").global_position.z
	Input.action_press("move_forward")
	await play(150)
	Input.action_release("move_forward")
	assert_lt(get_prop_in(host_room, "HeavyCrate").global_position.z, from - 0.1)


func test_a_player_who_jumps_to_another_place_throws_no_prop() -> void:
	await connect_both()
	host.set_physics_process(false)
	var from := host._read_player(get_guest_on_host())
	var to := from.duplicate()
	to[0] = Vector3(-1.6, 0.0, -1.5)
	# Half way in one tick and there in the next one, passing close to the crate.
	host._show_player(get_guest_on_host(), from, to, 0.2424)
	await ticks(1)
	host._show_player(get_guest_on_host(), to, to, 0.0)
	var crate := get_prop_in(host_room, "HeavyCrate")
	for i in 10:
		await ticks(1)
		assert_lt(crate.linear_velocity.length(), 0.1)
		host._show_player(get_guest_on_host(), to, to, 0.0)
	var collision: CollisionShape3D = get_guest_on_host().get_node("Collision")
	assert_false(collision.disabled, "solid again")


func test_two_players_pull_the_same_crate(lag: int = use_parameters([0, 6])) -> void:
	await connect_both(lag)
	# One at each side of the crate, which must stay between them while both pull.
	host_player.position = Vector3(1.6, 0.0, -1.5)
	guest_player.position = Vector3(-1.6, 0.0, -1.5)
	await play(30)
	await _grab(host_player, host_room, "HeavyCrate")
	await _grab(guest_player, guest_room, "HeavyCrate")
	await play(60)
	var crate := get_prop_in(host_room, "HeavyCrate")
	assert_eq(crate.get_meta(Grabber.HOLDERS_META), 2)
	assert_eq(crate.angular_damp, Grabber.HELD_ANGULAR_DAMP)
	# Walks away with the crate: only the guest pulls it now.
	(host_player.get_node("%Grabber") as Grabber).release()
	assert_eq(crate.angular_damp, Grabber.HELD_ANGULAR_DAMP, "the other one still holds it")
	var from := crate.global_position.x
	for i in 60:
		guest_player.position.x -= 0.02
		await play(1)
	await play(60)
	assert_lt(crate.global_position.x, from - 0.4)
	var copy := get_prop_in(guest_room, "HeavyCrate")
	assert_eq((guest_player.get_node("%Grabber") as Grabber).held, copy)
	(guest_player.get_node("%Grabber") as Grabber).release()
	await play(30)
	assert_ne(crate.angular_damp, Grabber.HELD_ANGULAR_DAMP, "nobody holds it")


func test_a_prop_that_slips_away_leaves_the_hands_of_the_guest() -> void:
	await connect_both()
	guest_player.position = Vector3(2.0, 0.0, 0.4)
	await play(20)
	await _grab(guest_player, guest_room, "Ball")
	await play(20)
	get_prop_in(host_room, "Ball").global_position = Vector3(-4.0, 1.0, 4.0)
	await play(30)
	assert_null((guest_player.get_node("%Grabber") as Grabber).held)


func test_who_leaves_disappears_and_drops_the_prop() -> void:
	await connect_both()
	guest_player.position = Vector3(2.0, 0.0, 0.4)
	await play(20)
	await _grab(guest_player, guest_room, "Ball")
	await play(20)
	await leave_as_guest()
	assert_eq(host.remotes.size(), 0)
	assert_eq(get_prop_in(host_room, "Ball").get_meta(Grabber.HOLDERS_META), 0)
	assert_false(host_player.has_company)
	assert_eq(host.names.values(), ["Ana"])


func test_the_camcorder_and_the_computer_say_why_they_do_not_work() -> void:
	await connect_both()
	var status: Label = host_player.get_node("Interface/CameraStatus")
	var hint: Label = host_player.get_node("EditingScreen/Hint")
	var editing: EditingScreen = host_player.get_node("EditingScreen")
	var camcorder_there := get_prop_in(host_room, "Camcorder")
	host_player.position = Vector3(0.9, 0.0, 3.0)
	await play(30)
	_look_at(host_player, camcorder_there.global_position)
	await play(5)
	assert_true(status.visible)
	assert_eq(status.text, Player.COMPANY_NOTICE)
	host_player.position = Vector3(-4.2, 0.0, -2.0)
	await play(30)
	_look_at(host_player, Vector3(-5.8, 1.1, -2.0))
	await play(5)
	assert_true(hint.visible)
	assert_eq(hint.text, Player.COMPANY_NOTICE)
	var use := InputEventAction.new()
	use.action = "use_computer"
	use.pressed = true
	editing._unhandled_input(use)
	assert_false(editing.is_open())
	await leave_as_guest()
	await play(5)
	assert_eq(hint.text, EditingScreen.HINT)
	editing._unhandled_input(use)
	assert_true(editing.is_open())
	editing.close()


func _read_outfit(who: Player) -> Array:
	return [who.outfit.color, who.outfit.skin]


func _look_at(who: Player, target: Vector3) -> void:
	var direction := (target - who.head.global_position).normalized()
	who.look_rotation = Vector3(asin(direction.y), atan2(-direction.x, -direction.z), 0.0)


func _grab(who: Player, in_room: Node3D, prop_name: String) -> void:
	_look_at(who, get_prop_in(in_room, prop_name).global_position)
	await play(20)
	(who.get_node("%Grabber") as Grabber).grab()
	assert_eq((who.get_node("%Grabber") as Grabber).held, get_prop_in(in_room, prop_name))
