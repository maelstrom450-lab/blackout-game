extends RefCounted
## Reads the outlines of a drawing (SVG paths) and turns them into the pieces of a plan. Used by the scripts that make plans.

var shift := Vector2.ZERO  # where the drawing's corner lies on the map, in tiles
var scale := 9.85  # pixels of the drawing for each tile. Smaller makes the place bigger


func t(p: Array) -> Array:
	var out: Array = [snappedf(p[0] / scale + shift.x, 0.01), snappedf(p[1] / scale + shift.y, 0.01)]
	if p.size() > 2: out.append(snappedf(p[2] / scale, 0.01))
	return out


func tile(x: float, y: float) -> Array:
	return [floori(x / scale + shift.x), floori(y / scale + shift.y)]


## Every line in a path, as lists of points: M, L, C, S, c, s, q, t, z.
static func lines(d: String, steps := 5) -> Array:
	var parts := RegEx.create_from_string("[A-Za-z]|-?\\d*\\.?\\d+").search_all(d).map(func(m: RegExMatch) -> String: return m.get_string())
	var out: Array = []
	var at := Vector2.ZERO
	var bend := Vector2.ZERO  # the last control point
	var i := 0
	var what := ""
	while i < parts.size():
		if parts[i].is_valid_float() == false:
			what = parts[i]
			i += 1
			if what in ["z", "Z"]:
				continue
		var n := {"M": 1, "L": 1, "C": 3, "c": 3, "S": 2, "s": 2, "q": 2, "t": 1}[what] as int
		var from := at if what == what.to_lower() else Vector2.ZERO
		var p: Array[Vector2] = []
		for k in n:
			p.append(from + Vector2(float(parts[i]), float(parts[i + 1])))
			i += 2
		if what == "M":
			out.append([p[0]])
			at = p[0]
			bend = at
			what = "L"
			continue
		var a := at
		var b := at
		if what in ["S", "s", "t"]:
			a = at * 2.0 - bend
		match what:
			"C", "c":
				a = p[0]
				b = p[1]
			"S", "s":
				b = p[0]
			"q":
				a = p[0]
		var to: Vector2 = p[-1]
		if what == "L":
			(out[-1] as Array).append(to)
			bend = to
		elif what in ["q", "t"]:
			for k in range(1, steps + 1):
				var u := float(k) / steps
				(out[-1] as Array).append(at.lerp(a, u).lerp(a.lerp(to, u), u))
			bend = a
		else:
			for k in range(1, steps + 1):
				(out[-1] as Array).append(at.bezier_interpolate(a, b, to, float(k) / steps))
			bend = b
		at = to
	return out


func points(line: Array) -> Array:
	return line.map(func(v: Vector2) -> Array: return t([v.x, v.y]))


func piece(kind: String, what: String, pts: Array, more := {}) -> Dictionary:
	var p := {"kind": kind}
	p[what] = t(pts) if what == "circle" else pts.map(t)
	p.merge(more)
	if p.has("width"): p.width = snappedf(p.width / scale, 0.01)
	return p


## A turned box, by its middle, length, width and angle.
func box(kind: String, x: float, y: float, long: float, wide: float, turn: float, more := {}) -> Dictionary:
	var out := []
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var v := Vector2(x, y) + (c * Vector2(long, wide) / 2.0).rotated(deg_to_rad(turn))
		out.append([v.x, v.y])
	var p := piece(kind, "poly", out, more)
	p.turn = turn
	p.mid = t([x, y])
	p.size = [snappedf(long / scale, 0.01), snappedf(wide / scale, 0.01)]
	return p


## What views need to find a spot of the drawing again.
func frame() -> Array:
	return [scale, shift.x, shift.y]


## The room behind a red door, as rock until it opens, by the door's tile and how far the room reaches from it.
func room(door: Array, from: Vector2i, to: Vector2i) -> Dictionary:
	var a := Vector2i(door[0], door[1]) + from
	var b := Vector2i(door[0], door[1]) + to
	return {"kind": "rock", "poly": [[a.x, a.y], [b.x, a.y], [b.x, b.y], [a.x, b.y]]}


## The rows other parts of the game read, a check that everything stands on ground, and the file.
func save(id: String, plan: Dictionary, wide: int) -> void:
	var ground := Land.new()
	var bare: Dictionary = plan.land.duplicate(true)
	bare.pieces = bare.pieces.filter(func(p: Dictionary) -> bool: return p.kind != "rock")  # the room behind the red door is cut out later
	ground._read(bare, wide)
	var rows: Array[String] = []
	for y in wide:
		var row := ""
		for x in wide:
			var at := (Vector2(x, y) + Vector2(0.5, 0.5)) * 2.0 - Vector2(wide, wide)
			row += "." if ground.on(at) and ground.gap(at) >= 0.5 else " "
		rows.append(row)
	plan.rows = rows
	for list: Array in [[plan.start]] + plan.marks.values() + [plan.caches, plan.landmarks, plan.groups.map(func(g: Dictionary) -> Array: return g.at)]:
		for one: Array in list:
			if rows[one[1]][one[0]] != ".": printerr("NOT ON GROUND ", one)
	var f := FileAccess.open("res://data/plans/%s.json" % id, FileAccess.WRITE)
	f.store_string(JSON.stringify(plan, "", false).replace("},{", "},\n    {").replace("\",\"", "\",\n    \""))
	f.close()
	print("%s: edges %d, open %d" % [id, ground.edges.size(), ground.open.size()])
	for row in rows:
		if row.strip_edges(): print(row)


## A point of a round shape, by its middle, reach and angle.
static func on_ring(x: float, y: float, reach: float, turn: float) -> Array:
	return [x + cos(deg_to_rad(turn)) * reach, y + sin(deg_to_rad(turn)) * reach]


## The outline of a piece of a ring.
static func arc(x: float, y: float, near: float, far: float, from: float, to: float, steps := 8) -> Array:
	var out: Array = []
	for i in steps + 1:
		out.append(on_ring(x, y, far, lerpf(from, to, float(i) / steps)))
	for i in steps + 1:
		out.append(on_ring(x, y, near, lerpf(to, from, float(i) / steps)))
	return out


static func rect(x: float, y: float, w: float, h: float) -> Array:
	return [[x, y], [x + w, y], [x + w, y + h], [x, y + h]]


## Groups from [x, y, how many] or [x, y, tier, how many]: pairs of weak ones, and a regular one leading every second group.
func crowd(list: Array, rank: int, letters: Array) -> Array:
	var out: Array = []
	var many := {}
	var add := func(letter: String, at: Array, tier: String, count: int) -> void:
		many[letter] = many.get(letter, 0) + 1
		out.append({"key": "%s%d" % [letter, many[letter]], "at": at, "tier": tier, "rank": rank, "count": count})
	for i in list.size():
		var g: Array = list[i]
		var letter: String = g[4] if g.size() > 4 else letters[i % letters.size()]
		if g[2] is String:
			add.call(letter, tile(g[0], g[1]), g[2], g[3])
		elif g[2] == 1 or i % 2:
			add.call(letter, tile(g[0], g[1]), "regular", 1)
			if g[2] > 1: add.call(letter, tile(g[0] + 14, g[1] + 6), "grunt", g[2] - 1)
		else:
			add.call(letter, tile(g[0], g[1]), "grunt", g[2])
	return out
