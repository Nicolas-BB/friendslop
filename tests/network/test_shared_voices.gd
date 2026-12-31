extends TwoRoomsTest
## The voices of the two PCs in the same clip (VZ1-A, VZ2-A).

const HOST_SAID := 1000
const GUEST_SAID := 2000

var host_microphone: FakeMicrophone
var guest_microphone: FakeMicrophone
var host_recorder: Recorder
var guest_recorder: Recorder


func before_each() -> void:
	await super()
	Session.settings.uses_microphone = true
	host_microphone = FakeMicrophone.new()
	guest_microphone = FakeMicrophone.new()
	(host_room.get_node("VoiceSync") as VoiceSync).microphone = host_microphone
	(guest_room.get_node("VoiceSync") as VoiceSync).microphone = guest_microphone
	host_recorder = (get_prop_in(host_room, "Camcorder") as Camcorder).recorder
	guest_recorder = (get_prop_in(guest_room, "Camcorder") as Camcorder).recorder


## When a voice starts to say something, in frames of the clip.
func _find_start(voice: Clip.Voice) -> float:
	for i in range(0, voice.samples.size(), 2):
		if voice.samples.decode_s16(i) != 0:
			return voice.frame + i / 2.0 / Microphone.RATE * 60.0
	return INF


func test_everyone_hears_the_two_voices(lag: int = use_parameters([0, 6])) -> void:
	await connect_both(lag)
	host_microphone.said = HOST_SAID
	guest_microphone.said = GUEST_SAID
	host_recorder.press(true)
	await play(90)
	assert_true(guest_microphone.is_open)
	assert_true((guest_room.get_node("VoiceSync/Icon") as CanvasLayer).visible)
	host_recorder.press(true)
	await play(120 + lag * 2)
	assert_false(guest_microphone.is_open)
	for clip: Clip in [host_recorder.clips[0], guest_recorder.clips[0]]:
		assert_eq(clip.voices.size(), 2)
		var said := {host_player.id: HOST_SAID, guest_player.id: GUEST_SAID}
		for id: int in said:
			var samples := clip.voices[id].samples
			assert_eq(samples.decode_s16(samples.size() / 4 * 2), said[id])
	assert_eq(guest_recorder.clips[0].to_bytes(), host_recorder.clips[0].to_bytes())


## The guest jumps to another place and speaks at the same time: in the clip too.
func test_the_voice_of_the_guest_matches_the_body(lag: int = use_parameters([0, 6])) -> void:
	await connect_both(lag)
	guest_player.position = Vector3(3.0, 0.0, 3.0)
	await play(40)
	host_recorder.press(true)
	await play(60)
	guest_player.position = Vector3(4.0, 0.0, 3.0)
	guest_microphone.said = GUEST_SAID
	await play(60)
	host_recorder.press(true)
	var clip := host_recorder.clips[0]
	var track := clip.tracks[NodePath("Player%d/Body/Torso" % guest_player.id)]
	var moved_at := 0
	while track.transforms[moved_at].origin.x < 3.5:
		moved_at += 1
	assert_almost_eq(_find_start(clip.voices[guest_player.id]), float(moved_at), 5.0)


func test_everyone_sees_the_mouth_of_who_talks(lag: int = use_parameters([0, 6])) -> void:
	await connect_both(lag)
	guest_microphone.said = 8000
	(guest_player.get_node("FaceReactions") as FaceReactions).get_scared()
	host_recorder.press(true)
	await play(25 + lag * 2)
	var seen := get_guest_on_host().face
	assert_almost_eq(seen.voice, guest_player.face.voice, 0.05)
	assert_gt(seen.voice, 0.9)
	assert_eq(seen.mood, Face.Mood.SCARED, "the mood still arrives")
	assert_eq(get_host_on_guest().face.voice, 0.0, "the host is quiet")
	host_recorder.press(true)
	await play(25 + lag * 2)
	assert_eq(seen.voice, 0.0)


func test_the_host_refuses_what_is_not_a_voice() -> void:
	await connect_both()
	guest_microphone.said = GUEST_SAID
	host_recorder.press(true)
	await play(10)
	var sync: VoiceSync = guest_room.get_node("VoiceSync")
	var before := host_recorder._current.voices[guest_player.id].samples.size()
	var huge := PackedByteArray()
	huge.resize(Microphone.RATE * 4)
	sync._hear_voice.rpc_id(RoomSync.HOST_ID, huge, false)
	await play(10)
	var after := host_recorder._current.voices[guest_player.id].samples.size()
	assert_lt(after - before, Microphone.RATE)
	host_recorder.press(true)


func test_who_leaves_turns_the_microphone_off() -> void:
	await connect_both()
	host_recorder.press(true)
	await play(20)
	assert_true(guest_microphone.is_open)
	guest_room.get_node("VoiceSync").free()
	assert_false(guest_microphone.is_open)
	host_recorder.press(true)
