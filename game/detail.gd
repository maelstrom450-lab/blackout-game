class_name Detail
extends RefCounted
## Small things that make a place look lived in: trims on every wall, machinery on top of them, clutter at their feet, and proper crates.
## Hundreds of parts end up in a few meshes, so they cost next to nothing to draw. Nothing here blocks or changes play.

const STYLES := {
	"street": ["town", "mall", "blocks", "canal", "burnt", "yard", "tickets", "gym", "depot", "butcher", "drivein", "motel", "mile19"],
	"works": ["pipes", "foundry", "reactor", "substation", "docks", "bottom", "shaft", "academy", "exchange", "dam", "live", "army", "noon", "shift", "waterline", "pressure"],
	"clean": ["cleanroom", "showroom", "payroll", "spire", "vault", "archive", "den", "coldracks", "glasscore", "crypt", "review", "quietcar", "minute"],
	"old": ["baths", "theatre", "threshold", "house", "glass", "hush", "claims"],
}
const ON_TOP := {"street": ["cooler", "cooler", "hatch", "cables", "mast", "tank"], "works": ["pipes", "pipes", "fan", "valve", "tank", "cables"], "clean": ["strip", "vent", "strip", "fan", "camera"], "old": ["stones", "candles", "ivy", "stones", "urn"]}
const AT_FOOT := {"street": ["bags", "bottles", "box", "cone", "bags", "crate", "pallet"], "works": ["barrel", "coil", "tools", "barrel", "crate", "pallet", "bucket"], "clean": ["bin", "plant", "case", "papers", "bucket"], "old": ["stones", "urn", "candles", "books", "ivy"]}
const ON_WALL := {"street": ["meter", "duct", "poster", "poster"], "works": ["meter", "duct", "gauge", "sign"], "clean": ["screen", "panel", "sign"], "old": ["sconce", "crack", "crack"]}
const NEON: Array[Color] = [Color("ff4fa0"), Color("3fe0ff"), Color("ffb03a"), Color("7dff8a")]

var _parts := {"box": [], "rod": [], "lit": []}


# --- Collecting parts -----------------------------------------------------------

## Up to 16 mm more, always the same for one color and size. Two parts that end in the same place would flicker.
static func hair(color: Color, size: Vector3) -> Vector3:
	return Vector3.ONE * 0.002 * (absi(hash("%s %s" % [color.to_html(false), size.snappedf(0.01)])) % 9)


func box(at: Vector3, size: Vector3, color: Color, turn := 0.0, tip := 0.0) -> Detail:
	_parts.box.append([Transform3D(Basis.from_euler(Vector3(tip, turn, 0)) * Basis.from_scale(size + hair(color, size)), at), color])
	return self


func lit(at: Vector3, size: Vector3, color: Color, power := 1.6, turn := 0.0) -> Detail:
	_parts.lit.append([Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(size + hair(color, size)), at), Color(color.r * power, color.g * power, color.b * power)])
	return self


## A round thing, standing up unless `lie` says along x or z.
func rod(at: Vector3, radius: float, long: float, color: Color, lie := "") -> Detail:
	var turn := Basis.IDENTITY if lie == "" else Basis(Vector3.BACK, PI / 2.0) if lie == "x" else Basis(Vector3.RIGHT, PI / 2.0)
	_parts.rod.append([Transform3D(turn * Basis.from_scale(Vector3(radius * 2.0, long, radius * 2.0)), at), color])
	return self


func build(parent: Node3D, shadows: bool) -> void:
	for kind: String in _parts:
		var list: Array = _parts[kind]
		if list.is_empty():
			continue
		var mesh: PrimitiveMesh
		if kind == "rod":
			var c := CylinderMesh.new()
			c.top_radius = 0.5
			c.bottom_radius = 0.5
			c.height = 1.0
			c.radial_segments = 12
			c.rings = 1
			mesh = c
		else:
			mesh = BoxMesh.new()
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = kind != "lit"
		mat.roughness = 0.62
		mat.metallic = 0.12
		if kind == "lit":
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mesh.material = mat
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_colors = true
		many.mesh = mesh
		many.instance_count = list.size()
		for i in list.size():
			many.set_instance_transform(i, list[i][0])
			many.set_instance_color(i, list[i][1])
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		if not shadows or kind == "lit":
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(node)


# --- A whole area ---------------------------------------------------------------

