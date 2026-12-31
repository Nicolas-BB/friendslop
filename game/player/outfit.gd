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
## The scenes of each kind of piece. The first is to wear none, except in the
## clothes. The settings keep the places in these lists, so a new piece goes to the end.
const PIECES: Dictionary[StringName, Array] = {
	&"hair":
	[
		null,
		preload("res://game/player/cosmetics/hair_straight_short.tscn"),
		preload("res://game/player/cosmetics/hair_curly_short.tscn"),
		preload("res://game/player/cosmetics/hair_bun.tscn"),
		preload("res://game/player/cosmetics/hair_straight_long.tscn"),
		preload("res://game/player/cosmetics/hair_straight_medium.tscn"),
		preload("res://game/player/cosmetics/hair_curly_medium.tscn"),
		preload("res://game/player/cosmetics/hair_curly_long.tscn"),
		preload("res://game/player/cosmetics/hair_wavy_short.tscn"),
		preload("res://game/player/cosmetics/hair_wavy_medium.tscn"),
		preload("res://game/player/cosmetics/hair_wavy_long.tscn"),
		preload("res://game/player/cosmetics/hair_mohawk.tscn"),
		preload("res://game/player/cosmetics/hair_undercut.tscn"),
		preload("res://game/player/cosmetics/hair_military.tscn"),
		preload("res://game/player/cosmetics/hair_braids.tscn"),
		preload("res://game/player/cosmetics/hair_ponytail.tscn"),
		preload("res://game/player/cosmetics/hair_spiky.tscn"),
		preload("res://game/player/cosmetics/hair_messy.tscn"),
		preload("res://game/player/cosmetics/hair_band.tscn"),
	],
	&"hat":
	[
		null,
		preload("res://game/player/cosmetics/hat_cap.tscn"),
		preload("res://game/player/cosmetics/hat_cap_back.tscn"),
		preload("res://game/player/cosmetics/hat_beanie.tscn"),
		preload("res://game/player/cosmetics/hat_beanie_star.tscn"),
		preload("res://game/player/cosmetics/hat_headphones.tscn"),
		preload("res://game/player/cosmetics/hat_headphones_cat.tscn"),
		preload("res://game/player/cosmetics/hat_headset.tscn"),
		preload("res://game/player/cosmetics/hat_crown.tscn"),
	],
	&"glasses":
	[
		null,
		preload("res://game/player/cosmetics/glasses_round.tscn"),
		preload("res://game/player/cosmetics/glasses_dark.tscn"),
		preload("res://game/player/cosmetics/glasses_pixel.tscn"),
		preload("res://game/player/cosmetics/glasses_snow.tscn"),
	],
	&"neck":
	[
		null,
		preload("res://game/player/cosmetics/neck_chain.tscn"),
		preload("res://game/player/cosmetics/neck_tag.tscn"),
		preload("res://game/player/cosmetics/neck_collar.tscn"),
		preload("res://game/player/cosmetics/neck_mask.tscn"),
		preload("res://game/player/cosmetics/neck_bandana.tscn"),
		preload("res://game/player/cosmetics/neck_scarf.tscn"),
	],
	&"back":
	[
		null,
		preload("res://game/player/cosmetics/back_backpack.tscn"),
		preload("res://game/player/cosmetics/back_backpack_face.tscn"),
		preload("res://game/player/cosmetics/back_backpack_star.tscn"),
		preload("res://game/player/cosmetics/back_tote.tscn"),
		preload("res://game/player/cosmetics/back_sling.tscn"),
		preload("res://game/player/cosmetics/back_skateboard.tscn"),
	],
	&"top":
	[
		preload("res://game/player/cosmetics/tops/top_hoodie.tscn"),
		preload("res://game/player/cosmetics/tops/hoodie_logo.tscn"),
		preload("res://game/player/cosmetics/tops/hoodie_face.tscn"),
		preload("res://game/player/cosmetics/tops/hoodie_star.tscn"),
		preload("res://game/player/cosmetics/tops/hoodie_crown.tscn"),
		preload("res://game/player/cosmetics/tops/hoodie_game_on.tscn"),
		preload("res://game/player/cosmetics/tops/hoodie_chat.tscn"),
		preload("res://game/player/cosmetics/tops/hoodie_alert.tscn"),
		preload("res://game/player/cosmetics/tops/tee_bolt.tscn"),
		preload("res://game/player/cosmetics/tops/tee_logo.tscn"),
		preload("res://game/player/cosmetics/tops/tee_number.tscn"),
		preload("res://game/player/cosmetics/tops/tee_crown.tscn"),
		preload("res://game/player/cosmetics/tops/tee_raglan.tscn"),
		preload("res://game/player/cosmetics/tops/tee_monster.tscn"),
		preload("res://game/player/cosmetics/tops/tee_flames.tscn"),
		preload("res://game/player/cosmetics/tops/tee_soccer.tscn"),
		preload("res://game/player/cosmetics/tops/tee_x_face.tscn"),
		preload("res://game/player/cosmetics/tops/jacket_varsity.tscn"),
		preload("res://game/player/cosmetics/tops/jacket_puffer.tscn"),
		preload("res://game/player/cosmetics/tops/jacket_pockets.tscn"),
		preload("res://game/player/cosmetics/tops/jacket_leather.tscn"),
		preload("res://game/player/cosmetics/tops/vest_tactical.tscn"),
		preload("res://game/player/cosmetics/tops/shirt_plaid.tscn"),
		preload("res://game/player/cosmetics/tops/shirt_palms.tscn"),
		preload("res://game/player/cosmetics/tops/coat_lab.tscn"),
	],
	&"bottom":
	[
		preload("res://game/player/cosmetics/bottoms/shorts.tscn"),
		preload("res://game/player/cosmetics/bottoms/shorts_logo.tscn"),
		preload("res://game/player/cosmetics/bottoms/shorts_stripes.tscn"),
		preload("res://game/player/cosmetics/bottoms/shorts_diagonal.tscn"),
		preload("res://game/player/cosmetics/bottoms/shorts_number.tscn"),
		preload("res://game/player/cosmetics/bottoms/shorts_star.tscn"),
		preload("res://game/player/cosmetics/bottoms/shorts_face.tscn"),
		preload("res://game/player/cosmetics/bottoms/shorts_chat.tscn"),
		preload("res://game/player/cosmetics/bottoms/shorts_crown.tscn"),
		preload("res://game/player/cosmetics/bottoms/shorts_plaid.tscn"),
		preload("res://game/player/cosmetics/bottoms/shorts_palms.tscn"),
		preload("res://game/player/cosmetics/bottoms/jogger_crown.tscn"),
		preload("res://game/player/cosmetics/bottoms/jogger_bolt.tscn"),
		preload("res://game/player/cosmetics/bottoms/cargo.tscn"),
		preload("res://game/player/cosmetics/bottoms/cargo_camo.tscn"),
		preload("res://game/player/cosmetics/bottoms/shorts_jeans.tscn"),
		preload("res://game/player/cosmetics/bottoms/shorts_ripped.tscn"),
		preload("res://game/player/cosmetics/bottoms/shorts_checker.tscn"),
		preload("res://game/player/cosmetics/bottoms/shorts_pinstripe.tscn"),
		preload("res://game/player/cosmetics/bottoms/cargo_straps.tscn"),
		preload("res://game/player/cosmetics/bottoms/cargo_tactical.tscn"),
	],
	&"shoes":
	[
		preload("res://game/player/cosmetics/shoes/shoe_plain.tscn"),
		preload("res://game/player/cosmetics/shoes/high_top_bolt.tscn"),
		preload("res://game/player/cosmetics/shoes/high_top_star.tscn"),
		preload("res://game/player/cosmetics/shoes/high_top_zigzag.tscn"),
		preload("res://game/player/cosmetics/shoes/high_top_chat.tscn"),
		preload("res://game/player/cosmetics/shoes/sneaker_stripes.tscn"),
		preload("res://game/player/cosmetics/shoes/sneaker_crown.tscn"),
		preload("res://game/player/cosmetics/shoes/sneaker_logo.tscn"),
		preload("res://game/player/cosmetics/shoes/sneaker_bolt.tscn"),
		preload("res://game/player/cosmetics/shoes/sneaker_monster.tscn"),
		preload("res://game/player/cosmetics/shoes/sneaker_face.tscn"),
		preload("res://game/player/cosmetics/shoes/sneaker_flames.tscn"),
		preload("res://game/player/cosmetics/shoes/sneaker_x_face.tscn"),
		preload("res://game/player/cosmetics/shoes/boot_buckle.tscn"),
		preload("res://game/player/cosmetics/shoes/boot_work.tscn"),
		preload("res://game/player/cosmetics/shoes/slide.tscn"),
		preload("res://game/player/cosmetics/shoes/slip_on.tscn"),
		preload("res://game/player/cosmetics/shoes/clog.tscn"),
		preload("res://game/player/cosmetics/shoes/runner.tscn"),
	],
}
const PALETTES: Dictionary[StringName, Array] = {
	&"color": COLORS,
	&"skin": SKINS,
	&"hair_color": HAIR_COLORS,
	&"hat_color": COLORS,
	&"glasses_color": COLORS,
	&"neck_color": COLORS,
	&"back_color": COLORS,
	&"bottom_color": COLORS,
	&"shoes_color": COLORS,
}
## Every choice there is, in the order that goes through the network and in the clips. Each one
## is a variable below.
const CHOICES: Array[StringName] = [
	&"color",
	&"skin",
	&"hair",
	&"hair_color",
	&"hat",
	&"hat_color",
	&"glasses",
	&"glasses_color",
	&"neck",
	&"neck_color",
	&"back",
	&"back_color",
	&"top",
	&"bottom",
	&"bottom_color",
	&"shoes",
	&"shoes_color",
]
## Everyone starts with none of these, to have the face and the clothes in sight.
const ACCESSORIES: Array[StringName] = [&"hat", &"glasses", &"neck", &"back"]
## The headphones and the crown sit on top of the hair. The others cover it.
const HATS_ON_HAIR: Array[int] = [5, 6, 7, 8]
## All in gold, so there is no color to pick.
const GOLD_CHAIN := 1
## The parts of a hair that only show without a hat over it, and only with one.
const LOOSE_HAIR := "Loose"
const TUCKED_HAIR := "Tucked"
## The meshes that take each color, in the body, in the hands of the first person and in the
## clothes that hang in the wardrobe. The top is a piece, so it has its own rule below.
const CLOTHES_MESHES: Array[String] = ["Hoodie", "Hood", "Sleeve"]
const SKIN_MESHES: Array[String] = ["Ball", "Hand", "Leg", "Arm"]
## Darker than the rest of the clothes, or it would not show.
const POCKET_MESH := "Pocket"
const POCKET_SHADE := 0.15
## The meshes of a piece that take its color start with this. The others keep their own.
const PIECE_MAIN := "Main"
## A top made from another marks with this the parts that keep a fixed color.
const OWN_COLOR := &"own_color"
## A thick top says with this how much deeper the bags and the chains get, to go around it.
const THICKNESS := &"thickness"
## A low hair says with this how much it lifts the hats that sit on it, from 0 to 1. Without it,
## the hair lifts them all the way.
const HEIGHT := &"height"
## The hats are made for the highest hair. Their parts say with these where they go and which
## size they have on a head with no hair, or they would float.
const BALD_POSITION := &"bald_position"
const BALD_SCALE := &"bald_scale"
## The part of a top that goes on each arm, made around the shoulder.
const SLEEVE := "Sleeve"
const ARMS: Array[String] = ["Torso/LeftArm", "Torso/RightArm"]
const HANDS: Array[String] = ["LeftHand", "RightHand"]
## The same names in the body and in a bottom, which has a part made around each hip.
const LEGS: Array[String] = ["LeftLeg", "RightLeg"]
## Where each shoe goes. The two are the same, with the drawing on both sides.
const FEET: Array[String] = ["LeftLeg/Foot", "RightLeg/Foot"]
## From the hand of the first person to the shoulder, in the size that looks right so close.
const HAND_TO_SHOULDER := Vector3(0.0, -0.162, 0.281)
const HAND_SLEEVE_TURN := deg_to_rad(120.0)
const HAND_SLEEVE_SCALE := 1.2
const TORSO := "Torso"
const HEAD := "Torso/HeadBall"
const HEAD_BALL := "Torso/HeadBall/Ball"
## What holds the pieces: one in the head, one in the torso, one in the body itself, for the
## waist, and one in each arm, leg and foot.
const WORN := "Worn"
## The scenes with this mark are made around the origin of the torso, the bottoms around the
## one of the body, the shoes on the floor, and the others around the middle of the head.
const ON_TORSO := &"on_torso"

