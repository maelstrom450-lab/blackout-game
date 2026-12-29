class_name CaveView
extends RefCounted
## The Grow: tunnels that follow the roots, a stream to walk along, and a crop of its own in every hall.
## The ground is drawn from the same outlines people walk on. Rock stands high behind you and low in front, so it hides nobody.

const ROCK := Color("7a6048")
const ROOT := Color("6e5638")
const SOIL := Color("33261a")
const WOOD := Color("7a5c40")
## The color of each hall's floor. The crop itself has the color of its item.
const FLOORS := {"moss": Color("4c5a34"), "vines": Color("3a4c38"), "caps": Color("4a4050"), "roots": Color("543a30"), "kelp": Color("34484e"), "husks": Color("5a5038"), "thorns": Color("50383e"), "bulbs": Color("565034"), "lamps": Color("4c4a3c"), "nursery": Color("4a3a44"), "compost": Color("3e3428"), "head": Color("5a4a48")}


static func hue(arena: Arena, hall: String) -> Color:
	if hall == "compost":
		return Color("e8b070")
	for h: Dictionary in Grow.halls():
		if h.folk == hall:
			return Color(str(GameData.gear.families[h.part].hue))
	return Color("ffe8b0") if hall == "lamps" else Color(str(GameData.gear.families.heart_seed.hue))


static func ground(parent: Node3D, arena: Arena) -> void:
	var under := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * (arena.half * 2.0 + 140.0)
	under.mesh = plane
	under.position.y = -0.9
	under.material_override = Surface.make("concrete", Color("1a140f"), 2.4, 0.0, 1.0)
	parent.add_child(under)
	for i in arena.land.pieces.size():
		var p: Dictionary = arena.land.pieces[i]
		if p.kind == "rock":
			continue
		var hall := str(p.get("hall", ""))
		CoastView.slab(parent, p, ["grass", FLOORS.get(hall, Color("4e4030")), 0.8, 0.02 if hall else 0.01 if p.kind == "pocket" else 0.0, 0.1], -0.9)
	_walls(parent, arena)
	var tunnels := CoastView._along(_path(arena, (GameData.plans[arena.map_id].land.stream as Array)), 13.0, 9.0)
	for spot in tunnels:  # work lamps along the stream
		RoomBuilder._lamp(parent, spot.at, Color("ffd8a0"), 13.0, 2.0, false)
	var plan: Dictionary = GameData.plans[arena.map_id].land
	_stream(parent, arena, plan.stream)
	var roots := RoadView._strips()
	for line: Array in plan.roots:
		_tube(roots, _path(arena, line), 0.34, 0.05)
	_hanging_roots(roots, arena)
	RoadView._lay(parent, roots, Surface.make("planks", ROOT, 0.5, 0.0, 0.8)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var d := Detail.new()
	for s in arena.land.solids:
		_solid(parent, d, s, arena)
	for p in arena.land.pieces:
		if p.has("hall"):
			_hall(parent, d, arena, p)
	_lift(parent, d, arena)
	_pockets(parent, d, arena)
	d.build(parent, true)


static func _path(arena: Arena, line: Array) -> PackedVector2Array:
	return PackedVector2Array(line.map(func(t: Array) -> Vector2: return Vector2(t[0], t[1]) * Arena.CELL - Vector2(arena.half, arena.half)))


# --- Rock ---------------------------------------------------------------------------

## The rims of the ground with the way out of them: [from, to, way at from, way at to].
static func rims(arena: Arena, but: Array[String] = ["rock"]) -> Array:
	var land := arena.land
	var sums := {}
	var found: Array = []
	for i in land.rims:
		var a := land.edges[i][0]
		var b := land.edges[i][1]
		if a.distance_squared_to(b) < 0.0004:
			continue
		var n := (b - a).normalized().orthogonal()
		var mid := (a + b) / 2.0
		var here := land.kind_at(mid + n * 0.12)
		if here != "" and land.kind_at(mid - n * 0.12) == "":
			n = -n
		elif here != "":
			continue
		if land.kind_at(mid - n * 0.12) in but:
			continue
		found.append([a, b, n])
		for v: Vector2 in [a, b]:
			sums[v.snapped(Vector2.ONE * 0.02)] = sums.get(v.snapped(Vector2.ONE * 0.02), Vector2.ZERO) + n
	return found.map(func(f: Array) -> Array:
		var from: Vector2 = sums[(f[0] as Vector2).snapped(Vector2.ONE * 0.02)]
		var to: Vector2 = sums[(f[1] as Vector2).snapped(Vector2.ONE * 0.02)]
		return [f[0], f[1], from.normalized() if from.length() > 0.2 else f[2], to.normalized() if to.length() > 0.2 else f[2]])


## How high rock may stand on this side without hiding anyone.
static func _tall(out: Vector2, at: Vector2) -> float:
	var near := smoothstep(-0.35, 0.3, (out.x + out.y) / 1.414)
	return lerpf(2.5, 0.3, near) * (0.86 + 0.14 * sin(at.x * 1.3 + at.y * 0.9) + 0.1 * sin(at.x * 3.7 - at.y * 2.9))


static func _profile(arena: Arena, at: Vector2, out: Vector2) -> Array[Vector3]:
	var room := 0.5
	while room < 3.4 and not arena.land.on(at + out * (room + 0.6)):
		room += 0.4
	room = maxf(0.15, room - 0.35)
	var high := _tall(out, at)
	var bump := 0.12 * sin(at.x * 2.3 + at.y * 3.1)
	return [CoastView._v(at - out * 0.05, -0.1), CoastView._v(at + out * minf(room * 0.3, 0.16 + bump), high * 0.45), CoastView._v(at + out * minf(room * 0.5, 0.42 - bump), high),
		CoastView._v(at + out * room * 0.75, high * 1.08 + bump), CoastView._v(at + out * room, -0.9)] as Array[Vector3]


static func _walls(parent: Node3D, arena: Arena) -> void:
	var st := RoadView._strips()
	for r: Array in rims(arena):
		var a := _profile(arena, r[0], r[2])
		var b := _profile(arena, r[1], r[3])
		var out: Vector2 = (r[2] + r[3]).normalized()
		for i in 4:
			var face := Vector3(-out.x, 0.5, -out.y) if i < 2 else Vector3.UP if i == 2 else Vector3(out.x, 0.4, out.y)
			quad(st, a[i], b[i], b[i + 1], a[i + 1], face)
	var m := RoadView._lay(parent, st, Surface.make("grass", ROCK, 1.6, 0.1, 0.6))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Two triangles that look the way of `face`.
static func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, face: Vector3) -> void:
	for t: Array in [[a, b, c], [a, c, d]]:
		var way: Vector3 = ((t[1] as Vector3) - t[0]).cross((t[2] as Vector3) - t[0])
		if way.length_squared() < 0.000001:
			continue
		var turned: bool = way.dot(face) > 0.0
		st.set_normal((way if turned else -way).normalized())
		for v: Vector3 in ([t[0], t[2], t[1]] if turned else t):
			st.add_vertex(v)


