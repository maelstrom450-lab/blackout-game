class_name CorniceView
extends Node3D
## The Cornices: ledges around the tops of towers, ropes and planks between them, and the city a long way down.

const STONE := Color("7c858c")
## How each tower looks: ledge, facade, color of its windows, roof.
const TOWERS := {
	"lift": [Color("7f8890"), Color("39434e"), Color("ffcf8a"), Color("5a646c")], "loft": [Color("8c7f70"), Color("4c3f38"), Color("ffb46a"), Color("7a5a44")],
	"billboard": [Color("767c8c"), Color("2f3448"), Color("7fd8ff"), Color("4a5068")], "spike": [Color("6f8a88"), Color("1f3c44"), Color("8affe0"), Color("3a6a70")],
	"laundry": [Color("94826e"), Color("54433a"), Color("ffd89a"), Color("8a6a50")],
	"garden": [Color("7c8a74"), Color("35443c"), Color("d8ff9a"), Color("4a6a48")], "tanks": [Color("8a8478"), Color("3f4240"), Color("ffcf8a"), Color("6a6258")], "hotel": [Color("8a7480"), Color("4a2c3e"), Color("ff9ac0"), Color("5c3f50")], "pad": [Color("6a7278"), Color("333c46"), Color("bcd8ff"), Color("6a7278")], "crane": [Color("7a7a72"), Color("3c3a38"), Color("ffcf8a"), Color("7a7a72")]}
const CLOTHS: Array[Color] = [Color("e8e0d0"), Color("c8503c"), Color("4a8ab0"), Color("e0b04a"), Color("7ab08a"), Color("b07ac0")]

var main: GameMain
var _arena: Arena
var _things: Dictionary = {}
var _lights: Array[MeshInstance3D] = []
var _glow := StandardMaterial3D.new()
var _lamp := OmniLight3D.new()


static func ground(parent: Node3D, arena: Arena) -> void:
	var below := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * (arena.half * 2.0 + 160.0)
	below.mesh = plane
	below.position.y = -17.0
	below.material_override = Atmosphere._material("void", {"tint": Color("7f9ad0"), "city": 1.5})
	parent.add_child(below)
	var d := Detail.new()
	for p in arena.land.pieces:
		match str(p.kind):
			"ledge", "pad":
				_tower(parent, d, arena, p)
			"bridge":
				_bridge(parent, d, arena, p)
	for s in arena.land.solids:
		if s.kind == "core":
			_core(parent, d, arena, s)
		else:
			_vent(d, arena, s)
	_neighbors(d, arena)
	d.build(parent, true)


static func _at(arena: Arena, x: float, y: float) -> Vector2:
	return Vector2(x, y) * Arena.CELL - Vector2(arena.half, arena.half)


# --- Towers -------------------------------------------------------------------------

static func _tower(parent: Node3D, d: Detail, arena: Arena, p: Dictionary) -> void:
	var look: Array = TOWERS[p.tower]
	CoastView.slab(parent, p, ["concrete" if p.tower != "loft" else "tiles", look[0], 1.4, 0.0, 0.0], -0.55)
	var body := Geometry2D.offset_polygon(p.shape, -0.35)
	if body:
		CoastView.slab(parent, {"kind": "facade", "shape": body[0]}, ["concrete", look[1], 1.6, -0.5, 0.0], -17.0)
	var shape: PackedVector2Array = p.shape
	var out := CoastView._outward(shape)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(p.tower)
	for i in shape.size():
		var n := (i + 1) % shape.size()
		var a := shape[i]
		var b := shape[n]
		var way := (b - a).normalized()
		var side := way.orthogonal()
		if side.dot(out[i] + out[n]) < 0.0:
			side = -side
		var long := a.distance_to(b)
		for k in maxi(1, roundi(long / 1.6)):  # a low kerb, left out where a bridge begins
			var many := maxi(1, roundi(long / 1.6))
			var at := a.lerp(b, (k + 0.5) / many)
			if not arena.land.on(at + side * 0.3):
				d.box(CoastView._v(at - side * 0.1, 0.09), Vector3(long / many + 0.02, 0.2, 0.26), (look[0] as Color).lightened(0.18), CoastView._turn(way))
				d.box(CoastView._v(at + side * 0.02, -0.38), Vector3(long / many + 0.02, 0.18, 0.2), (look[0] as Color).darkened(0.25), CoastView._turn(way))
			if side.x + side.y < 0.25:
				continue  # that side faces away from the camera
			for floor_down in 6:
				var y := -1.7 - floor_down * 2.1
				var lit := rng.randf()
				var spot := CoastView._v(at - side * 0.33, y)
				var size := Vector3(minf(long / many * 0.62, 1.1), 1.15, 0.1)
				if lit < 0.34:
					d.lit(spot, size, (look[2] as Color).darkened(rng.randf() * 0.4 + floor_down * 0.07), 1.0, CoastView._turn(way))
				else:
					d.box(spot, size, (look[1] as Color).darkened(0.45), CoastView._turn(way))


