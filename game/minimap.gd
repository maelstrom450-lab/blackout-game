class_name Minimap
extends Control
## The area around you, or the whole zone, straight from above with north at the top. Unseen parts stay dark.

const SCALE := 3.4  # pixels for a meter, to start with
const CLOSEST := 9.0
const FARTHEST := 1.4
const BIGGEST := 14.0  # how close the whole map (M) goes
const HALL_SEEN := 12  # squares, about what you see a few steps in
const FRIEND := Color("4dffa6")
const COMPASS := {"N": Vector2(-1, 0), "E": Vector2(0, -1), "S": Vector2(1, 0), "W": Vector2(0, 1)}  # north is the top left of the screen
const TURN := PI / 2.0  # so north is at the top of the map

var main: GameMain
var whole := false
var scale_now := SCALE  # as far as you zoomed, remembered on this computer
var closer := 1.0  # the whole map: how many times bigger than all of it at once
var middle := Vector2.ZERO  # and the spot in the middle of it
var _shown := ""
var _fog: ImageTexture
var _fog_of: Array = []
var _ground := Node2D.new()
var keys := VBoxContainer.new()  # closer and farther
var _ground_of: Array = []
var _lead := {}  # where your quests lead next
var _halls := {}  # rank of a hall to the squares of it you have seen
var _halls_of: Array = []


func _init() -> void:
	custom_minimum_size = Vector2(170, 170)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	var under := ColorRect.new()
	under.color = Color(0.03, 0.04, 0.055, 0.92)
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	under.show_behind_parent = true
	add_child(under)
	under.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ground.show_behind_parent = true
	_ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ground.draw.connect(_draw_ground)
	add_child(_ground)
	if whole:
		visibility_changed.connect(_show_all)
	else:
		var file := ConfigFile.new()
		file.load(Sounds.settings)
		var kept: Variant = file.get_value("view", "minimap", SCALE)
		if kept is float and is_finite(kept):
			scale_now = clampf(kept, FARTHEST, CLOSEST)
	keys.add_theme_constant_override("separation", 2)
	add_child(keys)
	for way: Array in [["+", 1.25, "Closer"], ["-", 0.8, "Farther"]]:
		var b := Ui.button(keys, way[0], func() -> void: _press(way[1]))
		b.custom_minimum_size = Vector2(22, 22)
		b.tooltip_text = "%s (the mouse wheel does this too)" % way[2]
	keys.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 5)


func _gui_input(event: InputEvent) -> void:
	if whole and event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_look_at(middle - event.relative.rotated(-TURN) / _zoom())
		accept_event()
	if not event is InputEventMouseButton or not event.pressed:
		return
	if whole and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		zoom_at(1.25 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8, event.position)
		accept_event()
		return
	if event.button_index == MOUSE_BUTTON_WHEEL_UP:
		zoom_by(1.25)
		accept_event()
	elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		zoom_by(0.8)
		accept_event()


func _press(factor: float) -> void:
	if not whole:
		zoom_by(factor)
		return
	if closer == 1.0 and factor > 1.0:
		middle = main.player().pos  # from the whole area, the button goes in on you
	zoom_at(factor, size / 2.0)


## Zooms the whole map. What is under the mouse stays under it.
func zoom_at(factor: float, spot: Vector2) -> void:
	var off := (spot - size / 2.0).rotated(-TURN)
	var held := middle + off / _zoom()
	closer = clampf(closer * factor, 1.0, maxf(2.0, BIGGEST * closer / _zoom()))
	if closer < 1.1:
		closer = 1.0
	_look_at(held - off / _zoom())


## Moves the whole map, but never past its edge.
func _look_at(at: Vector2) -> void:
	var free := main.sim.arena.half * (1.0 - 1.0 / closer)
	middle = at.clamp(Vector2(-free, -free), Vector2(free, free))


func _show_all() -> void:
	closer = 1.0
	middle = Vector2.ZERO


## Pixels for a meter.
func _zoom() -> float:
	return minf(size.x, size.y) / (main.sim.arena.half * 2.0) * closer if whole else scale_now


func _centre() -> Vector2:
	return middle if whole else main.player().pos


