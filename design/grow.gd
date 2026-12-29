extends SceneTree
## Turns the drawing of The Grow (design/shapes.html, in its own pixels) into data/plans/thegrow.json.
## godot --headless --path . -s res://design/grow.gd

const MAIN := "M70 330C130 300 150 380 215 365S300 270 370 300S450 400 540 370S640 250 730 290S820 410 910 385S1000 330 1050 350"
const SIDE := "M215 365C215 270 170 230 175 150M175 150C260 90 300 130 370 125M370 125C420 180 350 220 370 300M370 125C450 60 520 90 590 120M590 120C640 170 600 230 560 370M590 120C690 70 760 100 830 130M830 130C880 190 830 250 860 380M215 365C180 440 230 470 215 520M215 520C290 580 350 560 420 520M420 520C440 460 400 420 440 350M420 520C500 590 590 560 650 510M650 510C640 440 700 400 690 280M650 510C740 580 800 560 870 530M870 530C900 480 860 440 910 385M860 140C900 170 930 190 985 225M985 225C960 290 930 330 910 385M318 562C315 590 318 620 320 645"
const SMALL := "M830 130C910 90 960 110 1010 90M70 330C60 400 90 440 70 490M540 370C545 420 520 430 530 455M730 290C745 240 720 225 725 200"
const STREAM := "M95 322C140 310 160 372 215 358S300 262 370 292S450 392 540 362S640 242 730 282S820 402 910 377S985 332 1010 338"
const HALLS := {
	"moss": "M125 130c15-40 75-55 105-25s25 70-15 85-105-15-90-60z", "vines": "M315 105c25-35 85-30 110 0s5 55-35 65-95-35-75-65z", "caps": "M535 95c30-35 95-25 115 10s-5 65-50 70-90-45-65-80z", "roots": "M770 110c20-40 95-45 120-5s0 70-45 75-90-35-75-70z",
	"kelp": "M155 505c15-35 90-45 120-10s5 70-45 75-90-30-75-65z", "husks": "M365 500c25-30 95-30 115 5s-15 60-55 65-85-35-60-70z", "thorns": "M595 490c20-35 90-40 115 0s0 65-50 70-85-35-65-70z", "bulbs": "M810 510c25-35 95-35 120 5s-15 65-60 65-85-35-60-70z",
	"lamps": "M485 340c20-40 100-45 130-5s10 75-55 80-95-35-75-75z", "head": "M1000 320c25-55 110-60 140-5s10 105-50 115-115-55-90-110z",
	"nursery": "M930 210c20-38 85-38 108 0s-5 62-48 64-82-28-60-64z", "compost": "M268 632c20-35 85-35 105 0s-10 60-50 62-78-28-55-62z"}
const MIDDLES := {"moss": [175, 142], "vines": [372, 132], "caps": [592, 125], "roots": [830, 122], "kelp": [215, 522], "husks": [422, 520], "thorns": [655, 516], "bulbs": [870, 526]}
const ROOTS := "M150 165q30-20 60 5M340 135q30-25 70 5M615 535q30-40 75-10M835 550q25-35 75-20M190 540q30-30 65-10M508 342q30 22 62 14"
const DOOR := [107, 36]  # the red door, also in data/shrines.json


