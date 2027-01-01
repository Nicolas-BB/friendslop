class_name RoomWork
extends RefCounted
## What the players made in a place: the clips and the commercial. A clip can only be watched
## where it was recorded, because the scene is made again with the things of that place
## (VG1-B). So each place keeps its own work while the players are away.

var clips: Array[Clip] = []
var last_clip_id := 0
var chosen: Array[Clip] = [null, null, null]
var volumes: Array[float] = [1.0, 1.0, 1.0]
var effects: Array[RecordedEffect] = []
var last_effect_id := 0