func zoom_by(factor: float) -> void:
	scale_now = clampf(scale_now * factor, FARTHEST, CLOSEST)
	var file := ConfigFile.new()
	file.load(Sounds.settings)
	file.set_value("view", "minimap", scale_now)
	file.save(Sounds.settings)


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	var arena := main.sim.arena
	if whole and _shown != arena.map_id:
		_shown = arena.map_id
		_show_all()
	var zoom := _zoom()
	_ground.transform = Transform2D(TURN, size / 2.0) * Transform2D(0, Vector2(zoom, zoom), 0, Vector2.ZERO) * Transform2D(0, -_centre())
	var state := [arena.get_instance_id(), main.player_id, arena.tall.hash(), arena.pits.hash(), arena.gates.map(func(g: Dictionary) -> bool: return g.open),
		arena.shrine and Shrines.door(arena).open, main.player().explored.get(arena.map_id, {}).size()]
	if Errands.kind(main.sim) == "coldsite":
		state.append(ColdSiteView.ground(main.sim))
	if state != _ground_of:
		_ground_of = state
		_ground.queue_redraw()
	queue_redraw()


## The ground, walls, doors and the dark over what you have not seen. It hardly ever changes, so it is drawn once and
## then only moved along under you.
func _draw_ground() -> void:
	var p := main.player()
	var arena := main.sim.arena
	var half := arena.half
	_ground.draw_rect(Rect2(-half, -half, half * 2, half * 2), Color("1b232c"))
	if arena.land:
		_ground.draw_rect(Rect2(-half, -half, half * 2, half * 2), Color({"grow": "17110d", "cornices": "1a2430", "spincycle": "10181c", "sealedlot": "1a1016", "unbuilt": "17160f", "fallentower": "10141a", "stadium": "12161a", "starport": "10161e", "overlook": "14121a"}.get(arena.data.get("look", ""), "0c2a36")))
		for piece in arena.land.pieces:
			if piece.kind != "rock":
				_ground.draw_colored_polygon(piece.shape, Color("1f4a39") if piece.get("safe", false) else DimsView.LOOKS[int(piece.rank)][1].darkened(0.35) if piece.has("rank") else Color({"sand": "6e6046", "planks": "6a5038", "deck": "5e4038", "blocks": "464e52", "tunnel": "4a3e30", "hall": "4c5a3c", "pocket": "5a4c38", "ledge": "6a7680", "bridge": "8a7450", "pad": "6e7a84", "room": "56666c", "way": "46525a", "lane": "46525a", "drum": "7a8e96", "stage": "a07c50", "ramp": "545a60", "grass": "3f5c34"}.get(piece.kind, "566068")))
		for s in arena.land.solids:
			_ground.draw_colored_polygon(s.shape, Color("9aa6ae"))
	_ground.draw_rect(arena.safe_zone, Color("8b7f6a") if arena.interiors else Color("1f4a39"))
	for r in arena.safe_too:
		_ground.draw_rect(r, Color("1f4a39"))
	var laws := Errands.kind(main.sim) == "coldsite"
	for part: Array in ColdSiteView.ground(main.sim) if laws else []:
		_ground.draw_rect(part[0], part[1])
	for r in ([] as Array[Rect2] if laws else arena.greens):
		_ground.draw_rect(r, Color("2c4a34"))
	for r in arena.veils:
		_ground.draw_rect(r, Color("6e3a42"))
	for r in arena.interiors:
		_ground.draw_rect(r, Color("8a5c30"))
	for r in ([] as Array[Rect2] if laws else arena.water):
		_ground.draw_rect(r, Color("1c4a4c"))
	for r in arena.low:
		_ground.draw_rect(r, Color("3f4c58"))
	for r in arena.tall:
		_ground.draw_rect(r, Color("39434e") if arena.interiors else Color("70808e"))
	for r in arena.pits:
		_ground.draw_rect(r, Color(str(arena.data.get("pit", "1d4f8a"))).darkened(0.35))
	for r in arena.solid_ground:
		_ground.draw_rect(r, Color("0a0d11"))
	if arena.shrine and not arena.land and not Shrines.door(arena).open:
		_ground.draw_rect(arena.shrine.rect, Color("0a0d11"))
	for g in arena.gates:
		if not g.open:
			_ground.draw_rect(g.rect, RoomBuilder.gate_color(g.key))
	if arena.data.has("ranks"):
		var seen: Dictionary = p.explored.get(arena.map_id, {})
		var wide := ceili(half * 2 / Explore.SQUARE)
		if _fog == null or _fog_of != [p.id, arena.map_id, seen.size(), wide]:
			_fog_of = [p.id, arena.map_id, seen.size(), wide]
			_fog = _dark(seen, wide)
		_ground.draw_texture_rect(_fog, Rect2(Vector2(-half, -half), Vector2.ONE * wide * Explore.SQUARE), false)


