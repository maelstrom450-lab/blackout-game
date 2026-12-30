class_name ItemSlot
extends Control
## A square that draws one item, or the outline of an empty gear slot.

signal used(slot: ItemSlot)
signal alternate(slot: ItemSlot)
signal hovered(slot: ItemSlot, inside: bool)

var item: Item
var slot := ""  # gear slot name, or "" for the pack
var usable := true
var better := false
var _inside := false


func _init(slot_name := "", size_px := 34.0) -> void:
	slot = slot_name
	custom_minimum_size = Vector2(size_px, size_px)
	mouse_entered.connect(func() -> void: _hover(true))
	mouse_exited.connect(func() -> void: _hover(false))


func _hover(inside: bool) -> void:
	_inside = inside
	hovered.emit(self, inside)
	queue_redraw()


func show_item(new_item: Item, can_use: bool, is_better: bool) -> void:
	item = new_item
	usable = can_use
	better = is_better
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			used.emit(self)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			alternate.emit(self)
			accept_event()


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	draw_rect(box, Color("1a2129") if not _inside else Color("2a3642"))
	draw_rect(box.grow(-0.5), Color("39454f"), false, 1.0)
	if item == null:
		if slot != "":
			icon(self, {"main": "blade", "off": "shield", "head": "helmet", "neck": "pendant", "implant": "wide_lens", "body": "vest", "arms": "bracers",
				"back": "cloak", "belt": "belt", "feet": "boots"}.get(slot, "ring"), box, Color(1, 1, 1, 0.13))
		return
	var color := Color(str(item.tier_data().color))
	draw_rect(box.grow(-1), Color(color, 0.18))
	if item.affixes:
		draw_rect(box.grow(-1), Color("ff8f3a") if item.is_legendary() else Color("ffd84a"), false, 2.0)
	icon(self, icon_of(item), box, Color(item.hue()) if item.hue() else color.lightened(0.25) if usable or Heist.BOXES.has(item.family) else Color("6b5555"))
	if Heist.BOXES.has(item.family):
		for i in 9:  # one light for each thing in it
			var part: String = Heist.parts(item.family)[i].part
			draw_circle(Vector2(size.x * (0.3 + i % 3 * 0.2), size.y * (0.46 + i / 3 * 0.13)), size.x * 0.055, Color(str(GameData.gear.families[part].hue)) if part in item.holds else Color("10151b"))
	if item.stone():
		if item.on:
			draw_circle(box.position + Vector2(0.5, 0.28) * box.size, size.x * 0.22, Color(Color(item.stone()), 0.45))
			draw_rect(box.grow(-1), Color(item.stone()), false, 2.0)
		draw_circle(box.position + Vector2(0.5, 0.28) * box.size, size.x * (0.09 + item.tier * 0.02 if item.gem else 0.1), Color(item.stone()))
	if item.is_chip():
		draw_string(ThemeDB.fallback_font, Vector2(size.x - 13, size.y - 4), str(item.chip_level()), HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
	elif item.count > 1:
		var at := Vector2(size.x - (18 if item.count > 9 else 11), size.y - 4)
		draw_string_outline(ThemeDB.fallback_font, at, str(item.count), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color.BLACK)
		draw_string(ThemeDB.fallback_font, at, str(item.count), HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
	elif not item.mods.is_empty():
		draw_circle(Vector2(size.x - 6, 6), 2.5, Color("fff2a8"))
	if better:
		var c := Vector2(7, 8)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -4), c + Vector2(4, 3), c + Vector2(-4, 3)]), Color("7bd88f"))
	if item.can_wear_out() and item.stage > 0:
		var share := 1.0 - item.stage / float(GameData.gear.conditions.size())
		draw_rect(Rect2(3, size.y - 5, size.x - 6, 2.5), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(3, size.y - 5, (size.x - 6) * share, 2.5), Color(str(item.condition().color)))


static func icon_of(item: Item) -> String:
	var shape := str(item.look().get("shape", "blade"))
	if item.def().has("bonus"):
		return "ring" if item.def().slot == "ring" else str(item.def().slot).replace("neck", "pendant")
	if item.family == "lanternbrand":
		return "lanternbrand%d" % item.kindled()
	return item.family if shape == "blade" else shape


