class_name ExchangeView
extends Node3D
## The Dead Exchange: glass growing out of dead phone lines, and the hut where Professor Crumb does science
## with a washing machine, a bicycle and whatever the trash had that week.

const LOOKS: Array[String] = ["exchange", "coldracks", "glasscore"]
const RUST := Color("8a4a2c")
const TIN := Color("aeb6bc")
const DARK := Color("1c1f24")
const WOOD := Color("7d5535")
const CARD := Color("b08a5a")
const GOO := Color("8dff6a")

var main: GameMain
var _arena: Arena
var _glass: Array[Node3D] = []
var _hut := false
var _wheel: Node3D
var _drum: Node3D
var _porthole: MeshInstance3D
var _glow: OmniLight3D
var _spark: Array[MeshInstance3D] = []
var _screens: Array[MeshInstance3D] = []
var _bulbs: Array[MeshInstance3D] = []
var _boost := 0.0  # seconds the machine still runs wild after a gem


static func make(for_main: GameMain, parent: Node3D) -> ExchangeView:
	var v := ExchangeView.new()
	v.main = for_main
	v._arena = for_main.sim.arena
	parent.add_child(v)
	var hue := Color(str(GameData.gear.families.ghostglass.hues[Exchange.floor_of(v._arena)]))
	var roots := Detail.new()
	for s: Dictionary in v._arena.marks.glass:
		v._glass.append(_cluster(v, s.pos, hue, s.index))
		_roots(roots, s.pos, s.index)
	roots.build(v, false)
	if v._arena.npcs.any(func(n: Dictionary) -> bool: return n.role == "glass"):
		v._hut = true
		v._build_hut(hut(v._arena))
	return v


# --- Glass ----------------------------------------------------------------------

static func _shard(parent: Node3D, at: Vector3, wide: float, tall: float, tilt: Vector3, color: Color, power: float) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = wide
	mesh.height = tall
	mesh.radial_segments = 5
	mesh.rings = 1
	var m := Scenery._mesh(parent, mesh, at, color.lerp(Color.WHITE, 0.25))
	m.rotation_degrees = tilt
	m.position = at + m.basis.y * tall / 2.0
	var mat := m.material_override as StandardMaterial3D
	mat.roughness = 0.08
	mat.metallic = 0.3
	RoomBuilder._glow(m, color, power)
	return m


static func _cluster(parent: Node3D, at: Vector2, color: Color, seed_: int) -> Node3D:
	var node := Node3D.new()
	node.position = Vector3(at.x, 0, at.y)
	node.rotation.y = seed_ * 1.3
	parent.add_child(node)
	for p: Array in [[0.0, 0.0, 0.2, 1.15, 0, 4], [0.28, 0.1, 0.14, 0.75, -8, -26], [-0.24, 0.16, 0.13, 0.65, 14, 28], [0.05, -0.28, 0.12, 0.55, -30, 0], [-0.1, 0.34, 0.1, 0.42, 36, 6]]:
		_shard(node, Vector3(p[0], 0, p[1]), p[2], p[3], Vector3(p[4], 0, p[5]), color, 1.0)
	var light := OmniLight3D.new()
	light.position.y = 0.9
	light.light_color = color
	light.light_energy = 0.9
	light.omni_range = 4.0
	node.add_child(light)
	return node


## What the glass grows out of. This stays when the glass is gone.
static func _roots(d: Detail, at: Vector2, seed_: int) -> void:
	for i in 5:
		var a := seed_ + i * TAU / 5.0
		var to := Vector2.from_angle(a)
		for k in 4:
			var p := at + to * (0.25 + k * 0.26) + to.orthogonal() * sin(k * 1.7 + i) * 0.12
			d.box(Vector3(p.x, 0.03, p.y), Vector3(0.3, 0.05, 0.05), [Color("2a2c30"), Color("a8582c"), Color("2f4a6a")][i % 3], -a)
	d.box(Vector3(at.x + 0.55, 0.06, at.y + 0.4), Vector3(0.34, 0.07, 0.09), Color("16181c"), seed_)  # a receiver, off the hook


# --- Furniture ------------------------------------------------------------------

static func hut(arena: Arena) -> Rect2:
	var t: Array = arena.data.safe_tiles[1]
	return Rect2(Vector2(t[0], t[1]) * Arena.CELL - Vector2(arena.half, arena.half), Vector2(t[2], t[3]) * Arena.CELL)


static func low(parent: Node3D, r: Rect2, arena: Arena) -> void:
	var look := str(arena.data.look)
	if look == "exchange" and hut(arena).encloses(r):
		return
	var row := Themes.Row.new(r)
	var crate := r in arena.crates
	match look:
		"exchange":
			if not crate:
				_switchboard(row)
			elif r.size == Vector2(2, 2):
				_column(row)
			elif row.long > row.wide:
				_battery(row)
			else:
				_drum_of_cable(row)
		"coldracks":
			if crate:
				_chiller(row)
			else:
				_tapes(row)
		_:
			if crate:
				_fallen(row, parent)
			else:
				_console(row)
	row.d.build(parent, true)


## Rows of jacks with the cords still in them.
static func _switchboard(row: Themes.Row) -> void:
	row.box(0, 0.1, 0.0, Vector3(row.long - 0.2, 0.62, 1.3), WOOD.darkened(0.35))
	row.box(0, 0.35, 0.62, Vector3(row.long - 0.1, 0.07, 0.95), WOOD)
	row.box(0, -0.45, 0.62, Vector3(row.long - 0.2, 0.72, 0.35), WOOD.darkened(0.2))
	row.box(0, -0.45, 1.34, Vector3(row.long - 0.06, 0.06, 0.45), WOOD.lightened(0.1))
	for i in int((row.long - 0.4) / 0.22):
		var k := -row.long / 2.0 + 0.32 + i * 0.22
		var pick := absi(hash(row.middle + Vector2(i, 3)))
		for j in 3:
			if (pick >> j) % 4 == 0:
				row.lit(k, -0.265, 0.78 + j * 0.17, Vector3(0.07, 0.06, 0.02), Color("ffb03a") if (pick >> j) % 3 else Color("7dff8a"), 2.0)
			else:
				row.box(k, -0.27, 0.78 + j * 0.17, Vector3(0.08, 0.08, 0.02), Color("c8a04a"))
		if pick % 3 == 0:  # a cord from a jack down to the desk
			row.box(k, -0.12, 0.7, Vector3(0.04, 0.3, 0.3), [Color("a8322c"), Color("2f4a6a"), Color("2c2e32")][pick % 3 + pick / 5 % 3 - pick % 3])
	for i in int(row.long / 2.0):
		row.box(-row.long / 2.0 + 1.0 + i * 2.0, 0.45, 0.69, Vector3(0.28, 0.1, 0.18), Color("16181c"))