func _draw() -> void:
	var p := main.player()
	_lead = Quests.lead(main.sim, p)
	var arena := main.sim.arena
	var zoom := _zoom()
	var big := 1.0 if whole else maxf(1.0, SCALE / zoom)  # zoomed out, people and exits stay big enough to see
	draw_set_transform_matrix(_ground.transform)
	if arena.data.has("ranks"):
		var seen: Dictionary = p.explored.get(arena.map_id, {})
		var states := Explore.states(main.sim)
		for r in arena.relays:
			if seen.has(Explore.square(arena, r.pos)):
				var on: bool = Explore.has_power(main.sim) or (states.has(r.index) and states[r.index].lit)
				draw_rect(Rect2(r.pos - Vector2(0.7, 0.7), Vector2(1.4, 1.4)), Color("8dffb0") if on else Color("d07a3a"))
		for c in arena.caches:
			if seen.has(Explore.square(arena, c.pos)) and int(main.sim.caches.get(c.key, 0)) <= main.sim.tick:
				draw_rect(Rect2(c.pos - Vector2(0.7, 0.5), Vector2(1.4, 1.0)), Color("e0c060"))
		for c in Glowcaps.all(arena):
			if seen.has(Explore.square(arena, c.pos)) and Glowcaps.is_ripe(main.sim, c):
				draw_circle(c.pos, 0.7, Color("ff5468") if c.kind == "red_cap" else Color("4f9dff"))
		if arena.marks.has("glass"):
			for g in Exchange.spots(main.sim, p):
				if seen.has(Explore.square(arena, g.pos)):
					draw_colored_polygon(PackedVector2Array([g.pos + Vector2(-0.8, 0), g.pos + Vector2(0, -1.1), g.pos + Vector2(0.8, 0), g.pos + Vector2(0, 1.1)]), Color(str(g.color)))
		if arena.vault and seen.has(Explore.square(arena, arena.vault.pos)) and int(main.sim.caches.get(arena.vault.key, 0)) <= main.sim.tick:
			draw_rect(Rect2(arena.vault.pos - Vector2(1.1, 0.9), Vector2(2.2, 1.8)), Color("ffc94a"))
		for s in arena.switches:
			if seen.has(Explore.square(arena, s.pos)) and not Gates.is_open(arena, s.key):
				draw_rect(Rect2(s.pos - Vector2(0.7, 0.7), Vector2(1.4, 1.4)), Color("ffb13c"))
		for l: Dictionary in arena.marks.get("lever", []):
			if seen.has(Explore.square(arena, l.pos)) and not Thief.lever_shutter(arena, l).down:
				draw_rect(Rect2(l.pos - Vector2(0.7, 0.7), Vector2(1.4, 1.4)), Color("ffb13c"))
		for l: Dictionary in arena.marks.get("light", []) + arena.marks.get("bell", []):
			if seen.has(Explore.square(arena, l.pos)):
				var on: bool = l.kind == "light" and main.sim.place.get("lit", {}).has(l.index)
				draw_rect(Rect2(l.pos - Vector2(0.6, 0.6), Vector2(1.2, 1.2)), Color("5dff9a") if on else Color("ffb13c"))
		if main.sim.place.has("nodes"):
			var nodes := Surge.spots(arena)
			for i in nodes.size():
				if seen.has(Explore.square(arena, nodes[i].pos)):
					draw_circle(nodes[i].pos, 1.2, ErrandView.node_color(main, i))
		for s in arena.shutters:
			if arena.data.has("closed"):  # orange is loud, green is quiet, faint is open
				if seen.has(Explore.square(arena, s.pos)):
					draw_rect(s.rect, Color(HeistView.QUIET if s.quiet else HeistView.LOUD, 1.0 if s.down else 0.3))
			elif not s.down and seen.has(Explore.square(arena, s.pos)):
				draw_rect(s.rect, Color("d8a02c", 0.5))
		for pile: Dictionary in main.sim.place.get("piles", []):
			if seen.has(Explore.square(arena, pile.pos)) and not Digs.is_dug(main.sim, pile):
				draw_circle(pile.pos, 0.8, Color("b08a5a"))
	for s in Errands.spots(main.sim) + (Road.spots(main.sim, p) if Errands.kind(main.sim) == "road" else ([] as Array[Dictionary])):
		if not arena.data.has("ranks") or s.has("far") or p.explored.get(arena.map_id, {}).has(Explore.square(arena, s.pos)):
			draw_circle(s.pos, 1.6 if s.has("far") else 0.9, Color(str(s.color)) if s.on or arena.data.has("way_out") or arena.map_id == "longroad" else Color("4a535e"))
	for s in arena.stairs:  # three steps
		if p.explored.get(arena.map_id, {}).has(Explore.square(arena, s.pos)) and not Stairs.unknown(main.sim, p, s):
			for i in 3:
				draw_rect(Rect2(s.pos + Vector2(-1.0, -0.9 + i * 0.7), Vector2(0.8 + i * 0.6, 0.45)), StairsView.SHUT if Stairs.shut(main.sim, p, s) else StairsView.LIGHT)
	for l in arena.landmarks:
		if p.found.has(l.key) and _known(l.pos):
			draw_circle(l.pos, 0.7, Color("6fe0ff"))
	if arena.shrine and p.shrines.has(arena.map_id) and _known(arena.shrine.pos):
		draw_circle(arena.shrine.pos, 1.1, ShrineView.RED)
		draw_circle(arena.shrine.pos, 0.6, ShrineView.FLAME)
	for e in arena.exits:
		if _known(e.pos):
			draw_circle(e.pos, 1.1 * big, Color("9d82ff"))
	for n in arena.npcs:
		if _known(n.pos):
			draw_circle(n.pos, 0.8 * big, Color(str(n.color)))
	for pile in main.sim.loot:
		if _known(pile.pos):
			draw_circle(pile.pos, 0.6 * big, Color("ffd966"))
	for a in main.sim.actors:
		if a.id != p.id and not a.is_player and a.look != "target dummy" and main.sees(a) and (a.team == 0 or main.on_screen(a) and _known(a.pos)):
			draw_circle(a.pos, 0.8 * big, Color("63d69a") if a.team == 0 else Color("ff6a4d"))
	for s in Notes.spots(main.sim):
		if not Notes.has(p, arena.map_id, s.note) and p.explored.get(arena.map_id, {}).has(Explore.square(arena, s.pos)):
			draw_rect(Rect2(s.pos - Vector2(0.6, 0.8), Vector2(1.2, 1.6)), Color("f4f0dc"))
	for a in _friends(p):  # your group: bigger than anyone else, and turned the way they face
		draw_circle(a.pos, 1.5 * big, Color.BLACK)
		draw_circle(a.pos, 1.2 * big, FRIEND if a.alive else Color("8a96a0"))
		draw_line(a.pos, a.pos + a.facing * 2.6 * big, FRIEND, 0.5 * big)
	draw_circle(p.pos, 0.9 * big, Color.WHITE)
	draw_line(p.pos, p.pos + p.facing * 2.4 * big, Color.WHITE, 0.4 * big)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if whole:
		_written.clear()
		for n in arena.npcs:
			if _known(n.pos):
				_name(n.pos, n.name, zoom, Color(str(n.color)).lightened(0.4))
		for d in arena.districts:
			if _been_in(d.rank):
				_name(d.get("at", d.rect.get_center()), "%s, %s" % [d.name, GameData.rank_names[d.rank]], zoom, Color("c8d4ff"))
		for e in arena.exits:
			if _known(e.pos):
				_name(e.pos, e.get("name", GameData.maps[e.to].name), zoom, Color("cbbcff"))
		for a in _friends(p):
			_name(a.pos, a.display_name, zoom, FRIEND)
	else:
		for a in _friends(p):
			_point(a.pos, zoom, FRIEND, false)
	# An arrow at the edge, or a ring around the spot, shows where your quests lead next.
	if _lead:
		_point(_lead.pos, zoom, Color("ffd23f"))
	for spot in Strikes.last_spots(main.sim, p):
		_point(spot, zoom, Color("ff8a5c"))
	if Remains.here(main.sim, p):
		_point(Remains.spot(p), zoom, Color("bfe6ff"))
	draw_rect(Rect2(Vector2.ZERO, size).grow(-0.5), Color("39454f"), false, 1.0)
	for letter: String in COMPASS:
		var at := size / 2.0 + (COMPASS[letter] as Vector2).rotated(TURN) * size * 0.5 - Vector2(4, -4)
		draw_string(ThemeDB.fallback_font, at.clamp(Vector2(6, 14), size - Vector2(14, 6)), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("9aa3ad"))


