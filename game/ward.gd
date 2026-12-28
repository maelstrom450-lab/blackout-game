class_name Ward
extends RefCounted
## The look of Lantern Ward: the station, neon over the doors, lanterns across the streets, and what people left lying about.
## Nothing here blocks or changes play.

const NEON := {"pink": Color("ff4fa0"), "cyan": Color("3fe0ff"), "amber": Color("ffb03a"), "green": Color("5dff9a"), "red": Color("ff4438"), "violet": Color("a878ff"), "white": Color("fff0d8")}


static func dress(parent: Node3D, arena: Arena) -> void:
	for r in arena.greens:
		Surface.box(parent, r, 0.0, 0.014, "grass", Color("45643f"), 1.0, 0.0, 0.2)
		_kerb(parent, r, arena)
		Scenery._shrubs(parent, r, arena)
	for r in arena.interiors:
		if r.has_point(arena.spawn):
			_station(parent, r, arena)
			continue
		var whose := TownFronts.house_at(arena, r.get_center())
		var floors: Array = TownFronts.FLOORS.get(whose, ["planks", "8a6440"])
		Surface.box(parent, r, 0.0, 0.016, floors[0], Color(str(floors[1])))
		if minf(r.size.x, r.size.y) > 4.0:
			if whose in ["reading", "stage", "cutler", "chapel"]: Surface.box(parent, Rect2(r.get_center() - r.size * 0.27, r.size * 0.54), 0.016, 0.012, "tiles", [Color("7a3038"), Color("2f5668"), Color("5a4a7a"), Color("4a6a4a")][absi(hash(r.position)) % 4] as Color, 0.45, 0.0, 0.3)
			RoomBuilder._lamp(parent, r.get_center(), Color("ffcf8a"), maxf(r.size.x, r.size.y) * 0.8, 3.2, false)
	for r in arena.buildings:
		_roof(parent, r, TownFronts.HOUSES.get(TownFronts.house_at(arena, r.get_center()), []))
	TownFronts.dress(parent, arena)
	Scenery._wall_row(parent, arena, 2.7, _face.bind(arena))
	for s: Dictionary in arena.data.get("signs", []):
		_neon(parent, arena, s)
	_lanterns(parent, arena)
	_street(parent, arena)
	# People stand on a lit ring in their own color, so each service is easy to spot.
	for n in arena.npcs:
		var torus := TorusMesh.new()
		torus.inner_radius = 0.95
		torus.outer_radius = 1.05
		RoomBuilder._glow(Scenery._mesh(parent, torus, Vector3(n.pos.x, 0.03, n.pos.y), Color(str(n.color))), Color(str(n.color)), 0.7)


static func _lit(parent: Node3D, r: Rect2, bottom: float, height: float, color: Color, energy: float) -> MeshInstance3D:
	var m := RoomBuilder.box(parent, r, bottom, height, color)
	RoomBuilder._glow(m, color, energy)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## A flat box against a wall face: along the wall, out from it.
static func _on_wall(parent: Node3D, at: Vector2, along: bool, wide: float, out: float, bottom: float, height: float, color: Color, shift := 0.0) -> MeshInstance3D:
	var more := Detail.hair(color, Vector3(wide, height, out)).x / 2.0  # see there
	wide += more
	out += more
	var r := Rect2(at + Vector2(shift - wide / 2.0, 0), Vector2(wide, out)) if along else Rect2(at + Vector2(0, shift - wide / 2.0), Vector2(out, wide))
	return RoomBuilder.box(parent, r, bottom, height, color)


# --- The station -------------------------------------------------------------------

