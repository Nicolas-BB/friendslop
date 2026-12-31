class_name EffectsPlayer
extends Node
## Plays the effects recorded over the commercial, each at its moment. They have no place in
## the scene, so they sound the same wherever the lens is.

var _players: Dictionary[RecordedEffect, AudioStreamPlayer] = {}
## When each one starts, in seconds of the commercial.
var _moments: Dictionary[RecordedEffect, float] = {}


## Takes the effects as they are now. What the others change later waits for the next time.
func load_effects(computer: EditingComputer) -> void:
	for effect: RecordedEffect in _players.keys():
		if effect not in computer.effects:
			_players[effect].queue_free()
			_players.erase(effect)
	_moments.clear()
	for effect in computer.effects:
		if not _players.has(effect):
			_players[effect] = AudioStreamPlayer.new()
			_players[effect].stream = Microphone.make_stream(effect.samples)
			add_child(_players[effect])
		set_volume(effect, effect.volume)
		_moments[effect] = computer.get_moment(effect)


func set_volume(effect: RecordedEffect, volume: float) -> void:
	_players[effect].volume_db = linear_to_db(maxf(volume, ClipStage.MIN_VOLUME))


## Goes on to [param time] of the commercial. An effect that is in the middle there starts
## from its middle.
func advance(time: float) -> void:
	for effect in _players:
		var player := _players[effect]
		var place := time - _moments[effect]
		if _moments[effect] < 0.0 or place < 0.0 or place >= effect.get_length():
			player.stop()
		elif (
			not player.playing
			or absf(player.get_playback_position() - place) > ClipStage.MAX_VOICE_DRIFT
		):
			player.play(place)


func silence() -> void:
	for effect in _players:
		_players[effect].stop()
