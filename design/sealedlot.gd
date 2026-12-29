extends SceneTree
## Turns the drawing of Sealed Lot (design/shapes2.html, 10 pixels a tile) into data/plans/sealedlot.json.
## godot --headless --path . -s res://design/sealedlot.gd

const DOOR := [67, 39]  # the red door, also in data/shrines.json


func _init() -> void:
	var d: Variant = load("res://design/drawing.gd").new()
	d.scale = 10.0
	d.shift = Vector2(3, 29)
	var pieces: Array = [
		d.piece("room", "poly", d.arc(380, 160, 60, 300, 22, 158, 14), {"hall": "auction"}), d.piece("lane", "line", [[380, 440], [380, 600]], {"width": 54, "hall": "way", "bend": false}),
		d.piece("lane", "line", [[200, 110], [320, 110]], {"width": 40, "hall": "way", "bend": false}), d.piece("room", "poly", d.rect(70, 50, 170, 130), {"hall": "kitchen"}),
		d.piece("lane", "line", [[440, 100], [520, 100]], {"width": 40, "hall": "way", "bend": false}), d.piece("room", "poly", d.rect(510, 50, 130, 100), {"hall": "store"}),
		d.piece("lane", "line", [[150, 170], [150, 250], [200, 290]], {"width": 40, "hall": "way", "bend": false}),
		d.piece("ramp", "line", [[620, 300], [840, 230]], {"width": 50, "hall": "deck", "bend": false}), d.piece("deck", "poly", [[810, 80], [1100, 60], [1110, 300], [840, 320]], {"hall": "deck"}),
		d.piece("ramp", "line", [[980, 300], [980, 410]], {"width": 64, "hall": "deck", "bend": false}), d.piece("deck", "poly", [[820, 400], [1110, 390], [1100, 640], [850, 650]], {"hall": "deck"}),
		d.piece("room", "poly", d.rect(290, 580, 180, 90), {"hall": "coats"}), d.piece("stage", "circle", [380, 130, 76], {"hall": "stage"}),
		d.room(DOOR, Vector2i(0, -3), Vector2i(4, 4))]
	var solids: Array = []
	for r: int in [110, 155, 200, 245]:
		for side: Array in [[34, 82], [98, 146]]:
			solids.append(d.piece("bench", "poly", d.arc(380, 160, r, r + 13, side[0], side[1], 7)))
	for c: Array in [[878, 130], [878, 190], [1038, 110], [1038, 170], [1038, 235], [898, 450], [1048, 440], [898, 600]]:
		solids.append(d.box("car", c[0], c[1], 48, 21, 30))
	for y: int in [88, 138]:
		solids.append(d.box("counter", 135, y, 70, 16, 0))
	var groups: Array = d.crowd([[380, 520, 2], [320, 610, 2], [440, 610, 2], [210, 150, 2], [210, 75, 2], [575, 125, 2], [380, 240, 2], [240, 345, 2], [518, 345, 2], [300, 425, 2], [460, 425, 2], [150, 230, "regular", 1, "k"], [590, 255, 2], [720, 268, 2],
		[960, 100, 2], [960, 200, 2], [885, 280, 2], [1070, 275, 2], [980, 360, 2], [900, 525, 2], [1065, 500, 2], [1040, 610, 2], [560, 300, "elite", 1, "e"], [950, 150, "elite", 1, "e"]], 13, ["m", "g"])
	groups.append({"key": "B", "at": d.tile(985, 535), "tier": "boss", "rank": 14, "count": 1})
	d.save("sealedlot", {"start": d.tile(380, 654), "vault": [], "relays": [], "caches": [d.tile(80, 60), d.tile(530, 65), d.tile(1090, 75), d.tile(865, 640)], "landmarks": [d.tile(1085, 625)],
		"marks": {"lot": [d.tile(330, 115), d.tile(380, 90), d.tile(430, 115)], "note": [d.tile(300, 595), d.tile(85, 165), d.tile(525, 140)]},
		"gates": [], "groups": groups, "land": {"frame": d.frame(), "walls": true, "pieces": pieces, "solids": solids}}, 128)
	quit()
