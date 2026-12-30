class_name SuburbView
extends Node3D
## The Unbuilt: lawns that end in the dark, side streets around nothing, and six show homes with every light on.

var main: GameMain
var _arena: Arena
var _homes: Array[Node3D] = []  # the lights of each show home
var _walls: Dictionary = {}  # rect -> what the Developer built there


static func ground(parent: Node3D, arena: Arena) -> void:
	var under := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * (arena.half * 2.0 + 140.0)
	under.mesh = plane
	under.position.y = -0.5
	under.material_override = Surface.make("grass", Color("231f18"), 2.2, 0.3, 1.0)
	parent.add_child(under)
	for i in arena.land.pieces.size():
		if arena.land.pieces[i].kind == "grass":
			CoastView.slab(parent, arena.land.pieces[i], ["grass", Color("4c7a3e") if i % 2 else Color("477438"), 1.1, 0.0004 * i, 0.5], -0.5)
		elif arena.land.pieces[i].kind == "dirt":  # forest floor and mud
			CoastView.slab(parent, arena.land.pieces[i], ["grass", Color("5e4c34"), 1.0, 0.012 + 0.0008 * i, 0.3], -0.5)
	var plan: Dictionary = GameData.plans[arena.map_id].land
	var d := Detail.new()
	var white := StandardMaterial3D.new()
	white.albedo_color = Color("c8ccc0")
	var lines := RoadView._strips()
	for part: Array in [[3.1, 0.03, Color("b4b6ae")], [2.6, 0.04, Color("3a3f45")]]:  # a curb, and the road on top of it
		var mat := Surface.make("paving" if part[0] > 3.0 else "concrete", part[2], 1.0, 0.45, 0.5)
		for i in plan.roads.size():
			_ribbon(parent, CaveView._path(arena, plan.roads[i]), part[0] * (1.25 if i == 0 else 1.0), part[1] + 0.0006 * i, mat)
		for i in plan.ends.size():
			_disc(parent, _at(arena, plan.ends[i]), float(plan.ends[i][2]) * Arena.CELL * 0.42 + part[0] - 2.6, part[1] + 0.004, mat)
	for i in plan.paths.size():
		_ribbon(parent, CaveView._path(arena, plan.paths[i]), 1.5, 0.045 + 0.002 * i, Surface.make("concrete", Color("7a6240"), 1.0, 0.2, 0.9))
	for i in plan.roads.size():
		for spot in CoastView._along(CaveView._path(arena, plan.roads[i]), 5.0, 3.0):
			var side: Vector2 = (spot.way as Vector2).orthogonal() * 0.09
			var long: Vector2 = spot.way * 1.1
			if i == 0 or not arena.land.pieces.any(func(p: Dictionary) -> bool: return p.has("end") and Geometry2D.is_point_in_polygon(spot.at, p.shape)):
				RoadView._flat(lines, spot.at - long - side, spot.at + long - side, spot.at + long + side, 0.06)
				RoadView._flat(lines, spot.at - long - side, spot.at + long + side, spot.at - long + side, 0.06)
		for spot in CoastView._along(CaveView._path(arena, plan.roads[i]), 21.0, 7.0):  # street lamps, on alternating sides
			var way: Vector2 = spot.way
			var at: Vector2 = spot.at + way.orthogonal() * (4.4 if int(spot.at.x) % 2 else -4.4)
			if arena.land.on(at) and arena.land.gap(at) > 0.0:
				d.rod(CoastView._v(at, 1.6), 0.07, 3.2, Color("4a5258")).lit(CoastView._v(at + (spot.at - at).normalized() * 0.4, 3.2), Vector3(0.7, 0.12, 0.3), Color("ffe6b0"), 2.4, CoastView._turn(way.orthogonal()))
				RoomBuilder._lamp(parent, at, Color("ffdca0"), 12.0, 2.6, false)
	RoadView._lay(parent, lines, white)
	_rim(d, arena)
	for s in arena.land.solids:
		match str(s.kind):
			"office":
				_office(parent, d, arena, s)
			"pit":
				_pit(parent, d, s)
			"pipes", "mixer":
				_site_thing(d, s)
	for i in plan.plots.size():
		_plot(parent, d, arena, plan.plots[i], i)
	var sign_at := CoastView.drawn(arena, 95, 452)
	d.box(CoastView._v(sign_at, 1.5), Vector3(5.2, 1.7, 0.14), Color("f0ead8")).rod(CoastView._v(sign_at + Vector2(-2.2, 0), 0.6), 0.08, 1.2, Color("8a6a44")).rod(CoastView._v(sign_at + Vector2(2.2, 0), 0.6), 0.08, 1.2, Color("8a6a44"))
	RoomBuilder._sign(parent, sign_at + Vector2(0, 0.3), "EVERYBODY LIVES HERE", Color("3a7a4a"), 1.55)
	_tufts(parent, arena)
	_wood(parent, d, arena, plan.trees)
	RoomBuilder._sign(parent, CoastView.drawn(arena, 455, 176), "PRIVATE. NO GROWN-UPS", Color("d8c08a"), 2.4)
	d.build(parent, true)