static func _station(parent: Node3D, r: Rect2, arena: Arena) -> void:
	Surface.box(parent, r, 0.0, 0.016, "tiles", Color("7f8a8c"), 1.0, 0.0, 0.7)
	# A dark border, the tracks, and a lit line that leads to the doors.
	for edge: Rect2 in [Rect2(r.position, Vector2(0.9, r.size.y)), Rect2(r.end.x - 0.9, r.position.y, 0.9, r.size.y), Rect2(r.position.x, r.end.y - 0.9, r.size.x, 0.9)]:
		Surface.box(parent, edge, 0.016, 0.006, "tiles", Color("2e3a44"), 0.45, 0.0, 0.5)
	Subway.dress(parent, arena)
	_hall(parent, r, arena)
	var door := arena._spot([28, 18])
	for x: float in [door.x - 2.6, door.x + 2.6]:
		_lit(parent, Rect2(x - 0.05, r.position.y + 1.6, 0.1, r.size.y - 1.8), 0.016, 0.012, NEON.amber, 0.9)
	# The emblem of the ward, set in the floor: a lantern in a ring.
	var middle := arena._spot([28, 12])
	for ring: Array in [[2.5, 2.7, Color("d8a828")], [2.05, 2.12, Color("e8e0c8")]]:
		var torus := TorusMesh.new()
		torus.inner_radius = ring[0]
		torus.outer_radius = ring[1]
		var m := Scenery._mesh(parent, torus, Vector3(middle.x, 0.012, middle.y), ring[2])
		m.scale.y = 0.25
	var disc := CylinderMesh.new()
	disc.top_radius = 2.05
	disc.bottom_radius = 2.05
	disc.height = 0.01
	Scenery._mesh(parent, disc, Vector3(middle.x, 0.022, middle.y), Color("26313c"))
	var emblem := Node3D.new()
	emblem.position = Vector3(middle.x, 0.0, middle.y)
	emblem.rotation_degrees.y = 45
	parent.add_child(emblem)
	_lit(emblem, Rect2(-0.55, -0.75, 1.1, 1.5), 0.026, 0.008, Color("ffb84a"), 1.1)
	for line: Rect2 in [Rect2(-0.75, -0.95, 1.5, 0.22), Rect2(-0.75, 0.73, 1.5, 0.22), Rect2(-0.06, -0.75, 0.12, 1.5), Rect2(-0.12, -1.45, 0.24, 0.5)]:
		RoomBuilder.box(emblem, line, 0.03, 0.01, Color("26313c"))
	# A departure board over the platform. Every train is late.
	var board := Vector2(r.get_center().x + 5.0, r.position.y + 0.35)
	RoomBuilder.box(parent, Rect2(board - Vector2(2.6, 0.1), Vector2(5.2, 0.2)), 2.75, 1.25, Color("12161c"))
	for x: float in [-2.3, 2.3]:
		RoomBuilder.box(parent, Rect2(board + Vector2(x - 0.04, -0.04), Vector2(0.08, 0.08)), 0.0, 4.0, Color("2c3138"))
	_words(parent, "1  Harbor Loop      delayed\n2  Spire Express   canceled\n3  Night Mail         no news", Vector3(board.x, 3.37, board.y + 0.12), 0.0, NEON.amber, 0.0052)
	# Posters, lockers and a drinks machine on the walls you can see.
	var west := r.position + Vector2(0.02, 0)
	for i in 5:
		var at := west + Vector2(0, 11.0 + i * 3.1)
		if i % 2 == 0:
			_poster(parent, at, false, i)
		else:
			_on_wall(parent, at, false, 1.7, 0.3, 0.0, 1.3, Color("3d5666"))
			for j in 4:
				_on_wall(parent, at + Vector2(0.3, 0), false, 0.36, 0.02, 0.1, 1.1, Color("56788c"), -0.62 + j * 0.415)
				_on_wall(parent, at + Vector2(0.32, 0), false, 0.05, 0.02, 0.65, 0.12, Color("d8d8c8"), -0.5 + j * 0.415)
	_machine(parent, west + Vector2(0, 8.4), false, NEON.cyan)
	for at: Vector2 in [Vector2(0.3, 0.42), Vector2(0.7, 0.42), Vector2(0.3, 0.8), Vector2(0.72, 0.8)]:
		RoomBuilder._lamp(parent, r.position + r.size * at, Color("e8f0ff"), 13.0, 1.9, false)