## The places in the lists above.
var color: int
var skin: int
var hair := 0
var hair_color := 0
var hat := 0
var hat_color := 0
var glasses := 0
var glasses_color := 0
var neck := 0
var neck_color := 0
var back := 0
var back_color := 0
var top := 0
var bottom := 0
## Black, like before there was a choice.
var bottom_color := 8
var shoes := 0
var shoes_color := 0


## What comes from other PCs or from the settings may be wrong, so it always becomes valid.
func _init(new_color: int, new_skin: int) -> void:
	_choose(&"color", new_color)
	_choose(&"skin", new_skin)


static func make_random() -> Outfit:
	var outfit := Outfit.new(0, 0)
	for choice in CHOICES:
		if choice not in ACCESSORIES:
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


## True when the piece of this [param kind] has a part with the color that the player picks.
func has_color(kind: StringName) -> bool:
	return PIECES[kind][get(kind)] != null and not (kind == &"neck" and neck == GOLD_CHAIN)


## Puts the pieces on [param body], made from body.tscn, and paints everything. The replay
## copies the pieces and the materials too.
func dress(body: Node3D) -> void:
	var ball: MeshInstance3D = body.get_node(HEAD_BALL)
	var on_head := _replace_worn(body.get_node(HEAD))
	on_head.position = ball.position
	var on_torso := _replace_worn(body.get_node(TORSO))
	var hair_height := 0.0
	for kind in PIECES:
		if PIECES[kind][get(kind)] == null:
			continue
		if kind == &"shoes":
			for foot in FEET:
				var shoe := _make_piece(kind)
				_set_layers(shoe, ball.layers)
				_replace_worn(body.get_node(foot)).add_child(shoe)
			continue
		var piece := _make_piece(kind)
		_set_layers(piece, ball.layers)
		# The hair comes before the hat.
		if kind == &"hair":
			hair_height = piece.get_meta(HEIGHT, 1.0)
		elif kind == &"hat":
			_fit_hat(piece, hair_height)
		if kind == &"bottom":
			for leg in LEGS:
				_replace_worn(body.get_node(leg)).add_child(_take_part(piece, leg))
			_replace_worn(body).add_child(piece)
			continue
		if kind == &"top":
			var sleeve := _take_part(piece, SLEEVE)
			for arm in ARMS:
				_replace_worn(body.get_node(arm)).add_child(sleeve.duplicate())
			sleeve.free()
			# The top comes after the bags and the chains, so they are already there.
			for other: Node3D in on_torso.get_children():
				other.scale.z = piece.get_meta(THICKNESS, 1.0)
		(on_torso if piece.has_meta(ON_TORSO) else on_head).add_child(piece)
	paint(body)


