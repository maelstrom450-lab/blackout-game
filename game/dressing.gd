class_name Dressing
extends RefCounted
## What every area gets on top of its own look: worn floors, wall caps, lit fittings, litter and rugs.
## The choices are in the "surface" of each map in maps.json. Nothing here blocks or changes play.

const PIECES := {
	"paper": [Vector3(0.28, 0.012, 0.2), 0.012],
	"rubble": [Vector3(0.17, 0.11, 0.14), 0.05],
	"scrap": [Vector3(0.34, 0.03, 0.07), 0.02],
	"leaves": [Vector3(0.13, 0.01, 0.08), 0.012],
	"bones": [Vector3(0.3, 0.05, 0.06), 0.03],
	"petals": [Vector3(0.1, 0.012, 0.1), 0.012],
}


static func dress(parent: Node3D, arena: Arena) -> void:
	Detail.dress(parent, arena)
	Themes.dress(parent, arena)
	var looks: Dictionary = arena.data.get("surface", {})
	for l: Array in looks.get("litter", []):
		_litter(parent, arena, l[0], Color(str(l[1])), int(l[2]))
	if looks.has("rug"):
		for s in arena.spawns:
			_rug(parent, arena, s.pos, Color(str(looks.rug)))
	if looks.has("lamps"):
		_fittings(parent, arena, looks.lamps, float(looks.get("lamp_power", 1.6)))
	match str(arena.data.get("look", "")):
		"reactor":
			for r in arena.tall:
				Scenery._wall_pipes(parent, r, arena.half)
			Scenery._wall_row(parent, arena, 4.4, _gauge)
		"training":
			_drill_ground(parent, arena)
		"docks":
			Scenery._wall_row(parent, arena, 3.2, _container)
		"vault":
			Scenery._wall_row(parent, arena, 2.1, _boxes)
		"spire":
			Scenery._wall_row(parent, arena, 2.9, _rack)
		"threshold":
			Scenery._wall_row(parent, arena, 5.2, _pillar)
		"hush":
			Scenery._wall_row(parent, arena, 1.35, _padding)
		"house":
			Scenery._wall_row(parent, arena, 2.6, _portrait)
		"bottom":
			Scenery._wall_row(parent, arena, 3.7, _switch)


## Low cover in the areas without hand-made furniture. False when there is none.
static func low(parent: Node3D, r: Rect2, look: String, color: Color) -> bool:
	match look:
		"docks", "shaft":
			Surface.box(parent, r.grow(-0.12), 0.0, 0.88, "panels", color.lightened(0.1), 0.5)
			RoomBuilder.box(parent, r.grow(-0.04), 0.88, 0.1, color.darkened(0.3))
			for i in int(r.size.x / 0.5):
				if i % 2 == 0:  # a warning stripe along the front
					RoomBuilder.box(parent, Rect2(r.position.x + 0.15 + i * 0.5, r.end.y - 0.12, 0.3, 0.02), 0.62, 0.16, Color("d8a828"))
		"vault", "threshold":
			Surface.box(parent, r.grow(-0.2), 0.0, 0.8, "concrete", color.lightened(0.12), 0.5)
			Surface.box(parent, r.grow(-0.06), 0.8, 0.16, "concrete", color.lightened(0.28), 0.5)
		"spire":
			Surface.box(parent, r.grow(-0.15), 0.0, 0.8, "panels", color.darkened(0.2), 0.5)
			RoomBuilder.box(parent, r.grow(-0.05), 0.8, 0.12, color.lightened(0.1))
			for i in int(r.size.x / 1.0):
				RoomBuilder._glow(RoomBuilder.box(parent, Rect2(r.position.x + 0.3 + i, r.end.y - 0.15, 0.45, 0.02), 0.35, 0.28, Color("20303a")), Color("ff6f7f") if absi(hash(r.position + Vector2(i, 0))) % 4 else Color("6fe0ff"), 0.7)
		"house":
			Surface.box(parent, r.grow(-0.3), 0.0, 0.72, "planks", Color("5a3a2c"), 0.6)
			Surface.box(parent, r.grow(-0.12), 0.72, 0.12, "planks", Color("7d5238"), 0.6)
		_:
			return false
	return true