static func _words(parent: Node3D, text: String, at: Vector3, turn: float, color: Color, size := 0.008) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = 72
	l.pixel_size = size
	l.outline_size = 0
	l.modulate = Color(color.r * 1.7, color.g * 1.7, color.b * 1.7)
	l.position = at
	l.rotation_degrees.y = turn
	parent.add_child(l)
	return l


## Glazed tiles, the name of the stop, a ticket booth, and turnstiles nobody pays at.
static func _hall(parent: Node3D, r: Rect2, arena: Arena) -> void:
	var d := Detail.new()
	var cream := Color("d8d0b4")
	var green := Color("2f6a5c")
	var tracks := Subway.trench(arena)
	# The wall behind the train, and the west wall: tiles, a dark foot and a green band.
	for side in 2:
		var long := tracks.size.x if side == 0 else r.size.y
		for i in int(long / 0.5):
			for j in 3:
				var tone := cream.darkened(absi(hash(Vector2i(i, j + side * 7))) % 4 * 0.045)
				if side == 0:
					d.box(Vector3(tracks.position.x + 0.25 + i * 0.5, 0.42 + j * 0.42, tracks.position.y + 0.02), Vector3(0.47, 0.39, 0.04), tone)
				else:
					d.box(Vector3(r.position.x + 0.02, 0.42 + j * 0.42, r.position.y + 0.25 + i * 0.5), Vector3(0.04, 0.39, 0.47), tone)
		for band: Array in [[0.12, 0.24, green.darkened(0.4)], [1.42, 0.1, green]]:
			if side == 0:
				d.box(Vector3(tracks.get_center().x, band[0], tracks.position.y + 0.03), Vector3(long, band[1], 0.06), band[2])
			else:
				d.box(Vector3(r.position.x + 0.03, band[0], r.get_center().y), Vector3(0.06, band[1], long), band[2])
	# The name of the stop, in a ring with a bar.
	for z: float in [5.6]:
		var at := Vector3(r.position.x + 0.08, 0.86, r.position.y + z)
		d.rod(at, 0.52, 0.05, NEON.amber.darkened(0.15), "x")
		d.rod(at + Vector3(0.02, 0, 0), 0.38, 0.05, Color("f4f0e0"), "x")
		d.box(at + Vector3(0.05, 0, 0), Vector3(0.04, 0.26, 2.3), green.darkened(0.2))
		Subway.words(parent, "LANTERN STATION", at + Vector3(0.08, 0, 0), Vector3(0, 90, 0), Color("fff4dc"), 0.0052)
	# Turnstiles at both doors. They stand in the doorway's own line, and all of them are open.
	var south_door := arena._spot([28, 18]) + Vector2(0, 0.6)
	for i in 4:
		_turnstile(d, Vector3(south_door.x - 2.7 + i * 1.8, 0, south_door.y), false)
	var east_door := arena._spot([35, 12]) + Vector2(0.4, -1.0)
	for i in 3:
		_turnstile(d, Vector3(east_door.x, 0, east_door.y - 1.8 + i * 1.8), true)
	# The ticket booth, with the blind down since spring.
	var booth := Vector3(r.position.x + 2.0, 0, r.end.y - 1.0)
	d.box(booth + Vector3(0, 0.55, 0), Vector3(3.0, 1.1, 1.6), green.darkened(0.15))
	d.box(booth + Vector3(0, 1.15, 0), Vector3(3.2, 0.1, 1.8), Color("8a5c34"))
	d.box(booth + Vector3(0, 1.65, 0), Vector3(2.8, 0.9, 1.4), Color("20303a"))
	d.lit(booth + Vector3(1.42, 1.65, 0), Vector3(0.03, 0.6, 1.0), Color("ffcf8a"), 0.8)
	for i in 6:
		d.box(booth + Vector3(1.45, 1.38 + i * 0.1, 0), Vector3(0.02, 0.05, 1.1), cream.darkened(0.25))
	d.box(booth + Vector3(0, 2.15, 0), Vector3(3.2, 0.14, 1.8), green)
	Subway.words(parent, "BACK SOON", booth + Vector3(1.48, 1.02, 0), Vector3(0, 90, 0), Color("fff4dc"), 0.0045)
	d.build(parent, true)