static func _column(row: Themes.Row) -> void:
	row.box(0, 0, 0.0, Vector3(1.3, 0.3, 1.3), Color("4a4640"))
	row.box(0, 0, 0.3, Vector3(1.0, 1.7, 1.0), Subway.TILE)
	for h: float in [0.7, 1.55]:
		row.box(0, 0, h, Vector3(1.03, 0.14, 1.03), Subway.PAINT)
	row.box(0, 0, 2.0, Vector3(1.35, 0.2, 1.35), Color("4a4640"))
	row.box(0, 0.52, 0.92, Vector3(0.6, 0.5, 0.03), Color("e0d8c0"))
	row.box(0, 0.54, 1.12, Vector3(0.4, 0.2, 0.02), Color("a8322c"))


static func _battery(row: Themes.Row) -> void:
	row.box(0, 0, 0.0, Vector3(row.long - 0.2, 0.12, 1.5), DARK)
	for i in int(row.long / 0.8):
		var k := -row.long / 2.0 + 0.5 + i * 0.8
		for side: float in [-0.38, 0.38]:
			row.box(k, side, 0.12, Vector3(0.68, 0.7, 0.66), Color("3a4038"))
			row.box(k, side, 0.82, Vector3(0.72, 0.08, 0.7), Color("20241e"))
			row.box(k - 0.18, side, 0.9, Vector3(0.12, 0.1, 0.12), Color("d0342c"))
			row.box(k + 0.18, side, 0.9, Vector3(0.12, 0.1, 0.12), Color("2c2e32"))
		row.box(k + 0.4, 0, 0.98, Vector3(0.46, 0.04, 0.08), Color("c87a3a"))
	row.lit(0, 0.74, 0.35, Vector3(row.long * 0.6, 0.05, 0.02), Color("ffb03a"), 1.4)


static func _drum_of_cable(row: Themes.Row) -> void:
	for h: float in [0.06, 0.94]:
		row.d.rod(row.at(0, 0, h), row.wide / 2.0 - 0.2, 0.12, WOOD, "")
	row.d.rod(row.at(0, 0, 0.5), row.wide / 2.0 - 0.6, 0.76, Color("2a2c30"), "")
	for h: float in [0.3, 0.5, 0.7]:
		row.d.rod(row.at(0, 0, h), row.wide / 2.0 - 0.55, 0.07, Color("c8783a"), "")
	row.d.rod(row.at(0, 0, 1.01), 0.22, 0.06, DARK, "")


## Shelves of tape reels, all of them iced over.
static func _tapes(row: Themes.Row) -> void:
	for h: float in [0.05, 0.55, 1.05]:
		row.box(0, 0, h, Vector3(row.long - 0.15, 0.05, 1.1), Color("5a6c7a"))
	for k: float in [-row.long / 2.0 + 0.1, 0.0, row.long / 2.0 - 0.1]:
		row.box(k, 0, 0.0, Vector3(0.08, 1.15, 1.1), Color("42525e"))
	for i in int((row.long - 0.4) / 0.34):
		var k := -row.long / 2.0 + 0.36 + i * 0.34
		for j in 2:
			var pick := absi(hash(row.middle + Vector2(i, j)))
			if pick % 6 == 0:
				continue
			row.d.rod(row.at(k, 0.1, 0.3 + j * 0.5), 0.19, 0.12, [Color("8a5a3a"), Color("b8c4cc"), Color("3a5a78")][pick % 3], "x" if row.along else "z")
			if pick % 3 == 0:
				row.lit(k, 0.57, 0.08 + j * 0.5, Vector3(0.1, 0.05, 0.02), Color("58e0ff"), 2.0)
		if i % 2 == 0:
			row.box(k, 0.5, 0.92 - i % 3 * 0.05, Vector3(0.07, 0.16, 0.07), Color("e4f6ff"))  # icicles
	row.box(0, 0, 1.1, Vector3(row.long - 0.1, 0.07, 1.14), Color("e4f6ff"))


static func _chiller(row: Themes.Row) -> void:
	row.box(0, 0, 0.0, Vector3(row.long - 0.4, 1.0, row.wide - 0.4), Color("8aa0ae"))
	row.box(0, 0, 1.0, Vector3(row.long - 0.2, 0.1, row.wide - 0.2), Color("5a6c7a"))
	for k: float in ([0.0] if row.long < 5.0 else [-row.long / 4.0, row.long / 4.0]):
		row.d.rod(row.at(k, 0, 1.13), minf(row.wide, row.long) * 0.33, 0.08, DARK, "")
		for i in 3:
			row.d.box(row.at(k, 0, 1.19), Vector3(minf(row.wide, row.long) * 0.6, 0.03, 0.14), Color("aebec8"), i * PI / 3.0)
	row.lit(0, row.wide / 2.0 - 0.19, 0.62, Vector3(row.long * 0.6, 0.08, 0.02), Color("58e0ff"), 2.2)
	for i in 6:
		var pick := absi(hash(row.middle + Vector2(i, 9)))
		row.d.box(row.at(-row.long / 2.0 + 0.3 + i * (row.long - 0.6) / 5.0, row.wide / 2.0 - 0.1, 0.1), Vector3(0.4, 0.2 + pick % 3 * 0.12, 0.3), Color("d8f0ff"), pick % 6)


static func _console(row: Themes.Row) -> void:
	row.box(0, 0, 0.0, Vector3(row.long - 0.3, 0.7, 1.2), Color("2c2840"))
	row.box(0, 0.1, 0.7, Vector3(row.long - 0.2, 0.08, 1.4), Color("5a5078"))
	for i in int(row.long / 1.2):
		var k := -row.long / 2.0 + 0.8 + i * 1.2
		row.box(k, -0.3, 0.78, Vector3(0.9, 0.55, 0.1), DARK)
		row.lit(k, -0.24, 0.84, Vector3(0.78, 0.42, 0.02), Color("8a5cff") if i % 2 else Color("58e0ff"), 0.9)
		row.box(k, 0.35, 0.78, Vector3(0.7, 0.05, 0.3), Color("1c1a28"))
		row.d.lit(row.at(k + 0.5, 0.3, 0.9), Vector3(0.09, 0.4, 0.09), Color("c8a8ff"), 1.5)


