extends SceneTree
## Turns the drawing of The Breakwater (design/shapes.html, in its own pixels) into data/plans/breakwater.json.
## godot --headless --path . -s res://design/breakwater.gd

const WIDE := 96

func _t(p: Array) -> Array:
	var out: Array = [snappedf(p[0] / 12.8 + 1.0, 0.01), snappedf(p[1] / 12.8 + 19.6, 0.01)]
	if p.size() > 2: out.append(snappedf(p[2] / 12.8, 0.01))
	return out

func _tile(p: Array) -> Array:
	var t := _t(p)
	return [floori(t[0]), floori(t[1])]

func _piece(kind: String, what: String, points: Array, more := {}) -> Dictionary:
	var p := {"kind": kind}
	p[what] = _t(points) if what == "circle" else points.map(_t)
	p.merge(more)
	if p.has("width"): p.width = snappedf(p.width / 12.8, 0.01)
	return p

## A turned box, by its middle, length, width and angle.
func _box(kind: String, x: float, y: float, long: float, wide: float, turn: float, more := {}) -> Dictionary:
	var out := []
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var v := Vector2(x, y) + (c * Vector2(long, wide) / 2.0).rotated(deg_to_rad(turn))
		out.append([v.x, v.y])
	var p := _piece(kind, "poly", out, more)
	p.turn = turn
	p.mid = _t([x, y])
	p.size = [snappedf(long / 12.8, 0.01), snappedf(wide / 12.8, 0.01)]
	return p

func _init() -> void:
	var land := {"pieces": [
		_piece("sand", "poly", [[4, 598], [70, 566], [170, 576], [250, 606], [340, 622], [430, 622], [520, 648], [620, 640], [716, 672], [690, 716], [560, 706], [420, 712], [250, 700], [120, 716], [10, 700]], {"bend": true}),
		_piece("sand", "line", [[768, 226], [752, 280], [780, 330], [830, 350], [878, 336], [892, 298]], {"width": 38, "round": true}),
		_piece("pad", "poly", [[58, 655], [116, 632], [140, 676], [80, 703]]),
		_piece("wall", "line", [[150, 628], [128, 560], [125, 490], [142, 430], [180, 370]], {"width": 56}),
		_piece("wall", "line", [[225, 318], [290, 262], [360, 218], [440, 190]], {"width": 52}),
		_piece("wall", "line", [[560, 172], [640, 172], [710, 188], [775, 215]], {"width": 47}),
		_piece("wall", "line", [[868, 275], [930, 325], [975, 385], [1000, 450]], {"width": 47}),
		_piece("tower", "circle", [1010, 515, 84]),
		_piece("blocks", "line", [[176, 376], [200, 346], [232, 312]], {"width": 26, "round": true}),
		_piece("planks", "line", [[322, 240], [350, 300], [366, 355], [357, 415]], {"width": 19}),
		_piece("planks", "circle", [357, 425, 34]),
		_piece("planks", "line", [[640, 180], [640, 235], [615, 285], [575, 318]], {"width": 19}),
		_piece("pad", "poly", [[524, 292], [592, 298], [602, 350], [540, 364], [506, 326]]),
		_piece("deck", "poly", [[428, 194], [470, 174], [550, 164], [594, 184], [570, 240], [520, 254], [470, 250], [436, 236]]),
		{"kind": "rock", "poly": [[55, 39], [59, 39], [59, 44], [55, 44]]},
	], "solids": [
		_piece("lighthouse", "circle", [950, 476, 20], {"tall": true}),
		_box("container", 494, 210, 38, 15, -7, {"tall": true, "color": "b8502e"}), _box("container", 536, 234, 20, 11, 8, {"color": "3f7f8a"}),
		_box("shack", 370, 437, 20, 14, 12, {"tall": true}),
		_piece("gun", "circle", [556, 326, 9]),
		_box("barrier", 136, 527, 18, 5, 80), _box("barrier", 172, 416, 18, 5, -58), _box("crates", 116, 470, 11, 9, -80), _box("barrier", 296, 240, 18, 5, -34),
		_box("crates", 372, 226, 12, 9, -26), _box("barrier", 640, 160, 18, 5, 2), _box("crates", 722, 204, 11, 9, 20), _box("barrier", 935, 312, 18, 5, 48), _box("crates", 968, 396, 11, 9, 62),
		_box("crates", 1058, 540, 13, 9, 15), _box("barrier", 1022, 570, 18, 5, -6),
		_box("boat", 300, 668, 24, 9, 18), _piece("stone", "circle", [214, 634, 7]), _piece("stone", "circle", [610, 672, 9]), _piece("stone", "circle", [396, 650, 6]),
	]}
	var half := float(WIDE)
	var ground := Land.new()
	var bare := land.duplicate(true)
	(bare.pieces as Array).pop_back()  # the room behind the red door is cut out later
	ground._read(bare, half)
	var rows: Array[String] = []
	for y in WIDE:
		var row := ""
		for x in WIDE:
			var at := (Vector2(x, y) + Vector2(0.5, 0.5)) * 2.0 - Vector2(half, half)
			row += "." if ground.on(at) and ground.gap(at) >= 0.5 else " "
		rows.append(row)
	var guard := func(key: String, x: float, y: float, tier: String, rank: int, count: int) -> Dictionary: return {"key": key, "at": _tile([x, y]), "tier": tier, "rank": rank, "count": count}
	var plan := {"start": _tile([98, 668]), "vault": [], "relays": [],
		"caches": [_tile([52, 612]), _tile([812, 342])], "landmarks": [_tile([692, 176])],
		"marks": {"lens": [_tile([344, 420]), _tile([578, 338]), _tile([566, 676])], "lamp": [_tile([976, 490])], "note": [_tile([122, 676]), _tile([466, 232]), _tile([1036, 548])]},
		"gates": [],
		"groups": [guard.call("a", 300, 640, "grunt", 12, 2), guard.call("b", 480, 672, "regular", 12, 1), guard.call("c", 122, 505, "grunt", 12, 2), guard.call("d", 148, 424, "regular", 12, 1),
			guard.call("e", 272, 280, "regular", 12, 1), guard.call("f", 402, 206, "grunt", 12, 2), guard.call("g", 552, 200, "elite", 12, 1), guard.call("h", 354, 398, "regular", 12, 1),
			guard.call("i", 662, 184, "grunt", 12, 2), guard.call("j", 548, 344, "regular", 12, 1), guard.call("k", 776, 318, "grunt", 12, 2), guard.call("l", 908, 312, "regular", 12, 1), guard.call("m", 988, 430, "grunt", 12, 2),
			guard.call("B", 1018, 525, "boss", 13, 1)],
		"land": land, "rows": rows}
	print("start %s boss %s tower-room row 62: %s" % [plan.start, plan.groups[-1].at, rows[62].substr(66, 26)])
	for list: Array in [[plan.start]] + plan.marks.values() + [plan.caches, plan.landmarks, plan.groups.map(func(g: Dictionary) -> Array: return g.at)]:
		for t: Array in list:
			if rows[t[1]][t[0]] != ".": printerr("NOT ON GROUND ", t)
	var f := FileAccess.open("res://data/plans/breakwater.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(plan, "", false).replace("},{", "},\n    {").replace("\",\"", "\",\n    \""))
	f.close()
	print("edges ", ground.edges.size(), " open ", ground.open.size())
	for y in range(18, 78): print(rows[y])
	quit()