static func _turnstile(d: Detail, at: Vector3, turned: bool) -> void:
	var size := Vector3(0.26, 0.95, 1.0)
	d.box(at + Vector3(0, 0.48, 0), Vector3(size.z, size.y, size.x) if turned else size, Color("8a949e"))
	d.box(at + Vector3(0, 0.98, 0), Vector3(1.04, 0.05, 0.3) if turned else Vector3(0.3, 0.05, 1.04), Color("c8d0d6"))
	d.lit(at + (Vector3(-0.3, 1.02, 0) if turned else Vector3(0, 1.02, -0.3)), Vector3(0.16, 0.03, 0.16), NEON.green, 2.0)


## A standing map of the lines, with a stop lit here and there.
static func transit_map(parent: Node3D, at: Vector2, color: Color) -> void:
	for x: float in [-1.0, 0.9]:
		RoomBuilder.box(parent, Rect2(at + Vector2(x, -0.1), Vector2(0.1, 0.2)), 0.0, 2.1, Color("3a424d"))
	RoomBuilder.box(parent, Rect2(at - Vector2(0.95, 0.08), Vector2(1.9, 0.16)), 0.55, 1.5, Color("141920"))
	_lit(parent, Rect2(at + Vector2(-0.95, -0.12), Vector2(1.9, 0.24)), 2.05, 0.1, color, 1.8)
	var face := at + Vector2(0, 0.08)
	var lines := [[Color("ffb03a"), 0.85, -0.75, 1.5], [Color("3fe0ff"), 1.2, -0.75, 1.0], [Color("ff4fa0"), 1.55, -0.3, 1.05]]
	for l: Array in lines:
		_lit(parent, Rect2(face + Vector2(l[2], 0), Vector2(l[3], 0.02)), l[1], 0.05, l[0], 1.6)
		for i in 3:
			_lit(parent, Rect2(face + Vector2(l[2] + l[3] * (0.1 + i * 0.4) - 0.05, 0.01), Vector2(0.1, 0.025)), l[1] - 0.03, 0.11, Color("f4f0e4"), 1.2)
	_lit(parent, Rect2(face + Vector2(0.22, 0), Vector2(0.05, 0.02)), 0.85, 0.75, Color("5dff9a"), 1.6)


# --- Neon ----------------------------------------------------------------------------

## A sign standing on the front edge of a roof: {"at": [x, y] in tiles, "text", "color", "face": "s" or "e"}.
static func _neon(parent: Node3D, arena: Arena, s: Dictionary) -> void:
	var at := Vector2(s.at[0], s.at[1]) * Arena.CELL - Vector2(arena.half, arena.half)
	var along: bool = s.get("face", "s") == "s"
	var color: Color = NEON[s.color]
	var wide := str(s.text).length() * 0.34 + 0.7
	var back := at - (Vector2(0, 0.35) if along else Vector2(0.35, 0))
	_on_wall(parent, back, along, wide, 0.14, 1.62, 0.86, Color("15181f"))
	for x: float in [-wide * 0.35, wide * 0.35]:
		_on_wall(parent, back, along, 0.08, 0.1, 1.45, 0.25, Color("2c3138"), x)
	var tube := back + (Vector2(0, 0.14) if along else Vector2(0.14, 0))
	for y: float in [1.64, 2.42]:
		RoomBuilder._glow(_on_wall(parent, tube, along, wide - 0.1, 0.04, y, 0.05, color, 0.0), color, 2.6)
	_words(parent, s.text, Vector3(tube.x, 2.06, tube.y + 0.05) if along else Vector3(tube.x + 0.05, 2.06, tube.y), 0.0 if along else 90.0, color)
	var glow := OmniLight3D.new()
	var out := at + (Vector2(0, 1.3) if along else Vector2(1.3, 0))
	glow.position = Vector3(out.x, 1.7, out.y)
	glow.light_color = color
	glow.light_energy = 2.4
	glow.omni_range = 6.5
	parent.add_child(glow)