static func _fallen(row: Themes.Row, parent: Node3D) -> void:
	row.d.rod(row.at(0, 0, 0.5), 0.52, row.long - 0.5, Color("7a7490"), "x" if row.along else "z")
	for k: float in [-row.long / 2.0 + 0.3, row.long / 2.0 - 0.3]:
		row.box(k, 0, 0.0, Vector3(0.4, 1.1, 1.3), Color("5e5878"))
	for i in 3:
		var at := row.at(-0.8 + i * 0.8, -0.1 + i % 2 * 0.3, 0.75)
		_shard(parent, at, 0.13, 0.5 + i % 2 * 0.3, Vector3(-20 + i * 24, 0, 22 - i * 20), Color("b48cff"), 1.2)


## The tracks are Subway's. This is the core: one crystal the size of a house.
static func pit(parent: Node3D, r: Rect2, arena: Arena) -> void:
	if arena.data.has("subway"):
		return
	var at := r.get_center()
	RoomBuilder.box(parent, r, 0.0, 0.08, Color("1a1428"))
	for i in 4:
		var ring := RoomBuilder.box(parent, r.grow(-0.3 - i * 0.9), 0.08 + i * 0.05, 0.05, Color("2c2440").lightened(i * 0.05))
		RoomBuilder._glow(ring, Color("8a5cff"), 0.12 + i * 0.12)
	for p: Array in [[0.0, 0.0, 1.5, 6.4, 0, 3], [1.7, 0.5, 0.9, 4.0, -6, -20], [-1.6, 0.7, 0.95, 3.7, 10, 22], [0.3, -1.8, 0.85, 3.3, -24, -4], [-0.5, 2.0, 0.7, 2.5, 28, 8], [2.4, -1.4, 0.55, 2.0, -20, -26], [-2.5, -1.2, 0.6, 2.2, -14, 28]]:
		_shard(parent, Vector3(at.x + p[0], 0.1, at.y + p[1]), p[2], p[3], Vector3(p[4], 0, p[5]), Color("9a6cff") if p[2] > 0.8 else Color("58c8ff"), 0.85)
	RoomBuilder._lamp(parent, at, Color("a87cff"), 24.0, 4.0, false)


# --- Walls ----------------------------------------------------------------------

static func dress(parent: Node3D, arena: Arena) -> void:
	if arena.data.has("subway"):
		Subway.dress(parent, arena)
	var d := Detail.new()
	var own := hut(arena).grow(0.2) if arena.data.look == "exchange" else Rect2()
	Scenery._wall_row(parent, arena, 1.9, func(_node: Node3D, at: Vector2, along: bool, _height: float) -> void:
		if not own.has_point(at):
			_wall(d, str(arena.data.look), at, along))
	d.build(parent, false)


static func _wall(d: Detail, look: String, at: Vector2, along: bool) -> void:
	var pick := absi(hash(at))
	if pick % 4 == 0:
		return
	var put := func(k: float, up: float, out: float, size: Vector3, color: Color, lit := 0.0) -> void:
		var p := Vector3(at.x + k, up, at.y + out) if along else Vector3(at.x + out, up, at.y + k)
		var s := size if along else Vector3(size.z, size.y, size.x)
		if lit > 0.0:
			d.lit(p, s, color, lit)
		else:
			d.box(p, s, color)
	match look:
		"exchange":  # a panel of relays, or phones
			if pick % 4 == 1:
				put.call(0.0, 0.95, 0.06, Vector3(0.42, 0.55, 0.12), Color("16181c"))
				put.call(0.0, 1.16, 0.14, Vector3(0.38, 0.08, 0.08), Color("2a2c30"))
				put.call(0.0, 0.92, 0.13, Vector3(0.2, 0.2, 0.03), TIN)
				put.call(0.24, 0.6, 0.1, Vector3(0.03, 0.7, 0.03), DARK)
				return
			put.call(0.0, 0.8, 0.05, Vector3(1.6, 1.1, 0.1), Color("3a3028"))
			for i in 9:
				for j in 5:
					var one := (pick >> ((i + j * 3) % 24)) % 5
					if one == 0:
						put.call(-0.68 + i * 0.17, 0.4 + j * 0.2, 0.115, Vector3(0.06, 0.06, 0.02), Color("ffb03a"), 1.8)
					else:
						put.call(-0.68 + i * 0.17, 0.4 + j * 0.2, 0.11, Vector3(0.1, 0.12, 0.03), Color("a88048").darkened(one * 0.09))
		"coldracks":
			put.call(0.0, 0.72, 0.05, Vector3(1.7, 1.36, 0.1), Color("2c3a46"))
			for j in 6:
				put.call(0.0, 0.2 + j * 0.21, 0.117, Vector3(1.5, 0.15, 0.03), Color("4a5c6a"))
				for i in 4:
					if (pick >> (i + j)) % 3:
						put.call(-0.6 + i * 0.13, 0.2 + j * 0.21, 0.13, Vector3(0.05, 0.04, 0.02), Color("58e0ff") if (pick >> j) % 4 else Color("ff8a3a"), 2.0)
			put.call(0.0, 1.42, 0.08, Vector3(1.75, 0.07, 0.2), Color("e4f6ff"))
		_:  # glass has grown through the wall like roots
			var up := 0.1
			var k := (pick % 9 - 4) * 0.12
			for i in 6:
				var step := ((pick >> i) % 5 - 2) * 0.14
				put.call(k + step / 2.0, up + 0.11, 0.03, Vector3(absf(step) + 0.06, 0.05, 0.05), Color("8a5cff"), 1.1)
				k += step
				put.call(k, up + 0.22, 0.03, Vector3(0.05, 0.26, 0.05), Color("8a5cff"), 1.1)
				up += 0.22


## A cage lift with a lamp over it.
static func lift(parent: Node3D, at: Vector2, color: Color) -> void:
	var d := Detail.new()
	var p := Vector3(at.x, 0, at.y)
	d.box(p + Vector3(0, 0.04, -0.3), Vector3(2.0, 0.08, 1.7), Color("4a5058"))
	for x: float in [-0.95, 0.95]:
		for z: float in [-1.1, 0.5]:
			d.box(p + Vector3(x, 1.15, z), Vector3(0.1, 2.3, 0.1), Color("6a7480"))
	d.box(p + Vector3(0, 2.32, -0.3), Vector3(2.1, 0.1, 1.8), Color("3a4048"))
	for i in 9:
		d.box(p + Vector3(-0.88 + i * 0.22, 1.15, -1.1), Vector3(0.03, 2.2, 0.03), Color("8a94a0"))
		d.box(p + Vector3(-0.95, 1.15, -1.0 + i * 0.18), Vector3(0.03, 2.2, 0.03), Color("8a94a0"))
	for h: float in [0.7, 1.4]:
		d.box(p + Vector3(0, h, -1.1), Vector3(1.9, 0.04, 0.04), Color("8a94a0"))
	d.box(p + Vector3(0.95, 1.15, 0.58), Vector3(0.22, 0.4, 0.08), DARK)
	for i in 3:
		d.lit(p + Vector3(0.95, 1.04 + i * 0.11, 0.63), Vector3(0.08, 0.06, 0.02), color, 1.8)
	d.lit(p + Vector3(0, 2.2, -0.3), Vector3(0.9, 0.06, 0.2), color, 2.4)
	d.build(parent, true)
	RoomBuilder._lamp(parent, at, color, 7.0, 1.6, false)


