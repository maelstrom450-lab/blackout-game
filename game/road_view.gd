class_name RoadView
extends Node3D
## The Long Road and the five places beside it: lamps that come on one by one, fires, fields, a drive-in, a motel,
## a farm that runs itself, a truck stop and a dam. Only for the eye. The rules are in sim/road.gd and sim/chores.gd.

const LOOKS: Array[String] = ["road", "drivein", "motel", "farm", "mile19", "dam"]
const DARK := Color("1c1f24")
const STEEL := Color("8a96a2")
const RUST := Color("8a4a2c")
const WOOD := Color("6e4e34")
const CREAM := Color("e8e0c8")
const WARM := Color("ffd488")
const PAINTS: Array[Color] = [Color("7a2c30"), Color("2f5a68"), Color("8a7a3a"), Color("4a5a3a"), Color("5a4a6a"), Color("8a8c90"), Color("a05a2c")]

var main: GameMain
var _arena: Arena
var _lamps: Array[Dictionary] = []  # {stretch, light, bulb, on_at}
var _edges: Dictionary = {}  # the lines that show where the light ends: {stretch, until, node, on_at}
var _fires: Array[OmniLight3D] = []
var _things: Dictionary = {}  # kind to its nodes, by number
var _spin: Array[Node3D] = []
var _screen: StandardMaterial3D
var _shine: OmniLight3D
var _shadow: Node3D
var _floods: Array[OmniLight3D] = []


static func make(for_main: GameMain, parent: Node3D) -> RoadView:
	var v := RoadView.new()
	v.main = for_main
	v._arena = for_main.sim.arena
	parent.add_child(v)
	v._build()
	return v


static func look_of(arena: Arena) -> String:
	return str(arena.data.get("look", ""))


static func _tile(arena: Arena, x: float, y: float) -> Vector2:
	return (Vector2(x, y) + Vector2(0.5, 0.5)) * Arena.CELL - Vector2(arena.half, arena.half)


static func _rows(arena: Arena) -> Array:
	return arena.carved if arena.carved else GameData.plans[arena.data.plan].rows


static func _is(rows: Array, x: int, y: int, marks: String) -> bool:
	return y >= 0 and y < rows.size() and x >= 0 and x < str(rows[y]).length() and marks.contains(str(rows[y])[x])


# --- Low things -----------------------------------------------------------------

static func low(parent: Node3D, r: Rect2, arena: Arena) -> void:
	var row := Themes.Row.new(r)
	var pick := absi(hash(r.position))
	if r in arena.crates:
		match look_of(arena):
			"farm":
				_bales(row)
			"dam":
				_generator(row)
			_:
				if look_of(arena) == "mile19" and pick % 3 == 0:
					_engine(row)
				else:
					car(row, PAINTS[pick % PAINTS.size()], look_of(arena) in ["road", "mile19"], look_of(arena) == "drivein")
	else:
		match look_of(arena):
			"motel":
				if arena.interiors.is_empty() and row.long <= 4.1 and (r.position.y < _tile(arena, 0, 9).y or r.position.x > _tile(arena, 53, 0).x):
					_bed(row, pick)
				elif r.position.x < _tile(arena, 16, 0).x:
					_counter(row, Color("7a4a3a"))
				else:
					_hedge(row)
			"drivein":
				_counter(row, Color("9a2c3c"))
			"mile19":
				_counter(row, Color("3f4a58")) if pick % 2 else _barrier(row)
			"farm":
				_fence(row)
			"dam":
				_pipe(row)
			_:
				_rail(row)
	row.d.build(parent, true)


## A car about four meters long. Wrecks have no glass and no wheels to speak of.
static func car(row: Themes.Row, paint: Color, wreck: bool, watching := false) -> void:
	var body := paint.darkened(0.35) if wreck else paint
	var way := 1.0 if row.pick(3.0) % 2 else -1.0
	var up := 0.18 if wreck else 0.3
	row.box(0, 0, up, Vector3(3.7, 0.46, 1.62), body)
	row.box(0, 0, up + 0.05, Vector3(3.82, 0.14, 1.5), DARK)
	row.box(-0.15 * way, 0, up + 0.46, Vector3(1.9, 0.42, 1.36), DARK if wreck else Color("26343e"))
	row.box(-0.15 * way, 0, up + 0.86, Vector3(1.5, 0.08, 1.3), body.lightened(0.12))
	row.box(1.3 * way, 0, up + 0.46, Vector3(1.0, 0.05, 1.4), body.lightened(0.08))
	for x: float in [-1.15, 1.15]:
		for z: float in [-0.76, 0.76]:
			if not wreck or row.pick(x + z) % 3:
				row.box(x, z, 0.0, Vector3(0.62, 0.6, 0.2), Color("14161a"))
				row.box(x, z * 1.06, 0.18, Vector3(0.24, 0.24, 0.16), STEEL.darkened(0.2))
	for z: float in [-0.55, 0.55]:
		if wreck:
			row.box(1.86 * way, z, up + 0.2, Vector3(0.06, 0.16, 0.3), Color("3a3c40"))
		else:
			row.lit(1.87 * way, z, up + 0.2, Vector3(0.05, 0.14, 0.28), Color("ffe9b0"), 1.1)
			row.lit(-1.87 * way, z, up + 0.2, Vector3(0.05, 0.12, 0.28), Color("ff3a2c"), 1.2)
	if wreck:
		row.box(1.5 * way, 0.3, up + 0.5, Vector3(0.7, 0.05, 0.9), RUST)
		row.box(-1.5 * way, -0.2, up + 0.46, Vector3(0.5, 0.03, 0.7), RUST.darkened(0.2))
	elif watching:  # the shine of the screen on the windshield, and the speaker hooked on the window
		row.lit(0.72 * way, 0, up + 0.5, Vector3(0.1, 0.32, 1.2), Color("8fa8ff"), 0.55)
		row.box(-0.2 * way, 0.82, up + 0.5, Vector3(0.2, 0.22, 0.1), Color("c8c0a8"))


static func _rail(row: Themes.Row) -> void:
	for k in row.steps(1.6):
		row.box(k, 0, 0, Vector3(0.12, 0.82, 0.16), Color("5a4a3c"))
	row.box(0, 0.09, 0.44, Vector3(row.long - 0.1, 0.34, 0.07), Color("98a0a4"))
	row.box(0, 0.13, 0.57, Vector3(row.long - 0.1, 0.07, 0.05), Color("6a7074"))
	for k in row.steps(2.4):
		row.lit(k, 0.14, 0.7, Vector3(0.12, 0.07, 0.03), Color("ff9a3a"), 1.3)


static func _fence(row: Themes.Row) -> void:
	for k in row.steps(1.3):
		row.box(k, 0, 0, Vector3(0.14, 1.05, 0.14), WOOD.darkened(0.2))
	for up: float in [0.36, 0.74]:
		row.box(0, 0.07, up, Vector3(row.long - 0.05, 0.13, 0.06), WOOD.lightened(0.05))


static func _hedge(row: Themes.Row) -> void:
	row.box(0, 0, 0, Vector3(row.long - 0.2, 0.3, 1.0), Color("a89888"))
	for k in row.steps(0.8):
		row.box(k, 0, 0.3, Vector3(0.74, 0.42 + row.pick(k) % 3 * 0.09, 0.78), Color("3a5a3c").lightened(row.pick(k + 1.0) % 4 * 0.05))
		if row.pick(k) % 4 == 0:
			row.lit(k, 0.3, 0.8, Vector3(0.12, 0.1, 0.12), Color("ff7ab0"), 0.6)


static func _counter(row: Themes.Row, front: Color) -> void:
	row.box(0, 0, 0, Vector3(row.long - 0.2, 0.9, 1.1), front)
	row.box(0, 0, 0.9, Vector3(row.long - 0.06, 0.09, 1.3), CREAM)
	for k in row.steps(1.0):
		row.box(k, 0.56, 0.12, Vector3(0.06, 0.66, 0.03), front.lightened(0.3))
		match row.pick(k) % 6:
			0: row.box(k, 0.1, 0.99, Vector3(0.24, 0.34, 0.24), Color("c8322c"))
			1: row.box(k, -0.1, 0.99, Vector3(0.4, 0.08, 0.3), Color("d8d0b8"))
			2: row.box(k, 0.0, 0.99, Vector3(0.16, 0.22, 0.16), Color("e8e4dc"))
			3: row.box(k, 0.1, 0.99, Vector3(0.44, 0.26, 0.34), Color("4a5058"))


static func _bed(row: Themes.Row, pick: int) -> void:
	var cover := [Color("a04a5a"), Color("4a7a8a"), Color("8a7a3a"), Color("6a5a8a")][pick % 4] as Color
	row.box(0, 0, 0, Vector3(row.long - 0.6, 0.34, 1.6), WOOD.darkened(0.3))
	row.box(0, 0, 0.34, Vector3(row.long - 0.7, 0.24, 1.5), CREAM)
	row.box(0.35, 0, 0.56, Vector3(row.long - 1.6, 0.08, 1.56), cover)
	row.box(-row.long / 2.0 + 0.7, 0, 0.58, Vector3(0.5, 0.16, 1.1), Color("f4f0e8"))
	row.box(-row.long / 2.0 + 0.24, 0, 0, Vector3(0.12, 1.1, 1.7), WOOD)