static func dress(parent: Node3D, arena: Arena) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if arena.data.has("half_size"):
		_pillars(parent, arena)
		return
	var look := str(arena.data.get("look", ""))
	if look in ["road", "farm"]:
		return  # banks of earth, not walls
	var style := "works"
	for s: String in STYLES:
		if look in STYLES[s]:
			style = s
	var wall := Color(str(arena.data.get("wall", "565d68")))
	var trims := Detail.new()
	var things := Detail.new()
	var heights := {}
	for r in arena.tall:
		if r in arena.trains or r in arena.buildings or arena.is_door(r):
			continue
		var h := 0.45 if RoomBuilder._hides_room(arena, r) else 1.5
		for y in int(r.size.y / Arena.CELL):
			for x in int(r.size.x / Arena.CELL):
				var spot := r.position + Vector2(x + 0.5, y + 0.5) * Arena.CELL
				heights[_tile(arena, spot)] = 0.45 if RoomBuilder.panes(arena).any(func(p: Rect2) -> bool: return p.has_point(spot)) else h
		if look != "town" and not RoomBuilder.panes(arena).any(func(p: Rect2) -> bool: return r.encloses(p)):
			var top := h + (0.1 if arena.data.get("surface", {}).has("cap") else 0.0)
			var own := Themes.wall_color(arena, r.get_center(), wall)
			things._panels(r, top, style, own)
			if h > 1.0:
				things._tops(r, top, style, own, Themes.kit(arena, r.get_center()))
	var busy: Array[Vector2] = [arena.spawn]
	for list: Array in [arena.exits, arena.landmarks, arena.gates, arena.switches, arena.npcs, arena.shutters, arena.relays]:
		for entry: Dictionary in list:
			busy.append(entry.pos)
	for list: Array in arena.marks.values():
		for entry: Dictionary in list:
			busy.append(entry.pos)
	var usual := wall
	for cell: Vector2i in heights:
		var h: float = heights[cell]
		var at := _middle(arena, cell)
		wall = Themes.wall_color(arena, at, usual)
		for way: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]:
			var next := cell + way
			if heights.has(next) and heights[next] >= h:
				continue
			var here := _middle(arena, next)
			if absf(here.x) > arena.half or absf(here.y) > arena.half:
				continue
			var along := way.x == 0
			var edge := at + Vector2(way) * 1.0
			# A lip round every wall top. Where people walk below it, also a skirting board.
			trims.box(Vector3(edge.x - way.x * 0.05, h + 0.03, edge.y - way.y * 0.05), Vector3(2.02, 0.1, 0.16) if along else Vector3(0.16, 0.1, 2.02), wall.lightened(0.28))
			if way.x + way.y < 0 or h < 1.0 or not arena.is_open(arena.cell(here)):
				continue
			trims.box(Vector3(edge.x + way.x * 0.03, 0.08, edge.y + way.y * 0.03), Vector3(2.0, 0.16, 0.08) if along else Vector3(0.08, 0.16, 2.0), wall.darkened(0.5))
			trims.box(Vector3(edge.x + way.x * 0.015, h - 0.2, edge.y + way.y * 0.015), Vector3(2.0, 0.05, 0.05) if along else Vector3(0.05, 0.05, 2.0), wall.darkened(0.35))
			var pick := absi(hash(next * 7 + way))
			if pick % 5 == 0 and look != "town":  # a pilaster
				things.box(Vector3(edge.x + way.x * 0.05, h * 0.5, edge.y + way.y * 0.05), Vector3(0.26, h, 0.14) if along else Vector3(0.14, h, 0.26), wall.lightened(0.1))
			if look == "town" or busy.any(func(p: Vector2) -> bool: return p.distance_to(here) < 2.6) or arena.water.any(func(r: Rect2) -> bool: return r.has_point(here)) or arena.pits.any(func(r: Rect2) -> bool: return r.has_point(here)):
				continue
			var spot := edge + Vector2(way) * 0.42 + (Vector2(1, 0) if along else Vector2(0, 1)) * (float(pick / 11 % 9) - 4.0) * 0.12
			var kit := Themes.kit(arena, here)
			var foot: Array = kit.get("foot", AT_FOOT[style])
			var hung: Array = kit.get("wall", ON_WALL[style])
			if pick / 5 % 4 == 0:
				things._thing(foot[pick / 23 % foot.size()], Vector3(spot.x, 0, spot.y), pick, wall)
			elif not WallPieces.PLACES.has(look) and (pick / 5 % 4 == 1 or kit.has("often") and pick / 5 % 4 == 2):  # some places have pieces of their own
				things._hang(hung[pick / 23 % hung.size()], edge + Vector2(way) * 0.03, along, pick, wall)
	trims.build(parent, false)
	things.build(parent, true)