## What stands in the middle of a tower, with its own roof.
static func _core(parent: Node3D, d: Detail, arena: Arena, s: Dictionary) -> void:
	var look: Array = TOWERS[s.tower]
	var tall := 1.5
	CoastView.slab(parent, {"kind": "wall", "shape": s.shape}, ["bricks" if s.tower in ["laundry", "loft"] else "panels", (look[1] as Color).lightened(0.16), 1.1, tall, 0.0], 0.0)
	var top := Geometry2D.offset_polygon(s.shape, -0.18)
	if top:
		CoastView.slab(parent, {"kind": "roof", "shape": top[0]}, ["roof" if s.tower == "loft" else "concrete", look[3], 1.2, tall + 0.04, 0.0], tall)
	var c := (s.box as Rect2).get_center()
	match s.tower:
		"lift":  # the winding house
			d.box(CoastView._v(c, 2.3), Vector3(4.2, 1.6, 3.6), Color("8a9298")).box(CoastView._v(c, 3.15), Vector3(4.5, 0.14, 3.9), Color("5a646c"))
			d.rod(CoastView._v(c + Vector2(-0.8, 0), 3.7), 0.7, 0.3, Color("c8a030"), "x").rod(CoastView._v(c + Vector2(0.9, 0), 3.7), 0.7, 0.3, Color("c8a030"), "x")
			d.lit(CoastView._v(c + Vector2(0, 1.83), 2.2), Vector3(1.6, 0.8, 0.06), Color("ffcf8a"), 1.3)
			d.lit(CoastView._v(c + Vector2(2.13, 0), 2.2), Vector3(0.06, 0.8, 1.4), Color("ffcf8a"), 1.3)
			for i in 5:
				d.box(CoastView._v(c + Vector2(-3.6 + i * 0.5, 4.3), 1.7), Vector3(0.3, 0.3, 0.9), Color("5a646c"))
		"loft":  # nest boxes all round, pigeons on top
			for i in 40:
				var way := Vector2.from_angle(deg_to_rad(-118.0 + i * 7.6))
				var spot := CoastView.drawn(arena, 380.0, 290.0)
				d.box(CoastView._v(spot + way * (CoastView.drawn(arena, 42.0, 0.0).x - CoastView.drawn(arena, 0.0, 0.0).x), 0.9), Vector3(0.5, 0.42, 0.08), Color("2a1c14"), -way.angle() - PI / 2.0)
				if i % 2:
					var bird := spot + way * (CoastView.drawn(arena, 52.0, 0.0).x - CoastView.drawn(arena, 0.0, 0.0).x + 0.4 * sin(i * 2.0))
					d.box(CoastView._v(bird, tall + 0.2), Vector3(0.3, 0.2, 0.18), Color("a8b0bc") if i % 3 else Color("e8e4dc"), i * 1.3).box(CoastView._v(bird + Vector2.from_angle(-i * 1.3) * 0.17, tall + 0.36), Vector3(0.12, 0.13, 0.12), Color("5a7a88"), i * 1.3)
		"billboard":  # you only ever see it from the side it wasn't made for, and it still shines
			var at := CoastView.drawn(arena, 590.0, 122.0)
			for x: float in [-7.5, -2.5, 2.5, 7.5]:
				d.rod(CoastView._v(at + Vector2(x, 0.4), 2.8), 0.1, 2.8, Color("50565e")).box(CoastView._v(at + Vector2(x, 1.0), 2.1), Vector3(0.1, 1.9, 0.1), Color("50565e"), 0.0, 0.5)
			d.box(CoastView._v(at, 4.0), Vector3(17.4, 3.4, 0.3), Color("22283a"))
			d.lit(CoastView._v(at + Vector2(0, 0.17), 4.0), Vector3(16.8, 2.8, 0.06), Color("2a5a9a"), 0.8)
			d.lit(CoastView._v(at + Vector2(-5.6, 0.22), 4.0), Vector3(2.6, 2.0, 0.06), Color("ff5a8a"), 1.3).lit(CoastView._v(at + Vector2(-5.6, 0.27), 4.0), Vector3(1.4, 1.0, 0.06), Color("ffe08a"), 1.4)
			RoomBuilder._sign(parent, at + Vector2(1.6, 0.6), "UP HERE IT'S QUIET", Color("aef4ff"), 4.0)
			RoomBuilder._lamp(parent, at + Vector2(0, 4.0), Color("8ab8ff"), 14.0, 2.6, false)
		"spike":  # glass that ends in a needle
			var tip := CoastView.drawn(arena, 830.0, 306.0)
			for i in 5:
				d.rod(CoastView._v(tip, tall + 0.5 + i * 1.0), 1.5 - i * 0.3, 1.0, Color("2f7a80").lightened(i * 0.06))
				d.rod(CoastView._v(tip, tall + 1.0 + i * 1.0), 1.55 - i * 0.3, 0.08, Color("a8fff0"))
			d.rod(CoastView._v(tip, 8.6), 0.07, 3.6, Color("c8d4d8")).lit(CoastView._v(tip, 10.4), Vector3.ONE * 0.3, Color("ff4a3c"), 2.4)
			RoomBuilder._lamp(parent, tip + Vector2(0, 5.5), Color("8affe0"), 13.0, 2.2, false)
		"garden":  # somebody grows tomatoes up here, under glass
			for i in 5:
				var row := c + Vector2(-5.2 + i * 2.6, 0)
				d.box(CoastView._v(row, tall + 0.3), Vector3(1.2, 0.5, 6.4), Color("6a4c34")).box(CoastView._v(row, tall + 0.58), Vector3(1.0, 0.1, 6.2), Color("33261a"))
				for k in 9:
					var high := 0.6 + 0.3 * absf(sin(i * 2.3 + k * 1.7))
					d.box(CoastView._v(row + Vector2(0, -2.8 + k * 0.7), tall + 0.6 + high / 2.0), Vector3(0.5, high, 0.4), Color("4f8a44").lightened(0.2 * absf(sin(k * 3.1 + i))), k * 1.1)
					if (i + k) % 3 == 0:
						d.lit(CoastView._v(row + Vector2(0.28, -2.7 + k * 0.7), tall + 0.95), Vector3.ONE * 0.16, Color("ff5a3c"), 0.7)
			for x: float in [-6.6, 6.6]:
				for z: float in [-3.6, 3.6]:
					d.rod(CoastView._v(c + Vector2(x, z), tall + 1.4), 0.07, 2.8, Color("a8b8b0"))
				d.box(CoastView._v(c + Vector2(x, 0), tall + 2.8), Vector3(0.1, 0.1, 7.3), Color("a8b8b0"))
			d.box(CoastView._v(c + Vector2(0, -3.6), tall + 2.8), Vector3(13.3, 0.1, 0.1), Color("a8b8b0"))
			for x: float in [-3.6, 0.0, 3.6]:
				d.lit(CoastView._v(c + Vector2(x, -3.5), tall + 2.66), Vector3(2.2, 0.08, 0.2), Color("ffb8f0"), 1.8)
			RoomBuilder._lamp(parent, c + Vector2(0, 2.0), Color("e8c8ff"), 14.0, 2.4, false)
		"tanks":  # the whole block drinks from these
			for i in 3:
				var at := c + Vector2.from_angle(deg_to_rad(-150.0 + i * 120.0)) * 3.9
				for k in 4:
					d.rod(CoastView._v(at + Vector2.from_angle(TAU * (k + 0.5) / 4.0) * 1.5, tall + 0.6), 0.1, 1.2, Color("5a4a3a"))
				d.rod(CoastView._v(at, tall + 2.5), 2.3, 2.7, Color("8a6446").lightened(i * 0.06))
				for y: float in [1.5, 2.5, 3.5]:
					d.rod(CoastView._v(at, tall + y), 2.35, 0.09, Color("3a3c40"))
				for k in 4:
					d.rod(CoastView._v(at, tall + 4.0 + k * 0.28), 2.4 - k * 0.6, 0.28, Color("4c5258").lightened(k * 0.05))
			RoomBuilder._lamp(parent, c + Vector2(4.0, 5.0), Color("ffcf8a"), 14.0, 2.2, false)
		"hotel":  # five stars once, by its own count
			var at := c + Vector2(0.0, -3.0)
			for x: float in [-4.6, -1.5, 1.5, 4.6]:
				d.rod(CoastView._v(at + Vector2(x, 0), tall + 1.6), 0.09, 3.2, Color("50464e"))
			d.box(CoastView._v(at, tall + 3.4), Vector3(10.4, 2.0, 0.24), Color("2c1a28"))
			d.lit(CoastView._v(at + Vector2(0, 0.15), tall + 4.32), Vector3(10.2, 0.08, 0.06), Color("ff5a9a"), 2.2).lit(CoastView._v(at + Vector2(0, 0.15), tall + 2.48), Vector3(10.2, 0.08, 0.06), Color("ff5a9a"), 2.2)
			RoomBuilder._sign(parent, at + Vector2(0, 0.5), "HOTEL ASTRA", Color("ff9ac8"), tall + 3.4)
			d.box(CoastView._v(c + Vector2(0.6, 3.6), tall + 0.25), Vector3(5.6, 0.5, 3.6), Color("a898a0")).lit(CoastView._v(c + Vector2(0.6, 3.6), tall + 0.51), Vector3(5.0, 0.04, 3.0), Color("3fa8c8"), 0.9)
			RoomBuilder._lamp(parent, c + Vector2(0, 3.0), Color("ff9ac8"), 15.0, 2.4, false)
		"laundry":  # boilers, steam pipes and one warm window
			for i in 3:
				var at := CoastView.drawn(arena, 560.0, 545.0 + i * 20.0)
				d.rod(CoastView._v(at, tall + 0.7), 0.75, 1.4, Color("b0643c")).rod(CoastView._v(at, tall + 1.45), 0.5, 0.14, Color("d88a50"))
			var up := CoastView.drawn(arena, 625.0, 515.0)
			d.box(CoastView._v(up, tall + 0.9), Vector3(5.6, 1.7, 4.6), Color("9a7a5c")).box(CoastView._v(up, tall + 1.8), Vector3(6.0, 0.16, 5.0), Color("6a4c38"))
			for x: float in [-1.7, 0.0, 1.7]:
				d.lit(CoastView._v(up + Vector2(x, 2.33), tall + 0.9), Vector3(1.1, 0.9, 0.06), Color("ffc878"), 1.4)


