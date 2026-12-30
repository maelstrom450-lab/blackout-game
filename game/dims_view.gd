class_name DimsView
extends RefCounted
## The Dims that are no blocks: a fallen office tower, a stadium, a starport and the ramp up the Overlook.
## Districts and safe streets are pieces of the land. Every district has a floor, walls, lamps and furniture of its own.

## District, by rank: [floor, color, tile size, how wet, wall, top of the wall, lamps, the line along the wall]
const LOOKS := {
	11: ["tiles", Color("7c8a94"), 1.2, 0.6, Color("6c7c88"), Color("b4c4cc"), Color("d8ecff"), Color("8fd8ff")],
	12: ["paving", Color("6a7066"), 0.9, 0.1, Color("7a8074"), Color("a4a894"), Color("f0f4d8"), Color("ffd870")],
	13: ["tiles", Color("4c6470"), 1.0, 0.5, Color("4a606c"), Color("90b0b8"), Color("a8f0e0"), Color("4fffb0")],
	14: ["plate", Color("48566c"), 1.0, 0.4, Color("3e4c64"), Color("7890b0"), Color("90b8ff"), Color("5a9cff")],
	15: ["planks", Color("7a5c44"), 1.0, 0.3, Color("6c5444"), Color("c0a070"), Color("ffd8a0"), Color("ffc060")],
	16: ["plate", Color("645c78"), 1.2, 0.5, Color("584e70"), Color("9c90b8"), Color("d8b8ff"), Color("ff5a5a")],
	17: ["concrete", Color("6c727c"), 1.2, 0.3, Color("646c7c"), Color("9ca8b8"), Color("e8f0ff"), Color("ff6a6a")],
	18: ["grass", Color("4a7440"), 1.0, 0.3, Color("707880"), Color("c0c8cc"), Color("ffe0a8"), Color("ffe070")],
	19: ["tiles", Color("78828e"), 1.0, 0.7, Color("7c8a9c"), Color("b8c8d8"), Color("d0e4ff"), Color("6fc8ff")],
	20: ["tiles", Color("7a7464"), 1.0, 0.5, Color("807868"), Color("c0b490"), Color("fff0c8"), Color("ffc040")],
	21: ["plate", Color("5c6c88"), 1.2, 0.6, Color("5c6c8c"), Color("a0b4d8"), Color("b0c8ff"), Color("b08aff")],
	22: ["concrete", Color("747880"), 1.4, 0.5, Color("80848c"), Color("b8bcc0"), Color("e0e8ff"), Color("ffb060")],
	23: ["grass", Color("4c7c48"), 0.9, 0.3, Color("8c8874"), Color("ccc8a8"), Color("fff0c0"), Color("a8ff90")],
	24: ["planks", Color("8c6c44"), 1.1, 0.5, Color("9c845c"), Color("e0c888"), Color("ffe0a8"), Color("ffd060")],
}
const STREET := Color("6a6f70")
const GREEN := Color("1f8f78")
const DARK := Color("20262e")
const STEEL := Color("8a96a2")
const CLUB: Array[Color] = [Color("c83a4a"), Color("f0ece0"), Color("2f5fa8")]
const TENTS: Array[Color] = [Color("c87838"), Color("4a7a9a"), Color("8a8a4a"), Color("a84a4a"), Color("5a8a6a")]


static func ground(parent: Node3D, arena: Arena) -> void:
	var d := Detail.new()
	_below(parent, d, arena)
	var n := 0
	for p in arena.land.pieces:
		if p.kind == "rock":
			continue
		n += 1  # where two pieces of one district overlap, one lies a hair above the other
		var foot := -5.0 if arena.map_id == "overlook" else -0.9
		if p.get("safe", false):
			CoastView.slab(parent, p, ["paving", STREET, 1.0, 0.03 + 0.0006 * n, 0.0], foot)
		else:
			var f: Array = LOOKS[int(p.rank)]
			CoastView.slab(parent, p, [f[0], f[1], f[2], 0.0006 * n, 0.0], foot)
	_walls(parent, arena)
	_street(parent, d, arena)
	for s in arena.land.solids:
		_solid(d, s)
	_along_walls(d, arena)
	for part in arena.districts:
		_lamps(parent, arena, part)
	match arena.map_id:
		"stadium":
			_pitch(d, arena)
		"starport":
			_shuttles(parent, d, arena)
	for door: Array in GameData.plans[arena.map_id].land.doors:
		for part in arena.districts:
			if part.rank == int(door[2]):
				RoomBuilder._sign(parent, _at(arena, door), "%s\n%s" % [part.name, GameData.rank_names[part.rank]], Color("c8d4ff"), 2.8)
	d.build(parent, true)


static func _at(arena: Arena, t: Array) -> Vector2:
	return Vector2(t[0], t[1]) * Arena.CELL - Vector2(arena.half, arena.half)


## What lies under and around it all.
static func _below(parent: Node3D, d: Detail, arena: Arena) -> void:
	var under := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * (arena.half * 2.0 + 160.0)
	under.mesh = plane
	parent.add_child(under)
	if arena.map_id == "overlook":  # the rest of the city, a long way down
		under.position.y = -17.0
		under.material_override = Atmosphere._material("void", {"tint": Color("d0a878"), "city": 1.6})
		var c := CoastView.drawn(arena, 560, 560)  # the glass lift in the middle of the ramp, dead since the blackout
		d.rod(CoastView._v(c, -4.0), 5.6, 8.0, Color("4a4438")).rod(CoastView._v(c, 0.1), 5.9, 0.3, Color("d0b878")).rod(CoastView._v(c, 0.3), 4.8, 0.16, Color("7ab0c0"))
		for i in 8:
			d.lit(CoastView._v(c + Vector2.from_angle(TAU * i / 8.0) * 5.3, 0.34), Vector3(0.3, 0.2, 0.3), Color("ffd890"), 2.0)
		return
	under.position.y = -0.9
	under.material_override = Surface.make("concrete", {"fallentower": Color("2a2c30"), "stadium": Color("343a42"), "starport": Color("3e4650")}[arena.map_id], 2.4, 0.4, 0.6)
	if arena.map_id == "fallentower":  # beams, glass and paper that spilled out of the broken ends
		var rng := RandomNumberGenerator.new()
		rng.seed = 9
		for p in arena.land.pieces:
			if p.get("safe", false) or p.kind == "rock":
				continue
			var turn := deg_to_rad(float(p.turn))
			var mid := _at(arena, p.mid)
			for side: float in [-1.0, 1.0]:
				for i in 34:
					var at := mid + Vector2(side * rng.randf_range(38.0, 47.0), rng.randf_range(-27.0, 27.0)).rotated(turn)
					if arena.land.on(at) or arena.land.shore(at).distance_to(at) < 1.6:
						continue
					match i % 3:
						0: d.box(CoastView._v(at, -0.6), Vector3(rng.randf_range(2.0, 5.0), 0.24, 0.3), Color("6a4a3c"), rng.randf() * TAU, rng.randf_range(-0.12, 0.12))
						1: d.box(CoastView._v(at, -0.7), Vector3(rng.randf_range(0.8, 2.0), 0.4, rng.randf_range(0.8, 1.6)), Color("5a626a"), rng.randf() * TAU, rng.randf_range(-0.3, 0.3))
						_: d.box(CoastView._v(at, -0.78), Vector3(0.9, 0.05, 0.7), Color("9fc8d8"), rng.randf() * TAU, 0.1)


