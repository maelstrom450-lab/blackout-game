class_name HallsView
extends Node3D
## Rooms with an outline of their own: the laundrette with a drum as big as a house, and the auction with its car park.
## Walls stand high behind you and low in front. Every hall has a floor and furniture of its own.

## Hall: [floor, color, tile size, how wet]
const FLOORS := {
	"shop": ["tiles", Color("8fb0b8"), 0.8, 0.6], "dryers": ["tiles", Color("7ea2ae"), 0.8, 0.7], "cards": ["planks", Color("6a4a3c"), 0.9, 0.3], "counting": ["planks", Color("5a5244"), 0.9, 0.2],
	"loft": ["planks", Color("a89878"), 1.0, 0.0], "drum": ["plate", Color("8fa4ac"), 1.2, 0.8], "way": ["tiles", Color("6c7c84"), 0.8, 0.3], "alley": ["paving", Color("4c565c"), 1.1, 0.9],
	"arcade": ["plate", Color("4a3a6a"), 1.0, 0.7], "press": ["tiles", Color("7a929a"), 0.8, 0.5], "boilers": ["concrete", Color("5a5048"), 1.0, 0.4], "dock": ["concrete", Color("5a646a"), 1.6, 0.6],
	"auction": ["planks", Color("7c3a48"), 1.0, 0.4], "stage": ["planks", Color("b08a5a"), 0.8, 0.5], "kitchen": ["tiles", Color("a8a49a"), 0.7, 0.6], "store": ["concrete", Color("6a6068"), 1.0, 0.2],
	"coats": ["planks", Color("5c3a40"), 1.0, 0.3], "deck": ["concrete", Color("62686e"), 1.6, 0.8]}
const WALLS := {"spincycle": ["tiles", Color("b8ccd0"), Color("48686f"), Color("6fe8ff")], "sealedlot": ["panels", Color("6a3a4a"), Color("a8844c"), Color("ffc070")]}
const LAMPS := {"shop": Color("d0f4ff"), "dryers": Color("c0ecff"), "cards": Color("ffb060"), "counting": Color("b8ff9a"), "loft": Color("fff0d0"), "drum": Color("90e8ff"),
	"arcade": Color("e07aff"), "press": Color("e8f4ff"), "boilers": Color("ff9a5a"), "dock": Color("ffd8a0"), "alley": Color("9ab8d8"),
	"auction": Color("ffc090"), "stage": Color("fff0c8"), "kitchen": Color("e8f0ff"), "store": Color("ffc880"), "coats": Color("ffb890"), "deck": Color("b8d0ff")}
## Over every doorway of the laundrette: where it leads. The job names the rooms, so you have to be able to tell them apart from outside.
const DOORS := [[145, 440, "ARCADE", "e07aff"], [237, 515, "DRYERS", "c0ecff"], [397, 515, "PRESS ROOM", "e8f4ff"], [515, 428, "CARD ROOM", "ffb060"], [212, 325, "STAFF ONLY", "ff9a5a"], [398, 325, "CARD ROOM", "ffb060"], [592, 310, "COUNTING ROOM", "9cff8a"],
	[470, 213, "DRYING LOFT", "fff0d0"], [850, 243, "LOADING DOCK", "ffd8a0"], [772, 310, "LOADING DOCK", "ffd8a0"], [602, 510, "BACK ALLEY", "a8c4d0"], [803, 510, "THE BIG DRUM", "90e8ff"], [890, 362, "THE BIG DRUM", "90e8ff"]]
const CARS: Array[Color] = [Color("8a3434"), Color("34587e"), Color("8a7836"), Color("3a7050"), Color("5a3a6a"), Color("d8d4c8"), Color("2a2c34"), Color("b86a34"), Color("7a8c98")]
const CLOTHS: Array[Color] = [Color("e8f0f0"), Color("6fb8d0"), Color("d87a6a"), Color("e0c878"), Color("8ab090")]

var main: GameMain
var _arena: Arena
var _drum := Node3D.new()
var _speed := 0.5


static func ground(parent: Node3D, arena: Arena) -> void:
	var under := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * (arena.half * 2.0 + 140.0)
	under.mesh = plane
	under.position.y = -0.9
	under.material_override = Surface.make("concrete", Color("121418"), 2.4, 0.0, 1.0)
	parent.add_child(under)
	var d := Detail.new()
	var tops := {}
	for i in arena.land.pieces.size():
		var p: Dictionary = arena.land.pieces[i]
		if p.kind == "rock":
			continue
		var f: Array = FLOORS[p.hall]
		# Two floors at one height flicker where they meet, so each lies a little over whatever it crosses.
		var top := 0.03 if p.kind in ["drum", "stage"] else 0.0 if p.kind in ["room", "deck"] else 0.015
		for k in i:
			if tops.has(k) and absf(tops[k] - top) < 0.008 and Geometry2D.intersect_polygons(arena.land.pieces[k].shape, p.shape):
				top = tops[k] + 0.012
		tops[i] = top
		CoastView.slab(parent, p, [f[0], f[1], f[2], top, 0.0], -0.9)
		if LAMPS.has(p.hall) and p.kind != "ramp":
			var c := (p.box as Rect2).get_center()
			RoomBuilder._lamp(parent, c, LAMPS[p.hall], maxf((p.box as Rect2).size.x, (p.box as Rect2).size.y) * 0.62 + 5.0, 3.0, false)
	_walls(parent, arena)
	_along_walls(d, arena)
	for i in arena.land.solids.size():
		_solid(d, arena, arena.land.solids[i], i)
	if arena.map_id == "sealedlot":
		_auction(parent, d, arena)
	else:
		_laundry(parent, d, arena)
	d.build(parent, true)