static func _vent(d: Detail, arena: Arena, s: Dictionary) -> void:
	var at := _at(arena, s.mid[0], s.mid[1])
	var size := Vector2(s.size[0], s.size[1]) * Arena.CELL
	var turn := -deg_to_rad(float(s.turn))
	d.box(CoastView._v(at, 0.42), Vector3(size.x, 0.84, size.y), Color("8a9498"), turn).box(CoastView._v(at, 0.88), Vector3(size.x + 0.1, 0.08, size.y + 0.1), Color("5c666c"), turn)
	for i in 4:
		d.box(CoastView._v(at, 0.25 + i * 0.15), Vector3(size.x + 0.04, 0.04, size.y + 0.04), Color("3a4248"), turn)


# --- Ways across --------------------------------------------------------------------

static func _bridge(parent: Node3D, d: Detail, arena: Arena, p: Dictionary) -> void:
	var half := float(p.width) * Arena.CELL / 2.0
	var wood: Color = {"cable": Color("6a6e72"), "lift": Color("b0a040"), "crane": Color("d8a428"), "stairs": Color("70787e")}.get(p.how, Color("9a7448"))
	CoastView.slab(parent, p, ["planks" if p.how in ["plank", "wash"] else "plate", wood, 0.8, 0.03, 0.0], -0.16)
	var n := 0
	for spot in CoastView._along(p.path, 1.7, 0.3):
		n += 1
		var side := (spot.way as Vector2).orthogonal()
		var turn := CoastView._turn(spot.way)
		for s: float in [-1.0, 1.0]:
			var at: Vector2 = spot.at + side * s * (half - 0.06)
			if arena.land.on(at + side * s * 0.3):
				continue
			match str(p.how):
				"crane":  # a lattice arm, low at the sides
					d.box(CoastView._v(at, 0.34), Vector3(1.75, 0.1, 0.1), wood.lightened(0.1), turn).box(CoastView._v(at, 0.2), Vector3(0.1, 0.4, 0.1), wood, turn).box(CoastView._v(at, -0.6), Vector3(1.75, 0.12, 0.12), wood.darkened(0.2), turn).box(CoastView._v(at, -0.25), Vector3(0.09, 1.1, 0.09), wood.darkened(0.1), turn, 0.7 if n % 2 else -0.7)
				"lift", "stairs":
					d.rod(CoastView._v(at, 0.4), 0.04, 0.8, wood.lightened(0.1)).box(CoastView._v(at, 0.8), Vector3(1.72, 0.06, 0.06), wood.lightened(0.2), turn)
				_:
					d.rod(CoastView._v(at, 0.4), 0.05, 0.85, Color("6a4c30")).box(CoastView._v(at, 0.72), Vector3(1.72, 0.045, 0.045), Color("d8c49a"), turn).box(CoastView._v(at, 0.4), Vector3(1.72, 0.035, 0.035), Color("d8c49a"), turn)
					if n % 3 == 1 and s > 0.0:
						d.lit(CoastView._v(at, 0.95), Vector3(0.15, 0.2, 0.15), Color("ffc870"), 1.7)
			if p.how == "wash" and s < 0.0:  # sheets on the far side, so they hide nobody
				d.box(CoastView._v(at - side * 0.35, 0.95), Vector3(1.1, 0.9, 0.03), CLOTHS[n % CLOTHS.size()], turn, 0.06 * sin(n * 2.0)).box(CoastView._v(at - side * 0.35, 1.42), Vector3(1.75, 0.03, 0.03), Color("d8c49a"), turn)
	var ends: PackedVector2Array = p.path
	RoomBuilder._lamp(parent, (ends[0] + ends[ends.size() - 1]) / 2.0, Color("ffc880"), 9.0, 1.7, false)