## The open arenas have only square pillars: posts at the corners, a painted foot, and something running on top.
static func _pillars(parent: Node3D, arena: Arena) -> void:
	var d := Detail.new()
	var wall := Color(str(arena.data.get("wall", "565d68")))
	var paint := Color("c79a34") if arena.data.get("look", "") == "training" else Color("a8623a")
	for r in arena.tall:
		var m := r.get_center()
		var pick := absi(hash(m))
		for x: float in [-1.0, 1.0]:
			for y: float in [-1.0, 1.0]:
				d.box(Vector3(m.x + x * (r.size.x / 2.0 - 0.06), 1.2, m.y + y * (r.size.y / 2.0 - 0.06)), Vector3(0.26, 2.42, 0.26), wall.lightened(0.12))
		for side: float in [-1.0, 1.0]:
			for wide: bool in [true, false]:
				var long := r.size.x if wide else r.size.y
				var out := side * ((r.size.y if wide else r.size.x) / 2.0 + 0.02)
				var put := func(k: float, up: float, tall: float, length: float, deep: float, color: Color) -> void:
					d.box(Vector3(m.x + (k if wide else out), up, m.y + (out if wide else k)), Vector3(length, tall, deep) if wide else Vector3(deep, tall, length), color)
				put.call(0.0, 0.2, 0.4, long - 0.2, 0.08, Color("1d2026"))
				for i in int(long / 0.5):
					put.call((i + 0.5) * 0.5 - long / 2.0, 0.2, 0.3, 0.2, 0.1, paint)
				put.call(0.0, 2.44, 0.12, long + 0.1, 0.2, wall.lightened(0.28))
				put.call(0.0, 1.3, 0.05, long - 0.3, 0.06, wall.darkened(0.45))
		if minf(r.size.x, r.size.y) >= 2.0:
			d._top(["cooler", "fan", "hatch"][pick % 3], Vector3(m.x, 2.4, m.y), true, pick, wall)
	d.build(parent, true)


## Tiles count from the corner of the map, which is not on a whole tile when the map is an odd number of tiles wide.
static func _tile(arena: Arena, at: Vector2) -> Vector2i:
	return Vector2i(((at + Vector2.ONE * arena.half) / Arena.CELL).floor())


static func _middle(arena: Arena, tile: Vector2i) -> Vector2:
	return (Vector2(tile) + Vector2(0.5, 0.5)) * Arena.CELL - Vector2.ONE * arena.half


## Wall tops in sections: sunken plates between ribs, or worn slabs in the old places.
func _panels(r: Rect2, h: float, style: String, wall: Color) -> void:
	var along := r.size.x >= r.size.y
	var long := maxf(r.size.x, r.size.y)
	var wide := minf(r.size.x, r.size.y)
	var middle := r.get_center()
	var step := 2.0 if style == "old" else 4.0
	var count := maxi(1, int(long / step))
	step = long / count
	var put := func(k: float, side: float, size: Vector3, up: float, color: Color) -> void:
		box(Vector3(middle.x + (k if along else side), h + up, middle.y + (side if along else k)), size if along else Vector3(size.z, size.y, size.x), color)
	for i in count:
		var k := (i + 0.5) * step - long / 2.0
		var pick := absi(hash(middle + Vector2(k, i)))
		if style == "old":
			for half: float in [-1.0, 1.0]:
				put.call(k + half * 0.02, half * wide * 0.225, Vector3(step - 0.12, 0.05, wide * 0.42), 0.012 + pick % 3 * 0.008, wall.lightened(0.02 + (pick / 3 + int(half) + 1) % 4 * 0.05))
			if pick % 6 == 0:  # moss in a joint
				put.call(k - step * 0.4, wide * 0.15, Vector3(0.5, 0.03, 0.34), 0.05, Color("3f6a48").lerp(wall, 0.35))
		else:
			put.call(k, 0.0, Vector3(step - 0.7, 0.02, wide - 0.75), 0.006, wall.darkened(0.16))
			if i > 0:
				put.call(k - step / 2.0, 0.0, Vector3(0.12, 0.06, wide - 0.2), 0.02, wall.lightened(0.18))


