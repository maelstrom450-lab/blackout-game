extends SceneTree
## Turns the drawing of The Breakwater (design/shapes.html, in its own pixels) into data/plans/breakwater.json.
## godot --headless --path . -s res://design/breakwater.gd

const WIDE := 128
const SCALE := 9.85  # pixels of the drawing for each tile. Smaller makes the place bigger
const SHIFT := Vector2(4.0, 22.0)
const DOOR := [78, 50]  # a clump of rocks on the beach, where the red door used to be

func _t(p: Array) -> Array:
	var out: Array = [snappedf(p[0] / SCALE + SHIFT.x, 0.01), snappedf(p[1] / SCALE + SHIFT.y, 0.01)]
	if p.size() > 2: out.append(snappedf(p[2] / SCALE, 0.01))
	return out

func _tile(p: Array) -> Array:
	var t := _t(p)
	return [floori(t[0]), floori(t[1])]

func _piece(kind: String, what: String, points: Array, more := {}) -> Dictionary:
	var p := {"kind": kind}
	p[what] = _t(points) if what == "circle" else points.map(_t)
	p.merge(more)
	if p.has("width"): p.width = snappedf(p.width / SCALE, 0.01)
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
	p.size = [snappedf(long / SCALE, 0.01), snappedf(wide / SCALE, 0.01)]
	return p

func _init() -> void:
	var land := {"frame": [SCALE, SHIFT.x, SHIFT.y], "pieces": [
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
		_piece("deck", "poly", [[762, 606], [800, 584], [870, 590], [898, 630], [866, 676], [786, 670]]),  # the trawler
		_piece("blocks", "line", [[690, 684], [730, 668], [785, 642]], {"width": 26, "round": true}),
		_piece("sand", "line", [[874, 610], [908, 540], [900, 460], [928, 400], [952, 372]], {"width": 40, "round": true}),
		_piece("planks", "line", [[138, 500], [205, 512], [262, 482]], {"width": 19}),  # the village on stilts
		_piece("planks", "circle", [285, 478, 40]),
		_piece("planks", "line", [[290, 500], [262, 548], [230, 570]], {"width": 19}),
		_piece("planks", "circle", [222, 572, 26]),
		_piece("planks", "line", [[318, 492], [380, 520], [440, 508]], {"width": 19}),
		_piece("planks", "circle", [462, 500, 36]),
		_piece("planks", "line", [[380, 440], [430, 455], [452, 478]], {"width": 19}),
		_piece("planks", "line", [[676, 180], [684, 140], [682, 105]], {"width": 19}),  # the radar platform
		_piece("pad", "poly", [[632, 52], [728, 46], [748, 98], [700, 122], [636, 108]]),
		{"kind": "rock", "poly": [[DOOR[0] - 3, DOOR[1] - 2], [DOOR[0] + 1, DOOR[1] - 2], [DOOR[0] + 1, DOOR[1] + 3], [DOOR[0] - 3, DOOR[1] + 3]]},
	], "solids": [
		_piece("lighthouse", "circle", [950, 476, 20], {"tall": true}),
		_box("container", 494, 210, 38, 15, -7, {"tall": true, "color": "b8502e"}), _box("container", 536, 234, 20, 11, 8, {"color": "3f7f8a"}),
		_box("shack", 285, 462, 22, 14, -8, {"tall": true}), _box("shack", 470, 484, 20, 13, 20, {"tall": true}), _box("container", 838, 614, 34, 14, 12, {"tall": true, "color": "5a7a4a"}), _box("crates", 800, 655, 12, 9, 10),
		_piece("gun", "circle", [690, 82, 9]), _box("barrier", 660, 104, 18, 5, 4),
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
		"caches": [_tile([52, 612]), _tile([812, 342]), _tile([222, 574]), _tile([715, 65])], "landmarks": [_tile([692, 176])],
		"marks": {"lens": [_tile([344, 420]), _tile([578, 338]), _tile([566, 676]), _tile([470, 512]), _tile([872, 640])], "lamp": [_tile([976, 490])], "note": [_tile([122, 676]), _tile([466, 232]), _tile([1036, 548])]},
		"gates": [],
		"groups": [guard.call("a", 300, 640, "grunt", 12, 2), guard.call("b", 480, 672, "regular", 12, 1), guard.call("c", 122, 505, "grunt", 12, 2), guard.call("d", 148, 424, "regular", 12, 1),
			guard.call("e", 272, 280, "regular", 12, 1), guard.call("f", 402, 206, "grunt", 12, 2), guard.call("g", 552, 200, "elite", 12, 1), guard.call("h", 354, 398, "regular", 12, 1),
			guard.call("i", 662, 184, "grunt", 12, 2), guard.call("j", 548, 344, "regular", 12, 1), guard.call("k", 776, 318, "grunt", 12, 2), guard.call("l", 908, 312, "regular", 12, 1), guard.call("m", 988, 430, "grunt", 12, 2),
			guard.call("n", 292, 492, "grunt", 12, 2), guard.call("o", 445, 490, "regular", 12, 1), guard.call("p", 845, 640, "elite", 12, 1), guard.call("q", 790, 632, "grunt", 12, 2), guard.call("r", 902, 520, "regular", 12, 1), guard.call("s", 655, 75, "grunt", 12, 2), guard.call("t", 640, 660, "regular", 12, 1), guard.call("u", 712, 100, "regular", 12, 1),
			guard.call("B", 1018, 525, "boss", 13, 1)],
		"land": land, "rows": rows}
	for list: Array in [[plan.start]] + plan.marks.values() + [plan.caches, plan.landmarks, plan.groups.map(func(g: Dictionary) -> Array: return g.at)]:
		for t: Array in list:
			if rows[t[1]][t[0]] != ".": printerr("NOT ON GROUND ", t)
	var f := FileAccess.open("res://data/plans/breakwater.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(plan, "", false).replace("},{", "},\n    {").replace("\",\"", "\",\n    \""))
	f.close()
	print("edges ", ground.edges.size(), " open ", ground.open.size())
	for row in rows: if row.strip_edges(): print(row)
	quit()