## Other roofs further down, to show how high this is.
static func _neighbors(d: Detail, arena: Arena) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 40
	var h := arena.half
	for x in range(int(-h) - 20, int(h) + 20, 13):
		for z in range(int(-h) - 10, int(h) + 20, 13):
			var at := Vector2(x, z) + Vector2(rng.randf_range(-2, 2), rng.randf_range(-2, 2))
			var size := Vector2(rng.randf_range(6, 10), rng.randf_range(6, 10))
			var top := rng.randf_range(-13.5, -7.0)
			if rng.randf() < 0.3 or arena.land.pieces.any(func(p: Dictionary) -> bool: return (p.box as Rect2).grow(5.0).has_point(at)):
				continue
			var color := Color("2a323e").lerp(Color("3a3440"), rng.randf()).darkened(clampf((-top - 7.0) * 0.06, 0.0, 0.5))
			d.box(CoastView._v(at, (top - 17.0) / 2.0), Vector3(size.x, top + 17.0, size.y), color).box(CoastView._v(at, top + 0.15), Vector3(size.x + 0.3, 0.3, size.y + 0.3), color.lightened(0.08))
			d.box(CoastView._v(at + size * 0.2, top + 0.7), Vector3(size.x * 0.3, 1.1, size.y * 0.3), color.lightened(0.05))
			var warm := Color("ffb868") if rng.randf() < 0.7 else Color("78c8ff")
			for floor_down in int((top + 16.0) / 1.9):
				for i in 4:
					if rng.randf() < 0.4:
						d.lit(CoastView._v(at + Vector2((i - 1.5) * size.x * 0.22, size.y / 2.0 + 0.02), top - 1.2 - floor_down * 1.9), Vector3(0.7, 0.8, 0.05), warm.darkened(0.45), 0.6)
					if rng.randf() < 0.4:
						d.lit(CoastView._v(at + Vector2(size.x / 2.0 + 0.02, (i - 1.5) * size.y * 0.22), top - 1.2 - floor_down * 1.9), Vector3(0.05, 0.8, 0.7), warm.darkened(0.55), 0.6)


