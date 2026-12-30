class_name RoomSounds
extends SoundPool
## The sounds of the room. The [Recorder] writes down each one that plays here, to play it
## again in the clip (SOM1-B).
##
## Each PC works out by itself the sounds of the players, from what it sees them do. The hits
## of the props are only felt by the host (R1-A), which tells the others.

signal played(sound: SoundBank.Sound, at: Vector3, strength: float, pitch: float)
## Host only: the other PCs have to play it too, except the one of [param maker], which
## already did. It is null when nobody made the sound.
signal shared(sound: SoundBank.Sound, at: Vector3, strength: float, pitch: float, maker: Player)

## A sound that repeats is never exactly the same.
const PITCH_CHANGE := 0.08


func play(sound: SoundBank.Sound, at: Vector3, strength := 1.0, pitch := 1.0) -> void:
	super(sound, at, strength, pitch)
	played.emit(sound, at, strength, pitch)


func play_varied(sound: SoundBank.Sound, at: Vector3, strength := 1.0) -> void:
	play(sound, at, strength, vary(1.0))


func play_for_all(
	sound: SoundBank.Sound, at: Vector3, strength: float, pitch: float, maker: Player = null
) -> void:
	play(sound, at, strength, pitch)
	if multiplayer.is_server():
		shared.emit(sound, at, strength, pitch, maker)


static func vary(pitch: float) -> float:
	return pitch * randf_range(1.0 - PITCH_CHANGE, 1.0 + PITCH_CHANGE)