# --- Roots and water ------------------------------------------------------------------

static func _tube(st: SurfaceTool, path: PackedVector2Array, thick: float, y: float) -> void:
	var line: Array[Vector3] = []
	for i in path.size():
		var k := float(i) / maxf(1.0, path.size() - 1)
		line.append(CoastView._v(path[i], y + sin(k * PI) * 0.18))
	_limb(st, line, thick, thick * 0.55)


static func _limb(st: SurfaceTool, line: Array[Vector3], thick: float, thin: float) -> void:
	var rings: Array = []
	for i in line.size():
		var way := (line[mini(i + 1, line.size() - 1)] - line[maxi(0, i - 1)]).normalized()
		var side := way.cross(Vector3.UP if absf(way.y) < 0.8 else Vector3.RIGHT).normalized()
		var up := side.cross(way)
		var r := lerpf(thick, thin, float(i) / maxf(1.0, line.size() - 1))
		rings.append(range(7).map(func(n: int) -> Vector3: return line[i] + (side * cos(TAU * n / 6.0) + up * sin(TAU * n / 6.0)) * r))
	for i in rings.size() - 1:
		for n in 6:
			quad(st, rings[i][n], rings[i + 1][n], rings[i + 1][n + 1], rings[i][n + 1], (rings[i][n] as Vector3) - line[i] + ((rings[i][n + 1] as Vector3) - line[i]))


## Roots that come down over the rock behind you and run out over the floor.
static func _hanging_roots(st: SurfaceTool, arena: Arena) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 19
	for r: Array in rims(arena):
		var out: Vector2 = r[2]
		if out.x + out.y > -0.5 or rng.randf() > 0.2 or (r[0] as Vector2).distance_to(arena.spawn) < 5.0:
			continue
		var at: Vector2 = r[0]
		var high := _tall(out, at)
		var along := out.orthogonal() * rng.randf_range(-0.8, 0.8)
		var thick := rng.randf_range(0.06, 0.17)
		_limb(st, [CoastView._v(at + out * 1.1, high + 0.05), CoastView._v(at + out * 0.3, high + 0.12), CoastView._v(at - out * 0.02 + along * 0.4, high * 0.5), CoastView._v(at - out * 0.16 + along, 0.16), CoastView._v(at - out * rng.randf_range(0.6, 1.5) + along * 1.6, 0.0)] as Array[Vector3], thick, thick * 0.4)