# --- Professor Crumb's hut ------------------------------------------------------

## Measured from the back left corner: x to the right, z toward the platform.
func _build_hut(r: Rect2) -> void:
	var d := Detail.new()
	var o := Vector3(r.position.x, 0, r.position.y)
	_carpet(d, o)
	_bicycle(d, o + Vector3(1.0, 0, 2.6))
	_cans(d, o + Vector3(2.6, 0, 1.0))
	_washer(d, o + Vector3(5.2, 0, 0.95))
	_bench(d, o + Vector3(9.4, 0, 1.0))
	_blackboard(d, o + Vector3(9.6, 0, 0.22))
	_televisions(d, o + Vector3(13.1, 0, 0.95))
	_jars(d, o + Vector3(15.6, 0, 0.7))
	_intern(d, o + Vector3(17.5, 0, 0.8))
	_mattress(d, o + Vector3(19.2, 0, 3.7))
	_lights(d, o)
	d.build(self, true)
	_glow = OmniLight3D.new()
	_glow.position = o + Vector3(5.6, 1.6, 2.4)
	_glow.light_color = GOO
	_glow.light_energy = 1.6
	_glow.omni_range = 7.0
	add_child(_glow)
	RoomBuilder._lamp(self, Vector2(o.x + 10.0, o.z + 3.4), Color("ffd8a0"), 11.0, 2.6, false)


func _carpet(d: Detail, o: Vector3) -> void:
	# Three carpets that never met before, and a chalk circle nobody should stand in.
	d.box(o + Vector3(5.4, 0.035, 3.9), Vector3(4.4, 0.02, 3.0), Color("7a3a34"), 0.06)
	d.box(o + Vector3(5.4, 0.04, 3.9), Vector3(3.8, 0.02, 2.4), Color("a8683c"), 0.06)
	d.box(o + Vector3(10.0, 0.045, 4.0), Vector3(4.2, 0.02, 2.7), Color("2f5a64"), -0.05)
	d.box(o + Vector3(14.4, 0.035, 3.9), Vector3(4.0, 0.02, 2.8), Color("6a5a34"), 0.04)
	for i in 5:
		d.box(o + Vector3(8.4 + i * 0.8, 0.057, 4.0), Vector3(0.12, 0.01, 2.4), Color("4a8a90"), -0.05)
	for i in 22:
		var a := i * TAU / 22.0
		d.box(o + Vector3(9.0 + cos(a) * 1.15, 0.065, 3.2 + sin(a) * 1.0), Vector3(0.22, 0.01, 0.04), Color("f0f0e4"), -a + PI / 2.0)
	# Something green got away, and was mopped at once with a sock.
	for p: Array in [[7.2, 4.7, 0.7, 0.4], [7.6, 4.9, 0.35, 0.5], [6.9, 4.4, 0.2, 0.16]]:
		d.lit(o + Vector3(p[0], 0.06, p[1]), Vector3(p[2], 0.015, p[3]), GOO, 0.75)
	d.box(o + Vector3(7.75, 0.09, 4.65), Vector3(0.34, 0.07, 0.13), Color("e0dccc"), 0.7)
	# Everything is plugged into the same extension cord.
	for i in 26:
		d.box(o + Vector3(1.4 + i * 0.62, 0.05, 2.12 + sin(i * 1.1) * 0.1), Vector3(0.64, 0.05, 0.05), Color("e07a2c"), cos(i * 1.1) * -0.16)


## The power station. It makes enough for the lights or the kettle, never both.
func _bicycle(d: Detail, at: Vector3) -> void:
	var red := Color("c83a30")
	for z: float in [-0.85, 0.85]:
		d.box(at + Vector3(-0.28, 0.2, z), Vector3(0.08, 0.4, 0.08), Color("5c6672"))
		d.box(at + Vector3(0.28, 0.2, z), Vector3(0.08, 0.4, 0.08), Color("5c6672"))
	for z: float in [-0.68, 0.68]:
		var node := Node3D.new()
		node.position = at + Vector3(0, 0.62, z)
		add_child(node)
		var tire := TorusMesh.new()
		tire.inner_radius = 0.38
		tire.outer_radius = 0.45
		var m := Scenery._mesh(node, tire, Vector3.ZERO, DARK)
		m.rotation_degrees.z = 90
		for i in 4:
			var spoke := RoomBuilder.box(node, Rect2(-0.012, -0.4, 0.024, 0.8), -0.012, 0.024, TIN)
			spoke.rotation.x = i * PI / 4.0
		if z < 0.0:
			_wheel = node
	d.box(at + Vector3(0, 0.9, 0.0), Vector3(0.06, 0.06, 1.1), red, 0.0, 0.22)
	d.box(at + Vector3(0, 0.72, 0.18), Vector3(0.06, 0.06, 0.95), red, 0.0, -0.7)
	d.box(at + Vector3(0, 0.85, -0.42), Vector3(0.06, 0.75, 0.06), red, 0.0, -0.25)
	d.box(at + Vector3(0, 1.26, -0.5), Vector3(0.2, 0.08, 0.34), DARK)
	d.box(at + Vector3(0, 1.28, 0.55), Vector3(0.72, 0.05, 0.05), TIN)
	d.box(at + Vector3(0, 1.1, 0.6), Vector3(0.05, 0.4, 0.05), TIN)
	d.box(at + Vector3(0.0, 1.42, 0.72), Vector3(0.34, 0.28, 0.24), Color("b08a5a"))  # a basket, for lunch
	d.rod(at + Vector3(0, 0.45, 0.02), 0.13, 0.05, TIN, "x")
	# A car alternator on the back wheel, and the batteries it fills.
	d.rod(at + Vector3(0.45, 0.45, -0.9), 0.2, 0.4, Color("8a94a0"), "x")
	d.rod(at + Vector3(0.45, 0.45, -0.9), 0.12, 0.46, Color("c87a3a"), "x")
	d.lit(at + Vector3(0.34, 1.34, 0.55), Vector3(0.1, 0.1, 0.08), Color("fff0c0"), 2.0)


