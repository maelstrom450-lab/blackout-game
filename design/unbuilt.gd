extends SceneTree
## Turns the drawing of The Unbuilt (design/shapes2.html, 10 pixels a tile) into data/plans/unbuilt.json.
## godot --headless --path . -s res://design/unbuilt.gd

const DOOR := [103, 41]  # the red door, also in data/shrines.json
const ENDS := [[190, 140, 80], [600, 110, 80], [920, 110, 78], [370, 600, 78], [790, 600, 78]]
const ROADS := ["M40 500C220 520 320 370 520 370S820 430 990 340", "M320 420C300 300 230 230 190 140", "M520 370C540 250 580 190 600 110", "M840 400C880 270 900 200 920 110", "M450 385C430 470 390 540 370 600", "M700 390C720 470 770 530 790 600"]


func _init() -> void:
	var d: Variant = load("res://design/drawing.gd").new()
	d.scale = 10.0
	d.shift = Vector2(4, 29)
	var pieces: Array = []
	var roads: Array = []
	for i in ROADS.size():
		var line: Array = d.points(d.lines(ROADS[i], 9)[0])
		roads.append(line)
		pieces.append({"kind": "grass", "line": line, "width": 10.4 if i == 0 else 8.0, "bend": false, "round": i == 0})
	for e: Array in ENDS:
		pieces.append(d.piece("grass", "circle", e, {"end": true}))
	pieces.append(d.piece("grass", "circle", [1050, 330, 110], {"end": true}))
	pieces.append(d.piece("grass", "poly", d.rect(1105, 215, 55, 90)))
	pieces.append(d.room(DOOR, Vector2i(0, -3), Vector2i(5, 4)))
	var solids: Array = []
	for h: Array in [[140, 110, 0], [235, 90, 1], [600, 52, 2], [870, 80, 3], [320, 630, 4], [845, 630, 5]]:
		solids.append(d.box("house", h[0], h[1], 50, 34, 0, {"tall": true, "n": h[2]}))
	solids.append(d.box("office", 1040, 247, 74, 32, 0, {"tall": true}))
	solids.append(d.piece("pit", "poly", [[552, 398], [580, 378], [630, 376], [672, 398], [700, 422], [676, 432], [610, 430], [560, 418]]))
	var plots: Array = []
	for p: Array in [[245, 300, 25], [570, 240, 70], [935, 240, 80], [420, 520, -60], [745, 470, 60], [160, 460, 0], [420, 345, -20], [930, 400, -20]]:
		plots.append(d.t([p[0], p[1]]) + [p[2]])
	var groups: Array = d.crowd([[150, 500, 2], [240, 470, 2], [215, 160, 2], [160, 190, 2], [640, 130, 2], [560, 110, 2], [430, 390, 3], [770, 395, 3], [905, 205, 2],
		[965, 120, 2], [350, 560, 2], [405, 645, 2], [780, 530, 2], [810, 580, 2], [965, 345, 2], [990, 285, "elite", 1, "e"], [1105, 390, "elite", 1, "e"]], 15, ["g", "b"])
	var many := 0
	for f: Array in [[195, 90], [120, 145], [630, 75], [570, 75], [905, 60], [955, 85], [330, 600], [395, 560], [820, 655], [830, 600]]:  # families, on their lawns, very still
		many += 1
		groups.append({"key": "f%d" % many, "at": d.tile(f[0], f[1]), "tier": "regular", "rank": 15, "count": 1})
	groups.append({"key": "B", "at": d.tile(1055, 345), "tier": "boss", "rank": 15, "count": 1})
	d.save("unbuilt", {"start": d.tile(54, 500), "vault": [], "relays": [], "caches": [d.tile(250, 155), d.tile(650, 150), d.tile(860, 140), d.tile(310, 575), d.tile(735, 625), d.tile(1145, 285)], "landmarks": [d.tile(1135, 300)],
		"marks": {"home": [d.tile(180, 170), d.tile(600, 152), d.tile(930, 150), d.tile(385, 590), d.tile(775, 585)], "note": [d.tile(80, 530), d.tile(600, 355), d.tile(990, 300)]},
		"gates": [], "groups": groups, "land": {"frame": d.frame(), "pieces": pieces, "solids": solids, "roads": roads, "ends": ENDS.map(d.t), "plots": plots}}, 128)
	quit()