# --- Buildings ----------------------------------------------------------------------

static func _roof(parent: Node3D, r: Rect2, house: Array) -> void:
	Surface.box(parent, r, 0.0, 1.5, house[6] if house else "roof", Color(str(house[7])) if house else Color("3c434d"))
	for edge: Rect2 in [Rect2(r.position, Vector2(r.size.x, 0.25)), Rect2(r.position.x, r.end.y - 0.25, r.size.x, 0.25), Rect2(r.position, Vector2(0.25, r.size.y)), Rect2(r.end.x - 0.25, r.position.y, 0.25, r.size.y)]:
		RoomBuilder.box(parent, edge, 1.5, 0.16, Color(str(house[5])).darkened(0.25) if house else Color("555d69"))
	if house:
		return
	for i in clampi(int(r.get_area() / 90.0), 2, 6):
		var pick := absi(hash(r.position + Vector2(i, 7)))
		var at := r.position + Vector2(2.0 + pick % int(r.size.x - 4.0), 2.0 + (pick / 97) % int(r.size.y - 4.0))
		match pick % 4:
			0:  # a cooling unit with a fan
				RoomBuilder.box(parent, Rect2(at - Vector2(0.8, 0.6), Vector2(1.6, 1.2)), 1.5, 0.7, Color("7a838e"))
				var fan := CylinderMesh.new()
				fan.top_radius = 0.42
				fan.bottom_radius = 0.42
				fan.height = 0.05
				Scenery._mesh(parent, fan, Vector3(at.x, 2.22, at.y), Color("20252c"))
			1:  # a skylight
				RoomBuilder.box(parent, Rect2(at - Vector2(1.0, 0.7), Vector2(2.0, 1.4)), 1.5, 0.22, Color("2c333c"))
				_lit(parent, Rect2(at - Vector2(0.85, 0.55), Vector2(1.7, 1.1)), 1.7, 0.05, Color("7fd0d8") if pick % 8 < 4 else Color("ffc670"), 0.5)
			2:  # an aerial with a red light
				RoomBuilder.box(parent, Rect2(at - Vector2(0.3, 0.3), Vector2(0.6, 0.6)), 1.5, 0.3, Color("4a525d"))
				RoomBuilder.box(parent, Rect2(at - Vector2(0.03, 0.03), Vector2(0.06, 0.06)), 1.8, 1.7, Color("8a929c"))
				for y: float in [2.6, 3.0]:
					RoomBuilder.box(parent, Rect2(at - Vector2(0.4, 0.02), Vector2(0.8, 0.04)), y, 0.04, Color("8a929c"))
				_lit(parent, Rect2(at - Vector2(0.07, 0.07), Vector2(0.14, 0.14)), 3.5, 0.14, NEON.red, 3.0)
			3:  # a duct
				RoomBuilder.box(parent, Rect2(at - Vector2(1.6, 0.25), Vector2(3.2, 0.5)), 1.5, 0.45, Color("68717c"))
				RoomBuilder.box(parent, Rect2(at + Vector2(1.1, -0.3), Vector2(0.6, 0.6)), 1.5, 0.95, Color("77808b"))


## What hangs on a wall face you can see: mostly windows, now and then something else.
static func _face(parent: Node3D, at: Vector2, along: bool, height: float, arena: Arena) -> void:
	if arena.interiors.any(func(r: Rect2) -> bool: return r.grow(0.5).has_point(at)):  # furnished for whoever works there
		return
	var pick := absi(hash(at * 3.0))
	match pick % 9:
		0:
			_machine(parent, at, along, [NEON.cyan, NEON.pink, NEON.green][pick / 9 % 3] as Color)
		1, 2:
			_poster(parent, at, along, pick / 9)
		3:  # a cooling box, dripping
			_on_wall(parent, at, along, 0.95, 0.34, 0.75, 0.55, Color("8a929a"))
			for i in 4:
				_on_wall(parent, at + (Vector2(0, 0.34) if along else Vector2(0.34, 0)), along, 0.75, 0.015, 0.83 + i * 0.11, 0.04, Color("3a4048"))
		4:  # pipes down to the drain
			for x: float in [-0.16, 0.1]:
				_on_wall(parent, at, along, 0.1, 0.12, 0.0, 1.5, Color("6d5a48") if x < 0 else Color("4f6468"), x)
		5:  # a bin and what missed it
			_on_wall(parent, at, along, 0.7, 0.42, 0.0, 0.75, Color("3c5a4a"))
			_on_wall(parent, at, along, 0.78, 0.48, 0.75, 0.08, Color("2a3f34"))
		_:
			Scenery._window(parent, at, along, height)


