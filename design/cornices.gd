extends SceneTree
## Turns the drawing of The Cornices (design/shapes.html, in its own pixels) into data/plans/cornices.json.
## godot --headless --path . -s res://design/cornices.gd

const TOWERS := {
	"lift": ["poly", [[70, 470], [150, 420], [235, 465], [240, 575], [155, 625], [70, 580]], [[106, 490], [151, 462], [199, 488], [203, 555], [154, 583], [106, 560]]],
	"loft": ["circle", [380, 290, 98], []],
	"billboard": ["poly", [[500, 80], [680, 80], [680, 190], [610, 190], [610, 245], [500, 245]], [[531, 111], [649, 111], [649, 159], [579, 159], [579, 214], [531, 214]]],
	"spike": ["poly", [[830, 165], [943, 370], [717, 370]], [[830, 243], [880, 332], [780, 332]]],
	"laundry": ["poly", [[545, 440], [700, 440], [700, 600], [650, 600], [650, 640], [500, 640], [500, 500], [545, 500]], [[576, 471], [669, 471], [669, 569], [619, 569], [619, 609], [531, 609], [531, 531], [576, 531]]],
	"garden": ["poly", [[150, 60], [310, 40], [350, 120], [300, 190], [170, 180]], [[205, 90], [278, 80], [298, 118], [268, 148], [208, 144]]],
	"tanks": ["circle", [372, 535, 84], []],
	"hotel": ["poly", [[770, 470], [890, 455], [905, 560], [870, 640], [765, 625]], [[808, 503], [860, 496], [868, 556], [846, 598], [802, 592]]],
}
const BRIDGES := {"plank": [[[225, 475], [332, 345]], [[452, 362], [562, 458]], [[285, 180], [322, 222]], [[380, 380], [374, 460]], [[690, 560], [778, 560]]], "cable": [[[398, 215], [520, 145]], [[140, 432], [205, 172]], [[335, 100], [512, 110]]], "lift": [[[655, 155], [790, 268]], [[815, 360], [825, 475]]], "wash": [[[685, 485], [768, 360]], [[448, 545], [512, 550]], [[228, 530], [300, 533]]], "stairs": [[[898, 330], [985, 425]], [[893, 520], [938, 512]]], "crane": [[[1040, 395], [1046, 340], [1034, 285], [1060, 225]]]}


const DOOR := [111, 47]  # the red door, also in data/shrines.json


func _init() -> void:
	var d: Variant = load("res://design/drawing.gd").new()
	d.shift = Vector2(3.0, 30.0)
	var pieces: Array = []
	var solids: Array = []
	for name: String in TOWERS:
		var tower: Array = TOWERS[name]
		pieces.append(d.piece("ledge", tower[0], tower[1], {"tower": name}))
		if tower[2]: solids.append(d.piece("core", "poly", tower[2], {"tall": true, "tower": name}))
	var arc: Array = []  # the loft is open at the back: pigeons in, people too
	for i in 25:
		var way := deg_to_rad(-135.0 + 17.0 + 326.0 * i / 24.0)
		arc.append([380 + cos(way) * 52, 290 + sin(way) * 52])
	solids.append(d.piece("core", "line", arc, {"tall": true, "tower": "loft", "width": 20, "bend": false}))
	solids.append(d.piece("core", "circle", [372, 535, 40], {"tall": true, "tower": "tanks"}))
	pieces.append(d.piece("pad", "circle", [1040, 500, 112], {"tower": "pad"}))
	pieces.append(d.piece("ledge", "poly", [[1020, 165], [1110, 165], [1110, 235], [1020, 235]], {"tower": "crane"}))
	for how: String in BRIDGES:
		for line: Array in BRIDGES[how]:
			pieces.append(d.piece("bridge", "line", line, {"width": 19 if how != "crane" else 17, "how": how, "bend": how == "crane"}))
	pieces.append(d.room(DOOR, Vector2i(-2, -3), Vector2i(3, 1)))
	for b: Array in [["vent", 128, 606, 14, 8, -30], ["vent", 312, 338, 14, 9, 40], ["vent", 640, 91, 16, 8, 0], ["vent", 896, 356, 16, 8, 0], ["vent", 560, 628, 18, 8, 0], ["vent", 690, 575, 8, 16, 0], ["vent", 1100, 585, 16, 10, -50], ["vent", 952, 560, 16, 10, 50]]:
		solids.append(d.box(b[0], b[1], b[2], b[3], b[4], b[5]))
	var groups: Array = []
	var many := {}
	for g: Array in [["r", 85, 500, "regular", 12, 1], ["q", 150, 438, "regular", 12, 1], ["g", 222, 530, "grunt", 12, 2], ["g", 302, 300, "grunt", 12, 2], ["w", 380, 210, "regular", 12, 1], ["g", 460, 295, "grunt", 12, 1], ["q", 372, 372, "regular", 12, 1],
			["g", 515, 185, "grunt", 12, 2], ["q", 590, 94, "regular", 12, 1], ["r", 665, 125, "regular", 12, 1], ["w", 560, 230, "regular", 12, 1], ["g", 778, 300, "grunt", 12, 1], ["q", 892, 305, "regular", 12, 1], ["e", 830, 351, "elite", 12, 1],
			["g", 561, 490, "grunt", 12, 2], ["w", 625, 455, "regular", 12, 1], ["g", 685, 530, "grunt", 12, 1], ["q", 634, 612, "regular", 12, 1], ["g", 515, 575, "grunt", 12, 2],
			["g", 180, 90, "grunt", 12, 2], ["q", 322, 95, "regular", 12, 1], ["w", 240, 168, "regular", 12, 1],
			["g", 372, 472, "grunt", 12, 2], ["w", 432, 565, "regular", 12, 1], ["r", 320, 580, "regular", 12, 1],
			["g", 795, 480, "grunt", 12, 2], ["q", 885, 500, "regular", 12, 1], ["e", 880, 575, "elite", 12, 1], ["g", 785, 610, "grunt", 12, 2]]:
		many[g[0]] = many.get(g[0], 0) + 1
		groups.append({"key": "%s%d" % [g[0], many[g[0]]], "at": d.tile(g[1], g[2]), "tier": g[3], "rank": g[4], "count": g[5]})
	groups.append({"key": "B", "at": d.tile(1062, 512), "tier": "boss", "rank": 13, "count": 1})
	var plan := {"start": d.tile(88, 580), "vault": [], "relays": [], "caches": [d.tile(155, 608), d.tile(666, 178), d.tile(1090, 220), d.tile(300, 60), d.tile(372, 605)], "landmarks": [d.tile(1040, 220)],
		"marks": {"bulb": [d.tile(380, 290), d.tile(515, 622), d.tile(830, 212), d.tile(170, 162), d.tile(845, 618)], "switch": [d.tile(1000, 455)], "note": [d.tile(82, 555), d.tile(400, 312), d.tile(560, 453)]},
		"gates": [], "groups": groups, "land": {"frame": d.frame(), "pieces": pieces, "solids": solids}}
	d.save("cornices", plan, 128)
	quit()