static func _at(arena: Arena, t: Array) -> Vector2:
	return Vector2(t[0], t[1]) * Arena.CELL - Vector2(arena.half, arena.half)


static func _ribbon(parent: Node3D, path: PackedVector2Array, wide: float, y: float, mat: Material) -> void:
	var st := RoadView._strips()
	for shape in Geometry2D.offset_polyline(path, wide, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND):
		if Geometry2D.is_polygon_clockwise(shape):
			continue
		var order := Geometry2D.triangulate_polygon(shape)
		for i in range(0, order.size(), 3):
			RoadView._flat(st, shape[order[i]], shape[order[i + 1]], shape[order[i + 2]], y)
	RoadView._lay(parent, st, mat)


static func _disc(parent: Node3D, at: Vector2, reach: float, y: float, mat: Material) -> void:
	var st := RoadView._strips()
	for i in 40:
		RoadView._flat(st, at, at + Vector2.from_angle(TAU * i / 40.0) * reach, at + Vector2.from_angle(TAU * (i + 1) / 40.0) * reach, y)
	RoadView._lay(parent, st, mat)


## White fences where a lawn ends, with gaps where the money did.
static func _rim(d: Detail, arena: Arena) -> void:
	var n := 0
	for r: Array in CaveView.rims(arena, ["rock", "dirt"]):  # nobody fences a wood or a building site
		var way: Vector2 = ((r[1] as Vector2) - r[0]).normalized()
		var out: Vector2 = (r[2] + r[3]).normalized()
		var long: float = (r[0] as Vector2).distance_to(r[1])
		var turn := CoastView._turn(way)
		n += 1
		if sin((r[0].x + r[0].y) * 0.13) < -0.25:
			continue
		for y: float in [0.3, 0.62]:
			d.box(CoastView._v((r[0] + r[1]) / 2.0 + out * 0.15, y), Vector3(long + 0.04, 0.08, 0.05), Color("dcdfd6"), turn)
		for spot in CoastView._along(PackedVector2Array([r[0], r[1]]), 0.55, 0.2):
			d.box(CoastView._v(spot.at + out * 0.1, 0.42), Vector3(0.14, 0.84 if out.x + out.y < 0.3 else 0.6, 0.05), Color("eceee6"), turn)


static func _tufts(parent: Node3D, arena: Arena) -> void:
	var spots: Array[Rect2] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 420:
		var cell: Vector2i = arena.land.open[rng.randi_range(0, arena.land.open.size() - 1)]
		var at := Arena.center(cell)
		if arena.land.gap(at) < 1.5:
			spots.append(Rect2(at - Vector2(0.5, 0.5), Vector2.ONE))
	RoadView._grass(parent, spots, 5.0, Color("5c8a44"))