static func _poster(parent: Node3D, at: Vector2, along: bool, pick: int) -> void:
	var ink := [Color("d8483c"), Color("3f78c8"), Color("d8a828"), Color("4a9a6a"), Color("b04a9a")][pick % 5] as Color
	_on_wall(parent, at, along, 0.72, 0.03, 0.35, 0.95, Color("d8d0b8"))
	var front := at + (Vector2(0, 0.03) if along else Vector2(0.03, 0))
	_on_wall(parent, front, along, 0.62, 0.012, 0.72, 0.5, ink)
	_on_wall(parent, front + (Vector2(0, 0.012) if along else Vector2(0.012, 0)), along, 0.26, 0.01, 0.82, 0.28, ink.lightened(0.55))
	for y: float in [0.44, 0.55]:
		_on_wall(parent, front, along, 0.5, 0.012, y, 0.05, Color("3a3a40"))


## Sells drinks to nobody, and hums.
static func _machine(parent: Node3D, at: Vector2, along: bool, color: Color) -> void:
	_on_wall(parent, at, along, 0.95, 0.42, 0.0, 1.4, Color("2a2f38"))
	var front := at + (Vector2(0, 0.42) if along else Vector2(0.42, 0))
	RoomBuilder._glow(_on_wall(parent, front, along, 0.6, 0.02, 0.5, 0.75, color.lightened(0.35), -0.1), color, 1.5)
	for i in 3:
		_on_wall(parent, front + (Vector2(0, 0.02) if along else Vector2(0.02, 0)), along, 0.6, 0.012, 0.72 + i * 0.2, 0.03, Color("1c2026"), -0.1)
	_on_wall(parent, front, along, 0.5, 0.02, 0.15, 0.18, Color("101318"), -0.1)
	var glow := OmniLight3D.new()
	var out := front + (Vector2(0, 0.6) if along else Vector2(0.6, 0))
	glow.position = Vector3(out.x, 0.9, out.y)
	glow.light_color = color
	glow.light_energy = 0.9
	glow.omni_range = 3.0
	parent.add_child(glow)


# --- Streets ---------------------------------------------------------------------------

static func _kerb(parent: Node3D, r: Rect2, arena: Arena) -> void:
	for edge: Rect2 in [Rect2(r.position, Vector2(r.size.x, 0.14)), Rect2(r.position.x, r.end.y - 0.14, r.size.x, 0.14), Rect2(r.position, Vector2(0.14, r.size.y)), Rect2(r.end.x - 0.14, r.position.y, 0.14, r.size.y)]:
		if arena.is_open(arena.cell(edge.get_center())):
			RoomBuilder.box(parent, edge, 0.0, 0.065, Color("777d80"))


## Dark moving water, with a stone edge only where it meets the ground.
static func canal(parent: Node3D, r: Rect2, arena: Arena) -> void:
	Surface.box(parent, r, 0.0, 0.01, "water", Color("1f5f86"), 1.0, 0.0, 0.0)
	for i in int(r.size.x / Arena.CELL):
		for side: float in [r.position.y, r.end.y]:
			var at := Vector2(r.position.x + (i + 0.5) * Arena.CELL, side + (-1.0 if side == r.position.y else 1.0))
			if not Arena.inside(arena.pits, at):
				Surface.box(parent, Rect2(at.x - 1.0, side - 0.2, 2.0, 0.4), 0.0, 0.32, "concrete", Color("8a9096"))
	for i in int(r.size.y / Arena.CELL):
		for side: float in [r.position.x, r.end.x]:
			var at := Vector2(side + (-1.0 if side == r.position.x else 1.0), r.position.y + (i + 0.5) * Arena.CELL)
			if not Arena.inside(arena.pits, at):
				Surface.box(parent, Rect2(side - 0.2, at.y - 1.0, 0.4, 2.0), 0.0, 0.32, "concrete", Color("8a9096"))