## The room behind the red door from outside: a hut on the crane's end.
static func hut(parent: Node3D, r: Rect2) -> void:
	var d := Detail.new()
	var c := r.get_center()
	d.box(CoastView._v(c, 0.65), Vector3(r.size.x, 1.9, r.size.y), Color("5c5f62")).box(CoastView._v(c, 1.66), Vector3(r.size.x + 0.4, 0.16, r.size.y + 0.4), Color("3c4046"))
	d.box(CoastView._v(c, -2.5), Vector3(r.size.x - 0.6, 4.6, r.size.y - 0.6), Color("34383e"))
	d.rod(CoastView._v(c + Vector2(1.5, -1.0), 2.5), 0.08, 1.7, Color("8a9298")).lit(CoastView._v(c + Vector2(1.5, -1.0), 3.4), Vector3.ONE * 0.2, Color("ff4a3c"), 2.0)
	d.build(parent, true)


# --- What changes -------------------------------------------------------------------

static func make(for_main: GameMain, parent: Node3D) -> CorniceView:
	var v := CorniceView.new()
	v.main = for_main
	v._arena = for_main.sim.arena
	parent.add_child(v)
	v._build()
	return v


func _pointer(at: Vector2, tall: float, stands: Detail) -> Node3D:
	var node := Node3D.new()
	node.position = CoastView._v(at, 0.0)
	add_child(node)
	var tip := MeshInstance3D.new()
	tip.mesh = RoadView._cone(4)
	tip.scale = Vector3(0.44, 0.5, 0.44)
	tip.rotation_degrees.x = 180
	tip.position.y = tall
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("ffd27a")
	tip.material_override = mat
	RoomBuilder._glow(tip, Color("ffd27a"), 2.0)
	node.add_child(tip)
	stands.build(node, true)
	return node