## What stands on a wall: one thing every few meters, down its middle.
func _tops(r: Rect2, h: float, style: String, wall: Color, kit := {}) -> void:
	var choices: Array = kit.get("top", ON_TOP[style])
	var along := r.size.x >= r.size.y
	var long := maxf(r.size.x, r.size.y)
	var wide := minf(r.size.x, r.size.y)
	var middle := r.get_center()
	for i in int(long / 4.0):
		var k := (i + 0.5) * 4.0 - long / 2.0
		var at := middle + (Vector2(k, 0) if along else Vector2(0, k))
		var pick := absi(hash(at))
		if pick % 5 == 0:
			continue
		if wide > 3.0:
			at += (Vector2(0, 1) if along else Vector2(1, 0)) * (float(pick % 7) / 6.0 - 0.5) * (wide - 2.0)
		_top(choices[pick / 7 % choices.size()], Vector3(at.x, h, at.y), along, pick, wall)
	if style in ["works", "street"] and long > 7.0:  # a line that runs the whole length
		var side := 0.62 if absi(hash(middle)) % 2 else -0.62
		var from := Vector3(middle.x + (0.0 if along else side), h + 0.12, middle.y + (side if along else 0.0))
		rod(from, 0.055, long - 1.0, Color(str(kit.line)) if kit.has("line") else Color("a8623a") if style == "works" else Color("2a2d34"), "x" if along else "z")
		for i in int(long / 2.0):
			var k := (i + 0.5) * 2.0 - long / 2.0
			box(from + (Vector3(k, -0.05, 0) if along else Vector3(0, -0.05, k)), Vector3(0.08, 0.16, 0.18) if along else Vector3(0.18, 0.16, 0.08), wall.darkened(0.45))


func _top(what: String, at: Vector3, along: bool, pick: int, wall: Color) -> void:
	var steel := Color("7d8894")
	var dark := Color("23272e")
	var ax := Vector3.RIGHT if along else Vector3.BACK
	match what:
		"cooler":  # an air conditioner with its fan
			box(at + Vector3(0, 0.26, 0), Vector3(1.0, 0.52, 0.86), steel.lerp(wall, 0.35))
			box(at + Vector3(0, 0.03, 0), Vector3(1.12, 0.06, 0.98), dark)
			rod(at + Vector3(0, 0.53, 0), 0.34, 0.04, dark)
			for i in 2:
				box(at + Vector3(0, 0.56, 0), Vector3(0.6, 0.02, 0.09), steel, i * PI / 2.0 + pick)
			for i in 4:
				box(at + Vector3(0, 0.12 + i * 0.1, 0.435), Vector3(0.8, 0.03, 0.02), dark)
		"fan":
			rod(at + Vector3(0, 0.12, 0), 0.52, 0.24, steel.darkened(0.25))
			rod(at + Vector3(0, 0.245, 0), 0.43, 0.02, dark)
			for i in 3:
				box(at + Vector3(0, 0.265, 0), Vector3(0.8, 0.02, 0.12), steel, i * PI / 3.0 + pick)
			rod(at + Vector3(0, 0.29, 0), 0.09, 0.06, Color("d8a828"))
		"vent", "hatch":
			box(at + Vector3(0, 0.07, 0), Vector3(1.0, 0.14, 0.8), wall.lightened(0.12))
			for i in 5:
				box(at + Vector3(0, 0.15, -0.28 + i * 0.14), Vector3(0.84, 0.03, 0.06), dark)
			if what == "hatch":
				lit(at + Vector3(0.42, 0.17, 0.32), Vector3(0.07, 0.05, 0.07), Color("ff4a3c"))
		"pipes":
			for i in 3:
				var side := Vector3(ax.z, 0, ax.x) * (i - 1) * 0.3
				rod(at + side + Vector3(0, 0.16, 0), 0.1, 3.9, [Color("8a5a3a"), Color("5d7a6e"), steel][i], "x" if along else "z")
				for k: float in [-1.2, 1.2]:
					rod(at + side + ax * k + Vector3(0, 0.16, 0), 0.135, 0.1, dark, "x" if along else "z")
		"valve":
			rod(at + Vector3(0, 0.2, 0), 0.13, 0.4, steel)
			for i in 3:
				box(at + Vector3(0, 0.42, 0), Vector3(0.62, 0.05, 0.06), Color("d83a30"), i * PI / 3.0)
			rod(at + Vector3(0, 0.1, 0), 0.24, 0.1, dark)
		"tank":
			rod(at + Vector3(0, 0.36, 0), 0.34, 1.3, Color("9a5a38") if pick % 2 else Color("56707c"), "x" if along else "z")
			for k: float in [-0.42, 0.42]:
				rod(at + ax * k + Vector3(0, 0.36, 0), 0.36, 0.07, dark, "x" if along else "z")
				box(at + ax * k + Vector3(0, 0.05, 0), Vector3(0.5, 0.1, 0.5), dark)
		"cables":
			for i in 4:
				box(at + Vector3(ax.z, 0, ax.x) * (i * 0.08 - 0.1) + Vector3(0, 0.03, 0), (ax * 3.6 + Vector3(ax.z, 0, ax.x) * 0.045 + Vector3(0, 0.045, 0)), [dark, Color("a83a34"), dark, Color("3a6a9a")][i])
			box(at + Vector3(0, 0.13, 0), Vector3(0.44, 0.26, 0.36), steel.darkened(0.2))
			lit(at + Vector3(0.1, 0.2, 0.185), Vector3(0.05, 0.05, 0.02), Color("6dff9a"))
		"mast":
			rod(at + Vector3(0, 0.6, 0), 0.03, 1.2, steel)
			for i in 3:
				box(at + Vector3(0, 0.62 + i * 0.22, 0), Vector3(0.7 - i * 0.16, 0.025, 0.025), steel, pick)
			lit(at + Vector3(0, 1.22, 0), Vector3(0.07, 0.07, 0.07), Color("ff4a3c"), 2.4)
		"strip":  # a flush light in a dark groove
			box(at + Vector3(0, 0.02, 0), ax * 3.2 + Vector3(ax.z, 0, ax.x) * 0.34 + Vector3(0, 0.04, 0), wall.darkened(0.45))
			lit(at + Vector3(0, 0.045, 0), ax * 3.0 + Vector3(ax.z, 0, ax.x) * 0.06 + Vector3(0, 0.02, 0), wall.lightened(0.45), 1.0)
		"camera":
			rod(at + Vector3(0, 0.18, 0), 0.04, 0.36, dark)
			box(at + Vector3(0, 0.4, 0), Vector3(0.18, 0.16, 0.42), Color("d8dee4"), pick % 7)
			lit(at + Vector3(0, 0.5, 0), Vector3(0.05, 0.04, 0.05), Color("ff4a3c"))
		_:
			_thing(what, at, pick, wall)


