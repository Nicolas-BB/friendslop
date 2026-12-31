class_name PlayerSettings
extends RefCounted
## What the game remembers on this PC from one day to the next (U4-A): the name of the
## player, the last address typed, the outfit, which starts at random (L7-A), the volume
## (SJ4-A), and whether the voice goes in the clips (VZ3-B).

const PATH := "user://settings.cfg"
const DEFAULT_NAME := "Jogador"
const MAX_NAME_LENGTH := 16
const SECTION := "multiplayer"
const OUTFIT_SECTION := "outfit"
const SOUND_SECTION := "sound"
const DEFAULT_VOLUME := 0.8
const MASTER_BUS := 0

var player_name := ""
var last_address := ""
var outfit := Outfit.make_random()
## Of the whole game, from 0 to 1.
var volume := DEFAULT_VOLUME
var uses_microphone := true
var _path: String


func _init(path := PATH) -> void:
	_path = path
	var file := ConfigFile.new()
	if file.load(path) == OK:
		player_name = str(file.get_value(SECTION, "player_name", ""))
		last_address = str(file.get_value(SECTION, "last_address", ""))
		var color := int(file.get_value(OUTFIT_SECTION, "color", outfit.color))
		outfit = Outfit.new(color, int(file.get_value(OUTFIT_SECTION, "skin", outfit.skin)))
		volume = clampf(float(file.get_value(SOUND_SECTION, "volume", volume)), 0.0, 1.0)
		uses_microphone = bool(file.get_value(SOUND_SECTION, "uses_microphone", true))


func save() -> void:
	var file := ConfigFile.new()
	file.set_value(SECTION, "player_name", player_name)
	file.set_value(SECTION, "last_address", last_address)
	file.set_value(OUTFIT_SECTION, "color", outfit.color)
	file.set_value(OUTFIT_SECTION, "skin", outfit.skin)
	file.set_value(SOUND_SECTION, "volume", volume)
	file.set_value(SOUND_SECTION, "uses_microphone", uses_microphone)
	file.save(_path)


func apply_volume() -> void:
	AudioServer.set_bus_mute(MASTER_BUS, is_zero_approx(volume))
	AudioServer.set_bus_volume_linear(MASTER_BUS, volume)


## A name that fits on the screen. The ones that come from other PCs go through here too.
static func clean_name(text: String) -> String:
	var clean := ""
	for letter in text:
		if letter.unicode_at(0) >= 32:
			clean += letter
	clean = clean.strip_edges().left(MAX_NAME_LENGTH).strip_edges()
	return DEFAULT_NAME if clean.is_empty() else clean
