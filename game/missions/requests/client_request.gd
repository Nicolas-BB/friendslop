class_name ClientRequest
extends RefCounted
## One thing that the client wants to see in a scene (NV3-A). The players only read the clue.
## The rest is for the [RequestJudge]: a prop, a place and what someone does (PE1-A).

## What someone in the scene has to be doing.
enum Action { NONE, DRINK, LIE, RUN, JUMP, CARRY_FRIEND }

enum Place { ROOFS, WORKS_TOP, LAKE, COURT, GAZEBO, FOUNTAIN, MARKET, PARK, ALLEY }

## In seconds, all of it together in the picture (PE2-A). What is in the air is over sooner.
const SEEN_TIME := 1.0
const FLYING_TIME := 0.5
## How far the prop can be from who acts, in meters.
const NEAR := 2.5
const IN_HANDS := 1.5

static var _all: Array[ClientRequest] = []

var clue: String
var place: Place
## The name of the scene file of the prop, or nothing when any prop will do.
var prop: StringName
var action := Action.NONE
var max_distance := NEAR
## The prop has to be falling, after it was in the place.
var prop_flies := false
var min_players := 1
var needed_time := SEEN_TIME


func _init(new_clue: String, new_place: Place, new_prop := &"", new_action := Action.NONE) -> void:
	clue = new_clue
	place = new_place
	prop = new_prop
	action = new_action


## Every request of the neighborhood (PE4-A, PE6). Only the numbers go through the network, so
## every PC has to know them in this order.
static func get_all() -> Array[ClientRequest]:
	if not _all.is_empty():
		return _all
	_all = [
		new("Quero frescor nas alturas!", Place.ROOFS, &"soda_can", Action.DRINK),
		new("Nosso patinho merece férias.", Place.LAKE, &"rubber_duck"),
		new("Um produto de tirar o fôlego.", Place.COURT, &"ball", Action.LIE),
		new("O café de quem constrói o futuro.", Place.WORKS_TOP, &"mug"),
		new("Trabalhe onde quiser!", Place.FOUNTAIN, &"office_chair"),
		new("Segurança até na hora da música.", Place.GAZEBO, &"traffic_cone"),
		new("Um amigo para carregar você.", Place.PARK, &"", Action.CARRY_FRIEND),
		new("Tecnologia que decola.", Place.ROOFS, &"pc_tower"),
		new("Sonhe alto.", Place.ROOFS, &"cushion", Action.LIE),
		new("Tão rápido que ninguém viu.", Place.ALLEY, &"soda_can", Action.RUN),
		new("Sinta-se em casa até nas compras.", Place.MARKET, &"pouf"),
		new("Nossos preços estão pulando!", Place.MARKET, &"crate", Action.JUMP),
	]
	_all[6].min_players = 2
	_all[7].prop_flies = true
	_all[7].needed_time = FLYING_TIME
	_all[9].max_distance = IN_HANDS
	_all[11].needed_time = FLYING_TIME
	return _all