## Painted rings under floodlights, for a place where people come to hit each other on purpose.
static func _drill_ground(parent: Node3D, arena: Arena) -> void:
	for at: Vector2 in [Vector2(-10, 1.5), Vector2(2.5, 1), Vector2(-9, -14), Vector2(10, -5), Vector2(9, 13)]:
		for ring: Array in [[2.9, 3.05], [1.0, 1.08]]:
			var torus := TorusMesh.new()
			torus.inner_radius = ring[0]
			torus.outer_radius = ring[1]
			torus.rings = 48
			var line := Scenery._mesh(parent, torus, Vector3(at.x, 0.0, at.y), Color("c8a24a"))
			line.scale.y = 0.25
			line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		RoomBuilder._lamp(parent, at, Color("ffe2b8"), 9.0, 2.2, false)
	var h := arena.half
	for i in 9:  # banners of light along the back walls
		var along := -h + 3.0 + i * 4.4
		var color := Color("ff4fa0") if i % 3 == 1 else Color("4fd8ff")
		RoomBuilder._glow(RoomBuilder.box(parent, Rect2(along, -h, 2.4, 0.05), 2.1, 0.1, color), color, 1.8)
		RoomBuilder._glow(RoomBuilder.box(parent, Rect2(-h, along, 0.05, 2.4), 2.1, 0.1, color), color, 1.8)


# --- For every area -------------------------------------------------------------------

## The lit top edge of a wall, so its outline reads against the floor.
static func cap(parent: Node3D, r: Rect2, height: float, color: Color) -> void:
	var m := RoomBuilder.box(parent, r.grow(0.05), height, 0.07 + Detail.hair(color, Vector3(r.size.x, 0, r.size.y)).x / 2.0, color)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A long fitting high on a wall, about every 11 m, each with a small light. Kept away from anything you can use.
static func _fittings(parent: Node3D, arena: Arena, colors: Array, power: float) -> void:
	var taken: Array[Vector2] = []
	for list: Array in [arena.exits, arena.switches, arena.relays, arena.caches, arena.landmarks, arena.gates, arena.npcs]:
		for thing: Dictionary in list:
			taken.append(thing.pos)
	var fixed := taken.size()
	Scenery._wall_row(parent, arena, 2.0, func(node: Node3D, at: Vector2, along: bool, _height: float) -> void:
		for i in taken.size():
			if taken[i].distance_to(at) < (2.5 if i < fixed else 11.0):
				return
		if taken.size() - fixed >= (48 if arena.districts else 28):
			return
		taken.append(at)
		var own := colors
		for d in arena.districts:
			if d.lamps and d.rect.has_point(at):
				own = d.lamps
		var color := Color(str(own[(taken.size() - fixed) % own.size()]))
		Ward._on_wall(node, at, along, 1.3, 0.1, 1.22, 0.16, Color("1c2026"))
		var tube := Ward._on_wall(node, at + (Vector2(0, 0.1) if along else Vector2(0.1, 0)), along, 1.1, 0.05, 1.26, 0.08, color)
		RoomBuilder._glow(tube, color, 2.2)
		tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if power > 0.0:
			var glow := OmniLight3D.new()
			var out := at + (Vector2(0, 0.9) if along else Vector2(0.9, 0))
			glow.position = Vector3(out.x, 1.6, out.y)
			glow.light_color = color
			glow.light_energy = power
			glow.omni_range = 6.5
			node.add_child(glow))