## A lightning machine of soup cans with a garden globe on top.
func _cans(d: Detail, at: Vector3) -> void:
	d.box(at + Vector3(0, 0.12, 0), Vector3(0.9, 0.24, 0.9), WOOD)
	for i in 7:
		d.rod(at + Vector3(sin(i * 2.1) * 0.02, 0.36 + i * 0.23, 0), 0.19 - i * 0.008, 0.21, TIN.darkened(i % 2 * 0.12), "")
		d.rod(at + Vector3(sin(i * 2.1) * 0.02, 0.36 + i * 0.23, 0), 0.197 - i * 0.008, 0.12, [Color("c83a30"), Color("e0b73c"), Color("4a8a50")][i % 3], "")
	for i in 5:
		d.rod(at + Vector3(0, 0.34 + i * 0.05, 0), 0.3, 0.025, Color("c87a3a"), "")
	var ball := SphereMesh.new()
	ball.radius = 0.3
	ball.height = 0.6
	var globe := Scenery._mesh(self, ball, at + Vector3(0, 2.15, 0), Color("c8d8e8"))
	(globe.material_override as StandardMaterial3D).metallic = 0.9
	(globe.material_override as StandardMaterial3D).roughness = 0.15
	for i in 7:  # one jagged line, thrown somewhere new every moment
		var part := RoomBuilder.box(self, Rect2(-0.5, -0.5, 1, 1), 0, 1, Color("c8f0ff"))
		RoomBuilder._glow(part, Color("8fdcff"), 5.0)
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.set_meta("from", at + Vector3(0, 2.15, 0))
		_spark.append(part)


## The transmuter: a top-of-the-line washing machine, forty years ago.
func _washer(d: Detail, at: Vector3) -> void:
	var white := Color("dcdcd2")
	d.box(at + Vector3(0, 0.72, 0), Vector3(1.5, 1.44, 1.4), white)
	d.box(at + Vector3(0, 0.05, 0), Vector3(1.55, 0.1, 1.45), DARK)
	d.box(at + Vector3(0, 1.3, 0.71), Vector3(1.4, 0.2, 0.03), Color("4a5a68"))
	for i in 3:
		d.rod(at + Vector3(-0.52 + i * 0.22, 1.3, 0.74), 0.07, 0.05, TIN, "z")
	d.lit(at + Vector3(0.42, 1.3, 0.735), Vector3(0.36, 0.11, 0.02), Color("ff4a3a"), 1.6)
	for p: Array in [[-0.6, 0.3, 0.22], [0.62, 0.9, 0.3], [0.55, 0.22, 0.2]]:  # rust, and one plate riveted over a hole
		d.box(at + Vector3(p[0], p[1], 0.705), Vector3(p[2], p[2] * 0.7, 0.012), RUST)
	d.rod(at + Vector3(0, 0.68, 0.72), 0.5, 0.08, TIN, "z")
	var pane := CylinderMesh.new()
	pane.top_radius = 0.4
	pane.bottom_radius = 0.4
	pane.height = 0.06
	_porthole = Scenery._mesh(self, pane, at + Vector3(0, 0.68, 0.76), GOO)
	_porthole.rotation_degrees.x = 90
	RoomBuilder._glow(_porthole, GOO, 1.4)
	_drum = Node3D.new()
	_drum.position = at + Vector3(0, 0.68, 0.8)
	add_child(_drum)
	for i in 5:
		var chip := RoomBuilder.box(_drum, Rect2(0.14, -0.02, 0.12, 0.03), -0.06, 0.12, Color("f0fff0"))
		chip.position = Vector3(0.24, 0, 0).rotated(Vector3.BACK, i * TAU / 5.0)
		chip.rotation.z = i * 1.4
	# A traffic cone makes a fine funnel, and a garden hose a fine pipe.
	for i in 5:
		d.rod(at + Vector3(-0.35, 1.5 + i * 0.15, -0.1), 0.1 + i * 0.075, 0.16, Color("f4f0e4") if i == 2 else Color("f06a24"), "")
	for i in 9:
		var a := i * PI / 8.0
		d.rod(at + Vector3(0.45 + cos(a) * 0.45, 1.44 + sin(a) * 0.62, -0.25), 0.06, 0.3, Color("4aa050"), "z" if i in [3, 4, 5] else "")
	d.box(at + Vector3(0.45, 1.5, 0.3), Vector3(0.5, 0.12, 0.3), Color("2c3a4a"))
	d.lit(at + Vector3(0.45, 1.58, 0.3), Vector3(0.36, 0.03, 0.16), Color("58e0ff"), 1.4)
	# Jumper cables to two car batteries.
	for x: float in [-1.15, -1.55]:
		d.box(at + Vector3(x, 0.2, 0.25), Vector3(0.36, 0.36, 0.5), Color("24282e"))
		d.box(at + Vector3(x, 0.41, 0.1), Vector3(0.1, 0.08, 0.1), Color("d0342c"))
		d.box(at + Vector3(x, 0.41, 0.4), Vector3(0.1, 0.08, 0.1), TIN)
	for i in 6:
		d.box(at + Vector3(-1.1 + i * 0.09, 0.48 + sin(i * PI / 5.0) * 0.35, 0.1), Vector3(0.16, 0.05, 0.05), Color("d0342c"))
		d.box(at + Vector3(-1.1 + i * 0.09, 0.45 + sin(i * PI / 5.0) * 0.28, 0.42), Vector3(0.16, 0.05, 0.05), Color("20242a"))


