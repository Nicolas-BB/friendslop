class_name Outfit
extends RefCounted
## The looks of a player: the color of the clothes and the tone of the skin (L1-B). Only the
## numbers go through the network, so every PC has to know the same colors, in this order.

const COLORS: Array[Color] = [
	Color(0.8, 0.17, 0.2),
	Color(0.93, 0.45, 0.1),
	Color(0.96, 0.78, 0.15),
	Color(0.22, 0.6, 0.27),
	Color(0.15, 0.7, 0.72),
	Color(0.16, 0.34, 0.8),
	Color(0.5, 0.24, 0.7),
	Color(0.95, 0.5, 0.7),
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
## The meshes that take each color, in the body and in the hands of the first person.
const CLOTHES_MESHES: Array[String] = ["Hoodie", "Hood", "HoodBack", "Sleeve", "Shoe"]
const SKIN_MESHES: Array[String] = ["Ball", "Hand", "Thumb", "Leg"]
## Darker than the rest of the clothes, or it would not show.
const POCKET_MESH := "Pocket"
const POCKET_SHADE := 0.15

## The places in [constant COLORS] and in [constant SKINS].
var color: int
var skin: int


## What comes from other PCs or from the settings may be wrong, so it always becomes valid.
func _init(new_color: int, new_skin: int) -> void:
	color = clampi(new_color, 0, COLORS.size() - 1)
	skin = clampi(new_skin, 0, SKINS.size() - 1)


static func make_random() -> Outfit:
	return Outfit.new(randi_range(0, COLORS.size() - 1), randi_range(0, SKINS.size() - 1))


## Paints every mesh of a body inside [param root]. The replay copies these materials too.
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


func _make_material(albedo: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = albedo
	return material
