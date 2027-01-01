extends RoomTest
## The draw of the requests (NV5-A, PE5-A) and where the players read them (PE3-A).

const NEIGHBORHOOD := preload("res://game/missions/neighborhood/neighborhood.tscn")
const CARRY_IN_PARK := 6

var requests: ClientRequests
var paper: RequestPaper


func before_each() -> void:
	await super()
	room.free()
	room = NEIGHBORHOOD.instantiate()
	add_child_autofree(room)
	player = room.get_node("Player")
	requests = room.get_node("ClientRequests")
	paper = room.get_node("RequestPaper")
	await ticks(5)


func test_draws_three_different_requests() -> void:
	assert_eq(requests.drawn.size(), 3)
	var seen := {}
	for i in 200:
		var drawn := ClientRequests.draw(1)
		assert_eq(drawn.size(), 3)
		for number in drawn:
			assert_eq(drawn.count(number), 1)
			seen[number] = true
	assert_eq(seen.size(), 11)
	assert_false(seen.has(CARRY_IN_PARK), "needs a friend")
	for i in 200:
		for number in ClientRequests.draw(2):
			seen[number] = true
	assert_eq(seen.size(), 12)


func test_the_key_opens_and_closes_the_paper() -> void:
	var sheet: Control = paper.get_node("Paper")
	assert_false(sheet.visible)
	await key(KEY_P)
	await get_tree().process_frame
	assert_true(sheet.visible)
	for request in requests.get_requests():
		assert_string_contains(paper.get_node("%Clues").text, request.clue)
	assert_true(player.can_act(), "who reads can still walk")
	await key(KEY_P)
	await get_tree().process_frame
	assert_false(sheet.visible)


func test_the_notebook_shows_the_clues() -> void:
	var screen: EditingScreen = player.get_node("EditingScreen")
	screen.open(room.get_node("EditingComputer"))
	await ticks(2)
	for request in requests.get_requests():
		assert_string_contains(screen._briefing.text, request.clue)
	assert_false(paper.visible)
	await key(KEY_P)
	assert_false(paper.is_open, "not behind the window")