static func _stream(parent: Node3D, arena: Arena, line: Array) -> void:
	var path := Land._bent(_path(arena, line), false)
	for part: Array in [[1.5, 0.028, Surface.make("concrete", Color("5a5248"), 0.5, 0.6, 0.8)], [1.05, 0.04, Surface.make("water", Color("2f8a94"), 1.0)]]:
		var st := RoadView._strips()
		var shape := Geometry2D.offset_polyline(path, part[0] / 2.0, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND)[0]
		var order := Geometry2D.triangulate_polygon(shape)
		for i in range(0, order.size(), 3):
			RoadView._flat(st, shape[order[i]], shape[order[i + 1]], shape[order[i + 2]], part[1])
		RoadView._lay(parent, st, part[2])


# --- What grows ------------------------------------------------------------------------

static func _solid(parent: Node3D, d: Detail, s: Dictionary, arena: Arena) -> void:
	if s.kind == "lamp":  # the first one they ever hung, as thick as a tree
		var at := Vector2(s.circle[0], s.circle[1]) * Arena.CELL - Vector2(arena.half, arena.half)
		d.rod(CoastView._v(at, 0.2), 1.3, 0.4, Color("4a4e52")).rod(CoastView._v(at, 1.5), 0.32, 2.6, Color("6a7074")).rod(CoastView._v(at, 2.9), 1.5, 0.2, Color("3a3e44"))
		for i in 8:
			var way := Vector2.from_angle(TAU * i / 8.0)
			d.lit(CoastView._v(at + way * 1.1, 2.72), Vector3(0.34, 0.16, 0.34), Color("fff0c0"), 2.4)
			d.box(CoastView._v(at + way * 0.5, 0.55), Vector3(0.1, 0.5, 0.1), Color("8a8f94"), -way.angle())
		RoomBuilder._lamp(parent, at + Vector2(0.8, 0.8), Color("ffe8b0"), 20.0, 4.0, true)
		return
	var at := Vector2(s.mid[0], s.mid[1]) * Arena.CELL - Vector2(arena.half, arena.half)
	var size := Vector2(s.size[0], s.size[1]) * Arena.CELL
	var turn := -deg_to_rad(float(s.turn))
	var spot := func(x: float, y: float, z: float) -> Vector3: return CoastView._v(at, y) + Vector3(x, 0, z).rotated(Vector3.UP, turn)
	d.box(spot.call(0, 0.24, 0), Vector3(size.x - 0.06, 0.48, size.y - 0.06), WOOD.darkened(0.2), turn)
	d.box(spot.call(0, 0.5, 0), Vector3(size.x, 0.08, size.y), WOOD, turn)
	d.box(spot.call(0, 0.53, 0), Vector3(size.x - 0.22, 0.06, size.y - 0.22), SOIL, turn)
	for i in 4:
		d.box(spot.call((i - 1.5) * size.x * 0.3, 0.26, size.y / 2.0), Vector3(0.1, 0.52, 0.06), WOOD.darkened(0.35), turn)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(at)
	var many := int(size.x / 0.5)
	for i in many:
		for z: float in [-0.3, 0.3]:
			_crop(d, s.hall, spot.call((i + 0.5) / many * (size.x - 0.4) - size.x / 2.0 + 0.2, 0.55, z * size.y * 0.8), rng, 0.85)
	var glow := Color("ff9af0").lerp(hue(arena, s.hall), 0.35)  # a grow lamp on two posts over the bed
	for x: float in [-0.5, 0.5]:
		d.rod(spot.call(x * (size.x - 0.2), 1.15, 0.0), 0.035, 2.3, Color("8a8f94"))
	d.box(spot.call(0, 2.3, 0), Vector3(size.x, 0.07, 0.26), Color("4a4e54"), turn)
	for i in 5:
		d.lit(spot.call((i - 2) * size.x * 0.18, 2.24, 0), Vector3(0.3, 0.05, 0.16), glow, 1.9)