# --- Edges ---------------------------------------------------------------------------------

## Where someone stands: the rank of the district, 0 on a safe street, -1 outside.
static func _where(arena: Arena, at: Vector2) -> int:
	if arena.land.is_safe(at):
		return 0
	for p in arena.land.pieces:
		if p.has("rank") and (p.box as Rect2).has_point(at) and Geometry2D.is_point_in_polygon(at, p.shape):
			return int(p.rank)
	return -1


## High behind you and low in front. Streets have a rail instead of a wall.
static func _walls(parent: Node3D, arena: Arena) -> void:
	var strips := {}
	for r: Array in CaveView.rims(arena):
		var way: Vector2 = (r[2] + r[3]).normalized()
		var rank := _where(arena, (r[0] + r[1]) / 2.0 - way * 0.15)
		if rank < 0:
			continue
		if not strips.has(rank):
			strips[rank] = [RoadView._strips(), RoadView._strips()]
		var tall := HallsView.high(way) if rank else minf(0.4, HallsView.high(way))
		if arena.map_id == "overlook" and rank:
			tall = minf(tall, 1.1)
		var ends: Array = []
		for k in 2:
			var at: Vector2 = r[k]
			var out: Vector2 = r[k + 2]
			ends.append([CoastView._v(at, -0.1), CoastView._v(at, tall), CoastView._v(at + out * 0.4, tall), CoastView._v(at + out * 0.4, -0.9)])
		var side: SurfaceTool = strips[rank][0]
		CaveView.quad(side, ends[0][0], ends[1][0], ends[1][1], ends[0][1], Vector3(-way.x, 0, -way.y))
		CaveView.quad(strips[rank][1], ends[0][1], ends[1][1], ends[1][2], ends[0][2], Vector3.UP)
		CaveView.quad(side, ends[0][2], ends[1][2], ends[1][3], ends[0][3], Vector3(way.x, 0, way.y))
	for rank: int in strips:
		var look: Array = LOOKS.get(rank, ["", STREET, 1.0, 0.0, Color("4c5658"), Color("7c8a8c")])
		RoadView._lay(parent, strips[rank][0], Surface.make("concrete" if rank in [0, 17, 18, 22, 23] else "panels", look[4], 0.9, 0.1, 0.5)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		RoadView._lay(parent, strips[rank][1], Surface.make("plate", look[5], 1.0, 0.2, 0.3)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## The green line where the safe ground ends, and lamps along it.
static func _street(parent: Node3D, d: Detail, arena: Arena) -> void:
	var safe := arena.land.pieces.filter(func(p: Dictionary) -> bool: return p.get("safe", false))
	for p: Dictionary in safe:
		var loop: PackedVector2Array = Geometry2D.offset_polygon(p.shape, -0.22)[0]  # a little inside, so no rail hides it
		loop.append(loop[0])
		var parts: Array[PackedVector2Array] = [loop]
		for other: Dictionary in safe:
			if other != p and (other.box as Rect2).intersects(p.box):
				var left: Array[PackedVector2Array] = []
				for part in parts:
					left.append_array(Geometry2D.clip_polyline_with_polygon(part, other.shape))
				parts = left
		for part in parts:
			for i in part.size() - 1:
				var long := part[i].distance_to(part[i + 1])
				if long > 0.05:
					d.lit(CoastView._v((part[i] + part[i + 1]) / 2.0, 0.055), Vector3(long + 0.05, 0.05, 0.14), GREEN, 1.3, CoastView._turn((part[i + 1] - part[i]) / long))
		if not p.has("spur"):
			for spot in CoastView._along(p.path, 15.0, 5.0):
				RoomBuilder._lamp(parent, spot.at, Color("b9ffe9"), 10.0, 2.2, false)


## Lamps over a district, spread evenly.
static func _lamps(parent: Node3D, arena: Arena, part: Dictionary) -> void:
	var taken: Array[Vector2] = []
	var r: Rect2 = part.rect
	for y in range(int(r.position.y) + 3, int(r.end.y), 4):
		for x in range(int(r.position.x) + 3, int(r.end.x), 4):
			var at := Vector2(x, y)
			if _where(arena, at) == part.rank and not taken.any(func(o: Vector2) -> bool: return o.distance_to(at) < 17.0):
				taken.append(at)
				RoomBuilder._lamp(parent, at, (LOOKS[part.rank][6] as Color).lerp(Color.WHITE, 0.35), 15.0, 2.5, false)


## Things along the walls you look at, so close to them that nobody walks there.
static func _along_walls(d: Detail, arena: Arena) -> void:
	var busy: Array[Vector2] = []
	for list: Array in [arena.landmarks, arena.npcs, arena.exits] + arena.marks.values():
		for one: Dictionary in list:
			busy.append(one.pos)
	if arena.shrine:
		busy.append(arena.shrine.door)
	var n := 0
	var since := 9.0  # meters of wall since the last thing, as curved walls are many short pieces
	for r: Array in CaveView.rims(arena):
		var out: Vector2 = (r[2] + r[3]).normalized()
		var a: Vector2 = r[0]
		var b: Vector2 = r[1]
		var long := a.distance_to(b)
		var rank := _where(arena, (a + b) / 2.0 - out * 0.3)
		if out.x + out.y > -0.5 or rank < 1:
			continue
		var way := (b - a) / long
		var turn := CoastView._turn(way)
		var top := minf(HallsView.high(out), 1.1 if arena.map_id == "overlook" else 9.0)
		d.lit(CoastView._v((a + b) / 2.0 - out * 0.03, top - 0.12), Vector3(long, 0.05, 0.05), LOOKS[rank][7], 1.3, turn)
		var along := 0.0
		while along + (3.1 - since) <= long:
			along += maxf(0.0, 3.1 - since)
			since = 0.0
			var at := a + way * along - out * 0.24
			n += 1
			if along > 0.6 and long - along < 0.6 and long > 3.0 or busy.any(func(o: Vector2) -> bool: return o.distance_to(at) < 2.6):
				continue
			_fixture(d, rank, n, at, -out, way, turn)
		since += long - along


static func _fixture(d: Detail, rank: int, n: int, at: Vector2, face: Vector2, way: Vector2, turn: float) -> void:
	var v := func(side: float, up: float, front := 0.0) -> Vector3: return CoastView._v(at + way * side + face * front, up)
	match rank:
		11:
			if n % 2:  # a plant that nobody waters any more
				d.box(v.call(0, 0.3), Vector3(0.6, 0.6, 0.5), Color("d8dce0"), turn)
				for i in 6:
					d.box(v.call(0.12 * (i - 2.5), 0.9 + 0.1 * (i % 3), 0.04 * (i % 2)), Vector3(0.08, 0.7, 0.2), Color("7a8a4a").lightened(0.05 * i), turn + i, 0.3 * (i % 3 - 1))
			else:
				d.box(v.call(0, 1.2, -0.12), Vector3(1.8, 1.1, 0.06), Color("2c3a48"), turn).lit(v.call(0, 1.35, -0.07), Vector3(1.5, 0.12, 0.04), Color("d8f0ff"), 1.0, turn).lit(v.call(-0.3, 1.05, -0.07), Vector3(0.9, 0.07, 0.04), Color("8fb8d0"), 0.8, turn)
		12:
			if n % 3:  # filing cabinets
				d.box(v.call(0, 0.65), Vector3(1.6, 1.3, 0.46), Color("8a9080"), turn)
				for i in 3:
					for k: float in [-0.4, 0.4]:
						d.box(v.call(k, 0.25 + i * 0.42, 0.24), Vector3(0.72, 0.36, 0.03), Color("a4aa98"), turn).box(v.call(k, 0.3 + i * 0.42, 0.27), Vector3(0.24, 0.05, 0.03), DARK, turn)
			else:
				d.box(v.call(0, 1.3, -0.12), Vector3(1.3, 0.9, 0.05), Color("e8e4d0"), turn).lit(v.call(0, 1.4, -0.08), Vector3(0.8, 0.26, 0.03), Color("ff8a3a"), 1.2, turn)
		13:  # prices, all of them falling
			d.box(v.call(0, 1.35, -0.1), Vector3(2.6, 0.9, 0.08), Color("10181c"), turn)
			for i in 7:
				d.lit(v.call(-1.05 + i * 0.35, 1.6 - i * 0.07, -0.05), Vector3(0.22, 0.05, 0.03), Color("4fffb0") if i < 2 else Color("ff5a5a"), 1.5, turn)
		14:
			d.box(v.call(0, 0.95), Vector3(1.3, 1.9, 0.44), Color("1c232e"), turn)
			for i in 6:
				d.lit(v.call(-0.4 + 0.16 * ((n * 3 + i * 5) % 6), 0.3 + i * 0.27, 0.23), Vector3(0.12, 0.05, 0.03), [Color("5affc0"), Color("5a9cff"), Color("ffb040")][(n + i) % 3], 1.6, turn)
		15:
			if n % 2:  # a portrait of somebody important
				d.box(v.call(0, 1.3, -0.12), Vector3(1.1, 1.3, 0.07), Color("c0984a"), turn).box(v.call(0, 1.3, -0.08), Vector3(0.88, 1.08, 0.04), Color("3a3430"), turn).box(v.call(0, 1.45, -0.05), Vector3(0.28, 0.32, 0.03), Color("d8b090"), turn).box(v.call(0, 1.05, -0.05), Vector3(0.6, 0.44, 0.03), Color("4a5a70"), turn)
			else:
				d.box(v.call(0, 0.5), Vector3(1.8, 1.0, 0.44), Color("5a3a28"), turn).box(v.call(0, 1.03), Vector3(1.9, 0.07, 0.5), Color("8a6040"), turn)
				for i in 4:
					d.rod(v.call(-0.6 + i * 0.4, 1.2), 0.07, 0.3, [Color("c88a3a"), Color("6a9a7a"), Color("a84a3a")][(i + n) % 3])
		16:
			d.box(v.call(0, 0.45), Vector3(1.2, 0.9, 0.44), Color("4a4460"), turn).lit(v.call(0, 0.98), Vector3(0.24, 0.18, 0.24), Color("ff4a4a"), 2.2, turn)
			d.box(v.call(0.9, 0.9), Vector3(0.09, 1.8, 0.09), STEEL, turn).box(v.call(0.9, 1.5), Vector3(0.7, 0.06, 0.06), STEEL, turn)
		17:  # club flags, and the last row of seats
			var club := CLUB[n % 3]
			d.box(v.call(0, 0.35), Vector3(2.7, 0.1, 0.42), CLUB[0] if n % 2 else CLUB[2], turn).box(v.call(0, 0.65, -0.16), Vector3(2.7, 0.5, 0.08), CLUB[0] if n % 2 else CLUB[2], turn)
			d.box(v.call(0, 1.5, -0.1), Vector3(1.7, 0.8, 0.04), club, turn).box(v.call(0, 1.5, -0.07), Vector3(1.7, 0.22, 0.03), CLUB[(n + 1) % 3], turn)
		18:  # boards around the field
			d.box(v.call(0, 0.45, -0.05), Vector3(2.8, 0.8, 0.08), [Color("d8b040"), Color("4a7ab0"), Color("b04a4a")][n % 3], turn).box(v.call(0, 0.45), Vector3(2.0, 0.24, 0.03), Color("f4f0e4"), turn)
		19:
			d.box(v.call(0, 1.4, -0.1), Vector3(2.2, 0.9, 0.08), Color("12161c"), turn)
			for i in 4:
				d.lit(v.call(-0.4, 1.68 - i * 0.18, -0.05), Vector3(1.0, 0.07, 0.03), Color("ffc84a"), 1.3, turn).lit(v.call(0.65, 1.68 - i * 0.18, -0.05), Vector3(0.5, 0.07, 0.03), Color("ff5a4a"), 1.4, turn)
		20:  # everything they took away from people
			for i in 3:
				d.box(v.call(-0.7 + i * 0.7, 0.3 + 0.1 * ((n + i) % 3)), Vector3(0.6, 0.6 + 0.2 * ((n + i) % 3), 0.44), [Color("8a5a3a"), Color("3a5a7a"), Color("6a6a5a"), Color("a04a50")][(n + i) % 4], turn + 0.12 * (i - 1))
		21:
			d.box(v.call(0, 1.2, -0.1), Vector3(1.9, 1.3, 0.08), Color("1c2a44"), turn).lit(v.call(0, 1.25, -0.05), Vector3(1.6, 0.9, 0.03), Color("28406c"), 1.0, turn).lit(v.call(0.35, 1.45, -0.02), Vector3(0.24, 0.24, 0.03), Color("fff0d0"), 1.4, turn + PI)
		22:
			d.box(v.call(0, 0.55), Vector3(0.36, 1.1, 0.36), Color("4a4e58"), turn).lit(v.call(0, 0.95, 0.19), Vector3(0.2, 0.2, 0.03), Color("ffb060"), 1.8, turn)
		23:  # roses
			d.box(v.call(0, 0.28), Vector3(2.4, 0.56, 0.44), Color("6a5a44"), turn).box(v.call(0, 0.66), Vector3(2.2, 0.34, 0.38), Color("3a6a34"), turn)
			for i in 7:
				d.box(v.call(-0.95 + i * 0.31, 0.86 + 0.05 * ((i * 3 + n) % 3), 0.06 * (i % 3 - 1)), Vector3(0.16, 0.14, 0.16), [Color("e84a5a"), Color("ffe0e8"), Color("ff9a5a")][(n + i) % 3], turn + i)
		24:
			d.rod(v.call(0, 0.42), 0.22, 0.84, Color("d8c8a0")).box(v.call(0, 0.9), Vector3(0.6, 0.1, 0.42), Color("f0e4c0"), turn)
			d.box(v.call(0, 1.06 + 0.06 * (n % 3)), Vector3(0.24, 0.3 + 0.1 * (n % 3), 0.2), Color("e0b850"), turn + n)


# --- What stands there -----------------------------------------------------------------------

static func _solid(d: Detail, s: Dictionary) -> void:
	var c := (s.box as Rect2).get_center()
	var turn := -deg_to_rad(float(s.get("turn", 0.0)))
	var n := int(s.n)
	var size := Vector2(s.size[0], s.size[1]) * Arena.CELL if s.has("size") else Vector2.ONE * float(s.circle[2]) * Arena.CELL * 2.0
	var r := size.x / 2.0  # of the round ones
	# From here on x runs along the thing and z across it.
	var put := func(x: float, y: float, z: float, part: Vector3, color: Color, more := 0.0, tip := 0.0) -> void:
		d.box(CoastView._v(c, y) + Vector3(x, 0, z).rotated(Vector3.UP, turn), part, color, turn + more, tip)
	var glow := func(x: float, y: float, z: float, part: Vector3, color: Color, power := 1.6) -> void:
		d.lit(CoastView._v(c, y) + Vector3(x, 0, z).rotated(Vector3.UP, turn), part, color, power, turn)
	match str(s.kind):
		"bulkhead":  # its size: 2.4 meters thick, and long the other way
			var look: Array = LOOKS[int(s.rank)]
			put.call(0, 0.7, 0, Vector3(size.x, 1.4, size.y), look[4])
			put.call(0, 1.43, 0, Vector3(size.x + 0.12, 0.08, size.y + 0.12), look[5])
			for side: float in [-1.0, 1.0]:  # bent steel where the middle was torn out
				put.call(0.5 * side, 1.1, side * (size.y / 2.0 - 0.3), Vector3(0.14, 1.3, 0.14), Color("8a5a44"), 0.0, side * 0.3)
				put.call(side * (size.x / 2.0 + 0.02), 0.4, 0, Vector3(0.04, 0.1, size.y - 0.6), look[7].darkened(0.3))
		"partition":  # a screen of cloth in a frame, with somebody's notes still on it
			put.call(0, 0.72, 0, Vector3(size.x, 1.36, size.y * 0.35), [Color("6a7c8c"), Color("8a7a68"), Color("6c8472")][n % 3])
			put.call(0, 1.43, 0, Vector3(size.x + 0.08, 0.08, size.y * 0.5), Color("c4ccd0"))
			for k in int(size.x / 2.6):
				var x := (k + 0.5) * 2.6 - size.x / 2.0
				put.call(x + 1.25, 0.7, 0, Vector3(0.1, 1.4, size.y * 0.42), Color("c4ccd0"))
				for side: float in [-1.0, 1.0]:
					put.call(x + 0.3 * side, 0.95 + 0.1 * ((k + n) % 3), side * size.y * 0.19, Vector3(0.34, 0.4, 0.03), [Color("f0e8c8"), Color("f0d060"), Color("e8a0a0")][(k + n) % 3])
		"fallen":  # a pillar that came down and broke once
			for k in 2:
				var x := (k - 0.5) * size.x * 0.51
				put.call(x, 0.62, 0.12 * (k * 2 - 1), Vector3(size.x * 0.48, 1.2, size.y * 0.7), Color("a8b4bc"), 0.05 * (k * 2 - 1))
				put.call(x, 0.62, 0.12 * (k * 2 - 1), Vector3(size.x * 0.47, 0.8, size.y * 0.96), Color("94a2ac"), 0.05 * (k * 2 - 1))
			for k in 6:
				put.call(sin(n + k * 2.0) * 0.9, 0.16, cos(k * 2.3) * size.y * 0.4, Vector3(0.4, 0.3, 0.36), Color("8a969e"), k * 0.9)
			put.call(size.x / 2.0, 0.62, 0.12, Vector3(0.3, 1.34, size.y), Color("c8d4d8"))
		"planter":  # tipped over, and still growing
			put.call(0, 0.35, 0, Vector3(size.x, 0.7, size.y), Color("5c6c78"))
			put.call(0, 0.72, 0, Vector3(size.x - 0.3, 0.08, size.y - 0.3), Color("3a2c20"))
			for k in 7:
				put.call((k - 3) * size.x * 0.13, 1.0, 0.3 * sin(k * 2.0), Vector3(0.4, 0.7 + 0.2 * (k % 3), 0.4), Color("4f8a50").lightened(0.06 * (k % 3)), k)
		"unit":  # cooling machines
			put.call(0, 0.6, 0, Vector3(size.x, 1.2, size.y), Color("8a94a0"))
			for k in 5:
				put.call(0, 0.3 + k * 0.18, size.y / 2.0 + 0.02, Vector3(size.x - 0.4, 0.06, 0.05), Color("3a424c"))
			put.call(0, 1.24, 0, Vector3(size.x * 0.5, 0.1, size.y * 0.6), Color("4a5460"))
		"mast":  # antennas lying across the roof
			for side: float in [-1.0, 1.0]:
				put.call(0, 0.3, side * size.y * 0.4, Vector3(size.x, 0.12, 0.12), Color("c04a40"))
				put.call(0, 1.1, side * size.y * 0.2, Vector3(size.x, 0.1, 0.1), Color("e8e0d8"))
			for k in int(size.x / 1.3):
				var x := (k + 0.5) * 1.3 - size.x / 2.0
				put.call(x, 0.7, 0, Vector3(0.08, 0.9, size.y * 0.8), Color("c04a40") if k % 4 < 2 else Color("e8e0d8"), 0.5 if k % 2 else -0.5)
			glow.call(size.x / 2.0, 0.9, 0, Vector3(0.3, 0.3, 0.3), Color("ff4a4a"), 2.2)
		"pillar":
			d.rod(CoastView._v(c, 1.0), r * 0.82, 2.0, Color("b0bcc4")).rod(CoastView._v(c, 0.14), r, 0.28, Color("7c8a94")).rod(CoastView._v(c, 2.04), r * 0.95, 0.12, Color("d8e4e8"))
			for i in 8:
				d.box(CoastView._v(c + Vector2.from_angle(TAU * i / 8.0) * r * 0.82, 1.0), Vector3(0.1, 1.7, 0.3), Color("94a2ac"), -TAU * i / 8.0)
		"reception":
			put.call(0, 0.5, 0, Vector3(size.x, 1.0, size.y), Color("5c6c78"))
			put.call(0, 1.04, 0, Vector3(size.x + 0.2, 0.1, size.y + 0.2), Color("e8ecec"))
			glow.call(0, 0.55, size.y / 2.0 + 0.03, Vector3(size.x * 0.7, 0.3, 0.04), Color("8fd8ff"), 1.3)
			for i in 4:
				put.call((i - 1.5) * size.x * 0.24, 1.35, 0, Vector3(0.9, 0.55, 0.08), DARK)
				put.call((i - 1.5) * size.x * 0.24 + 0.8, 1.13, 0.5, Vector3(0.5, 0.1, 0.4), Color("f0ead8"), 0.3 * i)
		"turnstile":
			for i in 5:
				var z := (i - 2.0) * size.y * 0.22
				put.call(0, 0.55, z, Vector3(size.x, 1.1, 0.5), Color("9aa8b0"))
				glow.call(0, 1.13, z, Vector3(0.7, 0.04, 0.2), Color("ff5a4a") if i % 2 else Color("5affa0"), 1.6)
				if i < 4:
					put.call(0, 0.8, z + size.y * 0.11, Vector3(0.1, 0.1, size.y * 0.15), STEEL)
		"cubicle":  # walls on three sides, a desk, a phone that still rings
			put.call(0, 0.62, -size.y / 2.0 + 0.08, Vector3(size.x, 1.24, 0.14), Color("8a9484"))
			for side: float in [-1.0, 1.0]:
				put.call(side * (size.x / 2.0 - 0.07), 0.62, 0, Vector3(0.14, 1.24, size.y), Color("9ca694"))
			put.call(0, 0.74, -0.4, Vector3(size.x - 0.4, 0.08, 1.5), Color("c8b898"))
			put.call(-0.7, 1.05, -0.8, Vector3(0.8, 0.5, 0.08), DARK)
			glow.call(-0.7, 1.05, -0.75, Vector3(0.68, 0.38, 0.03), Color("9ad8c0") if n % 3 else Color("4a6a80"), 0.9)
			put.call(0.9, 0.84, -0.4, Vector3(0.36, 0.14, 0.3), Color("2c3038"), 0.4)
			glow.call(1.0, 0.93, -0.4, Vector3(0.08, 0.04, 0.08), Color("ff4a3a"), 2.2)
			put.call(0.1, 0.45, 0.8, Vector3(0.6, 0.1, 0.6), Color("3a5a78"), n * 0.7)
			put.call(0.1, 0.8, 1.06, Vector3(0.56, 0.6, 0.1), Color("3a5a78"), n * 0.7)
		"tradedesk":
			var long := maxf(size.x, size.y)
			var lies := size.x > size.y
			for k in int(long / 1.7):
				var at := (k + 0.5) * long / int(long / 1.7) - long / 2.0
				var spot := func(x: float, z: float) -> Vector2: return Vector2(x, z) if lies else Vector2(z, x)
				var p: Vector2 = spot.call(at, 0.0)
				put.call(p.x, 0.42, p.y, Vector3(1.6, 0.84, minf(size.x, size.y) - 0.1) if lies else Vector3(minf(size.x, size.y) - 0.1, 0.84, 1.6), Color("3a4a54"))
				for side: float in [-0.55, 0.55]:
					p = spot.call(at, side)
					put.call(p.x, 1.16, p.y, Vector3(1.3, 0.56, 0.07) if lies else Vector3(0.07, 0.56, 1.3), DARK)
					p = spot.call(at, side * 1.1)
					glow.call(p.x, 1.16, p.y, Vector3(1.1, 0.4, 0.03) if lies else Vector3(0.03, 0.4, 1.1), Color("3affa0") if (n + k) % 3 else Color("ff5a5a"), 0.8)
		"pit":  # where the loudest ones stood
			for i in 3:
				d.rod(CoastView._v(c, 0.15 + i * 0.3), r * (1.0 - i * 0.24), 0.3, [Color("5a7480"), Color("4a606c"), Color("3a4c58")][i])
			d.rod(CoastView._v(c, 1.3), 0.5, 0.9, Color("c0a050")).lit(CoastView._v(c, 1.85), Vector3(0.7, 0.2, 0.7), Color("4fffb0"), 1.6)
			for i in 18:
				d.lit(CoastView._v(c + Vector2.from_angle(TAU * i / 18.0) * r * 0.99, 0.32), Vector3(0.1, 0.06, 1.2), Color("4fffb0") if i % 3 else Color("ff5a5a"), 1.3, -TAU * i / 18.0)
		"rack":
			put.call(0, 0.85, 0, Vector3(size.x, 1.7, size.y), Color("222a36"))
			put.call(0, 1.74, 0, Vector3(size.x + 0.1, 0.08, size.y + 0.1), Color("5a6c88"))
			for k in int(size.y / 1.25):
				var z := (k + 0.5) * size.y / int(size.y / 1.25) - size.y / 2.0
				for side: float in [-1.0, 1.0]:
					put.call(side * size.x / 2.0, 0.85, z + 0.55, Vector3(0.06, 1.6, 0.05), Color("4a5a74"))
					for i in 3:
						glow.call(side * (size.x / 2.0 + 0.02), 0.4 + i * 0.45, z + 0.1 * ((n + k + i) % 5 - 2), Vector3(0.04, 0.06, 0.3), [Color("5affc0"), Color("5a9cff"), Color("5a9cff"), Color("ffb040")][(n * 3 + k + i * 5) % 4], 1.6)
		"boardtable":
			put.call(0, 0.4, 0, Vector3(size.x * 0.8, 0.8, size.y * 0.4), Color("3c2820"))
			put.call(0, 0.85, 0, Vector3(size.x, 0.12, size.y * 0.7), Color("7a4a30"))
			for i in 9:
				for side: float in [-1.0, 1.0]:
					var x := (i - 4.0) * size.x * 0.105
					put.call(x, 0.6, side * size.y * 0.42, Vector3(0.9, 0.9, 0.5), Color("2c2a30"), 0.1 * ((i * 3 + n) % 3 - 1))
					put.call(x, 0.93, side * size.y * 0.22, Vector3(0.5, 0.03, 0.36), Color("ece6d4"), 0.2 * ((i + n) % 3 - 1))
		"bigdesk":
			put.call(0, 0.42, 0, Vector3(size.x - 0.3, 0.84, size.y * 0.55), Color("5a3626"))
			put.call(0, 0.88, 0, Vector3(size.x, 0.1, size.y * 0.7), Color("8a5a3a"))
			put.call(0, 0.7, -size.y * 0.42, Vector3(1.2, 1.4, 0.5), Color("3a2420"))
			put.call(-1.5, 1.2, 0, Vector3(1.0, 0.6, 0.07), DARK)
			glow.call(1.9, 1.24, 0, Vector3(0.5, 0.24, 0.24), Color("9affb0"), 1.4)
			put.call(1.9, 1.02, 0, Vector3(0.1, 0.3, 0.1), Color("c0a050"))
		"sofa":
			put.call(0, 0.3, 0, Vector3(size.x, 0.5, size.y), Color("7a3a34"))
			put.call(0, 0.8, -size.y / 2.0 + 0.3, Vector3(size.x, 0.7, 0.55), Color("6a302c"))
			for i in 4:
				put.call((i - 1.5) * size.x * 0.24, 0.6, 0.25, Vector3(size.x * 0.23, 0.16, size.y * 0.66), Color("94483e"))
		"bell":  # the red light on top of the tower, now at eye level
			d.rod(CoastView._v(c, 0.3), r, 0.6, Color("6c6484")).rod(CoastView._v(c, 0.8), r * 0.72, 0.5, Color("544c6c")).rod(CoastView._v(c, 1.4), r * 0.4, 0.8, Color("8a3a40"))
			d.lit(CoastView._v(c, 1.9), Vector3(1.7, 0.5, 1.7), Color("ff3a3a"), 2.4, 0.4)
			for i in 12:
				d.lit(CoastView._v(c + Vector2.from_angle(TAU * i / 12.0) * r * 0.9, 0.64), Vector3(0.4, 0.08, 0.4), Color("ff6a6a"), 1.4)
		"antenna":
			d.rod(CoastView._v(c, 0.25), r, 0.5, Color("6c6484")).rod(CoastView._v(c, 1.1), 0.24, 1.5, STEEL)
			for i in 3:
				d.rod(CoastView._v(c, 0.9 + i * 0.4), r * (0.8 - i * 0.22), 0.07, Color("a89cc4"))
			d.lit(CoastView._v(c, 1.98), Vector3(0.24, 0.24, 0.24), Color("ff4a4a"), 2.2)
		"seats":
			for row in 2:
				var z := (row - 0.5) * size.y * 0.5
				put.call(0, 0.25 + row * 0.12, z, Vector3(size.x, 0.5 + row * 0.24, size.y * 0.48), Color("787e88"))
				for i in int(size.x / 0.9):
					var x := (i + 0.5) * 0.9 - int(size.x / 0.9) * 0.45
					var color: Color = CLUB[0] if (n % 2) == 0 else CLUB[2]
					if (i * 7 + n + row * 3) % 9 == 0:
						continue  # torn out
					put.call(x, 0.62 + row * 0.24, z - 0.1, Vector3(0.7, 0.1, 0.6), color)
					put.call(x, 0.9 + row * 0.24, z + 0.24, Vector3(0.7, 0.5, 0.1), color.lightened(0.08))
		"stage":  # the podium for a cup nobody got
			for i in 3:
				put.call(0, 0.15 + i * 0.3, 0, Vector3(size.x * (1.0 - i * 0.22), 0.3, size.y * (1.0 - i * 0.24)), [Color("5a5f6a"), Color("747a88"), Color("d8d0b8")][i])
			d.rod(CoastView._v(c, 1.2), 0.3, 0.6, Color("e0b840")).rod(CoastView._v(c, 1.7), 0.75, 0.5, Color("f0c850")).rod(CoastView._v(c, 0.94), 0.6, 0.1, Color("e0b840"))
			for side: float in [-1.0, 1.0]:
				put.call(side * 1.0, 1.7, 0, Vector3(0.14, 0.4, 0.3), Color("e0b840"))
		"tent":
			var cloth: Color = TENTS[n % TENTS.size()]
			for side: float in [-1.0, 1.0]:
				put.call(0, 0.9, side * 1.15, Vector3(4.6, 0.09, 2.9), cloth if side > 0 else cloth.darkened(0.12), 0.0, side * 0.72)
			put.call(0, 1.86, 0, Vector3(4.8, 0.12, 0.18), cloth.lightened(0.2))
			put.call(0, 0.12, 0, Vector3(4.4, 0.2, 3.8), Color("5a4a3a"))
			for side: float in [-1.0, 1.0]:
				put.call(side * 2.25, 0.95, 0, Vector3(0.1, 1.8, 0.1), Color("8a6a48"))
			glow.call(1.9, 0.7, 0, Vector3(0.3, 0.7, 0.9), Color("ffc070"), 1.1)
		"fire":
			for i in 8:
				d.box(CoastView._v(c + Vector2.from_angle(TAU * i / 8.0) * r * 0.85, 0.16), Vector3(0.44, 0.34, 0.4), Color("6a6860"), i)
			d.box(CoastView._v(c, 0.2), Vector3(1.2, 0.2, 0.24), Color("4a3020"), 0.5).box(CoastView._v(c, 0.28), Vector3(1.2, 0.2, 0.24), Color("5a3a26"), -0.7)
			d.lit(CoastView._v(c, 0.5), Vector3(0.6, 0.5, 0.6), Color("ff8a30"), 2.2, 0.3).lit(CoastView._v(c, 0.85), Vector3(0.3, 0.5, 0.3), Color("ffd060"), 2.4, 0.9)
		"bench":
			put.call(0, 0.2, 0, Vector3(size.x - 0.6, 0.3, 0.5), STEEL)
			for i in 9:
				var x := (i - 4.0) * size.x * 0.108
				for side: float in [-1.0, 1.0]:
					put.call(x, 0.46, side * 0.65, Vector3(0.74, 0.12, 0.8), Color("3a6a90"))
					put.call(x, 0.8, side * 0.2, Vector3(0.74, 0.6, 0.1), Color("4a80a8"))
				if (i + n) % 4 == 0:
					put.call(x, 0.74, 0.7, Vector3(0.6, 0.44, 0.36), Color("8a5a3a"), 0.3)
		"scanner":
			put.call(0, 0.4, 0, Vector3(size.x, 0.8, 1.3), Color("5a6068"))
			put.call(0, 0.83, 0, Vector3(size.x - 0.1, 0.06, 1.0), DARK)
			put.call(0, 1.1, 0, Vector3(2.6, 1.6, 2.6), Color("c8c0a8"))
			for side: float in [-1.0, 1.0]:
				put.call(side * 1.32, 1.05, 0, Vector3(0.05, 0.9, 1.1), DARK)
				put.call(side * 2.5, 1.05, 0, Vector3(0.8, 0.4, 0.6), Color("8a4a3a") if n % 2 else Color("4a6a8a"), 0.2)
			glow.call(0, 1.5, 1.33, Vector3(1.6, 0.4, 0.04), Color("ffc040"), 1.4)
			glow.call(0, 1.95, 0, Vector3(0.3, 0.14, 0.3), Color("5affa0") if n % 3 else Color("ff4a4a"), 2.2)
		"gatedesk":
			put.call(0, 0.5, 0, Vector3(size.x, 1.0, 1.2), Color("4a5a80"))
			put.call(0, 1.03, 0, Vector3(size.x + 0.16, 0.08, 1.5), Color("c8d4e8"))
			glow.call(0, 0.6, 0.63, Vector3(size.x * 0.8, 0.24, 0.04), Color("b08aff"), 1.4)
			glow.call(0, 0.6, -0.63, Vector3(size.x * 0.8, 0.24, 0.04), Color("b08aff"), 1.4)
			for i in 3:
				put.call((i - 1) * 2.2, 1.32, 0, Vector3(0.8, 0.46, 0.08), DARK)
				put.call((i - 1) * 2.2 + 0.7, 1.12, 0.3, Vector3(0.24, 0.1, 0.4), Color("f4f0e4"), 0.4 * i)
		"limousine":
			var paint: Color = [Color("23262e"), Color("e0dcd0"), Color("4a2430")][n % 3]
			put.call(0, 0.52, 0, Vector3(size.x - 0.2, 0.62, size.y - 0.3), paint)
			put.call(0, 0.24, 0, Vector3(size.x, 0.2, size.y - 0.5), Color("14161a"))
			put.call(-0.3, 1.06, 0, Vector3(size.x * 0.62, 0.52, size.y - 0.8), Color("2a3a4a"))
			put.call(-0.3, 1.36, 0, Vector3(size.x * 0.58, 0.09, size.y - 0.9), paint.lightened(0.1))
			for x: float in [-3.2, 3.2]:
				for z: float in [-1.0, 1.0]:
					put.call(x, 0.36, z * (size.y / 2.0 - 0.25), Vector3(1.2, 0.72, 0.3), Color("101216"))
			for z: float in [-1.05, 1.05]:
				glow.call(size.x / 2.0 - 0.06, 0.6, z, Vector3(0.06, 0.18, 0.5), Color("fff0c8"), 1.4 if n % 2 else 0.4)
				glow.call(-size.x / 2.0 + 0.06, 0.6, z, Vector3(0.06, 0.16, 0.5), Color("ff4a3c"), 1.4)
		"barrier":
			put.call(0, 0.4, 0, Vector3(size.x, 0.8, size.y * 0.6), Color("c8c4b4"))
			put.call(0, 0.1, 0, Vector3(size.x, 0.2, size.y), Color("a8a494"))
			for i in 4:
				put.call((i - 1.5) * size.x * 0.24, 0.6, 0, Vector3(size.x * 0.12, 0.3, size.y * 0.64), Color("d87a30"))
			glow.call(0, 0.9, 0, Vector3(0.24, 0.2, 0.24), Color("ffa040"), 2.0)
		"hedge":  # cut into shapes, every morning, for nobody
			var leaf := Color("3f7a3a") if n % 2 else Color("4a8644")
			d.rod(CoastView._v(c, 0.2), r, 0.4, Color("a89c80")).rod(CoastView._v(c, 0.7), r * 0.88, 0.8, leaf)
			for i in 14:
				var o := Vector2.from_angle(TAU * i / 14.0)
				d.box(CoastView._v(c + o * r * 0.76, 0.85 + 0.08 * (i % 3)), Vector3(0.9, 0.7, 0.9), leaf.lightened(0.05 * (i % 3)), i * 1.7)
			if n % 3 == 0:
				for i in 4:
					d.rod(CoastView._v(c, 1.3 + i * 0.26), r * (0.5 - i * 0.11), 0.28, leaf.lightened(0.05 * i))
			else:
				d.box(CoastView._v(c, 1.5), Vector3(1.7, 1.1, 1.7), leaf.lightened(0.08), n * 0.4)
				d.box(CoastView._v(c, 2.15), Vector3(0.9, 0.5, 0.9), leaf.lightened(0.14), n * 0.4 + 0.5)
		"fountain":
			d.rod(CoastView._v(c, 0.25), r, 0.5, Color("c8c0a8")).rod(CoastView._v(c, 0.46), r * 0.86, 0.14, Color("4a90a8")).rod(CoastView._v(c, 0.8), 0.4, 1.1, Color("d8d0b8")).rod(CoastView._v(c, 1.3), 1.2, 0.16, Color("d8d0b8")).rod(CoastView._v(c, 1.38), 1.0, 0.08, Color("6ab8d0"))
			for i in 8:
				d.lit(CoastView._v(c + Vector2.from_angle(TAU * i / 8.0) * r * 0.7, 0.55), Vector3(0.2, 0.05, 0.2), Color("a0f0ff"), 1.2)
		"piano":
			d.rod(CoastView._v(c, 0.12), r, 0.24, Color("b08848")).rod(CoastView._v(c, 0.25), r * 0.92, 0.06, Color("6a2430"))
			put.call(0, 0.95, -0.2, Vector3(2.7, 0.36, 2.2), Color("16161c"))
			put.call(0.1, 1.6, -0.7, Vector3(2.5, 0.08, 1.8), Color("1e1e26"), 0.0, -0.6)
			put.call(0, 1.02, 1.05, Vector3(2.4, 0.1, 0.4), Color("f4f0e4"))
			for x: float in [-1.1, 1.1]:
				put.call(x, 0.5, 0.6, Vector3(0.14, 0.6, 0.14), Color("16161c"))
			put.call(0, 0.55, 1.75, Vector3(1.3, 0.16, 0.5), Color("6a2430"))
		"loungers":
			for side: float in [-1.0, 1.0]:
				put.call(0, 0.34, side * 0.95, Vector3(size.x * 0.86, 0.16, 1.2), Color("f0e8d4"))
				put.call(-size.x * 0.32, 0.66, side * 0.95, Vector3(1.6, 0.14, 1.2), Color("f8f0dc"))
				put.call(0, 0.14, side * 0.95, Vector3(size.x * 0.8, 0.24, 0.9), Color("a08050"))
			put.call(0, 0.5, 0, Vector3(0.5, 0.9, 0.4), Color("a08050"))
			glow.call(0, 1.0, 0, Vector3(0.18, 0.2, 0.18), Color("ff9ad0"), 1.4)
		"bar":
			put.call(0, 0.5, 0, Vector3(size.x, 1.0, 1.3), Color("6a4428"))
			put.call(0, 1.04, 0, Vector3(size.x + 0.2, 0.1, 1.7), Color("e8d8b0"))
			glow.call(0, 0.3, 0.68, Vector3(size.x * 0.9, 0.08, 0.04), Color("ffd060"), 1.8)
			glow.call(0, 0.3, -0.68, Vector3(size.x * 0.9, 0.08, 0.04), Color("ffd060"), 1.8)
			for i in 8:
				var at := CoastView._v(c, 1.24) + Vector3((i - 3.5) * size.x * 0.11, 0, 0.24 * (i % 2)).rotated(Vector3.UP, turn)
				d.rod(at, 0.08, 0.32 + 0.08 * (i % 3), [Color("6aa880"), Color("d8a040"), Color("a83a4a"), Color("d8e8f0")][(i + n) % 4])


# --- Around the districts --------------------------------------------------------------------

## White lines on the grass, two goals, and rows painted on the stands.
static func _pitch(d: Detail, arena: Arena) -> void:
	var c := CoastView.drawn(arena, 620, 430)
	var white := Color("d8e0d0")
	for i in 60:
		var a := TAU * (i + 0.5) / 60.0
		var at := c + Vector2.from_angle(a) * 11.0
		d.box(CoastView._v(at, 0.02), Vector3(1.18, 0.03, 0.2), white, CoastView._turn(Vector2.from_angle(a + PI / 2.0)))
	for z: float in [-1.0, 1.0]:
		_paint(d, arena, c + Vector2(0, z * 11.0), c + Vector2(0, z * 36.0), white)
	for side: float in [-1.0, 1.0]:
		var goal := c + Vector2(side * 50.5, 0)
		_paint(d, arena, goal + Vector2(-side * 9.0, -8.0), goal + Vector2(-side * 9.0, 8.0), white)
		for z: float in [-8.0, 8.0]:
			_paint(d, arena, goal + Vector2(-side * 9.0, z), goal + Vector2(side * 9.0, z), white)
	for ring: float in [-7.4, -3.7, 3.7, 7.4]:
		for i in 82:
			var a := deg_to_rad(-121.0 + 242.0 * (i + 0.5) / 82.0)
			var at := c + Vector2(cos(a) * (83.6 + ring), sin(a) * (64.4 + ring))
			var way := Vector2(-sin(a) * (83.6 + ring), cos(a) * (64.4 + ring))
			if not arena.land.is_safe(at):
				d.box(CoastView._v(at, 0.012), Vector3(way.length() * deg_to_rad(242.0 / 82.0) * 0.9, 0.02, 0.24), Color("8c949e"), CoastView._turn(way.normalized()))
	for i in 6:  # floodlights behind the stands, half of them still on
		var a := deg_to_rad(-110.0 + 44.0 * i)
		var at := c + Vector2(cos(a) * 99.0, sin(a) * 80.0)
		d.box(CoastView._v(at, 1.6), Vector3(0.6, 5.0, 0.6), Color("5a626c")).box(CoastView._v(at, 4.3), Vector3(3.4, 1.4, 0.4), DARK, CoastView._turn(Vector2.from_angle(a + PI / 2.0)))
		for k in 6:
			@warning_ignore("integer_division")
			var spot := at - Vector2.from_angle(a) * 0.24 + Vector2.from_angle(a + PI / 2.0) * ((k % 3) - 1.0) * 1.05
			@warning_ignore("integer_division")
			d.lit(CoastView._v(spot, 4.0 + 0.6 * (k / 3)), Vector3(0.8, 0.44, 0.08), Color("f4f8ff"), 2.2 if (i + k) % 2 else 0.3, CoastView._turn(Vector2.from_angle(a + PI / 2.0)))


## A white line, only where there is ground to paint on.
static func _paint(d: Detail, arena: Arena, from: Vector2, to: Vector2, color: Color) -> void:
	for spot in CoastView._along(PackedVector2Array([from, to]), 1.0, 0.5):
		if arena.land.on(spot.at) and arena.land.gap(spot.at) > 0.5 and not arena.land.is_safe(spot.at):
			d.box(CoastView._v(spot.at, 0.02), Vector3(1.0, 0.03, 0.2), color, CoastView._turn(spot.way))


## The shuttles at their gates, on pads with a ring of lights.
static func _shuttles(parent: Node3D, d: Detail, arena: Arena) -> void:
	const HULL: Array[Vector2] = [Vector2(58, 0), Vector2(44, -9), Vector2(14, -13), Vector2(-14, -44), Vector2(-40, -50), Vector2(-34, -16), Vector2(-46, -14), Vector2(-46, 14), Vector2(-34, 16), Vector2(-40, 50), Vector2(-14, 44), Vector2(14, 13), Vector2(44, 9)]
	var plan: Dictionary = GameData.plans[arena.map_id].land
	for i in plan.gates_at.size():
		var c := _at(arena, plan.gates_at[i])
		var a := deg_to_rad(float(plan.gates_at[i][2]))
		var disc := PackedVector2Array(range(32).map(func(k: int) -> Vector2: return c + Vector2.from_angle(TAU * k / 32.0) * 13.4))
		CoastView.slab(parent, {"kind": "pad", "shape": disc}, ["concrete", Color("3c4654"), 1.4, -0.45, 0.6], -0.9)
		for k in 20:
			d.lit(CoastView._v(c + Vector2.from_angle(TAU * k / 20.0) * 12.6, -0.38), Vector3(0.4, 0.14, 0.4), Color("6fd8ff") if k % 2 else Color("ffb040"), 1.8)
		for layer: Array in [[1.0, -0.1, 0.7, Color("a8b2bc")], [0.8, 0.7, 1.15, Color("c4ccd4")]]:
			var shape := PackedVector2Array(HULL.map(func(v: Vector2) -> Vector2: return c + (v * 0.2 * float(layer[0])).rotated(a)))
			CoastView.slab(parent, {"kind": "hull", "shape": shape}, ["panels", layer[3], 1.2, layer[2], 0.0], layer[1])
		var ahead := Vector2.from_angle(a)
		for k in 14:  # the line out to the runway
			d.box(CoastView._v(c + ahead * (16.0 + k * 3.2), -0.86), Vector3(2.0, 0.04, 0.3), Color("c8a040"), CoastView._turn(ahead))
		var turn := CoastView._turn(ahead)
		d.box(CoastView._v(c + ahead * 0.6, 1.5), Vector3(11.0, 1.1, 2.3), Color("d0d8de"), turn).box(CoastView._v(c + ahead * 6.4, 1.45), Vector3(1.8, 0.7, 1.7), Color("243a50"), turn)
		d.lit(CoastView._v(c + ahead * 7.32, 1.45), Vector3(0.05, 0.3, 1.4), Color("9ae4ff"), 1.5, turn)
		d.box(CoastView._v(c - ahead * 5.6, 2.4), Vector3(3.0, 1.8, 0.3), [Color("c84a3a"), Color("3a6ab0"), Color("d8a030"), Color("4a8a5a"), Color("7a4a9a")][i], turn)
		for side: float in [-1.0, 1.0]:
			var tail := c - ahead * 9.4 + ahead.orthogonal() * side * 1.6
			d.box(CoastView._v(tail, 0.8), Vector3(1.0, 1.1, 1.4), DARK, turn).lit(CoastView._v(tail - ahead * 0.54, 0.8), Vector3(0.06, 0.7, 1.0), Color("ff9a4a"), 1.6, turn)