## The wood between the two streets. Whatever would stand between you and the path stays low.
static func _wood(parent: Node3D, d: Detail, arena: Arena, trees: Array) -> void:
	for i in trees.size():
		var at := _at(arena, trees[i])
		var r := float(trees[i][2]) * Arena.CELL
		if arena.land.on(at) or range(12).any(func(k: int) -> bool: return arena.land.on(at + Vector2.from_angle(TAU * k / 12.0) * (r * 0.75))):
			continue
		var green := Color("2f5a34").lerp(Color("4a6e34"), fposmod(i * 0.37, 1.0))
		var hides := range(1, 6).any(func(k: int) -> bool: return arena.land.on(at - Vector2(k, k) * 1.2))
		if hides:
			for k in 3:
				d.box(CoastView._v(at + Vector2.from_angle(i + k * 2.1) * r * 0.35, 0.2), Vector3(r * 0.9, 0.7 + 0.15 * k, r * 0.9), green.lightened(0.05 * k), i + k * 0.7)
			continue
		var high := 2.2 + fposmod(i * 0.71, 1.0) * 1.6
		d.rod(CoastView._v(at, high * 0.35), 0.2, high * 0.8, Color("5a4430"))
		for k in 4:
			d.box(CoastView._v(at, high * 0.62 + k * 0.62), Vector3.ONE * (r * (1.5 - k * 0.32)) * Vector3(1, 0, 1) + Vector3(0, 0.66, 0), green.lightened(0.05 * k), i * 0.9 + k * 0.5)
	var hut := CoastView.drawn(arena, 455, 182)  # the tree house that came down, with its ladder
	d.box(CoastView._v(hut, 0.7), Vector3(3.2, 1.5, 2.2), Color("8a6440"), 0.3, 0.16).box(CoastView._v(hut, 1.6), Vector3(3.7, 0.16, 2.8), Color("5a3e2a"), 0.3, 0.16).box(CoastView._v(hut + Vector2(0.3, 1.2), 0.7), Vector3(0.8, 0.7, 0.1), Color("241a14"), 0.3, 0.16)


static func _site_thing(d: Detail, s: Dictionary) -> void:
	var c := (s.box as Rect2).get_center()
	var turn := -deg_to_rad(float(s.turn))
	var size := Vector2(s.size[0], s.size[1]) * Arena.CELL
	if s.kind == "pipes":
		for k in 3:
			d.box(CoastView._v(c, 0.3 + (0.55 if k == 2 else 0.0)) + Vector3(0, 0, [-0.42, 0.42, 0.0][k]).rotated(Vector3.UP, turn), Vector3(size.x, 0.6, 0.6), Color("9aa0a0").darkened(0.06 * k), turn).box(CoastView._v(c, 0.3 + (0.55 if k == 2 else 0.0)) + Vector3(0, 0, [-0.42, 0.42, 0.0][k]).rotated(Vector3.UP, turn), Vector3(size.x + 0.05, 0.36, 0.36), Color("2a2c2c"), turn)
		return
	d.box(CoastView._v(c, 0.6), Vector3(size.x, 0.3, size.y * 0.7), Color("e0a03c"), turn).rod(CoastView._v(c, 1.35), 0.95, 1.2, Color("d8903c")).rod(CoastView._v(c, 2.0), 0.6, 0.3, Color("8a8c8c"))
	for side: float in [-1.0, 1.0]:
		d.box(CoastView._v(c, 0.4) + Vector3(0.9 * side, 0, 0.9).rotated(Vector3.UP, turn), Vector3(0.7, 0.7, 0.2), Color("1c1e20"), turn)