static func _hall(parent: Node3D, d: Detail, arena: Arena, p: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(p.hall)
	var middle: Vector2 = (p.box as Rect2).get_center()
	var tint := hue(arena, p.hall)
	RoomBuilder._lamp(parent, middle, tint.lerp(Color.WHITE, 0.35), 19.0, 4.2, false)
	if p.hall == "lamps":
		return
	var shape: PackedVector2Array = p.shape
	for i in 700:  # thick along the rock, thin where you walk
		var at := (p.box as Rect2).position + Vector2(rng.randf(), rng.randf()) * (p.box as Rect2).size
		if not Geometry2D.is_point_in_polygon(at, shape) or not arena.land.on(at):
			continue
		var gap := arena.land.gap(at)
		if gap < 0.15 or gap > 1.0 and rng.randf() < 0.95:
			continue
		_crop(d, p.hall if p.hall != "compost" else ["caps", "moss", "roots"][i % 3], CoastView._v(at, 0.02), rng, rng.randf_range(0.8, 1.2) if gap < 1.0 else 0.35)


## One plant, `k` its size.
static func _crop(d: Detail, hall: String, at: Vector3, rng: RandomNumberGenerator, k: float) -> void:
	var turn := rng.randf() * TAU
	var lean := rng.randf_range(-0.16, 0.16)
	match hall:
		"moss":
			var green := Color("6fae3a").lerp(Color("a8d85a"), rng.randf())
			d.box(at + Vector3.UP * 0.08 * k, Vector3(0.5, 0.2, 0.44) * k, green.darkened(0.25), turn).box(at + Vector3.UP * 0.2 * k, Vector3(0.3, 0.14, 0.28) * k, green, turn + 0.6)
			if rng.randf() < 0.5:
				d.rod(at + Vector3.UP * 0.38 * k, 0.012, 0.3 * k, green).lit(at + Vector3.UP * 0.54 * k, Vector3.ONE * 0.07 * k, Color("d8f060"), 0.9)
		"vines":
			var green := Color("2f7a48").lerp(Color("58b868"), rng.randf())
			d.rod(at + Vector3.UP * 0.55 * k, 0.03, 1.1 * k, WOOD)
			for i in 5:
				var way := Vector3(cos(turn + i * 1.9), 0, sin(turn + i * 1.9))
				d.box(at + way * 0.13 * k + Vector3.UP * (0.16 + i * 0.2) * k, Vector3(0.34, 0.035, 0.2) * k, green.lightened(i * 0.03), -turn - i * 1.9, 0.5)
		"caps":
			var cap := Color("8a5ac0").lerp(Color("c88aff"), rng.randf())
			var tall := rng.randf_range(0.3, 0.8) * k
			d.rod(at + Vector3.UP * tall / 2.0, 0.05 * k, tall, Color("d8cce0"))
			d.rod(at + Vector3.UP * tall, 0.27 * k, 0.09 * k, cap.darkened(0.15)).rod(at + Vector3.UP * (tall + 0.08 * k), 0.17 * k, 0.1 * k, cap)
			d.lit(at + Vector3.UP * (tall - 0.06 * k), Vector3(0.26, 0.03, 0.26) * k, Color("d8a0ff"), 1.5)
		"roots":
			var red := Color("a8402c").lerp(Color("e0644a"), rng.randf())
			for i in 3:
				d.box(at + Vector3(cos(turn + i * 2.1) * 0.12, 0.26, sin(turn + i * 2.1) * 0.12) * k, Vector3(0.12, 0.62 - i * 0.1, 0.12) * k, red.darkened(i * 0.1), turn + i, lean + 0.35 * (i - 1))
			d.box(at + Vector3.UP * 0.05 * k, Vector3(0.4, 0.12, 0.36) * k, red.darkened(0.3), turn)
		"kelp":
			var blue := Color("1f5a6e").lerp(Color("3fa8c8"), rng.randf())
			for i in 3:
				var tall := rng.randf_range(0.7, 1.3) * k
				d.box(at + Vector3(cos(turn + i * 2.0) * 0.1, tall / 2.0, sin(turn + i * 2.0) * 0.1), Vector3(0.14 * k, tall, 0.03), blue.lightened(i * 0.05), turn + i, rng.randf_range(-0.2, 0.2))
		"husks":
			var dry := Color("b89a58").lerp(Color("e8d08a"), rng.randf())
			d.rod(at + Vector3.UP * 0.6 * k, 0.03, 1.2 * k, dry.darkened(0.25))
			for i in 4:
				d.box(at + Vector3(cos(turn + i * 1.6) * 0.14, 0.45 + i * 0.16, sin(turn + i * 1.6) * 0.14) * k, Vector3(0.42, 0.03, 0.09) * k, dry, -turn - i * 1.6, 0.0).box(at + Vector3(0, 0.95, 0) * k, Vector3(0.11, 0.3, 0.11) * k, dry.lightened(0.15), turn, lean)
		"thorns":
			var dark := Color("4a2a38")
			for i in 3:
				var way := Vector3(cos(turn + i * 2.1), 0, sin(turn + i * 2.1))
				d.box(at + way * 0.12 * k + Vector3.UP * 0.36 * k, Vector3(0.06, 0.78, 0.06) * k, dark, turn + i, 0.4 * (i - 1))
				d.box(at + way * 0.2 * k + Vector3.UP * (0.3 + i * 0.16) * k, Vector3(0.2, 0.035, 0.035) * k, Color("ff8ab0"), -turn - i * 2.1)
			if rng.randf() < 0.4:
				d.lit(at + Vector3.UP * 0.78 * k, Vector3.ONE * 0.09 * k, Color("ff6a98"), 1.4)
		_:  # bulbs, and the hearts of the Head Grower's own bed
			var warm := Color("ffe45a") if hall == "bulbs" else Color("ff4f7a")
			var tall := rng.randf_range(0.3, 0.7) * k
			d.rod(at + Vector3.UP * tall / 2.0, 0.025, tall, Color("5a7a3a"))
			d.box(at + Vector3.UP * 0.14 * k, Vector3(0.4, 0.03, 0.1) * k, Color("5a7a3a"), turn).box(at + Vector3.UP * 0.18 * k, Vector3(0.4, 0.03, 0.1) * k, Color("6a8a44"), turn + 1.6)
			d.lit(at + Vector3.UP * (tall + 0.06 * k), Vector3(0.17, 0.22, 0.17) * k, warm, 1.7)


# --- Places ---------------------------------------------------------------------------

## The service lift you came down in: a cage, its cables, and a light that says it still works.
static func _lift(parent: Node3D, d: Detail, arena: Arena) -> void:
	var at := arena.spawn + Vector2(-1.9, -1.9)
	d.box(CoastView._v(at, 0.05), Vector3(2.6, 0.1, 2.6), Color("5a6066"), PI / 4.0)
	for i in 4:
		var way := Vector2.from_angle(TAU * i / 4.0) * 1.75
		d.box(CoastView._v(at + way, 1.4), Vector3(0.14, 2.8, 0.14), Color("c8a030"), PI / 4.0)
	d.box(CoastView._v(at, 2.8), Vector3(2.7, 0.16, 2.7), Color("6a7076"), PI / 4.0)
	for i in 7:
		d.box(CoastView._v(at + Vector2(-0.9, -0.9) + Vector2(1, -1) * (i - 3) * 0.22, 1.3), Vector3(0.05, 2.5, 0.05), Color("8a9096"))
	d.lit(CoastView._v(at, 2.68), Vector3(1.1, 0.06, 0.5), Color("a8ffd8"), 2.0)
	RoomBuilder._lamp(parent, arena.spawn, Color("a8ffd8"), 9.0, 1.8, false)
	RoomBuilder._sign(parent, at, "SERVICE LIFT", Color("ffcf5a"), 3.3)


## The seed store, the bunk of the first growers, and a hole with crates in it.
static func _pockets(parent: Node3D, d: Detail, arena: Arena) -> void:
	for p in arena.land.pieces:
		if p.kind != "pocket":
			continue
		var at := (p.box as Rect2).get_center()
		if at.distance_to(arena.spawn) < 6.0:
			continue
		RoomBuilder._lamp(parent, at, Color("ffcf90"), 7.0, 1.6, false)
		var reach := (p.box as Rect2).size.x / 2.0
		for i in 9:
			var way := Vector2.from_angle(PI + 0.1 + i * PI / 5.6)
			var spot := at + way * (reach - 0.35)
			if arena.land.gap(spot) > 0.7:
				continue
			if i % 3 == 0:
				d.box(CoastView._v(spot, 0.28), Vector3(0.6, 0.55, 0.5), WOOD.lightened(0.08), -way.angle())
			elif i % 3 == 1:
				d.box(CoastView._v(spot, 0.2), Vector3(0.5, 0.4, 0.62), Color("b8a070"), -way.angle()).box(CoastView._v(spot, 0.43), Vector3(0.34, 0.1, 0.44), Color("a08a5c"), -way.angle())
			else:
				d.rod(CoastView._v(spot, 0.3), 0.22, 0.6, Color("4a6a5a")).lit(CoastView._v(spot, 0.64), Vector3(0.1, 0.08, 0.1), Color("ffcf90"), 2.0)