## Things at the foot of a wall, small enough that nobody minds walking past.
func _thing(what: String, at: Vector3, pick: int, wall: Color) -> void:
	var dark := Color("23272e")
	var turn := (pick % 13) * 0.24
	match what:
		"bags":
			for i in 3:
				var k := at + Vector3(sin(i * 2.4) * 0.26, 0.15, cos(i * 2.4) * 0.18)
				box(k, Vector3(0.36, 0.3, 0.32), [Color("1d2026"), Color("2b3038"), Color("23303a")][i], turn + i, 0.15)
				box(k + Vector3(0, 0.18, 0), Vector3(0.1, 0.1, 0.1), Color("3a4048"), turn + i)
		"bottles":
			for i in 5:
				var k := at + Vector3((i % 3) * 0.13 - 0.15, 0, (i / 3) * 0.14 - 0.06)
				rod(k + Vector3(0, 0.1, 0), 0.04, 0.2, [Color("3f7a4a"), Color("8a5a2a"), Color("4a8aa0")][(pick + i) % 3])
				rod(k + Vector3(0, 0.24, 0), 0.016, 0.09, Color("c8c2b0"))
		"box", "case":
			var tone := Color("9a774c") if what == "box" else Color("c8d0d8")
			box(at + Vector3(0, 0.18, 0), Vector3(0.5, 0.36, 0.42), tone, turn)
			box(at + Vector3(0, 0.365, 0), Vector3(0.51, 0.015, 0.08), tone.lightened(0.3), turn)
			box(at + Vector3(0.1, 0.48, 0.02), Vector3(0.32, 0.22, 0.3), tone.darkened(0.15), turn + 0.5)
		"cone":
			box(at + Vector3(0, 0.02, 0), Vector3(0.36, 0.04, 0.36), Color("d8602a"), turn)
			for i in 4:
				rod(at + Vector3(0, 0.1 + i * 0.11, 0), 0.13 - i * 0.032, 0.11, Color("f0ece4") if i % 2 else Color("e8682c"))
		"barrel":
			for i in 1 + pick % 2:
				var k := at + Vector3(i * 0.56, 0, 0.05 * i)
				var tone := [Color("3f6a7a"), Color("a8502c"), Color("6a7440")][(pick / 3 + i) % 3] as Color
				rod(k + Vector3(0, 0.36, 0), 0.25, 0.72, tone)
				for y: float in [0.04, 0.26, 0.48, 0.715]:  # the last one stands over the lid
					rod(k + Vector3(0, y, 0), 0.27, 0.035, tone.darkened(0.4))
				rod(k + Vector3(0.1, 0.745, 0.06), 0.045, 0.03, Color("c8ccd0"))
		"coil":
			for i in 4:
				rod(at + Vector3(0, 0.05 + i * 0.075, 0), 0.27 - i % 2 * 0.03, 0.07, Color("2c3038") if i % 2 else Color("a83a34"))
			rod(at + Vector3(0, 0.33, 0), 0.12, 0.02, Color("0e1014"))
		"tools":
			box(at + Vector3(0, 0.13, 0), Vector3(0.56, 0.22, 0.26), Color("c8352f"), turn)
			box(at + Vector3(0, 0.3, 0), Vector3(0.4, 0.04, 0.05), dark, turn)
			box(at + Vector3(0.1, 0.03, 0.3), Vector3(0.4, 0.04, 0.05), Color("a8b0b8"), turn + 0.7)
		"bucket", "bin":
			rod(at + Vector3(0, 0.17 if what == "bucket" else 0.28, 0), 0.17, 0.34 if what == "bucket" else 0.56, Color("d8a828") if what == "bucket" else Color("6a747e"))
			rod(at + Vector3(0, 0.35 if what == "bucket" else 0.57, 0), 0.19, 0.035, dark)
		"pallet":
			for i in 4:
				box(at + Vector3(0, 0.12, i * 0.16 - 0.24), Vector3(0.92, 0.035, 0.12), Color("8a6a44").darkened(i % 2 * 0.15))
			for x: float in [-0.38, 0.0, 0.38]:
				box(at + Vector3(x, 0.05, 0), Vector3(0.1, 0.1, 0.6), Color("5a4430"))
			box(at + Vector3(-0.12, 0.27, 0), Vector3(0.46, 0.26, 0.4), Color("b8a888"), 0.1)
		"crate":
			crate(Vector3(at.x, 0, at.z), Vector3(0.62, 0.56, 0.56), [Color("7a6443"), Color("4f6470")][pick % 2], pick)
		"plant":
			rod(at + Vector3(0, 0.16, 0), 0.18, 0.32, Color("e0e4e8"))
			for i in 7:
				box(at + Vector3(sin(i * 0.9) * 0.11, 0.52 + i % 3 * 0.07, cos(i * 0.9) * 0.11), Vector3(0.07, 0.5, 0.03), Color("3f9a58").darkened(i % 3 * 0.14), i * 0.9, 0.4)
		"papers", "books":
			for i in 5:
				box(at + Vector3(0, 0.035 + i * 0.065, 0), Vector3(0.36, 0.06, 0.27), (Color("d8d4c8") if what == "papers" else [Color("8a3a34"), Color("3a5a7a"), Color("6a5a34")][(pick + i) % 3] as Color), turn + sin(i * 2.0) * 0.3)
		"stones":
			for i in 6:
				var big := 0.13 + (pick / (i + 2)) % 5 * 0.035
				box(at + Vector3(sin(i * 1.9) * 0.34, big * 0.4, cos(i * 1.9) * 0.24), Vector3(big * 1.4, big, big), wall.lightened(0.12 + i % 3 * 0.07), i * 1.3, 0.3)
		"candles":
			for i in 4:
				var tall := 0.12 + (pick + i * 3) % 4 * 0.06
				var k := at + Vector3((i - 1.5) * 0.15, 0, i % 2 * 0.12)
				rod(k + Vector3(0, tall / 2.0, 0), 0.04, tall, Color("e8dcc0"))
				lit(k + Vector3(0, tall + 0.04, 0), Vector3(0.025, 0.07, 0.025), Color("ffb84a"), 3.0)
		"urn":
			for ring: Array in [[0.04, 0.13], [0.14, 0.2], [0.27, 0.23], [0.39, 0.18], [0.48, 0.1], [0.55, 0.14]]:
				rod(at + Vector3(0, ring[0], 0), ring[1], 0.12, Color("9a6a4a") if pick % 2 else Color("5a7a80"))
		"ivy":
			for i in 12:
				box(at + Vector3(sin(i * 2.1) * (0.12 + i * 0.03), 0.05 + i % 4 * 0.03, cos(i * 2.1) * (0.1 + i * 0.018)), Vector3(0.16, 0.03, 0.1), Color("3a7a44").lightened(i % 3 * 0.1), i * 1.1, 0.35)
		_:
			Themes.thing(self, what, at, pick, wall)