## An excavator between two trucks, nose to tail across the street, with barriers in front.
static func roadblock(node: Node3D, r: Rect2) -> void:
	var d := Detail.new()
	var c := r.get_center()
	var yellow := Color("e0a03c")
	for k in 3:
		var at := Vector2(c.x, r.position.y + (k + 0.5) * r.size.y / 3.0)
		var long := r.size.y / 3.0 - 0.5
		var base := CoastView._v(at, 0.0)
		for z: float in [-long * 0.32, long * 0.32]:
			for x: float in [-1.15, 1.15]:
				d.box(base + Vector3(x, 0.45, z), Vector3(0.4, 0.9, 1.0 if k != 1 else long * 0.62), Color("16181a"))
		if k == 1:
			d.box(base + Vector3(0, 1.2, 0), Vector3(2.4, 0.7, long * 0.6), yellow).box(base + Vector3(-0.5, 2.0, 0.4), Vector3(1.2, 1.0, 1.5), Color("2a3a44")).box(base + Vector3(-0.5, 2.55, 0.4), Vector3(1.3, 0.12, 1.6), yellow)
			d.box(base + Vector3(0.6, 2.1, -1.4), Vector3(0.4, 0.4, 2.8), yellow.darkened(0.1), 0.0, 0.45).box(base + Vector3(0.6, 1.0, -2.7), Vector3(1.0, 0.9, 0.7), Color("5a5f62"))
		else:
			d.box(base + Vector3(0, 1.4, 0.7), Vector3(2.4, 1.3, long * 0.66), Color("a8a498") if k else yellow).box(base + Vector3(0, 2.1, 0.7), Vector3(2.0, 0.3, long * 0.6), Color("5e4c34"))
			d.box(base + Vector3(0, 1.3, -long * 0.37), Vector3(2.3, 1.5, long * 0.24), Color("c8642c") if k else Color("d8d0c0")).box(base + Vector3(0, 1.7, -long * 0.37), Vector3(2.36, 0.5, long * 0.16), Color("22303a"))
		for side: float in [-1.0, 1.0]:
			d.box(base + Vector3(side * (r.size.x / 2.0 - 0.3), 0.7, 0), Vector3(0.1, 0.3, long * 0.7), Color("f0f0e8")).lit(base + Vector3(side * (r.size.x / 2.0 - 0.3), 1.0, 0), Vector3(0.2, 0.2, 0.2), Color("ffae3c"), 2.2)
	d.build(node, true)


# --- Buildings ---------------------------------------------------------------------------

const PAINTS: Array[Color] = [Color("e0c89c"), Color("a8c4d0"), Color("d8a8a0"), Color("b8cca0"), Color("cbb6d6"), Color("e4d8b8")]


## A show home. Only the walls and the roof; its lights are built apart, so they can go out.
static func _house(d: Detail, lights: Detail, c: Vector2, size: Vector2, n: int) -> void:
	var paint := PAINTS[n % PAINTS.size()]
	d.box(CoastView._v(c, 0.2), Vector3(size.x + 0.3, 0.4, size.y + 0.3), Color("9a9a92")).box(CoastView._v(c, 1.5), Vector3(size.x, 2.4, size.y), paint)
	for k in 7:  # a hipped roof in steps
		var f := 1.0 - k / 7.0
		d.box(CoastView._v(c, 2.8 + k * 0.22), Vector3(lerpf(size.x * 0.45, size.x + 0.8, f), 0.23, maxf(0.4, (size.y + 0.8) * f)), Color("6a3c34").lightened(k * 0.02) if n % 2 else Color("48525c").lightened(k * 0.02))
	d.box(CoastView._v(c + Vector2(size.x * 0.3, -size.y * 0.15), 4.1), Vector3(0.7, 1.4, 0.7), Color("8a5a4a"))
	for spot: Array in [[Vector2(-size.x * 0.3, size.y / 2.0), 0.0], [Vector2(size.x * 0.3, size.y / 2.0), 0.0], [Vector2(size.x / 2.0, 0), PI / 2.0]]:
		var at: Vector2 = c + spot[0]
		d.box(CoastView._v(at, 1.65), Vector3(1.9, 1.35, 0.08), Color("f4f4ec"), spot[1])
		lights.lit(CoastView._v(at, 1.65), Vector3(1.65, 1.1, 0.12), Color("ffd890"), 1.7, spot[1])
		d.box(CoastView._v(at, 1.65), Vector3(0.07, 1.12, 0.16), Color("f4f4ec"), spot[1])
	d.box(CoastView._v(c + Vector2(0, size.y / 2.0), 1.35), Vector3(1.1, 2.0, 0.1), Color("7a2f34") if n % 2 else Color("2f5a4a")).box(CoastView._v(c + Vector2(0, size.y / 2.0 + 0.8), 0.12), Vector3(1.8, 0.24, 1.5), Color("b4b4aa"))
	lights.lit(CoastView._v(c + Vector2(0.9, size.y / 2.0 + 0.06), 2.0), Vector3(0.18, 0.26, 0.14), Color("fff0c8"), 2.6)