## Small things on the floor, drawn all at once. One for about every so many open tiles, mostly along the walls.
static func _litter(parent: Node3D, arena: Arena, kind: String, color: Color, every: int) -> void:
	var spots: Array[Transform3D] = []
	var side := int(arena.half * 2.0 / Arena.CELL)
	for y in side:
		for x in side:
			var pick := absi(hash("%s %d %d" % [kind, x, y]))
			var at := Vector2(x + 0.5, y + 0.5) * Arena.CELL - Vector2(arena.half, arena.half)
			if not arena.is_open(arena.cell(at)):
				continue
			var by_wall := not arena.is_open(arena.cell(at + Vector2(0, -2))) or not arena.is_open(arena.cell(at + Vector2(-2, 0)))
			if pick % (maxi(every / 2, 1) if by_wall else every * 2):
				continue
			for i in 1 + pick / 7 % 3:
				var more := absi(hash(pick + i * 31))
				var spot := at + Vector2(more % 17, more / 17 % 17) * 0.1 - Vector2(0.8, 0.8)
				var turn := Basis(Vector3.UP, more % 63 * 0.1).scaled(Vector3.ONE * (0.7 + more % 5 * 0.15))
				spots.append(Transform3D(turn, Vector3(spot.x, PIECES[kind][1], spot.y)))
	Scenery._scatter(parent, spots, PIECES[kind][0], color)


static func _rug(parent: Node3D, arena: Arena, at: Vector2, color: Color) -> void:
	for x: float in [-2.6, 0.0, 2.6]:
		for y: float in [-1.7, 0.0, 1.7]:
			if not arena.is_open(arena.cell(at + Vector2(x, y))):
				return
	RoomBuilder.box(parent, Rect2(at - Vector2(2.6, 1.7), Vector2(5.2, 3.4)), 0.0, 0.022, color.lightened(0.25))
	Surface.box(parent, Rect2(at - Vector2(2.4, 1.5), Vector2(4.8, 3.0)), 0.022, 0.006, "tiles", color, 0.4, 0.0, 0.4)


# --- One for each of the bigger areas ----------------------------------------------------

## A round gauge over a hazard plate.
static func _gauge(parent: Node3D, at: Vector2, along: bool, _height: float) -> void:
	var pick := absi(hash(at))
	if pick % 3 == 0:
		for i in 4:
			Ward._on_wall(parent, at, along, 0.2, 0.04, 0.15, 0.45, Color("d8a828") if i % 2 else Color("22261f"), -0.3 + i * 0.2)
		return
	Ward._on_wall(parent, at, along, 0.9, 0.3, 0.0, 0.95, Color("4d5a48"))
	var face := Ward._on_wall(parent, at + (Vector2(0, 0.3) if along else Vector2(0.3, 0)), along, 0.5, 0.02, 0.5, 0.3, Color("203018"))
	RoomBuilder._glow(face, Color("b8ff70"), 0.8)


## The end of a freight container, with its ribs and lock bars.
static func _container(parent: Node3D, at: Vector2, along: bool, _height: float) -> void:
	var pick := absi(hash(at))
	if pick % 3 == 0:
		return
	var paint := [Color("9a4a30"), Color("2f6478"), Color("a88434"), Color("56616c")][pick / 3 % 4] as Color
	Ward._on_wall(parent, at, along, 2.3, 0.16, 0.05, 1.3, paint)
	for i in 6:
		Ward._on_wall(parent, at, along, 0.12, 0.21, 0.1, 1.2, paint.darkened(0.22), -1.0 + i * 0.4)
	for x: float in [-0.12, 0.12]:
		Ward._on_wall(parent, at, along, 0.05, 0.26, 0.1, 1.2, Color("c8ccd0"), x)


## Small numbered doors. One stands open.
static func _boxes(parent: Node3D, at: Vector2, along: bool, _height: float) -> void:
	var pick := absi(hash(at))
	if pick % 5 == 0:
		return
	Ward._on_wall(parent, at, along, 1.7, 0.06, 0.15, 1.2, Color("2c2634"))
	var front := at + (Vector2(0, 0.06) if along else Vector2(0.06, 0))
	for i in 4:
		for j in 3:
			var open := (pick >> (i + j * 4)) % 11 == 0
			Ward._on_wall(parent, front, along, 0.36, 0.013 if open else 0.047, 0.2 + j * 0.38, 0.33, Color("120e18") if open else Color("a08c5c").darkened((pick >> i) % 3 * 0.1), -0.6 + i * 0.4)