## Things on a wall, facing the room.
func _hang(what: String, at: Vector2, along: bool, pick: int, wall: Color) -> void:
	var glow := NEON[pick / 3 % NEON.size()]
	var place := func(up: float, wide: float, high: float, out: float, shift := 0.0) -> Array:
		return [Vector3(at.x + (shift if along else out / 2.0), up, at.y + (out / 2.0 if along else shift)), Vector3(wide, high, out) if along else Vector3(out, high, wide)]
	var put := func(p: Array, color: Color) -> void: box(p[0], p[1], color)
	match what:
		"meter":
			put.call(place.call(0.85, 0.42, 0.5, 0.14), Color("69737d"))
			put.call(place.call(0.95, 0.26, 0.16, 0.16), Color("14181e"))
			put.call(place.call(0.3, 0.06, 0.6, 0.06, 0.1), Color("3a4048"))
			var p: Array = place.call(0.72, 0.05, 0.05, 0.17, -0.1)
			lit(p[0], p[1], Color("6dff9a"))
		"duct":
			put.call(place.call(0.72, 0.34, 1.3, 0.2), wall.lightened(0.16))
			for i in 3:
				put.call(place.call(0.3 + i * 0.42, 0.4, 0.06, 0.24), wall.darkened(0.35))
		"poster":
			put.call(place.call(0.82, 0.62, 0.84, 0.02), glow.lerp(Color("2a2630"), 0.55))
			put.call(place.call(1.04, 0.46, 0.2, 0.03), glow.lerp(Color.WHITE, 0.35))
			for i in 3:
				put.call(place.call(0.76 - i * 0.12, 0.44 - i * 0.08, 0.05, 0.03), Color("d8d2c4"))
		"gauge":
			for i in 2:
				put.call(place.call(0.95, 0.24, 0.24, 0.08, i * 0.32 - 0.16), Color("c8ccd0"))
				put.call(place.call(0.97, 0.03, 0.14, 0.1, i * 0.32 - 0.16), Color("d83a30"))
			put.call(place.call(0.62, 0.7, 0.08, 0.08), Color("8a5a3a"))
		"sign":
			put.call(place.call(0.95, 0.5, 0.36, 0.09), Color("e0b030") if pick % 2 else Color("3a78a8"))
			put.call(place.call(1.03, 0.36, 0.07, 0.106), Color("16181c"))
			put.call(place.call(0.88, 0.24, 0.05, 0.106, -0.06), Color("16181c"))
		"screen", "panel":
			put.call(place.call(0.88, 0.8, 0.52, 0.07), Color("20262e"))
			var face: Array = place.call(0.88, 0.7, 0.42, 0.08)
			lit(face[0], face[1], Color("2a6a8a") if what == "screen" else Color("26333c"), 0.8)
			for i in 3:
				var row: Array = place.call(1.0 - i * 0.11, 0.5 - (pick / (i + 1)) % 4 * 0.09, 0.03, 0.09, -0.04)
				lit(row[0], row[1], Color("8fe8ff"), 1.4)
		"sconce":
			put.call(place.call(0.8, 0.12, 0.3, 0.12), Color("4a3a28"))
			var flame: Array = place.call(1.03, 0.07, 0.16, 0.1)
			lit(flame[0], flame[1], Color("ffa83a"), 2.4)
		"crack":
			var k := 0.0
			for i in 5:
				k += 0.07 if (pick >> i) % 2 else -0.06
				put.call(place.call(0.3 + i * 0.2, 0.035, 0.22, 0.012, k), wall.darkened(0.6))
		_:
			Themes.hang(self, what, at, along, pick, wall)