func _build() -> void:
	_things.bulb = _arena.marks.bulb.map(func(m: Dictionary) -> Node3D: return _pointer(m.pos, 1.8, Detail.new().box(Vector3(0, 0.16, 0), Vector3(0.7, 0.32, 0.7), Color("4a5056")).rod(Vector3(0, 0.42, 0), 0.24, 0.24, Color("c8a030")).lit(Vector3(0, 0.62, 0), Vector3(0.3, 0.2, 0.3), Color("9affc8"), 1.8)))
	_things["switch"] = _arena.marks["switch"].map(func(m: Dictionary) -> Node3D: return _pointer(m.pos, 2.3, Detail.new().box(Vector3(0, 0.55, 0), Vector3(0.8, 1.1, 0.5), Color("d8a428"), 0.8).box(Vector3(0, 1.14, 0), Vector3(0.9, 0.1, 0.6), Color("3a4046"), 0.8).lit(Vector3(0.2, 0.75, 0.2), Vector3(0.16, 0.16, 0.16), Color("ff5a4a"), 1.8)))
	RoomBuilder._glow_material(_glow, Color("8affc0"), 0.0)
	_glow.albedo_color = Color("3a4a44")
	var white := StandardMaterial3D.new()
	white.albedo_color = Color("d8dee2")
	for p in _arena.land.pieces:
		if p.kind != "pad":
			continue
		var c := (p.box as Rect2).get_center()
		var reach := (p.box as Rect2).size.x / 2.0
		var st := RoadView._strips()
		for i in 64:  # the ring and the H
			if i % 4 == 3:
				continue
			var a := Vector2.from_angle(TAU * i / 64.0)
			var b := Vector2.from_angle(TAU * (i + 1) / 64.0)
			RoadView._flat(st, c + a * (reach - 3.0), c + b * (reach - 2.6), c + a * (reach - 2.6), 0.02)
			RoadView._flat(st, c + a * (reach - 3.0), c + b * (reach - 3.0), c + b * (reach - 2.6), 0.02)
		for r: Rect2 in [Rect2(-4.2, -5.5, 1.5, 11), Rect2(2.7, -5.5, 1.5, 11), Rect2(-2.7, -0.75, 5.4, 1.5)]:
			RoadView._flat(st, c + r.position, c + r.end, c + Vector2(r.position.x, r.end.y), 0.02)
			RoadView._flat(st, c + r.position, c + Vector2(r.end.x, r.position.y), c + r.end, 0.02)
		RoadView._lay(self, st, white)
		for i in 16:
			var light := MeshInstance3D.new()
			var bulb := SphereMesh.new()
			bulb.radius = 0.2
			bulb.height = 0.34
			light.mesh = bulb
			light.material_override = _glow
			light.position = CoastView._v(c + Vector2.from_angle(TAU * (i + 0.5) / 16.0) * (reach - 0.7), 0.16)
			add_child(light)
			_lights.append(light)
		_lamp.position = CoastView._v(c, 6.0)
		_lamp.light_color = Color("c0ffe0")
		_lamp.omni_range = 24.0
		_lamp.light_energy = 0.0
		add_child(_lamp)


func _process(delta: float) -> void:
	if main == null or main.sim.arena != _arena:
		return
	var now := Time.get_ticks_msec() / 1000.0
	var place := main.sim.place
	var done := Chores.is_done(main.sim)
	for kind: String in _things:
		var due: bool = not done and Chores.steps(main.sim)[place.step].mark == kind
		for i: int in _things[kind].size():
			var node: Node3D = _things[kind][i]
			var left: bool = due and not i in place.did
			node.visible = left or kind == "switch"
			var tip := node.get_child(0) as Node3D
			tip.visible = left
			tip.position.y = (1.8 if kind == "bulb" else 2.3) + sin(now * 3.0 + i) * 0.12
	_lamp.light_energy = lerpf(_lamp.light_energy, 3.2 if done else 0.7, minf(1.0, delta * 1.5))
	_glow.emission_energy_multiplier = lerpf(_glow.emission_energy_multiplier, 2.4 + 0.6 * sin(now * 4.0) if done else 0.0, minf(1.0, delta * 2.0))