## Machines that still listen, with blinking rows.
static func _rack(parent: Node3D, at: Vector2, along: bool, _height: float) -> void:
	var pick := absi(hash(at))
	if pick % 4 == 0:
		return
	Ward._on_wall(parent, at, along, 1.3, 0.34, 0.0, 1.35, Color("241c22"))
	var front := at + (Vector2(0, 0.34) if along else Vector2(0.34, 0))
	for j in 4:
		Ward._on_wall(parent, front, along, 1.15, 0.015, 0.16 + j * 0.3, 0.2, Color("3a2c34"))
		var color := Color("ff5a6c") if (pick >> j) % 3 else Color("ffc24a")
		RoomBuilder._glow(Ward._on_wall(parent, front, along, 0.14 + (pick >> j) % 4 * 0.12, 0.03, 0.24 + j * 0.3, 0.05, color, -0.3), color, 1.8)


## A square column with a lit seam.
static func _pillar(parent: Node3D, at: Vector2, along: bool, _height: float) -> void:
	Surface.box(parent, Rect2(at - Vector2(0.45, 0), Vector2(0.9, 0.4)) if along else Rect2(at - Vector2(0, 0.45), Vector2(0.4, 0.9)), 0.0, 1.75, "concrete", Color("8a8880"), 0.5)
	RoomBuilder._glow(Ward._on_wall(parent, at + (Vector2(0, 0.4) if along else Vector2(0.4, 0)), along, 0.08, 0.02, 0.2, 1.3, Color("fff0d0")), Color("ffe2a8"), 1.2)


## Quilted sound padding, torn in places.
static func _padding(parent: Node3D, at: Vector2, along: bool, _height: float) -> void:
	var pick := absi(hash(at))
	for j in 2:
		if (pick >> j) % 6:
			Ward._on_wall(parent, at, along, 1.2, 0.12, 0.12 + j * 0.62, 0.56, Color("5c5c74").darkened((pick >> j) % 3 * 0.08))
			Ward._on_wall(parent, at + (Vector2(0, 0.12) if along else Vector2(0.12, 0)), along, 0.08, 0.02, 0.36 + j * 0.62, 0.08, Color("2a2a38"))


## Someone in a gilt frame. The face is missing.
static func _portrait(parent: Node3D, at: Vector2, along: bool, _height: float) -> void:
	var pick := absi(hash(at))
	Ward._on_wall(parent, at, along, 2.55, 0.05, 0.0, 0.42, Color("4a2c30"))  # panelling
	if pick % 3 == 0:
		return
	Ward._on_wall(parent, at, along, 0.8, 0.06, 0.5, 0.85, Color("b8903c"))
	var front := at + (Vector2(0, 0.06) if along else Vector2(0.06, 0))
	Ward._on_wall(parent, front, along, 0.62, 0.012, 0.58, 0.69, Color("2a2030"))
	Ward._on_wall(parent, front + (Vector2(0, 0.012) if along else Vector2(0.012, 0)), along, 0.42, 0.01, 0.58, 0.26, [Color("6a3a48"), Color("3a4a6a"), Color("4a5a3a")][pick % 3] as Color)
	Ward._on_wall(parent, front + (Vector2(0, 0.012) if along else Vector2(0.012, 0)), along, 0.2, 0.01, 0.86, 0.25, Color("d8c8b8"))


## Light switches, all off, and the wires that once went somewhere.
static func _switch(parent: Node3D, at: Vector2, along: bool, _height: float) -> void:
	var pick := absi(hash(at))
	Ward._on_wall(parent, at, along, 0.04, 0.04, 0.0, 1.5, Color("16181c"), 0.05)
	if pick % 2:
		Ward._on_wall(parent, at, along, 0.3, 0.06, 0.72, 0.4, Color("d8d8d0"))
		Ward._on_wall(parent, at + (Vector2(0, 0.06) if along else Vector2(0.06, 0)), along, 0.09, 0.05, 0.8, 0.12, Color("8a8a84"))