## A crate out of boards or steel, with a frame, straps and a label.
func crate(at: Vector3, size: Vector3, tone: Color, pick: int) -> void:
	var h := size / 2.0
	var middle := at + Vector3(0, h.y, 0)
	var steel := pick % 3 == 1
	box(middle, size * Vector3(0.94, 0.97, 0.94), tone.darkened(0.12))
	var frame := tone.lightened(0.14) if not steel else tone.darkened(0.35)
	var t := minf(size.x, size.z) * 0.09
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			box(middle + Vector3(x * (h.x - t / 2.0), 0, z * (h.z - t / 2.0)), Vector3(t, size.y, t), frame)
	for y: float in [t / 2.0, size.y - t / 2.0]:
		for z: float in [-1.0, 1.0]:
			box(at + Vector3(0, y, z * (h.z - t / 2.0)), Vector3(size.x, t, t), frame)
		for x: float in [-1.0, 1.0]:
			box(at + Vector3(x * (h.x - t / 2.0), y, 0), Vector3(t, t, size.z), frame)
	if steel:
		for i in 3:
			box(at + Vector3((i - 1) * size.x * 0.24, h.y, h.z * 0.955), Vector3(size.x * 0.06, size.y * 0.7, 0.03), tone.lightened(0.12))
			box(at + Vector3(0, size.y * 0.985, (i - 1) * size.z * 0.24), Vector3(size.x * 0.76, 0.03, size.z * 0.06), tone.lightened(0.12))
	else:
		for i in 4:  # boards with gaps between them
			box(at + Vector3(0, size.y * 0.985, (i - 1.5) * size.z * 0.2), Vector3(size.x * 0.82, 0.025, size.z * 0.17), tone.lightened(0.04 + (pick >> i) % 2 * 0.08))
			box(at + Vector3(0, size.y * (0.2 + i * 0.2), h.z * 0.95), Vector3(size.x * 0.82, size.y * 0.17, 0.02), tone.lightened((pick >> i) % 2 * 0.08))
			box(at + Vector3(h.x * 0.95, size.y * (0.2 + i * 0.2), 0), Vector3(0.02, size.y * 0.17, size.z * 0.82), tone.lightened((pick >> i) % 2 * 0.08))
	box(at + Vector3(-size.x * 0.12, size.y * 0.6, h.z * 0.99), Vector3(size.x * 0.3, size.y * 0.24, 0.02), Color("e0dccc"))
	box(at + Vector3(-size.x * 0.12, size.y * 0.63, h.z * 1.0), Vector3(size.x * 0.22, size.y * 0.05, 0.022), Color("c8352f") if pick % 2 else Color("23272e"))