## A front door laid over two shopping carts. The mail slot is still in it.
func _bench(d: Detail, at: Vector3) -> void:
	for side: float in [-1.25, 1.25]:
		for i in 5:
			d.box(at + Vector3(side - 0.5 + i * 0.25, 0.55, 0.5), Vector3(0.03, 0.5, 0.03), TIN)
		for h: float in [0.32, 0.55, 0.78]:
			d.box(at + Vector3(side, h, 0.5), Vector3(1.05, 0.03, 0.03), TIN)
			d.box(at + Vector3(side, h, -0.4), Vector3(1.05, 0.03, 0.03), TIN)
		d.box(at + Vector3(side, 0.3, 0.05), Vector3(1.05, 0.04, 0.9), TIN.darkened(0.3))
		for x: float in [-0.42, 0.42]:
			d.rod(at + Vector3(side + x, 0.09, 0.42), 0.09, 0.06, DARK, "z")
	d.box(at + Vector3(0, 0.86, 0.05), Vector3(4.5, 0.09, 1.35), Color("3f6a58"))
	d.box(at + Vector3(-1.0, 0.91, 0.05), Vector3(1.5, 0.02, 0.9), Color("35594a"))
	d.box(at + Vector3(0.35, 0.92, 0.5), Vector3(0.5, 0.02, 0.1), Color("c8a04a"))
	var top := at + Vector3(0, 0.91, 0)
	# Microwave with a foil hat and coat-hanger ears.
	d.box(top + Vector3(-1.75, 0.25, -0.15), Vector3(0.85, 0.5, 0.6), Color("e4e0d4"))
	d.lit(top + Vector3(-1.85, 0.26, 0.16), Vector3(0.5, 0.32, 0.02), Color("ffb03a"), 1.4)
	d.box(top + Vector3(-1.45, 0.26, 0.16), Vector3(0.18, 0.36, 0.02), DARK)
	d.box(top + Vector3(-1.75, 0.53, -0.15), Vector3(0.7, 0.07, 0.5), Color("d8e0e8"), 0.1)
	for side: float in [-1.0, 1.0]:
		for i in 4:
			d.box(top + Vector3(-1.75 + side * (0.12 + i * 0.09), 0.6 + i * 0.13, -0.15), Vector3(0.035, 0.15, 0.035), TIN)
	# Jam-jar beakers over tea lights.
	for i in 5:
		var hue := [GOO, Color("ff5ac8"), Color("58e0ff"), Color("ffb03a"), Color("b48cff")][i] as Color
		var p := top + Vector3(-1.05 + i * 0.27, 0, 0.36 - i % 2 * 0.24)
		d.rod(p + Vector3(0, 0.13, 0), 0.1, 0.26, hue.darkened(0.35), "")
		d.lit(p + Vector3(0, 0.12, 0.085), Vector3(0.1, 0.16, 0.04), hue, 1.7)
		d.rod(p + Vector3(0, 0.28, 0), 0.085, 0.04, TIN, "")
	# A blender for a centrifuge.
	d.rod(top + Vector3(0.4, 0.13, -0.25), 0.16, 0.26, Color("c83a30"), "")
	d.rod(top + Vector3(0.4, 0.45, -0.25), 0.14, 0.4, Color("7ab0b8"), "")
	d.lit(top + Vector3(0.4, 0.4, -0.12), Vector3(0.14, 0.22, 0.04), Color("ff5ac8"), 1.5)
	d.rod(top + Vector3(0.4, 0.68, -0.25), 0.15, 0.06, DARK, "")
	# Pressure cooker on a camping stove, dripping through a curly straw into a teacup.
	d.box(top + Vector3(1.1, 0.06, 0), Vector3(0.55, 0.12, 0.5), Color("3a6aa0"))
	d.lit(top + Vector3(1.1, 0.14, 0), Vector3(0.3, 0.04, 0.3), Color("58a0ff"), 2.4)
	d.rod(top + Vector3(1.1, 0.34, 0), 0.24, 0.34, TIN, "")
	d.rod(top + Vector3(1.1, 0.54, 0), 0.25, 0.06, TIN.darkened(0.25), "")
	d.rod(top + Vector3(1.1, 0.62, 0), 0.05, 0.12, Color("c83a30"), "")
	for i in 10:
		d.box(top + Vector3(1.32 + i * 0.05, 0.62 - i * 0.045 + sin(i * 1.9) * 0.06, cos(i * 1.9) * 0.06), Vector3(0.07, 0.045, 0.045), Color("f4a0d0"))
	d.rod(top + Vector3(1.86, 0.07, 0), 0.1, 0.14, Color("f4f0e4"), "")
	d.lit(top + Vector3(1.86, 0.145, 0), Vector3(0.12, 0.02, 0.12), GOO, 1.8)
	# A duck. Every calculation is checked by the duck.
	d.rod(top + Vector3(2.0, 0.08, 0.45), 0.11, 0.13, Color("ffd83a"), "")
	d.rod(top + Vector3(2.03, 0.2, 0.45), 0.07, 0.12, Color("ffd83a"), "")
	d.box(top + Vector3(2.03, 0.19, 0.54), Vector3(0.07, 0.03, 0.07), Color("f07a24"))


func _blackboard(d: Detail, at: Vector3) -> void:
	for x: float in [-1.85, 1.85]:
		d.box(at + Vector3(x, 1.35, 0), Vector3(0.1, 2.7, 0.1), WOOD)
	d.box(at + Vector3(0, 2.05, 0), Vector3(3.8, 1.4, 0.07), WOOD)
	d.box(at + Vector3(0, 2.05, 0.03), Vector3(3.6, 1.22, 0.05), Color("24382f"))
	var chalk := Color("e8f0e4")
	var face := at + Vector3(0, 2.05, 0.062)
	Subway.words(self, "GLASS + SPIN = GEM", face + Vector3(-0.55, 0.42, 0), Vector3.ZERO, chalk, 0.0042)
	Subway.words(self, "E = mc-hammer", face + Vector3(-1.0, 0.17, 0), Vector3.ZERO, Color("ffd8a0"), 0.0036)
	Subway.words(self, "ghosts?  maybe.\nLUNCH?  no.", face + Vector3(-0.98, -0.2, 0), Vector3.ZERO, chalk, 0.0034)
	Subway.words(self, "DO NOT\nLICK\n(again)", face + Vector3(1.2, 0.05, 0), Vector3(0, 0, 6), Color("ff8a7a"), 0.0044)
	for i in 14:  # a graph that goes up, then off the board
		d.box(face + Vector3(-0.1 + i * 0.055, -0.45 + pow(i / 13.0, 3.0) * 0.8, 0), Vector3(0.06, 0.03, 0.01), Color("8fdcff"))
	d.box(face + Vector3(0.24, -0.48, 0), Vector3(0.8, 0.02, 0.01), chalk)
	d.box(face + Vector3(-0.14, -0.15, 0), Vector3(0.02, 0.66, 0.01), chalk)


