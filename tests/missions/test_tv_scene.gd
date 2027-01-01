extends RoomTest
## Watching the commercial on the TV of the agency (FI1-A, EN6-A), from a clip recorded in the
## neighborhood, which is already closed by then.

const NEIGHBORHOOD := preload("res://game/missions/neighborhood/neighborhood.tscn")

var tv: TvScene
var message: ClientMessage


func before_each() -> void:
	await super()
	room.free()
	room = NEIGHBORHOOD.instantiate()
	add_child_autofree(room)
	recorder = (room.get_node("Props/Camcorder") as Camcorder).recorder
	await ticks(10)


func after_each() -> void:
	super()
	Session.travel.reset()


func _send(has_scenes := true) -> void:
	if has_scenes:
		await record(30)
		await ticks(2)
		for i in 3:
			(room.get_node("EditingComputer") as EditingComputer).choose(i, recorder.clips[0])
	Session.travel.verdict = ClientVerdict.new([0, 1, 2], [2, 2, 2])
	Session.travel.commercial_sent.emit()
	room.free()
	room = ROOM.instantiate()
	add_child_autofree(room)
	player = room.get_node("Player")
	tv = room.get_node("TvScene")
	message = room.get_node("ClientMessage")
	await ticks(3)


func _wait_for(step: TvScene.Step, limit := 400) -> void:
	for i in limit:
		if tv.step == step:
			return
		await get_tree().process_frame
	assert_eq(tv.step, step)


func test_the_whole_scene() -> void:
	await _send()
	assert_eq(tv.step, TvScene.Step.SOFA)
	assert_true(tv._camera.current)
	assert_eq(tv._dolls.size(), 1)
	assert_false(player.get_node("Body").visible)
	assert_false(player.can_act())
	assert_false(message.visible)
	await _wait_for(TvScene.Step.WATCHING)
	assert_true(tv._picture.visible)
	var premiere := Session.travel.premiere
	assert_true(premiere.is_playing)
	var visible_scenes := premiere._stages.filter(func(s: Node3D) -> bool: return s.visible)
	assert_eq(visible_scenes.size(), 1, "the lights of the others are off")
	assert_gt(premiere._stages[0]._copies.size(), 30)
	await _wait_for(TvScene.Step.REACTION, 600)
	assert_false(get_viewport().disable_3d)
	assert_null(Session.travel.premiere)
	assert_eq(tv._get_face(tv._dolls[1]).mood, Face.Mood.HAPPY)
	assert_false(message.visible)
	await _wait_for(TvScene.Step.ANSWER)
	await ticks(3)
	assert_true(message.visible)
	await key(KEY_ESCAPE)
	assert_eq(tv.step, TvScene.Step.OFF)
	assert_false(tv._camera.current)
	assert_true(player.get_node("Body").visible)
	assert_true(player.get_node("Interface").visible)
	assert_true(player.can_act())


func test_skips_to_the_answer() -> void:
	await _send()
	await key(KEY_ESCAPE)
	assert_eq(tv.step, TvScene.Step.REACTION)
	assert_false(room.get_node("PauseMenu").visible)
	await _wait_for(TvScene.Step.ANSWER)
	await ticks(3)
	assert_true(message.visible)


func test_goes_straight_to_the_answer_without_the_clips() -> void:
	await _send(false)
	assert_eq(tv.step, TvScene.Step.OFF)
	assert_true(message.visible)
	message.close()
	assert_true(player.can_act())


func test_nothing_happens_in_a_normal_arrival() -> void:
	room.free()
	room = ROOM.instantiate()
	add_child_autofree(room)
	await ticks(5)
	tv = room.get_node("TvScene")
	assert_eq(tv.step, TvScene.Step.OFF)
	assert_false(tv.visible)
	assert_true((room.get_node("Player") as Player).can_act())