# --- Walls -----------------------------------------------------------------------------

static func high(out: Vector2) -> float:
	return lerpf(2.1, 0.28, smoothstep(-0.4, 0.25, (out.x + out.y) / 1.414))


static func _walls(parent: Node3D, arena: Arena) -> void:
	var look: Array = WALLS[arena.map_id]
	var side := RoadView._strips()
	var top := RoadView._strips()
	for r: Array in CaveView.rims(arena):
		var ends: Array = []
		for k in 2:
			var at: Vector2 = r[k]
			var out: Vector2 = r[k + 2]
			var thick := 0.15
			while thick < 0.5 and not arena.land.on(at + out * (thick * 2.0 + 0.2)):
				thick += 0.1
			var y := high((r[2] + r[3]).normalized())
			ends.append([CoastView._v(at, -0.1), CoastView._v(at, y), CoastView._v(at + out * thick, y), CoastView._v(at + out * thick, -0.9)])
		var way: Vector2 = (r[2] + r[3]).normalized()
		CaveView.quad(side, ends[0][0], ends[1][0], ends[1][1], ends[0][1], Vector3(-way.x, 0, -way.y))
		CaveView.quad(top, ends[0][1], ends[1][1], ends[1][2], ends[0][2], Vector3.UP)
		CaveView.quad(side, ends[0][2], ends[1][2], ends[1][3], ends[0][3], Vector3(way.x, 0, way.y))
	RoadView._lay(parent, side, Surface.make(look[0], look[1], 0.9, 0.2, 0.4)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	RoadView._lay(parent, top, Surface.make("plate", look[2], 1.0, 0.2, 0.3)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Furniture along the walls you look at. It stands so close to them that nobody walks there.
static func _along_walls(d: Detail, arena: Arena) -> void:
	var trim: Color = WALLS[arena.map_id][3]
	var n := 0
	for r: Array in CaveView.rims(arena):
		var out: Vector2 = (r[2] + r[3]).normalized()
		if out.x + out.y > -0.6:
			continue
		var a: Vector2 = r[0]
		var b: Vector2 = r[1]
		var way := (b - a).normalized()
		var turn := CoastView._turn(way)
		var hall := _hall_at(arena, (a + b) / 2.0 - out * 0.3)
		d.lit(CoastView._v((a + b) / 2.0 - out * 0.03, 1.98), Vector3(a.distance_to(b), 0.05, 0.05), trim, 1.3, turn)
		if a.distance_to(b) < 1.7:
			continue
		for spot in CoastView._along(PackedVector2Array([a, b]), 1.7, 0.95):
			var at: Vector2 = spot.at - out * 0.22
			var face := Vector2(-out.x, -out.y)
			n += 1
			if spot.at.distance_to(b) < 0.7 or spot.at.distance_to((arena.shrine.get("door", Vector2.INF) as Vector2)) < 4.0:
				continue
			match hall:
				"shop", "dryers":  # machines in a row, each with its own load going round
					d.box(CoastView._v(at, 0.62), Vector3(1.45, 1.24, 0.5), Color("dfe8ea"), turn).box(CoastView._v(at, 1.3), Vector3(1.45, 0.14, 0.44), Color("5a7680"), turn)
					var ring := at + face * 0.26
					for k in 8:
						var o := TAU * k / 8.0
						d.box(CoastView._v(ring + way * cos(o) * 0.36, 0.6 + sin(o) * 0.36), Vector3(0.18, 0.18, 0.06), Color("8898a0"), turn)
					d.lit(CoastView._v(ring, 0.6), Vector3(0.46, 0.46, 0.03), CLOTHS[n % CLOTHS.size()].darkened(0.15), 0.7, turn).lit(CoastView._v(at + face * 0.24 + way * 0.5, 1.3), Vector3(0.12, 0.07, 0.03), Color("7dff9a") if n % 3 else Color("ff6a5a"), 2.0, turn)
				"arcade":
					var put := func(x: float, y: float, z: float, part: Vector3, color: Color) -> void: d.box(CoastView._v(at, y) + Vector3(x, 0, z).rotated(Vector3.UP, turn), part, color, turn)
					var glow := func(x: float, y: float, z: float, part: Vector3, color: Color, power: float) -> void: d.lit(CoastView._v(at, y) + Vector3(x, 0, z).rotated(Vector3.UP, turn), part, color, power, turn)
					_cabinet(put, glow, 0.0, n)
				"cards", "counting":
					d.box(CoastView._v(at, 0.8), Vector3(1.5, 1.6, 0.36), Color("4a382c"), turn)
					for k in 3:
						for j in 4:  # bottles in one, bundles of notes in the other
							var spot2 := at + face * 0.2 + way * (-0.5 + j * 0.33)
							if hall == "cards":
								d.rod(CoastView._v(spot2, 0.52 + k * 0.45), 0.055, 0.28, [Color("4a8a5a"), Color("b8793a"), Color("7a3440")][(n + j + k) % 3])
							else:
								d.box(CoastView._v(spot2, 0.46 + k * 0.45), Vector3(0.24, 0.14 + 0.06 * ((j + n) % 3), 0.2), Color("7aa06a"), turn).box(CoastView._v(spot2, 0.46 + k * 0.45), Vector3(0.06, 0.2, 0.22), Color("e8dcb0"), turn)
						d.box(CoastView._v(at + face * 0.18, 0.36 + k * 0.45), Vector3(1.4, 0.05, 0.3), Color("7a5a40"), turn)
				"loft", "coats", "press":  # things on hangers
					d.rod(CoastView._v(at - way * 0.75, 0.85), 0.03, 1.7, Color("8a949a")).box(CoastView._v(at, 1.68), Vector3(1.7, 0.05, 0.05), Color("8a949a"), turn)
					for k in 4:
						var c: Color = CLOTHS[(n + k * 2) % CLOTHS.size()] if hall != "coats" else [Color("2a2830"), Color("5a3038"), Color("3a4a40"), Color("6a5a48")][(n + k) % 4]
						d.box(CoastView._v(at + way * (-0.55 + k * 0.38), 1.14), Vector3(0.3, 0.95, 0.12), c, turn)
				"kitchen":
					d.box(CoastView._v(at, 0.45), Vector3(1.6, 0.9, 0.5), Color("b0b8bc"), turn).box(CoastView._v(at, 0.93), Vector3(1.66, 0.06, 0.56), Color("dce2e4"), turn)
					d.rod(CoastView._v(at + way * 0.3, 1.1), 0.2, 0.28, Color("8a949a") if n % 2 else Color("b0683c"))
					if n % 3 == 0:
						d.lit(CoastView._v(at - way * 0.35, 0.99), Vector3(0.36, 0.05, 0.3), Color("ff7a3c"), 1.8, turn)
				"store":
					for k in 1 + n % 3:
						d.box(CoastView._v(at, 0.35 + k * 0.62), Vector3(1.1 - k * 0.12, 0.6, 0.55), Color("8a6a44").lightened(0.08 * ((n + k) % 3)), turn + 0.08 * (k - 1)).box(CoastView._v(at + face * 0.29, 0.35 + k * 0.62), Vector3(0.24, 0.16, 0.02), Color("e8dcc0"), turn)
				"auction":  # columns, with a mask on every one
					if n % 2:
						d.rod(CoastView._v(at, 1.05), 0.24, 2.1, Color("a8844c")).rod(CoastView._v(at, 0.1), 0.34, 0.2, Color("7a5c34")).rod(CoastView._v(at, 2.12), 0.34, 0.12, Color("d0a860"))
						d.box(CoastView._v(at + face * 0.26, 1.5), Vector3(0.24, 0.3, 0.05), Color("f4ecdc"), turn).box(CoastView._v(at + face * 0.29, 1.55), Vector3(0.18, 0.05, 0.03), Color("201820"), turn)
				"deck", "dock":
					if n % 3 == 0:
						d.box(CoastView._v(at + face * -0.1, 1.0), Vector3(0.5, 0.5, 0.05), Color("f0c040"), turn).box(CoastView._v(at, 1.0), Vector3(0.12, 0.34, 0.07), Color("22262c"), turn)
				"alley", "boilers":
					if n % 2:
						d.box(CoastView._v(at, 0.5), Vector3(1.3, 1.0, 0.44), Color("3a5a50"), turn).box(CoastView._v(at, 1.03), Vector3(1.36, 0.08, 0.5), Color("2a4038"), turn)


static func _hall_at(arena: Arena, at: Vector2) -> String:
	for i in range(arena.land.pieces.size() - 1, -1, -1):
		var p: Dictionary = arena.land.pieces[i]
		if p.has("hall") and Geometry2D.is_point_in_polygon(at, p.shape):
			return p.hall
	return ""


# --- What stands in the rooms -----------------------------------------------------------

static func _solid(d: Detail, arena: Arena, s: Dictionary, i: int) -> void:
	var c := (s.box as Rect2).get_center()
	var turn := -deg_to_rad(float(s.get("turn", 0.0)))
	var spot := func(x: float, y: float, z: float) -> Vector3: return CoastView._v(c, y) + Vector3(x, 0, z).rotated(Vector3.UP, turn)
	var size := Vector2(s.size[0], s.size[1]) * Arena.CELL if s.has("size") else (s.box as Rect2).size
	var put := func(x: float, y: float, z: float, part: Vector3, color: Color, more := 0.0, tip := 0.0) -> void: d.box(spot.call(x, y, z), part, color, turn + more, tip)
	var glow := func(x: float, y: float, z: float, part: Vector3, color: Color, power := 1.6) -> void: d.lit(spot.call(x, y, z), part, color, power, turn)
	match str(s.kind):
		"table":
			d.rod(CoastView._v(c, 0.35), 0.4, 0.7, Color("3a2a22")).rod(CoastView._v(c, 0.76), 1.75, 0.12, Color("6a4630")).rod(CoastView._v(c, 0.83), 1.55, 0.04, Color("2f7a54"))
			for k in 9:
				var at := c + Vector2.from_angle(k * 2.4) * (0.4 + 0.11 * k)
				d.box(CoastView._v(at, 0.87), Vector3(0.18, 0.02, 0.26), Color("f4f0e4"), k * 1.1)
		"basket":
			put.call(0, 0.4, 0, Vector3(size.x, 0.6, size.y), Color("b89a68"))
			put.call(0, 0.74, 0, Vector3(size.x - 0.3, 0.24, size.y - 0.3), CLOTHS[i % CLOTHS.size()])
		"washers":  # back to back where the row is deep enough
			var many := maxi(1, roundi(size.x / 1.65))
			var deep := size.y > 4.0
			put.call(0, 0.62, 0, Vector3(size.x, 1.24, size.y), Color("dfe8ea"))
			put.call(0, 1.3, 0, Vector3(size.x, 0.14, size.y * 0.6), Color("5a7680"))
			for k in many:
				var x := (k + 0.5) * size.x / many - size.x / 2.0
				put.call(x + size.x / many / 2.0, 0.65, 0, Vector3(0.05, 1.3, size.y + 0.03), Color("9aaab0"))
				for side: float in ([-1.0, 1.0] if deep else [-1.0]):
					var z := side * size.y / 2.0
					put.call(x, 0.62, z, Vector3(0.95, 0.95, 0.12), Color("8898a0"))
					glow.call(x, 0.62, z + side * 0.05, Vector3(0.62, 0.62, 0.06), CLOTHS[(k * 3 + i + int(side)) % CLOTHS.size()].darkened(0.1), 0.7)
					glow.call(x + 0.5, 1.12, z + side * 0.02, Vector3(0.14, 0.08, 0.04), Color("7dff9a") if (k + i) % 3 else Color("ff6a5a"), 2.0)
				if deep:
					glow.call(x, 1.26, size.y * 0.4, Vector3(0.5, 0.03, 0.4), CLOTHS[(k + i) % CLOTHS.size()], 0.5)
		"vending":  # three of them, looking into the shop
			for k in 3:
				var z := (k - 1.0) * size.y / 3.0
				var c2: Color = [Color("c8483c"), Color("3c78c8"), Color("e0a83c")][k]
				put.call(0, 1.0, z, Vector3(size.x, 2.0, size.y / 3.0 - 0.15), c2)
				glow.call(size.x / 2.0, 1.25, z - 0.3, Vector3(0.05, 1.2, size.y / 3.0 - 1.3), Color("e8f8ff"), 1.0)
				for j in 6:
					put.call(size.x / 2.0 + 0.04, 0.85 + floorf(j / 3.0) * 0.5, z - 0.8 + (j % 3) * 0.45, Vector3(0.05, 0.26, 0.2), CLOTHS[(j + k) % CLOTHS.size()])
				put.call(size.x / 2.0, 0.35, z, Vector3(0.06, 0.24, 1.6), Color("1a1c20"))
		"chairs":
			for k in 4:
				var x := (k - 1.5) * size.x / 4.0
				put.call(x, 0.42, 0, Vector3(1.0, 0.1, 0.9), Color("d8743c"))
				put.call(x, 0.78, 0.42, Vector3(1.0, 0.7, 0.1), Color("d8743c"))
			put.call(0, 0.2, 0, Vector3(size.x, 0.08, 0.3), Color("8a949a"))
		"hockey":
			put.call(0, 0.45, 0, Vector3(size.x, 0.9, size.y), Color("2a2c4a"))
			glow.call(0, 0.92, 0, Vector3(size.x - 0.5, 0.05, size.y - 0.5), Color("7ab8d0"), 0.4)
			glow.call(0, 0.96, 0, Vector3(0.12, 0.03, size.y - 0.5), Color("ff4a8a"), 1.5)
			glow.call(1.2, 0.98, 0.4, Vector3(0.4, 0.06, 0.4), Color("ff9a3c"), 1.6)
		"cabinets":
			var many := maxi(2, roundi(size.x / 1.8))
			for k in many:
				_cabinet(put, glow, (k + 0.5) * size.x / many - size.x / 2.0, k + i)
		"press":  # steam presses, one shut and one open
			put.call(0, 0.45, 0, Vector3(size.x - 0.4, 0.9, size.y), Color("8a989e"))
			put.call(0, 0.98, 0, Vector3(size.x, 0.18, size.y * 0.8), Color("e8dcc0"))
			put.call(0, 1.7 if i % 2 else 1.22, -size.y * (0.3 if i % 2 else 0.0), Vector3(size.x, 0.24, size.y * 0.8), Color("4a6a76"), 0.0, -0.7 if i % 2 else 0.0)
			glow.call(size.x / 2.0 - 0.6, 0.6, size.y / 2.0 + 0.02, Vector3(0.3, 0.2, 0.04), Color("ff6a4a"), 1.8)
		"bar":
			put.call(0, 0.55, 0, Vector3(size.x, 1.1, size.y), Color("4a3020"))
			put.call(0, 1.14, 0, Vector3(size.x + 0.2, 0.1, size.y + 0.3), Color("8a5a34"))
			glow.call(0, 0.2, size.y / 2.0 + 0.02, Vector3(size.x - 0.4, 0.06, 0.04), Color("ffb060"), 1.6)
			for k in 7:
				put.call((k - 3) * size.x * 0.14, 1.36, 0.2 * (k % 2), Vector3(0.14, 0.34, 0.14), [Color("4a8a5a"), Color("b8793a"), Color("7a3440")][k % 3])
		"cage":  # bars from the counter up, and a hatch in the middle
			put.call(0, 0.5, 0, Vector3(size.x, 1.0, size.y), Color("4a5648"))
			put.call(0, 1.04, 0, Vector3(size.x + 0.1, 0.08, size.y + 0.1), Color("8a7a50"))
			for k in 17:
				if k < 7 or k > 9:
					put.call((k - 8) * size.x / 17.0, 1.55, 0, Vector3(0.06, 0.95, 0.06), Color("c0a860"))
			put.call(0, 2.04, 0, Vector3(size.x, 0.08, 0.14), Color("c0a860"))
		"desk":  # counting machines and what they count
			put.call(0, 0.4, 0, Vector3(size.x, 0.8, size.y), Color("5a4a34"))
			for k in 5:
				var x := (k - 2) * size.x * 0.19
				if k % 2:
					put.call(x, 1.0, 0, Vector3(0.7, 0.4, 0.6), Color("3a4248"))
					glow.call(x, 1.1, 0.32, Vector3(0.4, 0.12, 0.03), Color("ff5a4a"), 1.8)
				else:
					put.call(x, 0.95, 0.1, Vector3(0.9, 0.3 + 0.1 * k, 0.6), Color("84ac74"))
					put.call(x, 0.95, 0.1, Vector3(0.2, 0.34 + 0.1 * k, 0.64), Color("e8dcb0"))
		"safe":
			put.call(0, 0.95, 0, Vector3(size.x, 1.9, size.y), Color("c0a040").darkened(0.35))
			put.call(-size.x / 2.0 - 0.03, 0.95, 0, Vector3(0.1, 1.6, size.y - 0.8), Color("c8a848"))
			put.call(-size.x / 2.0 - 0.12, 1.0, 0.3, Vector3(0.12, 0.7, 0.16), Color("f0e0a0"), 0.0, 0.7)
			put.call(-size.x / 2.0 - 0.12, 1.0, 0.3, Vector3(0.12, 0.7, 0.16), Color("f0e0a0"), 0.0, -0.8)
		"sheet":  # wet sheets on a line, low enough to see who stands behind them
			var many := maxi(2, roundi(size.x / 2.2))
			put.call(0, 1.62, 0, Vector3(size.x + 0.6, 0.05, 0.05), Color("d8dcd4"))
			for side: float in [-1.0, 1.0]:
				put.call(side * (size.x / 2.0 + 0.2), 0.8, 0, Vector3(0.12, 1.64, 0.12), Color("8a6a44"))
			for k in many:
				put.call((k + 0.5) * size.x / many - size.x / 2.0, 0.92, 0.08 * sin(k * 2.0 + i), Vector3(size.x / many - 0.12, 1.36, 0.06), CLOTHS[(k + i) % CLOTHS.size()], 0.0, 0.05 * sin(k * 1.7))
		"van":
			var paint := Color("e8eef0") if i % 2 else Color("6fb8d0")
			put.call(-0.6, 1.15, 0, Vector3(size.x - 1.6, 1.7, size.y), paint)
			put.call(size.x / 2.0 - 0.8, 0.8, 0, Vector3(1.6, 1.0, size.y - 0.1), paint.darkened(0.06))
			put.call(size.x / 2.0 - 1.2, 1.5, 0, Vector3(0.9, 0.6, size.y - 0.3), Color("22303a"))
			for x: float in [-size.x * 0.32, size.x * 0.32]:
				put.call(x, 0.4, 0, Vector3(0.8, 0.8, size.y + 0.06), Color("16181a"))
			glow.call(-0.8, 1.3, size.y / 2.0 + 0.03, Vector3(size.x * 0.42, 0.5, 0.03), Color("3fc0e0"), 1.0)
			for z: float in [-0.8, 0.8]:
				glow.call(size.x / 2.0 + 0.02, 0.7, z, Vector3(0.05, 0.2, 0.4), Color("fff0c0"), 1.4)
		"bin":
			put.call(0, 0.55, 0, Vector3(size.x, 1.1, size.y), Color("3a5a50"))
			put.call(0, 1.14, -0.1, Vector3(size.x + 0.1, 0.1, size.y), Color("2a4038"), 0.0, 0.08)
			put.call(size.x * 0.1, 1.24, 0.2, Vector3(0.9, 0.3, 0.6), Color("22242a"), 0.5)
		"boiler":
			d.rod(CoastView._v(c, 1.0), size.x / 2.0, 2.0, Color("a0523c")).rod(CoastView._v(c, 2.04), size.x * 0.4, 0.14, Color("d88a50")).rod(CoastView._v(c, 0.5), size.x / 2.0 + 0.04, 0.12, Color("5a3a30")).rod(CoastView._v(c, 1.6), size.x / 2.0 + 0.04, 0.12, Color("5a3a30"))
			d.lit(CoastView._v(c + Vector2(0, size.x / 2.0), 0.9), Vector3(0.6, 0.36, 0.08), Color("ff8a3c"), 2.0)
		"paddle":  # what lifts the washing
			put.call(0, 0.5, 0, Vector3(size.x, 1.0, size.y), Color("a8bcc4"))
			put.call(0, 1.04, 0, Vector3(size.x, 0.12, size.y * 0.4), Color("dfeaee"))
			glow.call(0, 0.2, size.y / 2.0 + 0.02, Vector3(size.x - 0.6, 0.08, 0.04), Color("7df0ff"), 1.5)
			glow.call(0, 0.2, -size.y / 2.0 - 0.02, Vector3(size.x - 0.6, 0.08, 0.04), Color("7df0ff"), 1.5)
		"counter":
			d.box(CoastView._v(c, 0.45), Vector3(size.x, 0.9, size.y), Color("5a7680") if arena.map_id == "spincycle" else Color("a0a8ac"), turn).box(CoastView._v(c, 0.94), Vector3(size.x + 0.15, 0.08, size.y + 0.15), Color("e4ecee"), turn)
			for k in 5:
				d.box(spot.call((k - 2) * size.x * 0.19, 1.06, 0.15), Vector3(0.44, 0.18, 0.4), CLOTHS[(k + i) % CLOTHS.size()], turn + k * 0.3)
		"bench":  # a curved row of red seats
			var shape: PackedVector2Array = s.shape
			@warning_ignore("integer_division")
			var half := shape.size() / 2
			for k in half - 1:  # the far side of the ring first, then the near one
				var a := (shape[k] + shape[k + 1]) / 2.0
				var b := (shape[shape.size() - 1 - k] + shape[shape.size() - 2 - k]) / 2.0
				var way := (shape[k + 1] - shape[k])
				var t := CoastView._turn(way)
				var back := (a - b).normalized()
				d.box(CoastView._v((a + b) / 2.0, 0.24), Vector3(way.length() + 0.05, 0.46, 1.5), Color("3a2028"), t).box(CoastView._v(b + back * 0.75, 0.5), Vector3(way.length() + 0.02, 0.14, 1.3), Color("a83a4a"), t)
				d.box(CoastView._v(a - back * 0.45, 0.86), Vector3(way.length() + 0.04, 0.72, 0.24), Color("8a2c3c"), t).box(CoastView._v(a - back * 0.45, 1.25), Vector3(way.length() + 0.06, 0.08, 0.3), Color("c89a54"), t)
		"car":  # as long as the cars on the road and at the drive-in
			var paint := CARS[i % CARS.size()]
			d.box(spot.call(0, 0.5, 0), Vector3(3.7, 0.44, 1.6), paint, turn).box(spot.call(0, 0.28, 0), Vector3(3.82, 0.14, 1.5), Color("1c2026"), turn)
			d.box(spot.call(-0.15, 0.92, 0), Vector3(1.9, 0.42, 1.36), Color("1e2a36"), turn).box(spot.call(-0.15, 1.17, 0), Vector3(1.5, 0.08, 1.3), paint.lightened(0.08), turn)
			d.box(spot.call(1.3, 0.74, 0), Vector3(1.0, 0.05, 1.4), paint.lightened(0.14), turn)
			for x: float in [-1.15, 1.15]:
				for z: float in [-0.76, 0.76]:
					d.box(spot.call(x, 0.3, z), Vector3(0.6, 0.6, 0.18), Color("121418"), turn)
			for z: float in [-0.55, 0.55]:
				d.lit(spot.call(1.87, 0.56, z), Vector3(0.05, 0.14, 0.28), Color("fff0c0"), 1.4 if i % 3 == 0 else 0.4, turn).lit(spot.call(-1.87, 0.56, z), Vector3(0.05, 0.12, 0.28), Color("ff4a3c"), 1.5, turn)


static func _auction(parent: Node3D, d: Detail, arena: Arena) -> void:
	var c := CoastView.drawn(arena, 380, 130)
	for i in 40:  # footlights around the stage, and a curtain at the back of it
		var way := Vector2.from_angle(TAU * i / 40.0)
		if way.y > 0.15:
			d.lit(CoastView._v(c + way * 14.7, 0.12), Vector3(0.3, 0.16, 0.2), Color("ffd890"), 1.9, CoastView._turn(way.orthogonal()))
	for i in 22:
		var way := Vector2.from_angle(deg_to_rad(-165.0 + 150.0 * i / 21.0))
		if absf(way.x) < 0.95:
			d.box(CoastView._v(c + way * 14.7, 1.5), Vector3(1.85, 3.0, 0.3 + 0.14 * (i % 2)), Color("a02c40") if i % 2 else Color("84202f"), CoastView._turn(way.orthogonal()))
	RoomBuilder._sign(parent, c + Vector2(0, -14.2), "SEALED LOT", Color("ffd890"), 3.6)
	d.box(CoastView._v(c + Vector2(6.4, 3.6), 0.6), Vector3(1.1, 1.2, 0.8), Color("6a4630")).box(CoastView._v(c + Vector2(6.4, 3.6), 1.24), Vector3(1.3, 0.08, 1.0), Color("c89a54"))
	for row: Array in [[860.0, 108.0, 12], [1022.0, 98.0, 12], [882.0, 432.0, 10], [1032.0, 422.0, 10]]:  # painted bays on both decks, see design/sealedlot.gd
		for i in int(row[2]) + 1:
			d.box(CoastView._v(CoastView.drawn(arena, row[0], row[1] - 7.5 + i * 15.0), 0.012), Vector3(4.4, 0.02, 0.1), Color("d8dcc8"), -PI / 6.0)
	for at: Array in [[380, 300], [380, 380], [250, 260], [510, 260]]:  # hanging lamps
		RoomBuilder._lamp(parent, CoastView.drawn(arena, at[0], at[1]), Color("ffb478"), 11.0, 2.0, false)


## An arcade machine: `x` is where it stands along its row.
static func _cabinet(put: Callable, glow: Callable, x: float, n: int) -> void:
	var paint: Color = [Color("e04a9a"), Color("3cc8e0"), Color("e0c83c"), Color("7a5ae0")][n % 4]
	put.call(x, 0.55, 0, Vector3(1.4, 1.1, 1.3), paint.darkened(0.45))
	put.call(x, 1.45, -0.25, Vector3(1.4, 0.9, 0.8), paint.darkened(0.3))
	glow.call(x, 1.4, 0.18, Vector3(1.05, 0.6, 0.05), [Color("5aff9a"), Color("ff7ac0"), Color("6ab8ff"), Color("ffd05a")][n % 4], 0.5)
	glow.call(x, 1.82, 0.18, Vector3(1.3, 0.14, 0.05), paint, 0.9)
	put.call(x, 1.13, 0.4, Vector3(1.2, 0.08, 0.4), Color("20222a"))
	glow.call(x + 0.25, 1.19, 0.42, Vector3(0.12, 0.06, 0.12), Color("ff4a4a"), 1.8)


static func _laundry(parent: Node3D, d: Detail, arena: Arena) -> void:
	RoomBuilder._sign(parent, CoastView.drawn(arena, 205, 440), "SPIN CYCLE", Color("7df0ff"), 2.7)
	for door: Array in DOORS:
		var at := CoastView.drawn(arena, door[0], door[1])
		RoomBuilder._sign(parent, at, door[2], Color(door[3]), 2.6)
		RoomBuilder._lamp(parent, at, Color(door[3]), 6.0, 2.2, false)
	var rail := CoastView.drawn(arena, 515, 455)  # shirts riding along the ceiling of the press room, over the far wall's side
	d.box(CoastView._v(rail, 2.5), Vector3(30.0, 0.08, 0.08), Color("c8d0d4"))
	for i in 20:
		d.box(CoastView._v(rail + Vector2(-14.2 + i * 1.5, 0), 2.05), Vector3(0.9, 0.8, 0.1), CLOTHS[(i * 2) % CLOTHS.size()], 0.15 * sin(i * 2.0))
	for i in 3:  # pipes from the boilers to the press room
		d.box(CoastView._v(CoastView.drawn(arena, 285, 290 + i * 4), 2.2), Vector3(13.0, 0.18, 0.18), [Color("b0683c"), Color("8a949a"), Color("b0683c")][i])
	var c := CoastView.drawn(arena, 950, 500)
	for ring: float in [8.0, 14.0, 20.0]:  # holes in the drum's floor
		for i in int(ring * 2.4):
			var way := Vector2.from_angle(TAU * i / int(ring * 2.4))
			d.rod(CoastView._v(c + way * ring, 0.035), 0.22, 0.02, Color("26343c"))



# --- What changes --------------------------------------------------------------------------

static func make(for_main: GameMain, parent: Node3D) -> HallsView:
	var v := HallsView.new()
	v.main = for_main
	v._arena = for_main.sim.arena
	parent.add_child(v)
	if v._arena.map_id == "sealedlot":
		ChoreMarks.make(for_main, v, {"lot": func(i: int) -> Array:
			var size: Vector3 = [Vector3(0.9, 0.8, 0.9), Vector3(1.0, 1.6, 0.9), Vector3(2.4, 0.9, 1.1)][i]
			var d := Detail.new().box(Vector3(0, 0.12, 0), size + Vector3(0.7, -size.y + 0.24, 0.7), Color("3a2028")).box(Vector3(0, 0.24 + size.y / 2.0, 0), size, Color("8a6844"))
			for y: float in [0.3, 0.2 + size.y]:
				d.box(Vector3(0, y, 0), Vector3(size.x + 0.08, 0.1, size.z + 0.08), Color("c89a54"))
			d.lit(Vector3(0, 0.24 + size.y * 0.55, size.z / 2.0 + 0.03), Vector3(0.36, 0.36, 0.04), Color("e84a5a"), 1.4)
			return [d, 1.1 + size.y, true]})
		for m: Dictionary in v._arena.marks.lot:
			RoomBuilder._lamp(v, m.pos + Vector2(0, 1.0), Color("fff0c8"), 6.0, 2.6, false)
		return v
	ChoreMarks.make(for_main, v, {
		"jacket": func(_i: int) -> Array: return [Detail.new().box(Vector3(0, 0.3, 0), Vector3(1.1, 0.6, 0.8), Color("b89a68")).box(Vector3(0, 0.68, 0), Vector3(0.9, 0.24, 0.6), Color("3f9fc0")).box(Vector3(0.1, 0.82, 0.05), Vector3(0.5, 0.1, 0.4), Color("e8f4f8"), 0.4), 1.7, true],
		"bag": func(_i: int) -> Array: return [Detail.new().box(Vector3(0, 0.32, 0), Vector3(1.0, 0.62, 0.6), Color("6a7a4a")).box(Vector3(0, 0.68, 0), Vector3(0.5, 0.12, 0.4), Color("4a5a34")).box(Vector3(0.1, 0.72, 0.1), Vector3(0.3, 0.14, 0.18), Color("9ac48a"), 0.5), 1.6, false],
		"ledger": func(_i: int) -> Array: return [Detail.new().box(Vector3(0, 0.45, 0), Vector3(1.0, 0.9, 0.7), Color("4a5258")).box(Vector3(0, 0.96, 0), Vector3(0.7, 0.12, 0.5), Color("8a2c34")).lit(Vector3(0, 1.03, 0), Vector3(0.4, 0.02, 0.05), Color("ffd890"), 1.2), 1.9, true]})
	v._build_drum()
	return v


## The ribs of the drum. They go round until somebody comes for the one who runs it, and again once she is angry, as fast as the floor carries you.
func _build_drum() -> void:
	_drum.position = CoastView._v(CoastView.drawn(_arena, 950, 500), 0.0)
	add_child(_drum)
	var d := Detail.new()
	for i in 6:
		var way := Vector2.from_angle(TAU * i / 6.0)
		d.box(CoastView._v(way * 13.0, 0.05), Vector3(15.0, 0.05, 0.5), Color("c8d8dc"), CoastView._turn(way))
		d.lit(CoastView._v(way * 21.4, 0.1), Vector3(0.5, 0.12, 3.0), Color("7df0ff"), 1.5, CoastView._turn(way))
	d.rod(Vector3(0, 0.05, 0), 2.2, 0.06, Color("5a7680")).rod(Vector3(0, 0.07, 0), 1.5, 0.06, Color("c8d8dc"))
	d.build(_drum, false)


func _process(delta: float) -> void:
	if main == null or main.sim.arena != _arena:
		return
	var turns := Turntable.turning(main.sim)
	_speed = move_toward(_speed, -float(Turntable.rules(main.sim).turns) if turns else 0.0 if Chores.is_done(main.sim) else -0.5, delta * 0.25)
	_drum.rotation.y += _speed * delta