## Whether you may know what stands there: you have seen the spot or the one beside it, or your quest leads there. In town
## and wherever else nothing is dark, everything shows.
func _known(at: Vector2) -> bool:
	var arena := main.sim.arena
	if not arena.data.has("ranks") or _lead and (_lead.pos as Vector2).distance_to(at) < 1.0:
		return true
	var seen: Dictionary = main.player().explored.get(arena.map_id, {})
	for x in [0, -1, 1]:
		for y in [0, -1, 1]:
			var spot := at + Vector2(x, y) * Explore.SQUARE
			if maxf(absf(spot.x), absf(spot.y)) < arena.half and seen.has(Explore.square(arena, spot)):
				return true
	return false


## Whether you have seen a bit of the hall of this rank, more than a look through its gap.
func _been_in(rank: int) -> bool:
	var arena := main.sim.arena
	var seen: Dictionary = main.player().explored.get(arena.map_id, {})
	var now := [arena.map_id, main.player_id, seen.size()]
	if now != _halls_of:
		_halls_of = now
		_halls.clear()
		var wide := ceili(arena.half * 2 / Explore.SQUARE)
		for id: int in seen:
			@warning_ignore("integer_division")
			var hall := arena.hall_at((Vector2(id % wide, id / wide) + Vector2(0.5, 0.5)) * Explore.SQUARE - Vector2(arena.half, arena.half))
			_halls[hall] = int(_halls.get(hall, 0)) + 1
	return int(_halls.get(rank, 0)) >= HALL_SEEN


