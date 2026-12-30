class_name PlayerSettings
extends RefCounted
## What the game remembers on this PC from one day to the next (U4-A): the name of the
## player and the last address typed.

const PATH := "user://settings.cfg"
const DEFAULT_NAME := "Jogador"
const MAX_NAME_LENGTH := 16
const SECTION := "multiplayer"

var player_name := ""
var last_address := ""
var _path: String


func _init(path := PATH) -> void:
	_path = path
	var file := ConfigFile.new()
	if file.load(path) == OK:
		player_name = str(file.get_value(SECTION, "player_name", ""))
		last_address = str(file.get_value(SECTION, "last_address", ""))


func save() -> void:
	var file := ConfigFile.new()
	file.set_value(SECTION, "player_name", player_name)
	file.set_value(SECTION, "last_address", last_address)
	file.save(_path)


## A name that fits on the screen. The ones that come from other PCs go through here too.
static func clean_name(text: String) -> String:
	var clean := ""
	for letter in text:
		if letter.unicode_at(0) >= 32:
			clean += letter
	clean = clean.strip_edges().left(MAX_NAME_LENGTH).strip_edges()
	return DEFAULT_NAME if clean.is_empty() else clean