## Low cover: every cell has a stack of its own kind.
static func stacks(parent: Node3D, r: Rect2) -> void:
	var d := Detail.new()
	for y in int(r.size.y / Arena.CELL):
		for x in int(r.size.x / Arena.CELL):
			var at := r.position + Vector2(x + 0.5, y + 0.5) * Arena.CELL
			var pick := absi(hash(at))
			var tone := [Color("8a6e48"), Color("4f6878"), Color("7c5140"), Color("5f6e4c")][pick % 4] as Color
			var base := Vector3(at.x, 0, at.y)
			match pick / 4 % 4:
				0, 1:
					d.crate(base, Vector3(1.78, 0.98, 1.74), tone, pick)
					if pick % 2 == 0:
						d.crate(base + Vector3(-0.2, 0.98, -0.15), Vector3(1.0, 0.68, 0.94), tone.lerp(Color("8a8e94"), 0.4), pick / 5)
				2:  # four drums on a pallet
					for i in 5:
						d.box(base + Vector3(0, 0.12, i * 0.38 - 0.76), Vector3(1.8, 0.05, 0.28), Color("8a6a44").darkened(i % 2 * 0.15))
					d.box(base + Vector3(0, 0.05, 0), Vector3(1.7, 0.09, 1.6), Color("4a3828"))
					for i in 4:
						var k := base + Vector3((i % 2) * 0.86 - 0.43, 0.14, (i / 2) * 0.86 - 0.43)
						d.rod(k + Vector3(0, 0.45, 0), 0.38, 0.9, tone if i != pick % 5 else Color("d8a828"))
						for up: float in [0.03, 0.3, 0.6, 0.895]:  # the last one stands over the lid
							d.rod(k + Vector3(0, up, 0), 0.4, 0.04, tone.darkened(0.42))
						d.rod(k + Vector3(0.16, 0.935, 0.1), 0.055, 0.04, Color("c8ccd0"))
				3:  # small crates and a tarp
					d.crate(base + Vector3(-0.44, 0, -0.42), Vector3(0.84, 0.78, 0.84), tone, pick)
					d.crate(base + Vector3(0.45, 0, -0.4), Vector3(0.82, 1.05, 0.82), Color("56626c"), pick + 1)
					d.box(base + Vector3(0, 0.36, 0.45), Vector3(1.7, 0.72, 0.8), Color("3f5a4c"))
					d.box(base + Vector3(0, 0.735, 0.45), Vector3(1.8, 0.04, 0.9), Color("4c6c5a"))
					for i in 3:
						d.box(base + Vector3(i * 0.6 - 0.6, 0.38, 0.86), Vector3(0.05, 0.76, 0.03), Color("c8b070"))
	d.build(parent, true)