static func _barrier(row: Themes.Row) -> void:
	for k in row.steps(2.0):
		row.box(k, 0, 0, Vector3(1.9, 0.3, 0.8), Color("a8aab0"))
		row.box(k, 0, 0.3, Vector3(1.9, 0.6, 0.42), Color("b8babf"))
		for i in 4:
			row.box(k - 0.7 + i * 0.47, 0.22, 0.45, Vector3(0.22, 0.24, 0.02), Color("e0a020") if i % 2 else DARK)


static func _bales(row: Themes.Row) -> void:
	for k in row.steps(1.7):
		var side := 0.0 if row.wide < 3.0 else (0.8 if row.pick(k) % 2 else -0.8)
		for z: float in ([0.0] if row.wide < 3.0 else [side, -side]):
			var at := row.at(k, z, 0.72)
			row.d.rod(at, 0.72, 1.4, Color("b89a50"), "z" if row.along else "x")
			row.d.rod(at, 0.5, 1.46, Color("d0b468"), "z" if row.along else "x")
			row.d.rod(at, 0.735, 0.08, Color("7a6230"), "z" if row.along else "x")


static func _generator(row: Themes.Row) -> void:
	row.box(0, 0, 0, Vector3(row.long - 0.3, 0.2, row.wide - 0.3), DARK)
	row.box(0, 0, 0.2, Vector3(row.long - 0.6, 0.7, row.wide - 0.7), Color("3f6a7a"))
	for k in row.steps(1.5):
		row.d.rod(row.at(k, 0, 1.0), minf(0.55, row.wide * 0.3), 1.1, Color("5a8494"), "x" if row.along else "z")
		row.lit(k, row.wide / 2.0 - 0.34, 0.56, Vector3(0.3, 0.12, 0.03), Color("ffb03a") if row.pick(k) % 2 else Color("6fe0ff"), 1.5)
		row.box(k + 0.5, row.wide / 2.0 - 0.36, 0.3, Vector3(0.08, 0.5, 0.05), Color("e0a020"))


static func _engine(row: Themes.Row) -> void:
	row.box(0, 0, 0, Vector3(row.long - 0.5, 0.5, 1.2), Color("5a3c2c"))
	row.box(0.2, 0, 0.5, Vector3(1.4, 0.42, 0.8), STEEL.darkened(0.35))
	for i in 4:
		row.d.rod(row.at(-0.3 + i * 0.34, 0.2, 1.06), 0.1, 0.3, STEEL)
		row.d.rod(row.at(-0.3 + i * 0.34, -0.24, 1.0), 0.08, 0.24, RUST)
	for i in 3:
		row.d.rod(row.at(-row.long / 2.0 + 0.6, 0.1, 0.62 + i * 0.22), 0.42, 0.2, Color("15171b"))


static func _pipe(row: Themes.Row) -> void:
	row.d.rod(row.at(0, 0, 0.62), 0.36, row.long - 0.1, Color("4a7a88"), "x" if row.along else "z")
	for k in row.steps(2.0):
		row.box(k, 0, 0, Vector3(0.3, 0.5, 0.9), Color("8a8c88"))
		row.d.rod(row.at(k, 0, 0.62), 0.42, 0.16, Color("2f5560"), "x" if row.along else "z")


# --- What stands in a place for good ----------------------------------------------

static func dress(parent: Node3D, arena: Arena) -> void:
	var rows := _rows(arena)
	var d := Detail.new()
	match look_of(arena):
		"road":
			_road(parent, d, arena)
			_banks(parent, arena, rows)
			_trees(parent, arena, rows)
			_grass(parent, arena.greens, 1.3, Color("4a7a42"))
			_camps(parent, d, arena)
		"drivein":
			_grass(parent, arena.greens, 1.3, Color("4a7048"))
			_lot(parent, d, arena)
		"motel":
			_motel(parent, d, arena)
		"farm":
			_corn(parent, arena)
			_banks(parent, arena, rows)
			_trees(parent, arena, rows)
			_barn(parent, d, arena)
		"mile19":
			_truck_stop(parent, d, arena)
		"dam":
			_dam(parent, d, arena)
	d.build(parent, true)