func _init() -> void:
	var d: Variant = load("res://design/drawing.gd").new()
	d.shift = Vector2(2.0, 27.0)
	var pieces: Array = []
	for part: Array in [[MAIN, 46.0], [SIDE, 32.0], [SMALL, 22.0]]:
		for line: Array in d.lines(part[0]):
			pieces.append({"kind": "tunnel", "line": d.points(line), "width": snappedf(part[1] / d.scale, 0.01), "round": true, "bend": false})
	for hall: String in HALLS:
		var outline: Array = d.lines(HALLS[hall], 6)[0]
		outline.pop_back()
		pieces.append({"kind": "hall", "hall": hall, "poly": d.points(outline)})
	for p: Array in [[70, 330, 36], [70, 495, 24], [530, 462, 22], [725, 196, 24], [1018, 90, 27]]:
		pieces.append(d.piece("pocket", "circle", p))
	pieces.append(d.room(DOOR, Vector2i(1, -3), Vector2i(5, 3)))
	var solids: Array = []
	for hall: String in MIDDLES:
		var m: Array = MIDDLES[hall]
		var turn := float(hash(hall) % 50 - 25)
		solids.append(d.box("bed", m[0] - 16, m[1] - 13, 30, 10, turn, {"hall": hall}))
		solids.append(d.box("bed", m[0] + 18, m[1] + 15, 26, 10, turn, {"hall": hall}))
	solids.append(d.piece("lamp", "circle", [572, 392, 9], {"tall": true}))
	solids.append(d.box("bed", 1052, 292, 30, 10, -12, {"hall": "head"}))
	solids.append(d.box("bed", 1112, 322, 28, 10, 62, {"hall": "head"}))
	var ground := Land.new()
	ground._read({"pieces": pieces.filter(func(p: Dictionary) -> bool: return p.kind != "rock"), "solids": solids}, 128.0)
	var guard := func(key: String, x: float, y: float, tier: String, rank: int, count: int, folk := "") -> Dictionary:
		var g := {"key": key, "at": d.tile(x, y), "tier": tier, "rank": rank, "count": count}
		if folk: g.folk = folk
		return g
	var groups: Array = []
	for row: Array in [["moss", 9, 9, 200, 112, 185, 178], ["kelp", 9, 9, 178, 516, 250, 545], ["vines", 9, 10, 338, 95, 398, 160], ["husks", 10, 10, 392, 545, 456, 505], ["caps", 10, 10, 556, 92, 626, 150], ["thorns", 10, 11, 624, 486, 690, 545],
			["roots", 11, 11, 800, 90, 868, 152], ["bulbs", 11, 11, 838, 552, 908, 510]]:
		groups.append(guard.call(row[0] + "1", row[3], row[4], "grunt", row[1], 2, row[0]))
		groups.append(guard.call(row[0] + "2", row[5], row[6], "regular", row[2], 1, row[0]))
		var best := Vector2.ZERO  # a third group, as far from the others as the hall allows
		var apart := 0.0
		for i in 32:
			var at := Vector2(MIDDLES[row[0]][0], MIDDLES[row[0]][1]) + Vector2.from_angle(TAU * i / 32.0) * 42.0
			var from := minf(at.distance_to(Vector2(row[3], row[4])), at.distance_to(Vector2(row[5], row[6])))
			var spot: Array = d.t([at.x, at.y])
			if from > apart and ground.gap(Vector2(spot[0], spot[1]) * 2.0 - Vector2(128, 128)) > 1.4 and ground.on(Vector2(spot[0], spot[1]) * 2.0 - Vector2(128, 128)):
				apart = from
				best = at
		groups.append(guard.call(row[0] + "3", best.x, best.y, "grunt", row[1], 2, row[0]))
	groups.append_array([guard.call("g1", 290, 305, "regular", 9, 1), guard.call("g2", 520, 380, "regular", 10, 1), guard.call("g3", 765, 312, "regular", 10, 1), guard.call("g4", 940, 372, "elite", 11, 1), guard.call("n1", 1010, 215, "grunt", 11, 2), guard.call("n2", 960, 240, "regular", 11, 1), guard.call("c1", 300, 650, "grunt", 10, 2), guard.call("c2", 345, 635, "regular", 10, 1), guard.call("B", 1078, 355, "boss", 11, 1)])
	var plan := {"start": d.tile(70, 330), "vault": [], "relays": [], "caches": [d.tile(70, 495), d.tile(530, 462), d.tile(736, 188), d.tile(1000, 255), d.tile(322, 675)], "landmarks": [d.tile(1000, 90)],
		"marks": {"hall": MIDDLES.values().map(func(m: Array) -> Array: return d.tile(m[0], m[1] + 1)), "note": [d.tile(86, 342), d.tile(720, 210), d.tile(985, 352)]},
		"gates": [], "groups": groups, "land": {"frame": d.frame(), "walls": true, "pieces": pieces, "solids": solids, "stream": d.points(d.lines(STREAM)[0]), "roots": d.lines(ROOTS).map(d.points)}}
	d.save("thegrow", plan, 128)
	quit()