## A long blade with a caged fire in its guard. Every stage adds something: light along the edge to the tip, a longer line down the middle, a split blade, a halo.
static func _lanternbrand(on: CanvasItem, box: Rect2, stage: int, color: Color) -> void:
	var real := color.a > 0.5
	var fire := Wardrobe.FIRES[stage] if real else color
	var steel := Color("6d7684").lerp(Color("fff1cf"), stage * 0.17) if real else color
	var along := Vector2(0.7071, -0.7071)
	var across := Vector2(0.7071, 0.7071)
	var at := func(far: float, side: float) -> Vector2: return box.position + (Vector2(0.1, 0.9) + along * far + across * side) * box.size
	var shape := func(points: Array, tint: Color) -> void:
		var list := PackedVector2Array()
		for i in range(0, points.size(), 2):
			list.append(at.call(points[i], points[i + 1]))
		on.draw_colored_polygon(list, tint)
	if real and stage >= 1:
		for i in 5:  # a soft glow, widest around the fire
			var out := 0.045 * (i + 1)
			shape.call([0.3, -0.1 - out, 0.85, -0.05 - out, 1.08 + out * 0.4, 0, 0.85, 0.05 + out, 0.3, 0.1 + out, 0.3 - out, 0], Color(fire, 0.025 + stage * 0.014))
	if stage >= 4:
		on.draw_arc(at.call(0.34, 0), box.size.x * 0.24, 0, TAU, 28, Color(fire, color.a), 1.5, true)
	on.draw_line(at.call(0.0, 0), at.call(0.3, 0), Color("5a3a24") if real else color, 3.5, true)
	var wide := 0.055 + stage * 0.006
	if stage >= 3:  # split down the middle, with the fire between
		for side: float in [-1.0, 1.0]:
			shape.call([0.38, side * 0.025, 0.38, side * (wide + 0.03), 0.92, side * (wide + 0.02), 1.08, 0, 0.94, side * 0.025], steel)
		on.draw_line(at.call(0.38, 0), at.call(0.96, 0), fire, 2.5, true)
	else:
		shape.call([0.38, -wide, 0.95, -wide, 1.08, 0, 0.95, wide, 0.38, wide], steel)
		on.draw_line(at.call(0.42, 0), at.call(0.62 + stage * 0.14, 0), fire, 2.0, true)
	if stage >= 1:
		var out := wide + (0.035 if stage > 2 else 0.01)
		on.draw_polyline(PackedVector2Array([at.call(0.4, -out), at.call(0.94, -out), at.call(1.1, 0), at.call(0.94, out), at.call(0.4, out)]), fire, 1.8, true)
		if stage >= 4:
			on.draw_polyline(PackedVector2Array([at.call(0.52, -out - 0.045), at.call(0.95, -out - 0.045), at.call(1.16, 0), at.call(0.95, out + 0.045), at.call(0.52, out + 0.045)]), Color(fire, color.a * 0.7), 1.0, true)
	var half := wide + (0.055 if stage > 2 else 0.035)
	on.draw_line(at.call(0.4, -half), at.call(0.4, half), steel.darkened(0.45) if real else color, 3.0, true)
	on.draw_circle(at.call(0.32, 0), box.size.x * (0.075 + stage * 0.01), fire)
	if real:
		on.draw_circle(at.call(0.32, 0), box.size.x * (0.03 + stage * 0.008), Color("fff8e4"))


