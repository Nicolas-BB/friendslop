extends RoomTest
## Looking at the body and at the pieces in the window of the wardrobe (L9, TP4-A, TP7-A). It
## never saves, so the settings of who runs the tests stay the same.

const OVER_THE_BODY := Vector2(200.0, 300.0)

var screen: WardrobeScreen


func before_each() -> void:
	super()
	screen = player.get_node("WardrobeScreen")
	await ticks(30)
	screen.open()
	await ticks(5)


## A real drag of 100 pixels to the right.
func _drag_from(at: Vector2) -> void:
	for step in 12:
		var event: InputEventMouse
		if step in [0, 11]:
			event = InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = step == 0
		else:
			at.x += 10.0
			event = InputEventMouseMotion.new()
			event.relative = Vector2(10.0, 0.0)
			event.button_mask = MOUSE_BUTTON_MASK_LEFT
		event.position = at
		event.global_position = at
		get_tree().root.push_input(event)
	await ticks(2)


func _roll_wheel(at: Vector2, wheel: MouseButton) -> void:
	for is_down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = wheel
		event.pressed = is_down
		event.position = at
		event.global_position = at
		get_tree().root.push_input(event)
	await ticks(60)


func test_the_body_only_turns_with_a_drag() -> void:
	var front := screen._doll.basis
	await ticks(30)
	assert_eq(screen._doll.basis, front, "it stays still")
	await _drag_from(screen._pages.global_position + Vector2(40.0, 12.0))
	assert_eq(screen._doll.basis, front, "the panel does not turn it")
	await _drag_from(OVER_THE_BODY)
	var turned := front.rotated(Vector3.UP, 100.0 * WardrobeScreen.TURN_SPEED)
	assert_true(screen._doll.basis.is_equal_approx(turned), "the front follows the mouse")
	await click(screen._options[&"color"].get_child(3))
	assert_true(screen._doll.basis.is_equal_approx(turned), "it stays there with other clothes")


func test_the_wheel_brings_the_body_closer() -> void:
	var camera: Camera3D = screen._room.get_node("Camera")
	var widest := camera.fov
	for panel: Control in [screen._pages, screen.get_node("Window/Colors")]:
		await _roll_wheel(panel.get_global_rect().get_center(), MOUSE_BUTTON_WHEEL_UP)
		assert_almost_eq(camera.fov, widest, 0.01, "not over the panels")
	await _roll_wheel(OVER_THE_BODY, MOUSE_BUTTON_WHEEL_UP)
	assert_lt(camera.fov, widest - 1.0)
	await _roll_wheel(OVER_THE_BODY, MOUSE_BUTTON_WHEEL_DOWN)
	assert_almost_eq(camera.fov, widest, 0.1)


func test_every_card_has_a_name_and_a_picture_while_it_is_open() -> void:
	for i in WardrobeScreen.TABS.size():
		await click(screen._tabs.get_child(i))
		await ticks(5)
		for section: Dictionary in WardrobeScreen.TABS[i]["sections"]:
			for card: Button in screen._options[section["piece"]].get_children():
				assert_not_null(card.icon, card.tooltip_text)
				assert_ne(card.tooltip_text, "")
	assert_eq(screen._photos.size(), Outfit.PIECES.size())
	await click(screen._back_button)
	assert_eq(screen._photos.size(), 0)


## The colors of the meshes that show in the picture of a piece, only the ones that change.
func _get_photo_colors(kind: StringName, piece: int) -> Array[Color]:
	var photos := screen._photos[kind]
	var colors: Array[Color] = []
	for mesh: MeshInstance3D in photos._get_shown(photos._dolls[piece], Outfit.PIECES[kind][piece]):
		if mesh.name.begins_with(Outfit.PIECE_MAIN) and not mesh.has_meta(Outfit.OWN_COLOR):
			colors.append((mesh.get_active_material(0) as StandardMaterial3D).albedo_color)
	return colors


func test_the_pictures_follow_the_chosen_color() -> void:
	for i in WardrobeScreen.TABS.size():
		await click(screen._tabs.get_child(i))
		await ticks(5)
		for section: Dictionary in WardrobeScreen.TABS[i]["sections"]:
			var kind: StringName = section["piece"]
			var palette := Outfit.PALETTES[section["color"]]
			for value: int in [4, 7]:
				screen._try_on(section["color"], value)
				for piece in range(1, Outfit.count(kind)):
					var label := "%s %d" % [kind, piece]
					var colors := _get_photo_colors(kind, piece)
					if kind != &"neck" or piece != Outfit.GOLD_CHAIN:
						assert_gt(colors.size(), 0, label)
					for color in colors:
						# The skin shows through a shaved hair.
						assert_eq(Color(color, 1.0), palette[value], label)


## The pictures of the pieces that share a sheet must not go into each other.
func test_every_piece_fits_in_its_picture() -> void:
	for i in WardrobeScreen.TABS.size():
		screen._open_tab(i)
		await ticks(5)
	for kind in screen._photos:
		if kind == &"hair":
			continue
		var photos := screen._photos[kind]
		for piece in photos._dolls.size():
			var doll := photos._dolls[piece]
			if doll == null:
				continue
			var shown := photos._get_shown(doll, Outfit.PIECES[kind][piece])
			assert_gt(shown.size(), 0, "%s %d" % [kind, piece])
			var place: Node3D = doll.get_parent()
			var bounds := photos._get_bounds(place, shown)
			var side := maxf(bounds.size.x, bounds.size.y) * place.scale.x
			assert_almost_eq(side, PiecePhotos.FILL, 0.01, "%s %d" % [kind, piece])
			assert_almost_eq(bounds.get_center(), Vector3.ZERO, Vector3.ONE * 0.01)