## Paper lanterns on wires over the streets. They light the ward, and give it its name.
static func _lanterns(parent: Node3D, arena: Arena) -> void:
	var rows: Array = GameData.plans[arena.map_id].rows
	for y in range(3, rows.size(), 6):
		for x in range(3, str(rows[y]).length(), 8):
			for near: Vector2i in [Vector2i(x, y), Vector2i(x + 1, y), Vector2i(x, y + 1), Vector2i(x + 2, y), Vector2i(x, y + 2)]:
				if near.y < rows.size() and near.x < str(rows[near.y]).length() and rows[near.y][near.x] == ",":
					var at := arena._spot([near.x, near.y])
					var tone := Color("ff9a4a") if (x + y) % 3 else Color("ff6a5a")
					RoomBuilder._lamp(parent, at, tone.lightened(0.25), 11.5, 3.6, false)
					_lantern(parent, at, 3.5, tone)
					_lantern(parent, at + Vector2(1.5, 0.0), 3.75, tone.lightened(0.15))
					_lantern(parent, at - Vector2(1.5, 0.0), 3.75, tone.lightened(0.15))
					RoomBuilder.box(parent, Rect2(at - Vector2(3.0, 0.012), Vector2(6.0, 0.024)), 4.1, 0.024, Color("0c0e12"))
					break


static func _lantern(parent: Node3D, at: Vector2, height: float, color: Color) -> void:
	var ball := SphereMesh.new()
	ball.radius = 0.24
	ball.height = 0.42
	ball.radial_segments = 12
	ball.rings = 6
	var m := Scenery._mesh(parent, ball, Vector3(at.x, height, at.y), color)
	RoomBuilder._glow(m, color, 2.0)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for y: float in [-0.22, 0.2]:
		RoomBuilder.box(parent, Rect2(at - Vector2(0.09, 0.09), Vector2(0.18, 0.18)), height + y, 0.05, Color("2a1c18"))
	RoomBuilder.box(parent, Rect2(at - Vector2(0.01, 0.01), Vector2(0.02, 0.02)), height + 0.24, 4.1 - height - 0.24, Color("0c0e12"))


## Drain covers, litter and painted arrows on the paving.
static func _street(parent: Node3D, arena: Arena) -> void:
	var rows: Array = GameData.plans[arena.map_id].rows
	for y in rows.size():
		for x in str(rows[y]).length():
			if rows[y][x] != ",":
				continue
			var pick := absi(hash(Vector2i(x * 7, y * 13)))
			var at := arena._spot([x, y]) + Vector2((pick % 10) * 0.1 - 0.5, (pick / 10 % 10) * 0.1 - 0.5)
			if pick % 61 == 0:
				var lid := CylinderMesh.new()
				lid.top_radius = 0.5
				lid.bottom_radius = 0.5
				lid.height = 0.02
				Scenery._mesh(parent, lid, Vector3(at.x, 0.01, at.y), Color("2c3036"))
				for i in 3:
					RoomBuilder.box(parent, Rect2(at + Vector2(-0.32, -0.2 + i * 0.18), Vector2(0.64, 0.05)), 0.02, 0.008, Color("14171b"))
			elif pick % 23 == 0:
				var paper := RoomBuilder.box(parent, Rect2(-0.14, -0.1, 0.28, 0.2), 0.0, 0.012, [Color("c8c4b8"), Color("8a9a5a"), Color("a86a4a")][pick / 23 % 3] as Color)
				paper.position = Vector3(at.x, 0.012, at.y)
				paper.rotation.y = pick % 7