## Three televisions that watch different things, and an umbrella that listens.
func _televisions(d: Detail, at: Vector3) -> void:
	for p: Array in [[-0.5, 0.0, 0.95, 0.8, 0.0], [0.55, 0.0, 0.8, 0.7, -0.15], [-0.05, 0.8, 0.9, 0.7, 0.1]]:
		var c := at + Vector3(p[0], p[1] + p[3] / 2.0, 0.0)
		d.box(c, Vector3(p[2], p[3], 0.8), [WOOD, Color("8a8f86"), Color("3a3e46")][_screens.size()], p[4])
		var out := Vector3(sin(p[4]), 0, cos(p[4]))
		var screen := RoomBuilder.box(self, Rect2(-p[2] * 0.36, -0.02, p[2] * 0.72, 0.04), 0.0, p[3] * 0.68, Color("20303a"))
		screen.position = c + out * 0.41
		screen.rotation.y = p[4]
		RoomBuilder._glow(screen, [Color("58e0ff"), GOO, Color("d8e4f0")][_screens.size()], 1.0)
		_screens.append(screen)
		for i in 2:
			d.rod(c + out * 0.42 + Vector3(p[2] * 0.42, 0.1 - i * 0.18, 0), 0.04, 0.05, TIN, "z")
	d.box(at + Vector3(-0.05, 1.75, -0.1), Vector3(0.05, 0.5, 0.05), TIN)
	for i in 8:
		var a := i * TAU / 8.0
		d.box(at + Vector3(-0.05 + cos(a) * 0.36, 2.12 + sin(a) * 0.12 + 0.05, -0.1 + sin(a) * 0.36), Vector3(0.62, 0.03, 0.32), Color("d8e0e8") if i % 2 else Color("a8b4c0"), -a, 0.0)
	d.box(at + Vector3(-0.05, 2.35, -0.1), Vector3(0.04, 0.45, 0.04), DARK)
	d.lit(at + Vector3(-0.05, 2.6, -0.1), Vector3(0.09, 0.09, 0.09), Color("ff4a3a"), 2.8)


## Things in jars. Most of them are pickles.
func _jars(d: Detail, at: Vector3) -> void:
	for x: float in [-0.85, 0.85]:
		d.box(at + Vector3(x, 0.95, 0), Vector3(0.08, 1.9, 0.6), WOOD.darkened(0.2))
	for j in 3:
		d.box(at + Vector3(0, 0.25 + j * 0.62, 0), Vector3(1.75, 0.06, 0.62), WOOD)
		for i in 5:
			var pick := absi(hash(j * 9 + i))
			var p := at + Vector3(-0.66 + i * 0.33, 0.28 + j * 0.62, 0.08)
			if pick % 6 == 0:  # a very old radio, face down
				d.box(p + Vector3(0, 0.1, 0), Vector3(0.28, 0.2, 0.2), Color("a8322c"))
				continue
			var hue := [GOO, Color("ffb03a"), Color("58e0ff"), Color("b48cff"), Color("ff7a5a")][pick % 5] as Color
			var tall := 0.24 + pick % 3 * 0.07
			d.rod(p + Vector3(0, tall / 2.0, 0), 0.11, tall, hue.darkened(0.45), "")
			d.lit(p + Vector3(0, tall * 0.45, 0.095), Vector3(0.1, tall * 0.55, 0.03), hue, 1.1)
			d.rod(p + Vector3(0, tall + 0.02, 0), 0.115, 0.05, [TIN, Color("c83a30"), Color("e0b73c")][pick % 3], "")
	# A garden gnome keeps watch from the top. He has goggles.
	var g := at + Vector3(0.4, 1.92, 0)
	d.rod(g + Vector3(0, 0.12, 0), 0.13, 0.24, Color("3a6aa0"), "")
	d.rod(g + Vector3(0, 0.29, 0), 0.09, 0.14, Color("e0b090"), "")
	d.box(g + Vector3(0, 0.22, 0.08), Vector3(0.14, 0.14, 0.05), Color("f4f4ec"))
	for i in 4:
		d.rod(g + Vector3(0, 0.38 + i * 0.07, 0), 0.1 - i * 0.025, 0.08, Color("d0342c"), "")
	for x: float in [-0.045, 0.045]:
		d.lit(g + Vector3(x, 0.31, 0.09), Vector3(0.06, 0.05, 0.03), GOO, 2.0)


## The assistant. Made of boxes, unpaid.
func _intern(d: Detail, at: Vector3) -> void:
	d.box(at + Vector3(-0.17, 0.25, 0), Vector3(0.24, 0.5, 0.26), CARD.darkened(0.15))
	d.box(at + Vector3(0.17, 0.25, 0), Vector3(0.24, 0.5, 0.26), CARD.darkened(0.15))
	d.box(at + Vector3(0, 0.86, 0), Vector3(0.76, 0.75, 0.5), CARD)
	d.box(at + Vector3(0, 0.86, 0.255), Vector3(0.09, 0.75, 0.01), Color("d8c49a"))
	d.box(at + Vector3(0, 1.5, 0), Vector3(0.56, 0.48, 0.46), CARD.lightened(0.08))
	for x: float in [-0.13, 0.13]:
		d.rod(at + Vector3(x, 1.55, 0.24), 0.07, 0.03, Color("f4f4ec"), "z")
		d.box(at + Vector3(x + 0.02, 1.54, 0.26), Vector3(0.05, 0.05, 0.02), DARK)
	d.box(at + Vector3(0, 1.38, 0.235), Vector3(0.22, 0.03, 0.01), DARK)
	d.box(at + Vector3(-0.52, 0.95, 0.1), Vector3(0.2, 0.18, 0.62), CARD.darkened(0.1), 0.2)
	d.box(at + Vector3(0.52, 0.95, 0.1), Vector3(0.2, 0.18, 0.62), CARD.darkened(0.1), -0.2)
	d.rod(at + Vector3(-0.6, 1.14, 0.38), 0.07, 0.16, Color("f4f0e4"), "")
	d.box(at + Vector3(0, 1.9, 0), Vector3(0.04, 0.36, 0.04), TIN)
	d.lit(at + Vector3(0, 2.1, 0), Vector3(0.1, 0.1, 0.1), Color("ffb03a"), 2.0)
	Subway.words(self, "INTERN", at + Vector3(0, 0.98, 0.266), Vector3.ZERO, Color("2a2420"), 0.0034)


