extends TwoRoomsTest
## The effects recorded on one PC in the commercial of the other (EF2 to EF5).

var on_host: EditingComputer
var on_guest: EditingComputer
var host_recorder: Recorder


func before_each() -> void:
	await super()
	on_host = host_room.get_node("EditingComputer")
	on_guest = guest_room.get_node("EditingComputer")
	host_recorder = (get_prop_in(host_room, "Camcorder") as Camcorder).recorder


func after_each() -> void:
	for player_here: Player in [host_player, guest_player]:
		var screen: EditingScreen = player_here.get_node("EditingScreen")
		if screen.is_open():
			screen.close()
	super()


func _record_effect(computer: EditingComputer, scene: int, length: float) -> void:
	var effect := RecordedEffect.new()
	effect.scene = scene
	effect.start = 0.25
	effect.samples = FakeMicrophone.make_samples(700 + scene, int(length * Microphone.RATE))
	computer.effect_recorded.emit(effect)


## Everything about the effects of a PC, to compare.
func _describe(computer: EditingComputer) -> Array:
	return computer.effects.map(
		func(effect: RecordedEffect) -> Array:
			return [effect.id, effect.scene, effect.start, effect.volume, effect.samples]
	)


func test_everyone_gets_the_effects_of_everyone(lag: int = use_parameters([0, 6])) -> void:
	await connect_both(lag)
	_record_effect(on_guest, 0, 5.0)
	await play(50 + lag * 2)
	assert_eq(on_host.effects.size(), 1)
	assert_eq(on_host.effects[0].samples.size(), RecordedEffect.MAX_SIZE)
	_record_effect(on_host, 2, 1.0)
	await play(30 + lag)
	assert_eq(on_guest.effects.size(), 2)
	assert_eq(_describe(on_guest), _describe(on_host))


func test_the_changes_reach_everyone(lag: int = use_parameters([0, 6])) -> void:
	await connect_both(lag)
	for i in 3:
		on_host.chosen[i] = Clip.new()
		on_guest.chosen[i] = on_host.chosen[i]
		for k in 120:
			on_host.chosen[i].lens.append(Transform3D.IDENTITY)
	_record_effect(on_host, 0, 1.0)
	_record_effect(on_host, 1, 1.0)
	await play(30 + lag)
	on_guest.move_effect(on_guest.effects[0], 4.5)
	on_guest.choose_effect_volume(on_guest.effects[0], 0.25)
	await play(20 + lag * 2)
	assert_eq([on_host.effects[0].scene, on_host.effects[0].start], [2, 0.5])
	assert_eq(on_host.effects[0].volume, 0.25)
	assert_eq(_describe(on_guest), _describe(on_host))
	on_guest.erase_effect(on_guest.effects[1])
	await play(20 + lag * 2)
	assert_eq(on_host.effects.size(), 1)
	on_host.erase_effect(on_host.effects[0])
	await play(20 + lag)
	assert_eq(on_guest.effects.size(), 0)


func test_who_arrives_later_gets_the_effects() -> void:
	_record_effect(on_host, 1, 2.0)
	on_host.effects[0].volume = 0.5
	await connect_both()
	await play(60)
	assert_eq(on_guest.effects.size(), 1)
	assert_eq(_describe(on_guest), _describe(on_host))


func test_the_host_refuses_what_makes_no_sense() -> void:
	await connect_both()
	_record_effect(on_guest, 0, 9.0)
	_record_effect(on_guest, 7, 1.0)
	_record_effect(on_guest, 0, 0.05)
	await play(60)
	assert_eq(on_host.effects.size(), 0)
	_record_effect(on_host, 0, 1.0)
	await play(30)
	var effect := on_guest.effects[0]
	effect.start = INF
	on_guest.effect_changed.emit(effect)
	await play(20)
	assert_eq([on_host.effects[0].start, effect.start], [0.25, 0.25])
	effect.volume = 40.0
	on_guest.effect_changed.emit(effect)
	await play(20)
	assert_eq([on_host.effects[0].volume, effect.volume], [1.0, 1.0])


func test_the_commercial_waits_for_the_effect_on_the_way() -> void:
	for i in 3:
		host_recorder.press(true)
		await play(40)
		host_recorder.press(true)
		on_host.choose(i, host_recorder.clips[i])
	await connect_both()
	await play(90)
	_record_effect(on_guest, 0, 5.0)
	on_guest.premiere_asked.emit()
	await play(60)
	var screen: EditingScreen = guest_player.get_node("EditingScreen")
	assert_eq(screen.mode, EditingScreen.Mode.PLAYING)
	assert_eq(screen._effects._players.size(), 1)