## Many copies of a mesh in their own colors.
static func _many(parent: Node3D, mesh: Mesh, at: Array[Transform3D], colors: Array[Color], shadows := true) -> void:
	if at.is_empty():
		return
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.9
	(mesh as PrimitiveMesh).material = mat
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = mesh
	many.instance_count = at.size()
	for i in at.size():
		many.set_instance_transform(i, at[i])
		many.set_instance_color(i, colors[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	if not shadows:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)


static func _cone(sides := 7) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = 0.5
	c.height = 1.0
	c.radial_segments = sides
	c.rings = 1
	return c


## Blades of grass that lean every way.
static func _grass(parent: Node3D, areas: Array[Rect2], thick: float, color: Color) -> void:
	var spots: Array[Transform3D] = []
	var colors: Array[Color] = []
	for r in areas:
		for i in int(r.get_area() * thick):
			var pick := absi(hash(r.position * 7.0 + Vector2(i, 11)))
			spots.append(Scenery._leaf(r.position + Vector2((pick % 1000) / 1000.0 * r.size.x, (pick / 1000) % 1000 / 1000.0 * r.size.y), 0.0, pick, 0.5).scaled_local(Vector3(0.24, 1.0, 0.24)))
			colors.append(color.lerp(Color("a89858"), (pick / 13) % 10 / 22.0).darkened((pick / 17) % 5 * 0.06))
	_many(parent, _cone(4), spots, colors, false)


## Ground behind the banks, so that the land goes on. Low where it would stand between you and the camera.
static func _banks(parent: Node3D, arena: Arena, rows: Array) -> void:
	var out: Array[String] = []
	for y in rows.size():
		var line := ""
		for x in str(rows[y]).length():
			if not _is(rows, x, y, " "):
				line += "."
				continue
			var hides := false
			for n: Vector2i in [Vector2i(1, 1), Vector2i(2, 2), Vector2i(1, 2), Vector2i(2, 1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(2, 0), Vector2i(0, 2)]:
				hides = hides or y >= n.y and x >= n.x and not _is(rows, x - n.x, y - n.y, "# ")
			line += "L" if hides else "H"
		out.append(line)
	for kind: String in ["L", "H"]:
		var parts: Array[Rect2] = []
		arena._merge(out, kind, parts)
		for r in parts:
			Surface.box(parent, r, 0.0, 0.4 if kind == "L" else 1.42, "grass", Color("3c4430"), 1.4, 0.0, 0.9)


## Pines on the banks. Tall ones only where they hide nothing, and bushes everywhere else.
static func _trees(parent: Node3D, arena: Arena, rows: Array) -> void:
	var leaves: Array[Transform3D] = []
	var greens: Array[Color] = []
	var trunks: Array[Transform3D] = []
	var browns: Array[Color] = []
	for y in rows.size():
		for x in str(rows[y]).length():
			var pick := absi(hash(Vector2i(x, y)))
			if not _is(rows, x, y, "# ") or (look_of(arena) == "farm" and x > 3 and y > 3 and x < str(rows[y]).length() - 4 and y < rows.size() - 4):
				continue
			var edge := false
			for n: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				edge = edge or _is(rows, x + n.x, y + n.y, "#")
			if not edge or pick % 5 == 0:
				continue
			var hides := false
			for n: Vector2i in [Vector2i(1, 1), Vector2i(2, 2), Vector2i(1, 2), Vector2i(2, 1), Vector2i(3, 3), Vector2i(1, 0), Vector2i(0, 1)]:
				hides = hides or not _is(rows, x - n.x, y - n.y, "# ")
			var at := _tile(arena, x, y) + Vector2(pick % 100 / 100.0 - 0.5, (pick / 100) % 100 / 100.0 - 0.5) * 0.9
			var base := 1.45
			var tone := Color("2c4a38").lerp(Color("3a5a34"), pick % 10 / 10.0)
			if hides:
				if pick % 3 == 0:
					for i in 3:
						leaves.append(Transform3D(Basis.from_scale(Vector3(1.0, 0.7 + i * 0.12, 1.0)), Vector3(at.x + (i - 1) * 0.45, 0.45 + 0.3, at.y + i % 2 * 0.4)))
						greens.append(tone.lightened(0.08))
				continue
			var tall := 4.0 + pick % 5 * 0.6
			trunks.append(Transform3D(Basis.from_scale(Vector3(0.28, tall * 0.4, 0.28)), Vector3(at.x, base + tall * 0.2, at.y)))
			browns.append(Color("4a3828"))
			for i in 3:
				leaves.append(Transform3D(Basis(Vector3.UP, pick + i) * Basis.from_scale(Vector3(2.5 - i * 0.65, tall * 0.42, 2.5 - i * 0.65)), Vector3(at.x, base + tall * (0.42 + i * 0.23), at.y)))
				greens.append(tone.lightened(i * 0.05))
	_many(parent, _cone(), leaves, greens)
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.4
	trunk.bottom_radius = 0.5
	trunk.height = 1.0
	trunk.radial_segments = 6
	_many(parent, trunk, trunks, browns)


# --- The road ---------------------------------------------------------------------

# Where the middle of the road runs, in tiles. Its bends are rounded, so it is drawn as one long ribbon and not tile by tile.
const HIGHWAY: Array[Vector2] = [Vector2(1, 37.5), Vector2(44.5, 37.5), Vector2(44.5, 21.5), Vector2(68.5, 21.5), Vector2(68.5, 44.5), Vector2(90.5, 44.5), Vector2(90.5, 20.5), Vector2(118, 20.5)]
const LANE: Array[Vector2] = [Vector2(29, 13), Vector2(29, 36.2)]  # to the drive-in
const HALF := 3.0
const LANE_HALF := 2.0
const BEND := 4.0  # how wide the middle line swings round a corner
const FLARE := 2.0  # the rounded corners where the lane meets the highway


## The way along some points with rounded corners: {p, n, s}, a point, the direction to its right and how far along it is.
static func _curve(arena: Arena, tiles: Array[Vector2], bend: float) -> Array[Dictionary]:
	var stops: Array[Vector2] = []
	for t in tiles:
		stops.append(t * Arena.CELL - Vector2(arena.half, arena.half))
	var line: Array[Vector2] = [stops[0]]
	for i in range(1, stops.size() - 1):
		var into := (stops[i] - stops[i - 1]).normalized()
		var out_of := (stops[i + 1] - stops[i]).normalized()
		var middle := stops[i] + (out_of - into) * bend
		for k in 17:
			line.append(middle + (-out_of).rotated((-out_of).angle_to(into) * k / 16.0) * bend)
	line.append(stops[-1])
	var out: Array[Dictionary] = []
	var s := 0.0
	for i in line.size():
		if i:
			# Long straight parts get a point every half meter, so that lines can start and end anywhere.
			var steps := maxi(1, ceili(line[i].distance_to(line[i - 1]) / 0.5))
			for k in range(1, steps + 1):
				out.append({"p": line[i - 1].lerp(line[i], k / float(steps))})
		else:
			out.append({"p": line[0]})
	for i in out.size():
		var way: Vector2 = (out[mini(i + 1, out.size() - 1)].p - out[maxi(i - 1, 0)].p).normalized()
		out[i].n = Vector2(-way.y, way.x)
		s += out[i].p.distance_to(out[i - 1].p) if i else 0.0
		out[i].s = s
	return out


## Adds a flat triangle that faces up.
static func _flat(st: SurfaceTool, a: Vector2, b: Vector2, c: Vector2, y: float) -> void:
	for p: Vector2 in ([a, b, c] if (b - a).cross(c - a) > 0.0 else [a, c, b]):
		st.set_normal(Vector3.UP)
		st.set_uv(p)
		st.add_vertex(Vector3(p.x, y, p.y))


## A strip between two distances from the middle, over the pieces that `keep` wants.
static func _strip(st: SurfaceTool, line: Array[Dictionary], from: float, to: float, y: float, keep := Callable()) -> void:
	for i in range(1, line.size()):
		var a := line[i - 1]
		var b := line[i]
		if keep.is_valid() and not keep.call((a.p + b.p) / 2.0, (a.n + b.n) / 2.0, (a.s + b.s) / 2.0):
			continue
		_flat(st, a.p + a.n * from, a.p + a.n * to, b.p + b.n * to, y)
		_flat(st, a.p + a.n * from, b.p + b.n * to, b.p + b.n * from, y)


static func _strips() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _lay(parent: Node3D, st: SurfaceTool, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


## Where the lane leaves the highway: the corner of both edges on one side, then the rounded edge between them.
static func _flare(arena: Arena, side: float, more := 0.0) -> Array[Vector2]:
	var x := LANE[0].x * Arena.CELL - arena.half + side * (LANE_HALF + more)
	var z := HIGHWAY[0].y * Arena.CELL - arena.half - HALF - more
	var out: Array[Vector2] = [Vector2(x, z)]
	var round := FLARE - more
	for k in 9:
		var turn := k / 8.0 * PI / 2.0
		out.append(Vector2(x + side * round, z - round) + Vector2(-side * cos(turn), sin(turn)) * round)
	return out


## Is this the edge of the highway where the lane comes in?
static func _at_mouth(arena: Arena, p: Vector2, out_to: float) -> bool:
	var x := LANE[0].x * Arena.CELL - arena.half
	var z := HIGHWAY[0].y * Arena.CELL - arena.half - HALF
	return absf(p.x - x) < out_to and p.y < z + 0.9 and p.y > z - 2.0


## Cracked asphalt on a bed of gravel, with worn lines along it.
static func _road(parent: Node3D, d: Detail, arena: Arena) -> void:
	var highway := _curve(arena, HIGHWAY, BEND)
	var lane := _curve(arena, LANE, BEND)
	var bed := _strips()
	_strip(bed, highway, -HALF - 0.6, HALF + 0.6, 0.008)
	_strip(bed, lane, -LANE_HALF - 0.5, LANE_HALF + 0.5, 0.008)
	_lay(parent, bed, Surface.make("concrete", Color("4c473a"), 0.7, 0.1, 1.0))
	var top := _strips()
	_strip(top, highway, -HALF, HALF, 0.022)
	var mouth := HIGHWAY[0].y * Arena.CELL - arena.half - HALF
	_strip(top, lane, -LANE_HALF, LANE_HALF, 0.022, func(p: Vector2, _n: Vector2, _s: float) -> bool: return p.y < mouth)
	for side: float in [-1.0, 1.0]:
		var round := _flare(arena, side)
		for i in range(2, round.size()):
			_flat(top, round[0], round[i - 1], round[i], 0.022)
	_lay(parent, top, Surface.make("concrete", Color("3e4148"), 1.6, 0.6, 0.9))
	# Dashes in the middle follow the bends. The white lines at the sides are worn away here and there.
	var paint := _strips()
	_strip(paint, highway, -0.07, 0.07, 0.03, func(_p: Vector2, _n: Vector2, s: float) -> bool: return fmod(s, 3.0) < 1.5 and absi(hash(int(s / 3.0))) % 6 > 0)
	for side: float in [-1.0, 1.0]:
		_strip(paint, highway, side * (HALF - 0.42), side * (HALF - 0.32), 0.03, func(p: Vector2, n: Vector2, s: float) -> bool: return not _at_mouth(arena, p + n * side * HALF, LANE_HALF + FLARE) and absi(hash(int(s / 1.7) + int(side) * 999)) % 5 > 0)
	var white := StandardMaterial3D.new()
	white.albedo_color = Color("a8a078")
	white.roughness = 0.9
	_lay(parent, paint, white)
	# The creek runs under the road: a low wall on either side.
	for r in arena.water:
		for z: float in [r.end.y, r.position.y]:
			if absf(z - mouth - HALF) < HALF + 0.1:
				var side := signf(z - mouth - HALF)
				d.box(Vector3(r.get_center().x, 0.12, z + side * 0.1), Vector3(r.size.x + 0.8, 0.24, 0.34), Color("6c6a64"))
				for x: float in [r.position.x - 0.3, r.end.x + 0.3]:
					d.box(Vector3(x, 0.24, z + side * 0.1), Vector3(0.4, 0.48, 0.44), Color("7c7a72"))

static func _world(arena: Arena, t: Array) -> Rect2:
	return Rect2(Vector2(t[0], t[1]) * Arena.CELL - Vector2(arena.half, arena.half), Vector2(t[2], t[3]) * Arena.CELL)


## A house, a bus, a diner: what is left of somewhere to stay, one for each camp.
static func _camps(parent: Node3D, d: Detail, arena: Arena) -> void:
	for t: Array in arena.data.safe_tiles.slice(1):
		Surface.box(parent, _world(arena, t), 0.0, 0.012, "paving", Color("5a5648"), 1.6, 0.2, 0.9)
	for r in arena.buildings:
		var c := r.get_center()
		var x := (c.x + arena.half) / Arena.CELL
		if x < 30.0:  # the toll house
			Surface.box(parent, r.grow(-0.1), 0.0, 2.3, "planks", Color("8a5a3c"), 0.9)
			RoomBuilder.box(parent, r.grow(0.35), 2.3, 0.18, Color("3f4a50"))
			RoomBuilder.box(parent, r.grow(-0.7), 2.48, 0.3, Color("4a565c"))
			for i in 3:
				d.lit(Vector3(r.position.x + 1.4 + i * 2.5, 1.35, r.end.y - 0.08), Vector3(1.1, 0.9, 0.06), WARM, 1.2)
				d.box(Vector3(r.position.x + 1.4 + i * 2.5, 1.35, r.end.y - 0.03), Vector3(0.07, 0.95, 0.06), CREAM)
			d.box(Vector3(r.end.x + 0.9, 0.7, r.end.y - 0.4), Vector3(0.2, 1.4, 0.2), CREAM)
			d.box(Vector3(r.end.x + 2.6, 1.3, r.end.y - 0.4), Vector3(3.6, 0.14, 0.1), Color("c8322c"), 0.0, 0.0)
		elif x < 56.0:  # the bus that never left
			var paint := Color("3f7a88")
			RoomBuilder.box(parent, r.grow_individual(-0.2, -0.05, -0.2, -0.05), 0.4, 1.0, paint)
			RoomBuilder.box(parent, r.grow_individual(-0.3, -0.12, -0.3, -0.12), 1.4, 0.75, Color("20282e"))
			RoomBuilder.box(parent, r.grow_individual(-0.2, -0.05, -0.2, -0.05), 2.15, 0.2, CREAM)
			for i in 6:
				d.lit(Vector3(r.position.x + 1.1 + i * 1.5, 1.78, r.end.y - 0.13), Vector3(1.1, 0.5, 0.04), Color("ffc878"), 0.75 if i % 3 else 0.2)
			for i in 3:
				d.rod(Vector3(r.position.x + 1.6 + i * 3.4, 0.42, r.end.y - 0.1), 0.42, 0.3, Color("14161a"), "z")
			for i in 4:
				d.box(Vector3(r.position.x + 2.0 + i * 0.7, 0.3 + i % 2 * 0.1, r.end.y + 0.8), Vector3(0.55, 0.5 + i % 2 * 0.2, 0.3), [Color("8a4a3a"), Color("4a5a6a"), Color("a08a4a")][i % 3], i * 0.4)
		elif x < 80.0:  # a water tower's tank and a stack of blades
			d.rod(Vector3(c.x, 1.3, c.y), 1.8, 2.6, Color("8a9298"))
			d.rod(Vector3(c.x, 2.7, c.y), 1.9, 0.2, Color("5a6268"))
			d.rod(Vector3(c.x, 1.3, c.y), 1.86, 0.3, Color("a84a30"))
			Subway.words(parent, "WINDFALL", Vector3(c.x, 1.75, c.y + 1.9), Vector3.ZERO, CREAM, 0.009)
		elif x < 100.0:  # the diner
			Surface.box(parent, r.grow(-0.05), 0.0, 2.2, "panels", Color("b8c0c4"), 0.8)
			RoomBuilder.box(parent, r.grow(0.2), 2.2, 0.2, Color("a02c38"))
			for i in 7:
				d.lit(Vector3(r.position.x + 1.3 + i * 2.2, 1.35, r.end.y - 0.02), Vector3(1.8, 0.85, 0.05), Color("ffe0a0"), 1.25)
				d.box(Vector3(r.position.x + 1.3 + i * 2.2, 0.55, r.end.y), Vector3(1.9, 0.12, 0.06), Color("c8322c"))
			for z: float in [2.45, 2.62]:
				d.lit(Vector3(c.x, z, r.end.y + 0.2), Vector3(r.size.x, 0.05, 0.05), Color("ff5a6a") if z < 2.5 else Color("5ae0ff"), 1.8)
			for i in 4:
				d.rod(Vector3(r.position.x + 3.0 + i * 3.0, 0.32, r.end.y + 1.2), 0.24, 0.64, Color("c8322c"))
		else:  # an engineer's hut
			Surface.box(parent, r.grow(-0.2), 0.0, 2.0, "planks", Color("5a5a50"), 0.8)
			RoomBuilder.box(parent, r.grow(0.1), 2.0, 0.16, Color("3a4248"))
			d.box(Vector3(c.x, 0.9, r.end.y - 0.14), Vector3(0.9, 1.7, 0.08), Color("3a3028"))
	for c: Dictionary in arena.marks.fire:  # stones, logs to sit on, a pot
		for i in 9:
			var a := i * TAU / 9.0
			d.box(Vector3(c.pos.x + cos(a) * 0.72, 0.1, c.pos.y + sin(a) * 0.72), Vector3(0.3, 0.24, 0.26), Color("6a6a6c").darkened(i % 3 * 0.1), a)
		for i in 3:
			d.rod(Vector3(c.pos.x, 0.14, c.pos.y) + Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * 0.16, 0.09, 0.9, Color("3a261a"), "x" if i % 2 else "z")
		d.rod(Vector3(c.pos.x + 0.2, 0.2, c.pos.y + 1.9), 0.2, 1.8, Color("5a4230"), "x")
		d.rod(Vector3(c.pos.x - 1.9, 0.2, c.pos.y), 0.2, 1.6, Color("5a4230"), "z")
	for m: Dictionary in arena.marks.straw + arena.marks.mail + arena.marks.urn:
		d.box(Vector3(m.pos.x, 0.01, m.pos.y), Vector3(0.7, 0.02, 0.7), Color("5a4a38"), m.index)


static func _lot(parent: Node3D, d: Detail, arena: Arena) -> void:
	for r in arena.crates:  # a speaker on a pole beside every car
		var at := Vector2(r.end.x + 0.3, r.end.y - 0.2)
		d.rod(Vector3(at.x, 0.55, at.y), 0.04, 1.1, STEEL)
		d.box(Vector3(at.x, 1.15, at.y), Vector3(0.24, 0.3, 0.16), Color("a8a090"))
	for i in 4:  # faded lines between the rows
		var z := _tile(arena, 0, 16 + i * 4).y
		for k in 12:
			d.box(Vector3(_tile(arena, 7 + k * 4, 0).x, 0.012, z), Vector3(2.2, 0.01, 0.1), Color("8a8890"))
	var left := _tile(arena, 17, 4)
	for i in 5:  # the frame that holds the screen
		var x := left.x + i * 14.0
		d.box(Vector3(x, 4.0, left.y - 1.5), Vector3(0.5, 8.0, 0.5), Color("3a3444"))
		d.box(Vector3(x, 3.0, left.y - 2.6), Vector3(0.3, 7.0, 0.3), Color("2c2834"), 0.0, 0.35)
	for up: float in [1.2, 9.2]:
		d.box(Vector3(_tile(arena, 31, 0).x, up, left.y - 1.3), Vector3(57.0, 0.3, 0.5), Color("4a4458"))
	for i in 29:
		d.lit(Vector3(_tile(arena, 31, 0).x - 28.0 + i * 2.0, 9.5, left.y - 1.0), Vector3(0.22, 0.22, 0.22), Color("ffd060") if i % 2 else Color("ff5a9a"), 1.7)
	for i in 3:  # popcorn, still warm
		var at := _tile(arena, 30 + i * 3, 33)
		d.box(Vector3(at.x, 1.2, at.y), Vector3(0.7, 0.5, 0.5), Color("c8322c"))
		d.lit(Vector3(at.x, 1.6, at.y), Vector3(0.62, 0.34, 0.42), Color("ffe9a0"), 0.9)


static func _motel(parent: Node3D, d: Detail, arena: Arena) -> void:
	for i in 8:  # a door frame and a number for every room
		var at := _tile(arena, 7 + i * 6, 9)
		_door(parent, d, Vector3(at.x, 0, at.y + 0.9), str(i + 1), false)
	for i in 3:
		var at := _tile(arena, 53, 15 + i * 7)
		_door(parent, d, Vector3(at.x - 0.9, 0, at.y), str(i + 9), true)
	for i in 6:
		var at := _tile(arena, 26 + i * 2, 19.4)
		var chair := [Color("d86a7a"), Color("58b0b8"), Color("e0c060")][i % 3] as Color
		d.box(Vector3(at.x, 0.3, at.y), Vector3(0.7, 0.08, 1.5), chair, 0.1 * (i % 3 - 1))
		d.box(Vector3(at.x, 0.62, at.y - 0.85), Vector3(0.7, 0.7, 0.08), chair, 0.0, -0.5)
	var pole := _tile(arena, 21, 39)  # the sign by the road
	d.box(Vector3(pole.x, 2.6, pole.y), Vector3(0.35, 5.2, 0.35), Color("d8d0c0"))
	d.box(Vector3(pole.x, 5.6, pole.y), Vector3(4.6, 2.0, 0.4), Color("28323a"))
	for up: float in [4.66, 6.56]:
		d.lit(Vector3(pole.x, up, pole.y), Vector3(4.7, 0.08, 0.46), Color("ff5a9a"), 1.8)
	Subway.words(parent, "SLEEP-E-Z", Vector3(pole.x, 5.95, pole.y + 0.23), Vector3.ZERO, Color("7af0ff"), 0.014)
	Subway.words(parent, "NO VACANCY", Vector3(pole.x, 5.2, pole.y + 0.23), Vector3.ZERO, Color("ff4a4a"), 0.009)
	for s in arena.stairs:
		if s.hidden:  # the ice machine, and the dark gap behind it
			var at: Vector2 = s.pos + Vector2(-0.35, -0.2)
			d.box(Vector3(at.x, 0.85, at.y), Vector3(1.0, 1.7, 1.2), Color("b8ccd4"))
			d.box(Vector3(at.x + 0.52, 0.6, at.y), Vector3(0.04, 0.5, 0.8), DARK)
			d.lit(Vector3(at.x + 0.52, 1.35, at.y), Vector3(0.04, 0.3, 0.9), Color("8fe8ff"), 1.8)
			d.box(Vector3(at.x, 0.014, at.y + 0.85), Vector3(1.0, 0.02, 0.4), Color("050608"))
			var table: Vector2 = s.to + Vector2(1.6, -7.6)  # Room 12: twelve lamps on a board, a paper wing, too much coffee
			d.box(Vector3(table.x, 0.4, table.y), Vector3(4.4, 0.8, 0.9), WOOD.darkened(0.2))
			d.box(Vector3(table.x - 0.9, 1.35, table.y - 0.35), Vector3(2.2, 1.0, 0.1), Color("2a3038"))
			for i in 12:
				var bulb := Vector3(table.x - 1.75 + i % 6 * 0.34, 1.55 - i / 6 * 0.4, table.y - 0.27)
				if i == 6:
					d.lit(bulb, Vector3(0.16, 0.16, 0.06), Color("ffe08a"), 3.0)
				else:
					d.box(bulb, Vector3(0.16, 0.16, 0.06), Color("4a4438"))
			d.box(Vector3(table.x + 1.1, 0.83, table.y), Vector3(1.4, 0.03, 0.6), Color("cfc4a8"), 0.25)
			d.box(Vector3(table.x + 1.15, 0.86, table.y + 0.03), Vector3(1.0, 0.02, 0.36), Color("6a5c48"), 0.25)
			for i in 5:
				d.rod(Vector3(table.x + 0.25 + i % 3 * 0.17, 0.89, table.y + 0.3 - i / 3 * 0.2), 0.06, 0.16, CREAM)
	var desk := _tile(arena, 10, 30.2)  # hooks with a key on each
	d.box(Vector3(desk.x, 1.2, desk.y - 1.0), Vector3(3.4, 1.2, 0.12), WOOD.darkened(0.2))
	for i in 11:
		d.lit(Vector3(desk.x - 1.4 + i % 6 * 0.56, 1.5 - i / 6 * 0.5, desk.y - 0.92), Vector3(0.1, 0.22, 0.04), Color("ffd060"), 0.9)


static func _door(parent: Node3D, d: Detail, at: Vector3, number: String, side: bool) -> void:
	for k: float in [-0.95, 0.95]:
		d.box(at + (Vector3(0, 0.95, k) if side else Vector3(k, 0.95, 0)), Vector3(0.16, 1.9, 0.16), CREAM)
	d.box(at + Vector3(0, 1.95, 0), Vector3(0.18, 0.2, 2.1) if side else Vector3(2.1, 0.2, 0.18), CREAM)
	d.lit(at + (Vector3(-0.1, 1.95, 1.5) if side else Vector3(1.5, 1.4, 0.1)), Vector3(0.14, 0.24, 0.14), Color("ffb870"), 1.7)
	Subway.words(parent, number, at + (Vector3(-0.12, 2.3, 0) if side else Vector3(0, 2.3, 0.12)), Vector3(0, -90 if side else 0, 0), Color("ffd8a0"), 0.012)


## Rows and rows of stalks, low enough on the screen to see who stands in them.
static func _corn(parent: Node3D, arena: Arena) -> void:
	var spots: Array[Transform3D] = []
	var colors: Array[Color] = []
	for r in arena.veils:
		for i in int(r.size.x / 0.42):
			for k in 2:
				var pick := absi(hash(r.position + Vector2(i, k * 5.0)))
				var at := r.position + Vector2(i * 0.42 + 0.2, 0.6 + k * 0.8 + pick % 10 * 0.02)
				spots.append(Transform3D(Basis(Vector3.UP, pick) * Basis(Vector3.RIGHT, (pick % 7 - 3) * 0.03) * Basis.from_scale(Vector3(0.2, 1.3 + pick % 5 * 0.08, 0.2)), Vector3(at.x, 0.68, at.y)))
				colors.append(Color("8a8a3a").lerp(Color("5a7a34"), pick % 10 / 10.0))
				for side: float in [-1.0, 1.0]:
					spots.append(Transform3D(Basis(Vector3.UP, pick * 0.7) * Basis(Vector3.BACK, side * 0.9) * Basis.from_scale(Vector3(0.12, 0.7, 0.05)), Vector3(at.x, 0.85, at.y)))
					colors.append(Color("7a8a3c").darkened(pick % 4 * 0.06))
				if pick % 3 == 0:
					spots.append(Transform3D(Basis.from_scale(Vector3(0.16, 0.34, 0.16)), Vector3(at.x + 0.06, 0.95, at.y + 0.08)))
					colors.append(Color("e0c050"))
	_many(parent, _cone(4), spots, colors, false)
	for r in arena.veils:
		RoomBuilder.box(parent, r.grow_individual(0, -0.3, 0, -0.3), 0.0, 0.05, Color("4a3a28"))


static func _barn(parent: Node3D, d: Detail, arena: Arena) -> void:
	var from := _tile(arena, 28, 22)
	var to := _tile(arena, 39, 30)
	var c := (from + to) / 2.0
	for x: float in [from.x, to.x]:  # red posts at the corners and a sign over the door
		for z: float in [from.y, to.y]:
			d.box(Vector3(x, 1.3, z), Vector3(0.5, 2.6, 0.5), Color("a03a30"))
	for i in 9:
		if i in [3, 4, 5]:
			continue
		d.box(Vector3(from.x + 0.8 + i * 2.6, 0.8, to.y + 1.04), Vector3(0.1, 1.4, 0.06), CREAM)
	for x: float in [-3.4, 3.4]:  # a beam over the doors, with the name on it
		d.box(Vector3(c.x + x, 1.6, to.y + 0.9), Vector3(0.36, 3.2, 0.36), Color("a03a30"))
	d.box(Vector3(c.x, 3.1, to.y + 0.9), Vector3(7.2, 0.7, 0.3), Color("a03a30"))
	Subway.words(parent, "MARSH & DAUGHTER", Vector3(c.x, 3.1, to.y + 1.07), Vector3.ZERO, CREAM, 0.0095)
	for m: Dictionary in arena.marks.turbine:  # the tower beside each brake
		var at: Vector2 = m.pos + Vector2(-1.7, -1.7)
		d.rod(Vector3(at.x, 4.2, at.y), 0.26, 8.4, Color("d8dce0"))
		d.rod(Vector3(at.x, 0.2, at.y), 0.9, 0.4, Color("8a8c88"))
		d.box(Vector3(at.x, 8.5, at.y + 0.2), Vector3(0.6, 0.6, 1.4), Color("c8ccd0"))
		d.box(Vector3(m.pos.x, 0.5, m.pos.y), Vector3(0.7, 1.0, 0.5), Color("3f4a52"))


static func _truck_stop(parent: Node3D, d: Detail, arena: Arena) -> void:
	for r in arena.trains:
		_truck(parent, d, r)
	var c := _tile(arena, 33, 25)  # the ring: tires all around, lights on strings above
	for i in 34:
		var a := i * TAU / 34.0
		var at := c + Vector2(cos(a) * 14.4, sin(a) * 10.4)
		if absf(sin(a)) > 0.93 or absf(cos(a)) > 0.93:
			continue
		for k in 1 + i % 3:
			d.rod(Vector3(at.x, 0.12 + k * 0.24, at.y), 0.44, 0.22, Color("17191d"))
	for i in 5:  # skid marks
		d.box(Vector3(c.x - 6.0 + i * 3.0, 0.014, c.y + (i % 3 - 1) * 3.0), Vector3(4.0, 0.01, 0.3), Color("22242a"), 0.5 * i)
	for k in 2:
		for i in 21:
			var t := i / 20.0
			var at := c + Vector2(lerpf(-14.0, 14.0, t), (k * 2 - 1) * 9.5)
			d.lit(Vector3(at.x, 3.4 - sin(t * PI) * 0.8, at.y), Vector3(0.18, 0.2, 0.18), [Color("ffb03a"), Color("ff5a3a"), Color("5ae0ff")][i % 3], 1.8)
		for x: float in [-14.0, 14.0]:
			d.box(Vector3(c.x + x, 1.75, c.y + (k * 2 - 1) * 9.5), Vector3(0.14, 3.5, 0.14), STEEL.darkened(0.4))
	for r: Array in [[7, 8, 1.0], [56, 8, 1.6], [7, 34, 1.0]]:
		var at := _tile(arena, r[0], r[1])
		for i in 6:
			d.box(Vector3(at.x + i * 0.5, 1.2 + i % 3 * 0.12, at.y - 1.7), Vector3(0.09, 0.5, 0.06), STEEL)
	for i in 6:  # pumps nobody filled again
		var at := _tile(arena, 28 + i * 2.2, 33)
		d.box(Vector3(at.x, 0.8, at.y), Vector3(0.7, 1.6, 0.5), Color("a83028") if i % 2 else CREAM)
		d.lit(Vector3(at.x, 1.3, at.y + 0.27), Vector3(0.44, 0.26, 0.03), Color("ffcf5a"), 0.9 if i % 3 else 0.15)


## A long trailer with its cab.
static func _truck(parent: Node3D, d: Detail, r: Rect2) -> void:
	var along := r.size.x > r.size.y
	var long := maxf(r.size.x, r.size.y)
	var pick := absi(hash(r.position))
	var paint := PAINTS[pick % PAINTS.size()]
	var c := r.get_center()
	var part := func(from: float, size: float, bottom: float, high: float, grow: float, color: Color) -> void:
		var at := r.position + (Vector2(from, 0) if along else Vector2(0, from))
		RoomBuilder.box(parent, Rect2(at, Vector2(size, r.size.y) if along else Vector2(r.size.x, size)).grow_individual(0, -grow, 0, -grow) if along else Rect2(at, Vector2(r.size.x, size)).grow_individual(-grow, 0, -grow, 0), bottom, high, color)
	part.call(0.2, long * 0.7, 0.75, 1.75, 0.6, CREAM.darkened(0.15))
	part.call(0.2, long * 0.7, 1.4, 0.4, 0.56, paint)
	part.call(long * 0.74, long * 0.22, 0.45, 1.6, 0.8, paint)
	part.call(long * 0.78, long * 0.14, 1.4, 0.55, 0.76, Color("20282e"))
	for i in 5:
		var k := long * (0.08 + i * 0.21) - long / 2.0
		for side: float in [-1.0, 1.0]:
			var z := side * (minf(r.size.x, r.size.y) / 2.0 - 0.75)
			d.rod(Vector3(c.x + (k if along else z), 0.45, c.y + (z if along else k)), 0.45, 0.4, Color("14161a"), "z" if along else "x")


static func _dam(parent: Node3D, d: Detail, arena: Arena) -> void:
	for r in arena.pits:
		Surface.box(parent, r, -0.02, 0.05, "water", Color("0f2638"), 1.0, 0.0, 0.0)
	var from := _tile(arena, 3, 11)
	for i in 70:  # a railing along the water
		var x := from.x + i * 2.0
		d.box(Vector3(x, 0.55, from.y - 0.9), Vector3(0.08, 1.1, 0.08), STEEL)
		d.box(Vector3(x + 1.0, 1.05, from.y - 0.9), Vector3(2.0, 0.07, 0.07), STEEL.lightened(0.1))
		d.box(Vector3(x + 1.0, 0.6, from.y - 0.9), Vector3(2.0, 0.05, 0.05), STEEL)
	for m: Dictionary in arena.marks.flood:
		d.rod(Vector3(m.pos.x, 0.15, m.pos.y), 0.7, 0.3, Color("5a6068"))
		d.rod(Vector3(m.pos.x, 1.6, m.pos.y), 0.1, 3.0, STEEL)
	for m: Dictionary in arena.marks.wheel:
		d.box(Vector3(m.pos.x, 0.45, m.pos.y - 0.1), Vector3(0.9, 0.9, 0.6), Color("3f4a52"))
		d.box(Vector3(m.pos.x, 0.95, m.pos.y - 0.1), Vector3(1.0, 0.1, 0.7), Color("e0a020"))
	var deck := _tile(arena, 37, 21)
	Subway.words(parent, "HARROW HYDRO", Vector3(deck.x, 0.05, _tile(arena, 0, 35).y), Vector3(-90, 0, 0), Color("c8d0d8", 0.5), 0.03)


# --- What changes -----------------------------------------------------------------

func _build() -> void:
	match look_of(_arena):
		"road":
			var highway := _curve(_arena, HIGHWAY, BEND)
			_light_lines(highway)
			_line_lamps(_arena.data.safe_tiles[0], -1, highway)
			for spot: Array in [[20.5, 36, 1], [25, 36, 1], [47, 20, 1], [51, 20, 1], [70, 46, -1], [73.5, 46, -1], [91, 19, 1], [95, 19, 1], [114, 19, 1]]:  # the camps
				_post(Vector2(spot[0], spot[1]) * Arena.CELL - Vector2(_arena.half, _arena.half), Vector2(0, spot[2]), -1)
			for i in _arena.data.stretches.size():
				for t: Array in _arena.data.stretches[i].tiles:
					_line_lamps(t, i, highway)
			for m: Dictionary in _arena.marks.fire:
				_fire(m.pos)
			_things.mail = _arena.marks.mail.map(func(m: Dictionary) -> Node3D: return _mailbox(m.pos, m.index))
			_things.straw = _arena.marks.straw.map(func(m: Dictionary) -> Node3D: return _scarecrow(m.pos, m.index))
			_things.urn = _arena.marks.urn.map(func(m: Dictionary) -> Node3D: return _urn(m.pos))
			_shadow = _moth_shadow()
		"drivein":
			_things.reel = _arena.marks.reel.map(func(m: Dictionary) -> Node3D: return _reel(m.pos))
			_projector()
		"motel":
			_things.bed = _arena.marks.bed.map(func(m: Dictionary) -> Node3D: return _pointer(m.pos))
			_things.board = _arena.marks.board.map(func(m: Dictionary) -> Node3D: return _pointer(m.pos))
			_desk(_arena.marks.desk[0].pos)
		"farm":
			for m: Dictionary in _arena.marks.turbine:
				_rotor(m.pos + Vector2(-1.7, -1.7))
			_things.turbine = _arena.marks.turbine.map(func(m: Dictionary) -> Node3D: return _pointer(m.pos))
		"mile19":
			_things.globe = _arena.marks.globe.map(func(m: Dictionary) -> Node3D: return _globe(m.pos))
		"dam":
			for m: Dictionary in _arena.marks.wheel:
				_wheel(m.pos)
			_things.wheel = _arena.marks.wheel.map(func(m: Dictionary) -> Node3D: return _pointer(m.pos))
			for m: Dictionary in _arena.marks.flood:
				var light := OmniLight3D.new()
				light.position = Vector3(m.pos.x, 3.2, m.pos.y)
				light.light_color = Color("fff0c8")
				light.omni_range = 13.0
				light.light_energy = 0.0
				add_child(light)
				_floods.append(light)
				var head := RoomBuilder.box(self, Rect2(m.pos - Vector2(0.55, 0.3), Vector2(1.1, 0.6)), 3.0, 0.5, Color("e8e4d0"))
				RoomBuilder._glow(head, Color("fff0c8"), 0.0)
				light.set_meta("head", head.material_override)


## Posts along one side of a stretch.
func _line_lamps(t: Array, stretch: int, highway: Array[Dictionary]) -> void:
	var r := _world(_arena, t)
	var wide := r.size.x > r.size.y
	var long := maxf(r.size.x, r.size.y)
	var count := maxi(1, roundi(long / 9.0))
	for i in count:
		var along := (i + 0.5) * long / count
		var at := r.position + (Vector2(along, 0.0) if wide else Vector2(0.0, along))
		# Never on the asphalt, such as in a bend or where the lane comes in.
		for k in 12:
			var tried := at + (Vector2(1, 0) if wide else Vector2(0, 1)) * ceilf(k / 2.0) * (1.0 if k % 2 else -1.0)
			var lane := absf(tried.x - (LANE[0].x * Arena.CELL - _arena.half)) if wide and _at_mouth(_arena, tried, 9.0) else INF
			if lane > LANE_HALF + FLARE and highway.all(func(h: Dictionary) -> bool: return h.p.distance_to(tried) > HALF - 0.05):
				at = tried
				break
		_post(at, Vector2(0, 1) if wide else Vector2(1, 0), stretch, i)


## One lamp: a post beside the road with an arm that reaches over it.
func _post(at: Vector2, over: Vector2, stretch: int, along := 0) -> void:
	var reach := Vector3(over.x, 0, over.y) * 0.7
	var post := Detail.new()
	post.rod(Vector3(at.x, 1.7, at.y), 0.07, 3.4, Color("3a424a"))
	post.rod(Vector3(at.x, 0.15, at.y), 0.17, 0.3, Color("2a3036"))
	post.box(Vector3(at.x, 3.4, at.y) + reach * 0.5, Vector3(0.08, 0.08, 0.8) if over.x == 0.0 else Vector3(0.8, 0.08, 0.08), Color("3a424a"))
	post.build(self, true)
	var bulb := RoomBuilder.box(self, Rect2(at + over * 0.7 - Vector2(0.2, 0.2), Vector2(0.4, 0.4)), 3.05, 0.32, Color("3a3830"))
	RoomBuilder._glow(bulb, WARM, 0.0)
	var light := OmniLight3D.new()
	light.position = Vector3(at.x, 3.0, at.y) + reach * 1.6
	light.light_color = WARM
	light.omni_range = 9.5
	light.light_energy = 0.0
	add_child(light)
	_lamps.append({"stretch": stretch, "light": light, "bulb": bulb.material_override, "on_at": 0.0, "clicked": true, "along": along})


## Which stretch lights this spot: -1 for what always burns, -2 for none.
func _stretch_at(p: Vector2) -> int:
	if _arena.data.safe_tiles.any(func(t: Array) -> bool: return _world(_arena, t).has_point(p)):
		return -1
	for i in _arena.data.stretches.size():
		if _arena.data.stretches[i].tiles.any(func(t: Array) -> bool: return _world(_arena, t).has_point(p)):
			return i
	return -2


## A bright line shows how far the light reaches. It follows the bends, and leaves the camps open.
func _light_lines(highway: Array[Dictionary]) -> void:
	var lane := _curve(_arena, LANE, BEND)
	var last: int = _arena.data.stretches.size() - 1  # the lane to the drive-in
	var in_camp := func(p: Vector2) -> bool: return _arena.data.safe_tiles.slice(1).any(func(t: Array) -> bool: return _world(_arena, t).has_point(p))
	for stretch in range(-1, _arena.data.stretches.size()):
		var st := _strips()
		for side: float in [-1.0, 1.0]:
			_strip(st, highway, side * (HALF - 0.1), side * HALF, 0.034, func(p: Vector2, n: Vector2, _s: float) -> bool:
				return _stretch_at(p) == stretch and not in_camp.call(p + n * side * (HALF + 0.6)) and not _at_mouth(_arena, p + n * side * HALF, LANE_HALF + FLARE))
			if stretch == last:
				var ends := HIGHWAY[0].y * Arena.CELL - _arena.half - HALF - FLARE
				_strip(st, lane, side * (LANE_HALF - 0.1), side * LANE_HALF, 0.034, func(p: Vector2, n: Vector2, _s: float) -> bool: return p.y < ends and not in_camp.call(p + n * side * (LANE_HALF + 0.6)))
				var outer := _flare(_arena, side)
				var inner := _flare(_arena, side, -0.1)
				for i in range(2, outer.size()):
					if not in_camp.call(outer[i]):
						_flat(st, outer[i - 1], outer[i], inner[i], 0.034)
						_flat(st, outer[i - 1], inner[i], inner[i - 1], 0.034)
		_add_line(st, stretch, -2)
	# Until the lane is lit, the light ends at its mouth.
	var shut := _strips()
	for side: float in [-1.0, 1.0]:
		_strip(shut, highway, side * (HALF - 0.1), side * HALF, 0.034, func(p: Vector2, n: Vector2, _s: float) -> bool:
			return _stretch_at(p) == 0 and not in_camp.call(p + n * side * (HALF + 0.6)) and _at_mouth(_arena, p + n * side * HALF, LANE_HALF + FLARE))
	_add_line(shut, 0, last)


func _add_line(st: SurfaceTool, stretch: int, until: int) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("8a6a30")
	RoomBuilder._glow_material(mat, WARM, 0.55)
	var node := _lay(self, st, mat)
	node.visible = false
	_edges["%d %d" % [stretch, until]] = {"stretch": stretch, "until": until, "node": node, "on_at": 0.0}

func _fire(at: Vector2) -> void:
	for i in 5:
		var f := RoomBuilder.box(self, Rect2(at + Vector2.from_angle(i * 1.3) * 0.17 - Vector2(0.09, 0.09), Vector2(0.18, 0.18)), 0.16, 0.5 + i % 3 * 0.14, Color("ff8a30"))
		RoomBuilder._glow(f, Color("ff9a3a") if i % 2 else Color("ffd060"), 3.2)
		f.rotation = Vector3(0.12 * (i - 2), i * 0.8, 0.1)
		_spin.append(f)
	var light := OmniLight3D.new()
	light.position = Vector3(at.x, 1.4, at.y)
	light.light_color = Color("ff9a4a")
	light.omni_range = 11.0
	light.light_energy = 2.6
	add_child(light)
	_fires.append(light)


## A small arrow of light that bobs over something you can use.
func _pointer(at: Vector2) -> Node3D:
	var node := Node3D.new()
	node.position = Vector3(at.x, 0, at.y)
	add_child(node)
	var tip := MeshInstance3D.new()
	tip.mesh = _cone(4)
	tip.scale = Vector3(0.44, 0.5, 0.44)
	tip.rotation_degrees.x = 180
	tip.position.y = 1.9
	var mat := StandardMaterial3D.new()
	mat.albedo_color = WARM
	tip.material_override = mat
	RoomBuilder._glow(tip, WARM, 2.0)
	node.add_child(tip)
	return node


func _on_top(node: Node3D, d: Detail) -> Node3D:
	d.build(node, true)
	return node


func _mailbox(at: Vector2, n: int) -> Node3D:
	var node := _pointer(at)
	node.get_child(0).position.y = 2.1
	var d := Detail.new()
	d.box(Vector3(0, 0.5, 0), Vector3(0.12, 1.0, 0.12), WOOD)
	d.box(Vector3(0, 1.15, 0), Vector3(0.42, 0.36, 0.7), PAINTS[n % PAINTS.size()].lightened(0.15))
	d.rod(Vector3(0, 1.33, 0), 0.21, 0.7, PAINTS[n % PAINTS.size()].lightened(0.15), "z")
	d.box(Vector3(0.24, 1.4, 0.1), Vector3(0.03, 0.34, 0.12), Color("e03a30"))
	return _on_top(node, d)


func _scarecrow(at: Vector2, n: int) -> Node3D:
	var node := _pointer(at)
	node.get_child(0).position.y = 2.6
	var d := Detail.new()
	d.box(Vector3(0, 0.95, 0), Vector3(0.1, 1.9, 0.1), WOOD)
	d.box(Vector3(0, 1.4, 0), Vector3(1.6, 0.1, 0.1), WOOD)
	d.box(Vector3(0, 1.15, 0), Vector3(0.56, 0.75, 0.3), PAINTS[(n * 2 + 1) % PAINTS.size()])
	for x: float in [-0.5, 0.5]:
		d.box(Vector3(x, 1.38, 0), Vector3(0.6, 0.2, 0.22), PAINTS[(n * 2 + 1) % PAINTS.size()].darkened(0.1))
	d.box(Vector3(0, 1.8, 0), Vector3(0.34, 0.36, 0.32), Color("c8a868"))
	d.rod(Vector3(0, 1.98, 0), 0.4, 0.05, Color("6a5030"))
	d.rod(Vector3(0, 2.12, 0), 0.2, 0.26, Color("6a5030"))
	for x: float in [-0.08, 0.08]:
		if n in [1, 3]:
			d.lit(Vector3(x, 1.82, 0.17), Vector3(0.05, 0.05, 0.02), Color("ff4a30"), 1.6)
		else:
			d.box(Vector3(x, 1.82, 0.17), Vector3(0.05, 0.05, 0.02), DARK)
	node.rotation.y = 0.6
	return _on_top(node, d)


func _urn(at: Vector2) -> Node3D:
	var node := _pointer(at)
	var d := Detail.new()
	d.rod(Vector3(0, 0.45, 0), 0.26, 0.7, Color("b8c0c4"))
	d.rod(Vector3(0, 0.84, 0), 0.2, 0.1, Color("8a9298"))
	d.rod(Vector3(0, 0.1, 0), 0.3, 0.1, DARK)
	d.box(Vector3(0, 0.3, 0.3), Vector3(0.08, 0.1, 0.14), Color("c8322c"))
	return _on_top(node, d)


func _reel(at: Vector2) -> Node3D:
	var node := _pointer(at)
	var d := Detail.new()
	d.box(Vector3(0, 0.3, 0), Vector3(0.9, 0.6, 0.7), Color("4a4458"))
	d.rod(Vector3(0, 0.67, 0), 0.4, 0.12, STEEL)
	d.rod(Vector3(0, 0.7, 0), 0.28, 0.12, Color("3a2c28"))
	d.lit(Vector3(0, 0.78, 0), Vector3(0.14, 0.04, 0.14), WARM, 1.6)
	return _on_top(node, d)


func _globe(at: Vector2) -> Node3D:
	var node := _pointer(at)
	var ball := SphereMesh.new()
	ball.radius = 0.36
	ball.height = 0.72
	var m := Scenery._mesh(node, ball, Vector3(0, 0.95, 0), Color("fff4d0"))
	RoomBuilder._glow(m, WARM, 1.8)
	var d := Detail.new()
	d.box(Vector3(0, 0.28, 0), Vector3(0.8, 0.56, 0.8), WOOD)
	var light := OmniLight3D.new()
	light.position.y = 1.2
	light.light_color = WARM
	light.omni_range = 6.0
	light.light_energy = 1.6
	node.add_child(light)
	return _on_top(node, d)


func _desk(at: Vector2) -> void:
	var d := Detail.new()
	d.box(Vector3(at.x, 0.42, at.y - 0.9), Vector3(1.8, 0.84, 0.7), Color("7a4a3a"))
	d.box(Vector3(at.x - 0.3, 0.88, at.y - 0.9), Vector3(0.7, 0.05, 0.5), Color("f4f0e0"))
	d.rod(Vector3(at.x + 0.55, 0.9, at.y - 0.8), 0.1, 0.08, Color("ffd060"))
	d.lit(Vector3(at.x + 0.6, 1.2, at.y - 1.1), Vector3(0.3, 0.2, 0.3), Color("7dff9a"), 1.2)
	d.build(self, true)


func _wheel(at: Vector2) -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.38
	torus.outer_radius = 0.5
	var node := Node3D.new()
	node.position = Vector3(at.x, 1.25, at.y)
	node.rotation_degrees.x = 25
	add_child(node)
	Scenery._mesh(node, torus, Vector3.ZERO, Color("d0452c"))
	for i in 3:
		var bar := RoomBuilder.box(node, Rect2(-0.42, -0.04, 0.84, 0.08), -0.03, 0.06, Color("d0452c"))
		bar.rotation.y = i * PI / 3.0
	_spin.append(node)


func _rotor(at: Vector2) -> void:
	var node := Node3D.new()
	node.position = Vector3(at.x, 8.5, at.y + 1.0)
	add_child(node)
	RoomBuilder.box(node, Rect2(-0.25, -0.2, 0.5, 0.5), -0.25, 0.5, Color("e8ecf0"))
	for i in 3:
		var arm := Node3D.new()
		arm.rotation.z = i * TAU / 3.0
		node.add_child(arm)
		RoomBuilder.box(arm, Rect2(-0.16, 0.0, 0.32, 0.08), 0.2, 3.6, Color("e8ecf0"))
		RoomBuilder.box(arm, Rect2(-0.17, -0.01, 0.34, 0.1), 3.2, 0.3, Color("d0452c"))
	_spin.append(node)


## The screen, its flicker on the lot, and the beam from the booth.
func _projector() -> void:
	var at := _tile(_arena, 31, 4)
	var sheet := RoomBuilder.box(self, Rect2(at.x - 27.5, at.y - 1.2, 55.0, 0.1), 1.4, 7.6, Color("76728a"))
	_screen = sheet.material_override
	RoomBuilder._glow_material(_screen, Color("6a70a0"), 0.4)
	_shine = OmniLight3D.new()
	_shine.position = Vector3(at.x, 4.0, at.y + 5.0)
	_shine.light_color = Color("b8c0ff")
	_shine.omni_range = 26.0
	_shine.light_energy = 1.0
	add_child(_shine)
	var spot: Vector2 = _arena.marks.projector[0].pos
	var d := Detail.new()
	d.box(Vector3(spot.x, 0.5, spot.y - 0.9), Vector3(0.8, 1.0, 0.8), Color("3a3444"))
	d.box(Vector3(spot.x, 1.25, spot.y - 0.9), Vector3(0.6, 0.5, 1.1), Color("5a5468"))
	d.rod(Vector3(spot.x, 1.25, spot.y - 1.6), 0.16, 0.5, STEEL, "z")
	for z: float in [-0.35, 0.35]:
		d.rod(Vector3(spot.x + 0.36, 1.75, spot.y - 0.9 + z), 0.3, 0.08, STEEL.darkened(0.2), "x")
	d.build(self, true)
	_things.projector = [_pointer(spot)]


## Two paper wings, seen only as a shadow on the ground.
func _moth_shadow() -> Node3D:
	var node := Node3D.new()
	node.visible = false
	add_child(node)
	for side: float in [-1.0, 1.0]:
		for part: Array in [[2.6, 1.0, 4.6, 3.6, 0.35], [1.8, 3.0, 2.8, 3.0, -0.4]]:
			var m := MeshInstance3D.new()
			var disc := CylinderMesh.new()
			disc.top_radius = 0.5
			disc.bottom_radius = 0.5
			disc.height = 0.01
			m.mesh = disc
			m.scale = Vector3(part[2], 1, part[3])
			m.position = Vector3(side * part[0], 0.06, part[1])
			m.rotation.y = side * part[4]
			m.material_override = ErrandView._flat(Color(0, 0, 0.02, 0.34))
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(m)
	return node


## A stretch comes on one lamp after another, starting at the end you know.
func light_up(stretch: int) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var n := 0
	for lamp in _lamps:
		if lamp.stretch == stretch:
			lamp.on_at = now + 0.4 + n * 0.45
			lamp.clicked = false
			n += 1
	for e: Dictionary in _edges.values():
		if e.stretch == stretch:
			e.on_at = now + 0.4


func _process(delta: float) -> void:
	if main == null or main.sim.arena != _arena:
		return
	var now := Time.get_ticks_msec() / 1000.0
	var place := main.sim.place
	for i in _fires.size():
		_fires[i].light_energy = 2.5 + sin(now * 9.0 + i) * 0.3 + sin(now * 23.0 + i * 2.0) * 0.2
	match look_of(_arena):
		"road":
			_show_road(now, delta, place)
		"farm":
			for i in _spin.size():
				if Chores.is_done(main.sim) or i in place.get("did", []):
					_spin[i].rotation.z += delta * 2.4
		"dam":
			for i in _spin.size():
				if Chores.is_done(main.sim) or i in place.get("did", []):
					_spin[i].rotation.y = lerpf(_spin[i].rotation.y, 9.0, delta)
			_show_floods(now)
		"drivein":
			var on := Chores.is_done(main.sim) and Gates.guard(main.sim) != null
			var flick := 0.8 + 0.2 * sin(now * 31.0) * sin(now * 7.3)
			_screen.emission = Color("e8e4ff") if on else Color("6a70a0")
			_screen.emission_energy_multiplier = 1.0 * flick if on else 0.35 + 0.05 * sin(now * 3.0)
			_shine.light_energy = 3.0 * flick if on else 1.0
	if place.has("step"):
		for kind: String in _things:
			var due: bool = not Chores.is_done(main.sim) and Chores.steps(main.sim)[place.step].mark == kind
			for i: int in _things[kind].size():
				var node: Node3D = _things[kind][i]
				var left: bool = due and not i in place.did
				if kind in ["reel", "globe"]:
					node.visible = left
				(node.get_child(0) as Node3D).visible = left
				(node.get_child(0) as Node3D).position.y = 1.9 + sin(now * 3.0 + i) * 0.12


func _show_road(now: float, delta: float, place: Dictionary) -> void:
	for lamp in _lamps:
		var on: bool = lamp.stretch < 0 or lamp.stretch in place.get("lamps_on", [])
		var lit := on and now >= float(lamp.on_at)
		if lit and not lamp.clicked:
			lamp.clicked = true
			main.sounds.play("switch")
		var since := now - float(lamp.on_at)
		var power := 0.0 if not lit else 1.0 if since > 0.7 or lamp.on_at == 0.0 else (1.0 if fmod(since, 0.16) < 0.09 else 0.25)
		(lamp.light as OmniLight3D).visible = lit
		(lamp.light as OmniLight3D).light_energy = 2.3 * power
		(lamp.bulb as StandardMaterial3D).emission_energy_multiplier = 3.4 * power
	for e: Dictionary in _edges.values():
		(e.node as Node3D).visible = (e.stretch < 0 or (e.stretch in place.get("lamps_on", []) and now >= float(e.on_at))) and not e.until in place.get("lamps_on", [])
	var p := main.player()
	for kind: String in ["mail", "straw", "urn"]:
		var wanted := Quests.wants(p, _arena.map_id, kind)
		for i: int in _things[kind].size():
			var node: Node3D = _things[kind][i]
			var had := p.opened.has(_arena.marks[kind][i].key)
			(node.get_child(0) as Node3D).visible = wanted and not had
			(node.get_child(0) as Node3D).position.y += sin(now * 3.0 + i) * 0.12 * delta
			node.visible = not had or kind == "mail"
	# Until somebody has dealt with it, something big flies over now and then.
	var turn := fmod(now, 75.0)
	_shadow.visible = turn < 7.0 and not p.quests_done.has("all_at_once") and p.quests_done.has("feature")
	if _shadow.visible:
		var way := Vector3(0.8, 0, -0.6)
		_shadow.position = Vector3(p.pos.x, 0, p.pos.y) + way * (turn - 3.5) * 13.0
		_shadow.rotation.y = atan2(-way.x, -way.z)
		_shadow.scale.x = 0.8 + 0.25 * sin(now * 7.0)


## All floodlights burn once the water runs. The one the Moth drinks from goes dim.
func _show_floods(now: float) -> void:
	var boss := Gates.guard(main.sim)
	var on := Chores.is_done(main.sim)
	for i in _floods.size():
		var eaten := boss != null and boss.habit == "rest" and boss.pos.distance_to(_arena.marks.flood[i].pos) < 3.0
		var power := 0.0 if not on else 0.25 + 0.2 * sin(now * 20.0) if eaten else 1.0
		_floods[i].light_energy = lerpf(_floods[i].light_energy, 3.4 * power, 0.2)
		_floods[i].visible = _floods[i].light_energy > 0.02
		(_floods[i].get_meta("head") as StandardMaterial3D).emission_energy_multiplier = _floods[i].light_energy