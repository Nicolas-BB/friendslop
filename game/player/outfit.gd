class_name Outfit
extends RefCounted
## The looks of a player (S2-B): what they wear on the head, the colors and the tone of the
## skin. Only the numbers go through the network, so every PC has to know the same pieces and
## the same colors, in this order.

const COLORS: Array[Color] = [
	Color(0.8, 0.17, 0.2),
	Color(0.93, 0.45, 0.1),
	Color(0.96, 0.78, 0.15),
	Color(0.22, 0.6, 0.27),
	Color(0.15, 0.7, 0.72),
	Color(0.16, 0.34, 0.8),
	Color(0.5, 0.24, 0.7),
	Color(0.95, 0.5, 0.7),
	Color(0.16, 0.15, 0.18),
	Color(0.93, 0.91, 0.9),
]
## From the lightest to the darkest.
const SKINS: Array[Color] = [
	Color(0.93, 0.8, 0.71),
	Color(0.93, 0.74, 0.6),
	Color(0.82, 0.6, 0.44),
	Color(0.66, 0.44, 0.3),
	Color(0.47, 0.3, 0.2),
	Color(0.32, 0.2, 0.14),
]
const HAIR_COLORS: Array[Color] = [
	Color(0.12, 0.1, 0.12),
	Color(0.28, 0.16, 0.1),
	Color(0.5, 0.29, 0.15),
	Color(0.76, 0.32, 0.12),
	Color(0.92, 0.72, 0.36),
	Color(0.8, 0.79, 0.82),
	Color(0.25, 0.45, 0.85),
	Color(0.93, 0.45, 0.68),
]
## The scenes of each kind of piece. The first is to wear none.
const PIECES: Dictionary[StringName, Array] = {
	&"hair":
	[
		null,
		preload("res://game/player/cosmetics/hair_short.tscn"),
		preload("res://game/player/cosmetics/hair_curly.tscn"),
		preload("res://game/player/cosmetics/hair_bun.tscn"),
		preload("res://game/player/cosmetics/hair_long.tscn"),
	],
	&"hat":
	[
		null,
		preload("res://game/player/cosmetics/hat_beanie.tscn"),
		preload("res://game/player/cosmetics/hat_cap.tscn"),
		preload("res://game/player/cosmetics/hat_hard.tscn"),
		preload("res://game/player/cosmetics/hat_party.tscn"),
	],
	&"glasses":
	[
		null,
		preload("res://game/player/cosmetics/glasses_round.tscn"),
		preload("res://game/player/cosmetics/glasses_dark.tscn"),
		preload("res://game/player/cosmetics/glasses_diving.tscn"),
		preload("res://game/player/cosmetics/glasses_patch.tscn"),
	],
}
const PALETTES: Dictionary[StringName, Array] = {
	&"color": COLORS,
	&"skin": SKINS,
	&"hair_color": HAIR_COLORS,
	&"hat_color": COLORS,
	&"glasses_color": COLORS,
}
## Every choice there is, in the order that goes through the network and in the clips. Each one
## is a variable below.
const CHOICES: Array[StringName] = [
	&"color", &"skin", &"hair", &"hair_color", &"hat", &"hat_color", &"glasses", &"glasses_color"
]
## The party hat sits on top of the hair. The others cover it.
const HATS_ON_HAIR: Array[int] = [4]
## The parts of a hair that only show without a hat over it, and only with one.
const LOOSE_HAIR := "Loose"
const TUCKED_HAIR := "Tucked"
## The meshes that take each color, in the body and in the hands of the first person.
const CLOTHES_MESHES: Array[String] = ["Hoodie", "Hood", "HoodBack", "Sleeve", "Shoe"]
const SKIN_MESHES: Array[String] = ["Ball", "Hand", "Leg"]
## Darker than the rest of the clothes, or it would not show.
const POCKET_MESH := "Pocket"
const POCKET_SHADE := 0.15
## The meshes of a piece that take its color start with this. The others keep their own.
const PIECE_MAIN := "Main"
const HEAD := "Torso/HeadBall"
const HEAD_BALL := "Torso/HeadBall/Ball"
## What holds the pieces, inside the head.
const WORN := "Worn"

