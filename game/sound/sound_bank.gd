class_name SoundBank
extends RefCounted
## Every sound of the game (SJ2-A). Only the numbers go through the network and into the
## clips, so every PC has to know the same sounds, in this order. Where each file comes from
## is in docs/sons.md.

enum Sound {
	STEP, JUMP, LAND, FALL, BUMP, WOOD, PLASTIC, METAL, CERAMIC, BALL, DUCK, THROW, DRINK, BEEP
}

const STREAMS: Array[AudioStream] = [
	preload("res://game/sound/files/step.ogg"),
	preload("res://game/sound/files/jump.ogg"),
	preload("res://game/sound/files/land.ogg"),
	preload("res://game/sound/files/fall.ogg"),
	preload("res://game/sound/files/bump.ogg"),
	preload("res://game/sound/files/wood.ogg"),
	preload("res://game/sound/files/plastic.ogg"),
	preload("res://game/sound/files/metal.ogg"),
	preload("res://game/sound/files/ceramic.ogg"),
	preload("res://game/sound/files/ball.ogg"),
	preload("res://game/sound/files/duck.ogg"),
	preload("res://game/sound/files/throw.ogg"),
	preload("res://game/sound/files/drink.ogg"),
	preload("res://game/sound/files/beep.ogg"),
]
## In decibels, by [enum Sound]. The files all have the same peak, but a step is not as loud
## as a crate, and a short knock seems quieter than it is.
const VOLUMES: Array[float] = [
	-4.0, -12.0, -2.0, -2.0, -4.0, -2.0, 4.0, 0.0, 2.0, -4.0, 2.0, -6.0, -4.0, -8.0
]