static func _office(parent: Node3D, d: Detail, _arena: Arena, s: Dictionary) -> void:
	var r: Rect2 = s.box
	var c := r.get_center()
	d.box(CoastView._v(c, 0.2), Vector3(r.size.x + 0.3, 0.4, r.size.y + 0.3), Color("8a8c8c")).box(CoastView._v(c, 1.7), Vector3(r.size.x, 2.8, r.size.y), Color("e8e4d8")).box(CoastView._v(c, 3.2), Vector3(r.size.x + 1.0, 0.24, r.size.y + 1.0), Color("3a7a5a"))
	d.lit(CoastView._v(c + Vector2(0, r.size.y / 2.0), 1.6), Vector3(r.size.x - 2.0, 1.7, 0.1), Color("ffe8b8"), 1.5)
	for x in 6:
		d.box(CoastView._v(Vector2(r.position.x + 1.0 + x * (r.size.x - 2.0) / 5.0, r.end.y), 1.6), Vector3(0.14, 1.8, 0.2), Color("f4f4ec"))
	RoomBuilder._sign(parent, Vector2(c.x, r.end.y + 0.3), "SALES OFFICE", Color("a0ffc8"), 3.9)
	for i in 9:  # little flags on a string
		d.box(CoastView._v(Vector2(r.position.x + (i + 0.5) * r.size.x / 9.0, r.end.y + 0.6), 3.0), Vector3(0.4, 0.4, 0.03), [Color("e05a4a"), Color("f0d060"), Color("5aa8d8")][i % 3])


## The hole for the pool, or the lake. It filled up by itself.
static func _pit(parent: Node3D, d: Detail, s: Dictionary) -> void:
	CoastView.slab(parent, {"shape": s.shape, "kind": "pit"}, ["concrete", Color("5a4630"), 1.0, 0.06, 0.0], -0.4)
	for inner in Geometry2D.offset_polygon(s.shape, -0.9):
		CoastView.slab(parent, {"shape": inner, "kind": "pit"}, ["water", Color("2c5a5e"), 1.0, 0.08, 0.0], 0.0)
	var shape: PackedVector2Array = s.shape
	for i in shape.size():  # barrier tape
		var a := shape[i]
		var b := shape[(i + 1) % shape.size()]
		d.rod(CoastView._v(a, 0.5), 0.06, 1.0, Color("e8e8e0")).box(CoastView._v((a + b) / 2.0, 0.85), Vector3(a.distance_to(b), 0.12, 0.02), Color("f0a030"), CoastView._turn((b - a).normalized()))


## A plot nobody finished: the frame of a house, and planks.
static func _plot(parent: Node3D, d: Detail, arena: Arena, p: Array, n: int) -> void:
	var at := _at(arena, p)
	if arena.land.on(at) and arena.land.gap(at) > 0.0:
		return
	var turn := -deg_to_rad(float(p[2]))
	var spot := func(x: float, y: float, z: float) -> Vector3: return CoastView._v(at, y) + Vector3(x, 0, z).rotated(Vector3.UP, turn)
	var wood := Color("c49a62")
	d.box(spot.call(0, -0.3, 0), Vector3(7.4, 0.4, 5.2), Color("84847c"), turn)
	for x in 6:
		for z: float in [-2.4, 2.4]:
			d.box(spot.call(-3.5 + x * 1.4, 0.9, z), Vector3(0.14, 2.0, 0.14), wood, turn)
	for z in 4:
		for x: float in [-3.5, 3.5]:
			d.box(spot.call(x, 0.9, -2.4 + z * 1.6), Vector3(0.14, 2.0, 0.14), wood, turn)
	for z: float in [-2.4, 2.4]:
		d.box(spot.call(0, 1.95, z), Vector3(7.2, 0.14, 0.16), wood.darkened(0.1), turn)
	if n % 2:
		for x in 4:
			d.box(spot.call(-3.0 + x * 2.0, 2.3, 0), Vector3(0.12, 0.12, 5.4), wood.lightened(0.1), turn)
	for k in 3:
		d.box(spot.call(4.6, -0.2 + k * 0.16, 0.4 * k), Vector3(0.9, 0.14, 3.0), wood.lightened(0.08 * k), turn + 0.1 * k)