## Puts the sleeves of the top on the hands of the first person, [param hands].
func dress_hands(hands: Node3D) -> void:
	var piece := _make_piece(&"top")
	var sleeve := _take_part(piece, SLEEVE)
	piece.free()
	for path in HANDS:
		var hand := hands.get_node(path)
		var worn := _replace_worn(hand)
		worn.position = HAND_TO_SHOULDER
		worn.rotation.x = HAND_SLEEVE_TURN
		worn.scale = Vector3.ONE * HAND_SLEEVE_SCALE
		worn.add_child(sleeve.duplicate())
		var skin_mesh: MeshInstance3D = hand.get_node("Hand")
		for part: MeshInstance3D in worn.find_children("*", "MeshInstance3D", true, false):
			part.layers = skin_mesh.layers
			part.cast_shadow = skin_mesh.cast_shadow
	sleeve.free()
	paint(hands)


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


## Paints the parts of [param piece] that take the color of the player. A body that wears a
## single piece works too: what it wears has no owner, so the search cannot ask for one.
static func paint_piece(piece: Node3D, albedo: Color) -> void:
	var material := _make_material(albedo)
	for mesh: MeshInstance3D in piece.find_children(
		PIECE_MAIN + "*", "MeshInstance3D", true, false
	):
		if mesh.has_meta(OWN_COLOR):
			continue
		# A cloth has a drawing, so it only changes the color of that one.
		var cloth := mesh.get_active_material(0) as StandardMaterial3D
		if cloth == null:
			mesh.material_override = material
		else:
			mesh.material_override = cloth.duplicate()
			# A shaved hair lets the skin show through.
			mesh.material_override.albedo_color = Color(albedo, cloth.albedo_color.a)


