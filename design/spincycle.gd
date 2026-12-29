extends SceneTree
## Turns the drawing of the Spin Cycle (design/shapes2.html, 10 pixels a tile) into data/plans/spincycle.json.
## godot --headless --path . -s res://design/spincycle.gd


func _init() -> void:
	var d: Variant = load("res://design/drawing.gd").new()
	d.scale = 10.0
	d.shift = Vector2(18, 29)
	var pieces: Array = [
		d.piece("room", "poly", d.rect(60, 250, 190, 190), {"hall": "shop"}), d.piece("room", "poly", d.rect(240, 290, 370, 110), {"hall": "dryers"}),
		d.piece("room", "poly", d.rect(290, 90, 220, 150), {"hall": "cards"}), d.piece("room", "poly", d.rect(290, 450, 220, 150), {"hall": "counting"}),
		d.piece("room", "poly", d.rect(580, 95, 230, 110), {"hall": "loft"}), d.piece("drum", "circle", [850, 345, 128], {"hall": "drum"})]
	for line: Array in [[[[400, 230], [400, 300]], 42, "way"], [[[400, 390], [400, 460]], 42, "way"], [[[500, 150], [590, 150]], 40, "way"], [[[700, 195], [700, 300]], 38, "way"],
			[[[500, 540], [700, 540], [700, 390]], 44, "alley"], [[[600, 345], [740, 345]], 60, "way"], [[[700, 290], [700, 400]], 44, "way"]]:
		pieces.append(d.piece("lane", "line", line[0], {"width": line[1], "hall": line[2], "bend": false}))
	var solids: Array = []
	for x: int in [275, 325, 460, 510, 560]:
		for y: int in [306, 384]:
			solids.append(d.piece("dryer", "circle", [x, y, 14]))
	for t: Array in [[340, 140], [430, 140], [340, 510], [430, 510]]:
		solids.append(d.piece("table", "circle", [t[0], t[1], 18]))
	solids.append(d.box("counter", 98, 335, 90, 16, 90))
	for x: int in [640, 700, 760]:
		solids.append(d.box("basket", x, 118, 22, 14, 0))
	var groups: Array = d.crowd([[190, 300, 2], [190, 400, 2], [240, 345, "elite", 1, "e"], [590, 385, "elite", 1, "e"], [290, 345, 2], [440, 345, 2], [560, 345, 2], [385, 185, 3], [475, 195, 2], [385, 560, 3], [330, 575, "elite", 1, "e"], [475, 480, 2], [640, 175, 3], [720, 145, "elite", 1, "e"], [700, 250, 2],
		[590, 540, 2], [700, 470, 2], [780, 280, 2], [790, 420, 2]], 5, ["g", "s"])
	groups.append({"key": "B", "at": d.tile(860, 345), "tier": "boss", "rank": 5, "count": 1})
	d.save("spincycle", {"start": d.tile(90, 415), "vault": [], "relays": [], "caches": [d.tile(305, 225), d.tile(790, 110), d.tile(495, 465)], "landmarks": [d.tile(520, 540)],
		"marks": {"jacket": [d.tile(362, 372)], "bag": [d.tile(300, 125), d.tile(790, 165), d.tile(660, 540)], "ledger": [d.tile(480, 578)], "note": [d.tile(150, 268), d.tile(320, 112), d.tile(795, 185)]},
		"gates": [], "groups": groups, "land": {"frame": d.frame(), "walls": true, "pieces": pieces, "solids": solids}}, 128)
	quit()