## Everything you have not seen, as one picture with a dot for each square. Only made again when you see more.
static func _dark(seen: Dictionary, wide: int) -> ImageTexture:
	var image := Image.create_empty(wide, wide, false, Image.FORMAT_RGBA8)
	for id in wide * wide:
		if not seen.has(id) and not _hemmed_in(seen, id, wide):
			@warning_ignore("integer_division")
			image.set_pixel(id % wide, id / wide, Color("0a0d11"))
	return ImageTexture.create_from_image(image)


## A single dark square you have walked around on at least three sides. Drawing it would only leave specks on the map.
static func _hemmed_in(seen: Dictionary, id: int, wide: int) -> bool:
	var sides := 0
	for next: int in [id - wide, id + wide] + ([id - 1] if id % wide > 0 else []) + ([id + 1] if id % wide < wide - 1 else []):
		sides += 1 if seen.has(next) else 0
	return sides >= 3


func _friends(p: SimActor) -> Array[SimActor]:
	return main.sim.actors.filter(func(a: SimActor) -> bool: return a.is_player and a.id != p.id)


## A ring around a spot, or an arrow at the edge towards it.
func _point(at: Vector2, zoom: float, color: Color, ring := true) -> void:
	var off := ((at - _centre()) * zoom).rotated(TURN)
	var edge := size / 2.0 - Vector2(12, 12)
	var over := maxf(absf(off.x) / edge.x, absf(off.y) / edge.y)
	if over <= 1.0:
		if not ring:
			return
		draw_arc(size / 2.0 + off, 7.0, 0, TAU, 24, color, 2.0)
	else:
		var way := off.normalized()
		var tip := size / 2.0 + off / over
		draw_colored_polygon(PackedVector2Array([tip + way * 8.0, tip + way.orthogonal() * 6.0 - way * 5.0, tip - way.orthogonal() * 6.0 - way * 5.0]), color)


var _written: Array[Rect2] = []  # where names stand already


func _name(at: Vector2, text: String, zoom: float, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var dot := size / 2.0 + ((at - _centre()) * zoom).rotated(TURN)
	if not Rect2(Vector2.ZERO, size).has_point(dot):
		return
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
	var spot := Vector2.ZERO
	# Above its dot, or below, or to a side: wherever nothing is written yet.
	for way: Vector2 in [Vector2(-0.5, -6), Vector2(-0.5, 16), Vector2(0, 4), Vector2(-1, 4), Vector2(-0.5, -19), Vector2(-0.5, 29), Vector2(-0.15, -13), Vector2(-0.85, 23)]:
		spot = dot + Vector2(wide.x * way.x + (8.0 if way.x == 0.0 else -8.0 if way.x == -1.0 else 0.0), way.y)
		spot.x = clampf(spot.x, 4.0, size.x - wide.x - 4.0)
		var room := Rect2(spot - Vector2(1, 11), Vector2(wide.x + 2, 13))
		if not _written.any(func(r: Rect2) -> bool: return r.intersects(room)):
			_written.append(room)
			break
	draw_string_outline(font, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color.BLACK)
	draw_string(font, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, color)
