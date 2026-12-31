extends RoomTest
## The sounds of a clip play again at the right moment (SOM1-B).

const AT := Vector3(1.0, 1.0, 1.0)

var sounds: RoomSounds
var stage: ClipStage
var clip: Clip


## A clip of one second with one sound in the middle.
func before_each() -> void:
	super()
	sounds = room.get_node("RoomSounds")
	stage = player.get_node("ClipViewer/Screen/Viewport/Stage")
	put_player(LANE)
	await ticks(60)
	recorder.press(true)
	await ticks(30)
	sounds.play(SoundBank.Sound.DUCK, AT, 0.5, 1.2)
	await ticks(30)
	recorder.press(true)
	clip = recorder.clips[0]
	stage.load_clip(clip, room)


## The voices of the stage that are playing.
func _get_playing() -> Array[AudioStreamPlayer3D]:
	var playing: Array[AudioStreamPlayer3D] = []
	for pool in stage.get_children():
		if pool is SoundPool:
			for voice: AudioStreamPlayer3D in pool.get_children():
				if voice.playing:
					playing.append(voice)
	return playing


func test_the_clip_keeps_the_sound() -> void:
	assert_eq(clip.sounds.size(), 1)
	var note := clip.sounds[0]
	assert_eq(note.sound, SoundBank.Sound.DUCK)
	assert_almost_eq(note.frame, 30, 1)
	assert_eq([note.at, note.strength, note.pitch], [AT, 0.5, 1.2])


func test_it_plays_when_its_moment_comes() -> void:
	stage.advance(0.0)
	stage.advance(0.4)
	assert_eq(_get_playing().size(), 0)
	stage.advance(0.55)
	assert_eq(_get_playing().size(), 1)
	assert_eq(_get_playing()[0].position, AT)
	stage.advance(0.9)
	assert_eq(_get_playing().size(), 1, "only once")
	stage.advance(0.1)
	assert_eq(_get_playing().size(), 1, "the clip started again")
	stage.advance(0.55)
	assert_eq(_get_playing().size(), 2)
	stage.silence()
	assert_eq(_get_playing().size(), 0)


func test_the_volume_changes_the_sounds() -> void:
	stage.advance(0.0)
	stage.advance(0.55)
	var full := _get_playing()[0].volume_db
	stage.silence()
	stage.volume = 0.5
	stage.advance(0.0)
	stage.advance(0.55)
	assert_almost_eq(_get_playing()[0].volume_db, full - 6.0, 0.1)
	assert_eq(_get_playing()[0].max_db, _get_playing()[0].volume_db)
	stage.silence()
	stage.volume = 0.0
	stage.advance(0.0)
	stage.advance(0.55)
	assert_eq(_get_playing().size(), 0)


func test_jumping_in_time_is_silent() -> void:
	stage.show_time(0.9)
	stage.advance(0.95)
	assert_eq(_get_playing().size(), 0)
	stage.show_time(0.2)
	stage.advance(0.3)
	assert_eq(_get_playing().size(), 0)
	stage.advance(0.55)
	assert_eq(_get_playing().size(), 1)


func test_the_lens_is_who_hears() -> void:
	for path: String in ["ClipViewer/Screen/Viewport", "EditingScreen/Window/Screen/Viewport"]:
		var viewport: SubViewport = player.get_node(path)
		assert_true(viewport.audio_listener_enable_3d, path)