static func _make_material(albedo: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = albedo
	return material


## Brings the parts of [param piece] closer to the head, the lower the hair the more. The hats
## that cover the hair press it down, so any hair is the same for them.
func _fit_hat(piece: Node3D, hair_height: float) -> void:
	var height := hair_height if hat in HATS_ON_HAIR else ceilf(hair_height)
	var parts: Array[Node] = piece.find_children("*", "Node3D")
	parts.append(piece)
	for part: Node3D in parts:
		if part.has_meta(BALD_POSITION):
			part.position = (part.get_meta(BALD_POSITION) as Vector3).lerp(part.position, height)
		if part.has_meta(BALD_SCALE):
			part.scale = (part.get_meta(BALD_SCALE) as Vector3).lerp(part.scale, height)


func _set_layers(piece: Node3D, layers: int) -> void:
	for part: VisualInstance3D in piece.find_children("*", "VisualInstance3D"):
		part.layers = layers


func _choose(choice: StringName, value: int) -> void:
	set(choice, clampi(value, 0, count(choice) - 1))


## Takes off what was on this part of the body, and gives an empty place for the new pieces.
func _replace_worn(part: Node) -> Node3D:
	var old := part.get_node_or_null(WORN)
	if old != null:
		part.remove_child(old)
		old.free()
	var worn := Node3D.new()
	worn.name = WORN
	part.add_child(worn)
	return worn


## Takes the sleeve or a leg out of [param piece], to go on that part of the body.
func _take_part(piece: Node3D, part_name: String) -> Node3D:
	var part: Node3D = piece.get_node(part_name)
	piece.remove_child(part)
	part.owner = null
	return part


func _make_piece(kind: StringName) -> Node3D:
	var color_choice := &"color" if kind == &"top" else StringName(kind + "_color")
	var albedo: Color = PALETTES[color_choice][get(color_choice)]
	var piece: Node3D = PIECES[kind][get(kind)].instantiate()
	var is_covered := hat > 0 and hat not in HATS_ON_HAIR
	var hidden := piece.get_node_or_null(LOOSE_HAIR if is_covered else TUCKED_HAIR)
	if hidden != null:
		# The replay copies what is hidden too, so it cannot stay there.
		piece.remove_child(hidden)
		hidden.free()
	paint_piece(piece, albedo)
	return piece