## The places in the lists above.
var color: int
var skin: int
var hair := 0
var hair_color := 0
var hat := 0
var hat_color := 0
var glasses := 0
var glasses_color := 0


## What comes from other PCs or from the settings may be wrong, so it always becomes valid.
func _init(new_color: int, new_skin: int) -> void:
	_choose(&"color", new_color)
	_choose(&"skin", new_skin)


## With no hat and no glasses, so everyone starts with the face in sight.
static func make_random() -> Outfit:
	var outfit := Outfit.new(0, 0)
	for choice in CHOICES:
		if choice not in [&"hat", &"glasses"]:
			outfit._choose(choice, randi_range(0, count(choice) - 1))
	return outfit


static func from_bytes(bytes: PackedByteArray) -> Outfit:
	var outfit := Outfit.new(0, 0)
	for i in mini(bytes.size(), CHOICES.size()):
		outfit._choose(CHOICES[i], bytes[i])
	return outfit


## How many options the player has for [param choice].
static func count(choice: StringName) -> int:
	return (PIECES[choice] if PIECES.has(choice) else PALETTES[choice]).size()


func to_bytes() -> PackedByteArray:
	var bytes := PackedByteArray()
	for choice in CHOICES:
		bytes.append(get(choice))
	return bytes


## The same looks with only [param choice] changed.
func change(choice: StringName, value: int) -> Outfit:
	var outfit := from_bytes(to_bytes())
	outfit._choose(choice, value)
	return outfit


## Puts the pieces on the head of [param body], made from body.tscn, and paints everything.
## The replay copies the pieces and the materials too.
func dress(body: Node3D) -> void:
	var head := body.get_node(HEAD)
	var old := head.get_node_or_null(WORN)
	if old != null:
		head.remove_child(old)
		old.free()
	var worn := Node3D.new()
	worn.name = WORN
	var ball: MeshInstance3D = body.get_node(HEAD_BALL)
	worn.position = ball.position
	for kind in PIECES:
		var scene: PackedScene = PIECES[kind][get(kind)]
		if scene != null:
			var color_choice := StringName(kind + "_color")
			worn.add_child(_make_piece(scene, PALETTES[color_choice][get(color_choice)]))
	for mesh: MeshInstance3D in worn.find_children("*", "MeshInstance3D", true, false):
		mesh.layers = ball.layers
	head.add_child(worn)
	paint(body)


## Paints every mesh of a body inside [param root].
func paint(root: Node) -> void:
	var clothes := _make_material(COLORS[color])
	var pocket := _make_material(COLORS[color].darkened(POCKET_SHADE))
	var skin_material := _make_material(SKINS[skin])
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if str(mesh.name) in CLOTHES_MESHES:
			mesh.material_override = clothes
		elif str(mesh.name) in SKIN_MESHES:
			mesh.material_override = skin_material
		elif str(mesh.name) == POCKET_MESH:
			mesh.material_override = pocket


func _choose(choice: StringName, value: int) -> void:
	set(choice, clampi(value, 0, count(choice) - 1))


func _make_piece(scene: PackedScene, albedo: Color) -> Node3D:
	var piece: Node3D = scene.instantiate()
	var is_covered := hat > 0 and hat not in HATS_ON_HAIR
	var hidden := piece.get_node_or_null(LOOSE_HAIR if is_covered else TUCKED_HAIR)
	if hidden != null:
		# The replay copies what is hidden too, so it cannot stay there.
		piece.remove_child(hidden)
		hidden.free()
	var material := _make_material(albedo)
	for mesh: MeshInstance3D in piece.find_children(PIECE_MAIN + "*", "MeshInstance3D"):
		mesh.material_override = material
	return piece


func _make_material(albedo: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = albedo
	return material