## Simple shapes until there is real art. Points are in a 0-1 square.
static func icon(on: CanvasItem, family: String, box: Rect2, color: Color) -> void:
	var at := func(x: float, y: float) -> Vector2: return box.position + Vector2(x, y) * box.size
	var line := func(points: Array, width := 3.0) -> void:
		var list := PackedVector2Array()
		for i in range(0, points.size(), 2):
			list.append(at.call(points[i], points[i + 1]))
		on.draw_polyline(list, color, width, true)
	var fill := func(points: Array) -> void:
		var list := PackedVector2Array()
		for i in range(0, points.size(), 2):
			list.append(at.call(points[i], points[i + 1]))
		on.draw_colored_polygon(list, color)
	if family.begins_with("lanternbrand"):
		_lanternbrand(on, box, int(family.trim_prefix("lanternbrand")), color)
		return
	match family:
		"knife":
			fill.call([0.42, 0.52, 0.72, 0.2, 0.75, 0.3, 0.5, 0.6])
			line.call([0.28, 0.74, 0.46, 0.56], 4.0)
		"blade":
			line.call([0.34, 0.66, 0.82, 0.18], 4.0)
			line.call([0.28, 0.54, 0.46, 0.72], 3.0)
			line.call([0.18, 0.82, 0.34, 0.66], 3.0)
		"greatblade":
			line.call([0.34, 0.66, 0.86, 0.14], 7.0)
			line.call([0.22, 0.5, 0.5, 0.78], 3.0)
			line.call([0.12, 0.88, 0.34, 0.66], 3.0)
		"axe":
			line.call([0.2, 0.84, 0.68, 0.28], 3.0)
			fill.call([0.5, 0.36, 0.5, 0.12, 0.72, 0.1, 0.88, 0.24, 0.66, 0.42])
		"twin":
			line.call([0.2, 0.86, 0.72, 0.24], 3.0)
			fill.call([0.58, 0.36, 0.34, 0.34, 0.36, 0.14, 0.56, 0.08, 0.68, 0.24])
			fill.call([0.58, 0.36, 0.68, 0.24, 0.88, 0.3, 0.88, 0.52, 0.68, 0.6])
		"hammer":
			line.call([0.2, 0.82, 0.62, 0.38], 3.0)
			fill.call([0.5, 0.3, 0.7, 0.12, 0.88, 0.32, 0.68, 0.5])
		"staff":
			line.call([0.14, 0.88, 0.66, 0.34], 3.0)
			line.call([0.54, 0.24, 0.6, 0.4, 0.76, 0.46], 3.0)
			line.call([0.54, 0.24, 0.66, 0.12], 3.0)
			line.call([0.76, 0.46, 0.88, 0.34], 3.0)
			on.draw_circle(at.call(0.76, 0.24), box.size.x * 0.07, color)
		"shield":
			fill.call([0.22, 0.2, 0.78, 0.2, 0.78, 0.52, 0.5, 0.84, 0.22, 0.52])
		"gun":
			# a plug with two pins, and its cable
			fill.call([0.5, 0.26, 0.74, 0.5, 0.56, 0.68, 0.32, 0.44])
			line.call([0.66, 0.36, 0.8, 0.22], 3.0)
			line.call([0.74, 0.44, 0.88, 0.3], 3.0)
			line.call([0.44, 0.56, 0.3, 0.7, 0.18, 0.66, 0.14, 0.78, 0.24, 0.88, 0.44, 0.84], 2.5)
		"helmet", "hood":
			fill.call([0.22, 0.6, 0.24, 0.34, 0.4, 0.2, 0.6, 0.2, 0.76, 0.34, 0.78, 0.6])
			line.call([0.26, 0.7, 0.74, 0.7], 3.0)
		"vest", "coat":
			fill.call([0.2, 0.24, 0.38, 0.18, 0.5, 0.3, 0.62, 0.18, 0.8, 0.24, 0.72, 0.8, 0.28, 0.8])
		"bracers", "gloves":
			line.call([0.32, 0.22, 0.32, 0.76], 6.0)
			line.call([0.68, 0.22, 0.68, 0.76], 6.0)
		"cloak", "mantle":
			fill.call([0.38, 0.18, 0.62, 0.18, 0.84, 0.82, 0.5, 0.72, 0.16, 0.82])
		"boots", "shoes":
			fill.call([0.22, 0.2, 0.42, 0.2, 0.42, 0.62, 0.48, 0.78, 0.18, 0.78])
			fill.call([0.58, 0.2, 0.78, 0.2, 0.82, 0.78, 0.52, 0.78, 0.58, 0.62])
		"belt":
			line.call([0.14, 0.5, 0.86, 0.5], 5.0)
			on.draw_rect(Rect2(at.call(0.4, 0.36), box.size * Vector2(0.2, 0.28)), color, false, 2.0)
		"pendant":
			line.call([0.24, 0.18, 0.5, 0.56, 0.76, 0.18], 2.0)
			on.draw_circle(at.call(0.5, 0.68), box.size.x * 0.12, color)
		"ring":
			on.draw_arc(at.call(0.5, 0.56), box.size.x * 0.22, 0, TAU, 24, color, 3.0, true)
			on.draw_circle(at.call(0.5, 0.28), box.size.x * 0.08, color)
		"dreamer_collar":  # a padded ring, open in front, with a sleeping eye
			on.draw_arc(at.call(0.5, 0.46), box.size.x * 0.3, PI * 0.62, PI * 2.38, 28, Color("5a3f86") if color.a > 0.5 else color, 6.0, true)
			on.draw_arc(at.call(0.5, 0.46), box.size.x * 0.3, PI * 0.62, PI * 2.38, 28, Color("ff8ad8") if color.a > 0.5 else color, 1.5, true)
			on.draw_circle(at.call(0.5, 0.8), box.size.x * 0.12, Color("58e0e8") if color.a > 0.5 else color)
			on.draw_arc(at.call(0.5, 0.77), box.size.x * 0.07, 0.3, PI - 0.3, 10, Color("1a2129"), 2.0, true)
		"dead_channel":  # a coin of a jammer on a cable, with its signal cut
			line.call([0.2, 0.12, 0.42, 0.42, 0.5, 0.46, 0.58, 0.42, 0.8, 0.12], 2.0)
			on.draw_circle(at.call(0.5, 0.66), box.size.x * 0.21, Color("3a4a58") if color.a > 0.5 else color)
			on.draw_arc(at.call(0.5, 0.66), box.size.x * 0.21, 0, TAU, 24, Color("8fd0ff") if color.a > 0.5 else color, 2.0, true)
			on.draw_polyline(PackedVector2Array([at.call(0.34, 0.66), at.call(0.42, 0.58), at.call(0.46, 0.72), at.call(0.5, 0.66), at.call(0.66, 0.66)]), Color("8fd0ff") if color.a > 0.5 else color, 1.5, true)
		"deadman_tag":  # two dog tags on a chain, one of them with a heartbeat
			line.call([0.2, 0.12, 0.44, 0.36, 0.5, 0.42, 0.56, 0.36, 0.8, 0.12], 1.5)
			on.draw_colored_polygon(PackedVector2Array([at.call(0.52, 0.4), at.call(0.74, 0.46), at.call(0.68, 0.84), at.call(0.46, 0.78)]), Color("6a7684") if color.a > 0.5 else color)
			on.draw_colored_polygon(PackedVector2Array([at.call(0.3, 0.42), at.call(0.58, 0.42), at.call(0.62, 0.48), at.call(0.62, 0.86), at.call(0.26, 0.86), at.call(0.26, 0.48)]), Color("c4ced8") if color.a > 0.5 else color)
			on.draw_polyline(PackedVector2Array([at.call(0.28, 0.66), at.call(0.36, 0.66), at.call(0.41, 0.54), at.call(0.47, 0.78), at.call(0.52, 0.66), at.call(0.6, 0.66)]), Color("d8303a"), 2.0, true)
		"chip":
			on.draw_rect(Rect2(at.call(0.28, 0.28), box.size * Vector2(0.44, 0.44)), color)
			for k in 3:
				line.call([0.36 + k * 0.14, 0.14, 0.36 + k * 0.14, 0.28], 2.0)
				line.call([0.36 + k * 0.14, 0.72, 0.36 + k * 0.14, 0.86], 2.0)
		"brask_implant", "wide_lens", "quick_lens", "full_circle", "blind_side", "running_start", "second_wind", "loudhailer", "warm_hands":
			fill.call([0.5, 0.16, 0.8, 0.34, 0.8, 0.66, 0.5, 0.84, 0.2, 0.66, 0.2, 0.34])
			on.draw_circle(at.call(0.5, 0.5), box.size.x * 0.13, Color(str({"brask_implant": "7fe0ff", "wide_lens": "c58bff", "quick_lens": "8b6bff", "full_circle": "ffb03a", "blind_side": "ff5a5a",
				"running_start": "5fd7ff", "second_wind": "9be38d", "loudhailer": "ffe066", "warm_hands": "ff9ad0"}[family])))
		"red_cap", "blue_cap":
			line.call([0.5, 0.5, 0.5, 0.84], 4.0)
			on.draw_colored_polygon(PackedVector2Array([at.call(0.2, 0.54), at.call(0.28, 0.32), at.call(0.5, 0.18), at.call(0.72, 0.32), at.call(0.8, 0.54)]), Color("ff5468") if family == "red_cap" else Color("4f9dff"))
		"jolt_syrup":  # a bottle with a bend in its straw
			fill.call([0.4, 0.3, 0.6, 0.3, 0.68, 0.44, 0.68, 0.84, 0.32, 0.84, 0.32, 0.44])
			line.call([0.5, 0.3, 0.56, 0.12, 0.7, 0.12], 2.0)
		"glowfish_drops":  # a fish
			fill.call([0.16, 0.5, 0.36, 0.32, 0.6, 0.38, 0.72, 0.5, 0.6, 0.62, 0.36, 0.68])
			fill.call([0.7, 0.5, 0.88, 0.34, 0.88, 0.66])
			on.draw_circle(at.call(0.32, 0.47), box.size.x * 0.04, Color("1a2129"))
		"nightbloom_feed":  # a sprout in a sack
			fill.call([0.28, 0.5, 0.72, 0.5, 0.78, 0.86, 0.22, 0.86])
			line.call([0.5, 0.5, 0.5, 0.24], 2.0)
			fill.call([0.5, 0.32, 0.72, 0.12, 0.7, 0.32])
			fill.call([0.5, 0.36, 0.28, 0.18, 0.3, 0.38])
		"blue_shock":  # a tub with a bolt on it
			fill.call([0.24, 0.3, 0.76, 0.3, 0.7, 0.84, 0.3, 0.84])
			line.call([0.2, 0.24, 0.8, 0.24], 4.0)
			on.draw_polyline(PackedVector2Array([at.call(0.54, 0.38), at.call(0.42, 0.58), at.call(0.58, 0.58), at.call(0.46, 0.78)]), Color("f4fbff"), 2.5, true)
		"mirror_gel":  # a tube
			fill.call([0.3, 0.18, 0.7, 0.18, 0.6, 0.7, 0.4, 0.7])
			fill.call([0.42, 0.74, 0.58, 0.74, 0.58, 0.88, 0.42, 0.88])
		"cold_solvent":  # a spray can
			on.draw_rect(Rect2(at.call(0.32, 0.34), box.size * Vector2(0.3, 0.52)), color)
			on.draw_rect(Rect2(at.call(0.4, 0.2), box.size * Vector2(0.14, 0.12)), color)
			line.call([0.64, 0.24, 0.84, 0.16], 1.5)
			line.call([0.64, 0.27, 0.86, 0.3], 1.5)
		"hound_calm":  # a syringe
			line.call([0.3, 0.7, 0.62, 0.38], 8.0)
			line.call([0.62, 0.38, 0.84, 0.16], 2.0)
			line.call([0.16, 0.7, 0.3, 0.84], 3.0)
		"white_label":  # a pill jar
			on.draw_rect(Rect2(at.call(0.3, 0.34), box.size * Vector2(0.4, 0.5)), color)
			on.draw_rect(Rect2(at.call(0.26, 0.2), box.size * Vector2(0.48, 0.12)), color.darkened(0.3))
			on.draw_rect(Rect2(at.call(0.3, 0.46), box.size * Vector2(0.4, 0.22)), Color("f4f2ec"))
		"founders_reserve":  # a square decanter
			fill.call([0.3, 0.42, 0.7, 0.42, 0.74, 0.84, 0.26, 0.84])
			on.draw_rect(Rect2(at.call(0.44, 0.26), box.size * Vector2(0.12, 0.16)), color)
			on.draw_circle(at.call(0.5, 0.2), box.size.x * 0.09, Color("ffcf5a"))
		"lamp_moss":  # a cushion with a few lights on it
			fill.call([0.12, 0.76, 0.2, 0.54, 0.38, 0.42, 0.62, 0.42, 0.8, 0.54, 0.88, 0.76])
			for x: float in [0.3, 0.5, 0.7]:
				line.call([x, 0.46, x, 0.26], 1.5)
				on.draw_circle(at.call(x, 0.24), box.size.x * 0.05, Color("fff6b0"))
		"choke_vine":  # a loop that has pulled tight
			line.call([0.2, 0.86, 0.3, 0.6, 0.62, 0.64, 0.74, 0.44, 0.52, 0.28, 0.32, 0.4, 0.44, 0.58, 0.78, 0.2], 3.0)
			fill.call([0.3, 0.6, 0.1, 0.5, 0.2, 0.68])
			fill.call([0.74, 0.44, 0.92, 0.5, 0.78, 0.58])
		"night_cap":
			line.call([0.5, 0.5, 0.46, 0.86], 5.0)
			fill.call([0.16, 0.56, 0.24, 0.34, 0.5, 0.16, 0.76, 0.34, 0.84, 0.56, 0.5, 0.48])
			on.draw_circle(at.call(0.42, 0.36), box.size.x * 0.05, Color("f4e8ff"))
			on.draw_circle(at.call(0.62, 0.4), box.size.x * 0.04, Color("f4e8ff"))
		"red_root":
			fill.call([0.36, 0.22, 0.66, 0.22, 0.6, 0.6, 0.48, 0.9, 0.42, 0.6])
			line.call([0.44, 0.5, 0.24, 0.66], 2.0)
			line.call([0.58, 0.5, 0.78, 0.62], 2.0)
			line.call([0.5, 0.22, 0.44, 0.08], 2.0)
		"black_kelp":
			for x: float in [0.3, 0.5, 0.7]:
				line.call([x, 0.88, x - 0.08, 0.66, x + 0.08, 0.44, x - 0.04, 0.16], 4.0)
		"paper_husk":
			fill.call([0.5, 0.1, 0.66, 0.4, 0.5, 0.88, 0.34, 0.4])
			line.call([0.5, 0.84, 0.18, 0.4], 2.5)
			line.call([0.5, 0.84, 0.82, 0.4], 2.5)
		"milk_thorn":
			line.call([0.2, 0.84, 0.5, 0.5, 0.8, 0.16], 3.0)
			fill.call([0.34, 0.6, 0.24, 0.34, 0.46, 0.5])
			fill.call([0.56, 0.5, 0.8, 0.6, 0.6, 0.36])
			on.draw_circle(at.call(0.24, 0.3), box.size.x * 0.045, Color("fff8f4"))
		"glow_bulb":
			on.draw_circle(at.call(0.5, 0.6), box.size.x * 0.24, color)
			on.draw_circle(at.call(0.5, 0.6), box.size.x * 0.12, Color(1, 1, 1, 0.7 * color.a))
			line.call([0.5, 0.36, 0.44, 0.12], 2.5)
			line.call([0.5, 0.36, 0.62, 0.16], 2.5)
		"heart_seed":
			fill.call([0.5, 0.88, 0.2, 0.52, 0.22, 0.28, 0.4, 0.22, 0.5, 0.34, 0.6, 0.22, 0.78, 0.28, 0.8, 0.52])
			line.call([0.5, 0.34, 0.56, 0.1], 2.0)
			on.draw_circle(at.call(0.42, 0.44), box.size.x * 0.06, Color(1, 1, 1, 0.6 * color.a))
		"ghostglass":  # a splinter with a light inside
			fill.call([0.44, 0.1, 0.64, 0.3, 0.7, 0.62, 0.52, 0.9, 0.34, 0.66, 0.32, 0.34])
			fill.call([0.74, 0.5, 0.86, 0.66, 0.78, 0.86, 0.68, 0.76])
			line.call([0.46, 0.2, 0.44, 0.56, 0.52, 0.8], 1.5)
			on.draw_polyline(PackedVector2Array([at.call(0.47, 0.18), at.call(0.45, 0.5), at.call(0.53, 0.8)]), Color(1, 1, 1, 0.8 * color.a), 1.5, true)
		"ghost_gem":  # cut, with its table on top
			fill.call([0.3, 0.26, 0.7, 0.26, 0.88, 0.46, 0.5, 0.88, 0.12, 0.46])
			on.draw_polyline(PackedVector2Array([at.call(0.12, 0.46), at.call(0.36, 0.46), at.call(0.5, 0.88), at.call(0.64, 0.46), at.call(0.88, 0.46)]), Color(1, 1, 1, 0.75 * color.a), 1.5, true)
			on.draw_polyline(PackedVector2Array([at.call(0.36, 0.46), at.call(0.5, 0.26), at.call(0.64, 0.46), at.call(0.36, 0.46)]), Color(1, 1, 1, 0.75 * color.a), 1.5, true)
		"cable_band", "circuit_band", "core_band":  # a ring with an empty setting
			on.draw_arc(at.call(0.5, 0.58), box.size.x * 0.26, 0, TAU, 28, color, 5.0, true)
			line.call([0.36, 0.14, 0.42, 0.3, 0.58, 0.3, 0.64, 0.14], 2.5)
		"cooler", "green_cooler":
			on.draw_rect(Rect2(at.call(0.16, 0.34), box.size * Vector2(0.68, 0.5)), Color("c8352f" if family == "cooler" else "3a8a3f").darkened(0.35))
			on.draw_rect(Rect2(at.call(0.14, 0.24), box.size * Vector2(0.72, 0.12)), Color("e8e4dc") if color.a > 0.5 else color)
			line.call([0.34, 0.24, 0.34, 0.14, 0.66, 0.14, 0.66, 0.24], 2.0)
		"scab", "black_scab":  # a crust on a torn receipt, held by a rusty paperclip
			on.draw_colored_polygon(PackedVector2Array([at.call(0.24, 0.14), at.call(0.8, 0.12), at.call(0.78, 0.8), at.call(0.68, 0.88), at.call(0.58, 0.8), at.call(0.48, 0.9), at.call(0.38, 0.81), at.call(0.26, 0.88)]), Color("cfc4a4"))
			for y: float in [0.24, 0.72]:
				on.draw_line(at.call(0.34, y), at.call(0.7, y), Color("8a8068"), 1.0)
			on.draw_colored_polygon(PackedVector2Array([at.call(0.3, 0.46), at.call(0.42, 0.32), at.call(0.6, 0.34), at.call(0.72, 0.48), at.call(0.62, 0.64), at.call(0.44, 0.66)]), Color("5a1016") if family == "scab" else Color("141018"))
			on.draw_polyline(PackedVector2Array([at.call(0.38, 0.5), at.call(0.48, 0.42), at.call(0.52, 0.54), at.call(0.64, 0.48)]), Color("ff4a3c") if family == "scab" else Color("b45aff"), 1.5, true)
			on.draw_polyline(PackedVector2Array([at.call(0.6, 0.3), at.call(0.6, 0.06), at.call(0.7, 0.06), at.call(0.7, 0.36), at.call(0.65, 0.36), at.call(0.65, 0.12)]), Color("a0562c"), 1.5, true)
		"ghost_plating", "ghost_sharpen", "ghost_overclock", "ghost_barrier":  # a chip with somebody still in it: their face, and the routine they know
			ActionIcon.paint(on, "ghost", box, color)
			ActionIcon.paint(on, family.trim_prefix("ghost_"), Rect2(at.call(0.56, 0.54), box.size * 0.42), Color.WHITE if color.a > 0.5 else color)
		"vial":
			on.draw_rect(Rect2(at.call(0.34, 0.28), box.size * Vector2(0.32, 0.52)), color, false, 2.0)
			on.draw_rect(Rect2(at.call(0.42, 0.16), box.size * Vector2(0.16, 0.12)), color)
		"med_gel", "charge_cell":
			on.draw_rect(Rect2(at.call(0.32, 0.28), box.size * Vector2(0.36, 0.52)), color)
			on.draw_rect(Rect2(at.call(0.42, 0.16), box.size * Vector2(0.16, 0.12)), color)
			var mark := Color("d8455a") if family == "med_gel" else Color("3f7fe0")
			on.draw_rect(Rect2(at.call(0.36, 0.46), box.size * Vector2(0.28, 0.2)), mark)