# --- What changes --------------------------------------------------------------------------

static func make(for_main: GameMain, parent: Node3D) -> SuburbView:
	var v := SuburbView.new()
	v.main = for_main
	v._arena = for_main.sim.arena
	parent.add_child(v)
	var d := Detail.new()
	for home: Dictionary in v._arena.marks.home:
		v._homes.append(Node3D.new())
		v.add_child(v._homes[-1])
	for s in v._arena.land.solids:
		if s.kind != "house":
			continue
		var r: Rect2 = s.box
		var lights := Detail.new()
		SuburbView._house(d, lights, r.get_center(), r.size, int(s.n))
		var best := 0
		for m: Dictionary in v._arena.marks.home:
			if m.pos.distance_to(r.get_center()) < (v._arena.marks.home[best].pos as Vector2).distance_to(r.get_center()):
				best = m.index
		lights.build(v._homes[best], false)
		RoomBuilder._lamp(v._homes[best], r.get_center() + Vector2(0, r.size.y / 2.0 + 2.0), Color("ffd890"), 13.0, 3.2, false)
	d.build(v, true)
	ChoreMarks.make(for_main, v, {"home": func(_i: int) -> Array: return [Detail.new().box(Vector3(0, 0.55, 0), Vector3(0.7, 1.1, 0.4), Color("5a6a62")).box(Vector3(0, 1.14, 0), Vector3(0.84, 0.1, 0.54), Color("3a4642")).lit(Vector3(0, 0.75, 0.21), Vector3(0.24, 0.24, 0.04), Color("ffd27a"), 1.8), 2.1, true]})
	return v


func _process(_delta: float) -> void:
	if main == null or main.sim.arena != _arena:
		return
	var done := Chores.is_done(main.sim)
	for i in _homes.size():
		_homes[i].visible = not done and not i in main.sim.place.did
	var now := {}
	for w: Dictionary in main.sim.place.walls:
		now[w.rect] = true
		if not _walls.has(w.rect):
			_walls[w.rect] = _build_wall(w.rect)
	for r: Rect2 in _walls.keys():
		if not now.has(r):
			(_walls[r] as Node3D).queue_free()
			_walls.erase(r)


## A house wall that shoots out of the lawn. Low enough to see who is behind it.
func _build_wall(r: Rect2) -> Node3D:
	var node := Node3D.new()
	add_child(node)
	var c := r.get_center()
	var d := Detail.new().box(CoastView._v(c, 0.75), Vector3(r.size.x, 1.5, r.size.y), Color("e0c89c")).box(CoastView._v(c, 1.55), Vector3(r.size.x + 0.2, 0.14, r.size.y + 0.2), Color("f4f4ec"))
	for i in int(maxf(r.size.x, r.size.y) / 1.6):
		var at := c + (Vector2(1, 0) if r.size.x > r.size.y else Vector2(0, 1)) * ((i + 0.5) * 1.6 - maxf(r.size.x, r.size.y) / 2.0)
		d.lit(CoastView._v(at, 0.9), Vector3(0.7 if r.size.x > r.size.y else r.size.x + 0.06, 0.6, 0.7 if r.size.x <= r.size.y else r.size.y + 0.06), Color("ffd890"), 1.4)
	d.build(node, true)
	node.position.y = -1.6
	create_tween().tween_property(node, "position:y", 0.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return node