## The blast shield, and a week of noodles.
func _mattress(d: Detail, at: Vector3) -> void:
	d.box(at + Vector3(0.3, 0.85, 0), Vector3(0.32, 1.7, 1.8), Color("cfc8b4"), 0.0, 0.0)
	for i in 4:
		d.box(at + Vector3(0.13, 0.85, -0.68 + i * 0.45), Vector3(0.03, 1.66, 0.09), Color("8a9ab0"))
	for p: Array in [[0.2, 1.1, 0.3], [0.9, 0.5, 0.42]]:  # it has done its job before
		d.rod(at + Vector3(0.12, p[1], -0.7 + p[0]), p[2] / 2.0, 0.05, Color("3a322a"), "x")
	Subway.words(self, "STAND BEHIND\n    THIS", at + Vector3(-0.3, 0.42, 0.95), Vector3(-90, 20, 0), Color("f0e8d0"), 0.003)
	for i in 6:
		d.rod(at + Vector3(-0.35, 0.11 + i * 0.19, -0.6), 0.1 + i % 2 * 0.01, 0.18, Color("e8e0cc") if i % 2 else Color("d0342c"), "")
	d.box(at + Vector3(-0.35, 1.3, -0.6), Vector3(0.03, 0.3, 0.03), WOOD, 0.0, 0.4)


## Holiday lights on broomsticks, and the sign out front.
func _lights(d: Detail, o: Vector3) -> void:
	var posts: Array[Vector3] = [o + Vector3(0.3, 0, 5.8), o + Vector3(0.3, 0, 0.3), o + Vector3(7.2, 0, 0.3), o + Vector3(12.0, 0, 0.3), o + Vector3(19.6, 0, 0.3), o + Vector3(19.6, 0, 5.8)]
	var colors: Array[Color] = [Color("ff4a3a"), Color("ffc83a"), Color("5dff7a"), Color("4fa8ff"), Color("ff5ac8")]
	for p in posts:
		d.rod(p + Vector3(0, 1.45, 0), 0.045, 2.9, WOOD, "")
	for i in posts.size() - 1:
		var a := posts[i] + Vector3(0, 2.85, 0)
		var b := posts[i + 1] + Vector3(0, 2.85, 0)
		var many := int(a.distance_to(b) / 0.5)
		for k in range(1, many):
			var share := k / float(many)
			var p := a.lerp(b, share) - Vector3(0, sin(share * PI) * 0.4, 0)
			d.box(p + Vector3(0, 0.05, 0), Vector3(0.5, 0.02, 0.02) if absf(b.x - a.x) > absf(b.z - a.z) else Vector3(0.02, 0.02, 0.5), DARK)
			var bulb := RoomBuilder.box(self, Rect2(p.x - 0.05, p.z - 0.05, 0.1, 0.1), p.y - 0.1, 0.13, colors[_bulbs.size() % 5])
			bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			RoomBuilder._glow(bulb, colors[_bulbs.size() % 5], 2.0)
			_bulbs.append(bulb)
	var s := o + Vector3(18.3, 0, 6.5)
	for x: float in [-0.9, 0.9]:
		d.box(s + Vector3(x, 0.75, 0), Vector3(0.09, 1.5, 0.09), WOOD.darkened(0.2))
	d.box(s + Vector3(0, 1.25, 0.05), Vector3(2.3, 0.86, 0.07), Color("e8dcb8"), 0.0, 0.0)
	d.box(s + Vector3(0.95, 1.6, 0.06), Vector3(0.5, 0.2, 0.08), Color("a8322c"), 0.0, 0.0)
	Subway.words(self, "PROF. CRUMB", s + Vector3(-0.05, 1.46, 0.105), Vector3(0, 0, 1.5), Color("2f5a34"), 0.0052)
	Subway.words(self, "SCIENCE!", s + Vector3(0, 1.21, 0.105), Vector3(0, 0, -2), Color("a8322c"), 0.0058)
	Subway.words(self, "no refunds. no survivors* (*joke)", s + Vector3(0, 0.95, 0.105), Vector3.ZERO, Color("4a4030"), 0.0022)


# --- Every frame ----------------------------------------------------------------

func show_event(e: Dictionary) -> void:
	if e.type == "transmute" and _hut:
		_boost = 3.0
		_glow.light_color = Color(str(e.color))
		(_porthole.material_override as StandardMaterial3D).emission = Color(str(e.color))


func _process(delta: float) -> void:
	if main.sim.arena != _arena:
		return
	var now := Time.get_ticks_msec() / 1000.0
	var p := main.player()
	for i in _glass.size():
		var there := Exchange.is_there(main.sim, p, _arena.marks.glass[i])
		var size := lerpf(_glass[i].scale.x, 1.0 if there else 0.02, 1.0 - exp(-9.0 * delta))
		_glass[i].scale = Vector3.ONE * size
		_glass[i].visible = size > 0.05
	if not _hut or p.pos.distance_to(hut(_arena).get_center()) > 45.0:
		return
	_boost = maxf(0.0, _boost - delta)
	var wild := minf(1.0, _boost)
	_drum.rotation.z -= delta * (2.0 + 22.0 * wild)
	_wheel.rotation.x -= delta * (3.0 + 20.0 * wild)
	_glow.light_energy = 1.5 + sin(now * 2.3) * 0.3 + wild * (4.0 + sin(now * 31.0) * 2.0)
	(_porthole.material_override as StandardMaterial3D).emission_energy_multiplier = 1.2 + sin(now * 2.3) * 0.3 + wild * 4.0
	if _boost <= 0.0:
		_glow.light_color = _glow.light_color.lerp(GOO, delta)
	for i in _screens.size():
		(_screens[i].material_override as StandardMaterial3D).emission_energy_multiplier = 0.8 + randf() * (0.7 if i == 2 else 0.15) + wild
	for i in _bulbs.size():
		(_bulbs[i].material_override as StandardMaterial3D).emission_energy_multiplier = 3.2 if (i + int(now * (1.6 + 8.0 * wild))) % 3 else 0.4
	# The cans throw a spark now and then, and nothing but sparks while the machine runs.
	var on := wild > 0.0 or fmod(now, 2.7) < 0.35
	if Engine.get_process_frames() % 4 == 0:
		var from: Vector3 = _spark[0].get_meta("from")
		var to := from + Vector3(randf_range(0.6, 2.2), randf_range(-0.9, 0.5), randf_range(-0.6, 0.9))
		var a := from
		for i in _spark.size():
			var b := from.lerp(to, (i + 1.0) / _spark.size()) + Vector3(randf_range(-0.14, 0.14), randf_range(-0.14, 0.14), randf_range(-0.14, 0.14))
			_spark[i].look_at_from_position((a + b) / 2.0, b, Vector3.UP if absf((b - a).normalized().y) < 0.95 else Vector3.RIGHT)
			_spark[i].scale = Vector3(0.03, 0.03, maxf(0.05, a.distance_to(b)))
			a = b
	for s in _spark:
		s.visible = on
