class_name WallPieces
extends RefCounted
## What hangs on and stands against the walls of the Cold Sites. Every place has a list of its own, and the same piece
## never shows up again within the next three. A whole place becomes a few meshes, so it costs next to nothing to draw.

const APART := 3  # how many others stand between two of the same
const TALL := 1.4  # just below the top of a wall

## Each place: the metal it is made of, its light, and what there is. An empty name is a bare stretch of wall.
const PLACES := {
	"cleanroom": {"gap": 3.0, "metal": "54707c", "light": "7fe8ff", "kinds": ["cabinet", "pane", "", "vent", "sink", "screen", "suits", "tubes", ""]},
	"showroom": {"gap": 2.6, "metal": "8a6a38", "light": "ffc8e4", "kinds": ["glass", "gowns", "", "torso", "jewels", "poster", "shoes", "", "price", "curtain", "bust"]},
	"army": {"gap": 3.1, "metal": "4c5444", "light": "ffd23f", "kinds": ["locker", "stripes", "", "rifles", "board", "fuse", "helmets", "vent", "cable", ""]},
	"noon": {"gap": 3.4, "metal": "8a7a58", "light": "ffdc88", "kinds": ["mirror", "", "gauge", "goggles", "pipes", "bottles", "fuse", "board", ""]},
	"shift": {"gap": 3.3, "metal": "6a6458", "light": "ffd890", "kinds": ["cards", "tube", "", "clock", "aprons", "hose", "fuse", "board", "radiator", ""]},
	"waterline": {"gap": 2.8, "metal": "46606a", "light": "4fd0ff", "kinds": ["rack", "pipes", "", "ring", "gauge", "cable", "vent", "screen", ""]},
	"claims": {"gap": 2.6, "metal": "7a6248", "light": "ffc870", "kinds": ["shelf", "umbrellas", "coats", "shelf", "cases", "", "board", "clock"]},
	"quietcar": {"gap": 2.4, "metal": "54506a", "light": "ffd890", "kinds": ["night", "night", "seat", "night", "map", "rack_bags", "night", "curtain"]},
	"pressure": {"gap": 3.0, "metal": "747a82", "light": "ff8a3c", "kinds": ["plates", "stripes", "", "gauge", "pipes", "hose", "arms", "board", "vent", ""]},
	"review": {"gap": 3.2, "metal": "7a5c40", "light": "ffd890", "kinds": ["portrait", "", "drawers", "lamp", "chart", "books", "", "clock", "bust", "curtain"]},
}


static func dress(parent: Node3D, arena: Arena, place: String) -> void:
	if not PLACES.has(place):  # Detail dresses the others
		return
	var how: Dictionary = PLACES[place]
	var d := Detail.new()
	for r in arena.tall:
		if r in arena.trains or arena.is_door(r) or RoomBuilder._hides_room(arena, r):  # nothing stands taller than a low wall
			continue
		for along: bool in [true, false]:
			var before: Array[String] = []
			for i in int((r.size.x if along else r.size.y) / float(how.gap)):
				var step := (i + 0.5) * float(how.gap)
				var at := Vector2(r.position.x + step, r.end.y) if along else Vector2(r.end.x, r.position.y + step)
				if not arena.is_open(arena.cell(at + (Vector2(0, 0.5) if along else Vector2(0.5, 0)))):
					continue
				var kind := pick(how.kinds, at, before)
				before.append(kind)
				if kind:
					_draw(d, kind, at, along, absi(hash(at * 3.0)), Color(str(how.metal)), Color(str(how.light)))
	d.build(parent, false)


## The next piece along a wall: by chance, but never one of the last few.
static func pick(kinds: Array, at: Vector2, before: Array[String]) -> String:
	var start := absi(hash(at))
	var late := before.slice(maxi(0, before.size() - APART))
	for i in kinds.size():
		var kind: String = kinds[(start + i) % kinds.size()]
		if not kind in late:
			return kind
	return ""


## Parts are given as seen from the front: how far to the side, how high, how far out from the wall.
static func _draw(d: Detail, kind: String, at: Vector2, along: bool, n: int, metal: Color, light: Color) -> void:
	var spot := func(side: float, y: float, out: float) -> Vector3:
		return Vector3(at.x + (side if along else out), y, at.y + (out if along else side))
	var part := func(side: float, y: float, wide: float, high: float, out: float, deep: float, color: Color) -> void:
		d.box(spot.call(side, y, out + deep / 2.0), Vector3(wide, high, deep) if along else Vector3(deep, high, wide), color)
	var glow := func(side: float, y: float, wide: float, high: float, out: float, color: Color, power := 1.4) -> void:
		d.lit(spot.call(side, y, out), Vector3(wide, high, 0.02) if along else Vector3(0.02, high, wide), color, power)
	var dark := metal.darkened(0.55)
	var pale := metal.lightened(0.35)
	var cloth: Array[Color] = [Color("a04038"), Color("3f5f88"), Color("6a7a4a"), Color("b89048"), Color("5a4a68"), Color("c8c0b0")]
	match kind:
		"locker", "cabinet":
			part.call(0.0, 0.7, 1.3, 1.4, 0.0, 0.3, metal)
			for x: float in [-0.32, 0.32]:
				part.call(x, 0.7, 0.58, 1.26, 0.3, 0.02, metal.lightened(0.1))
				part.call(x + 0.2, 0.7, 0.04, 0.2, 0.32, 0.03, pale)
				for y: float in [1.1, 1.18]:
					part.call(x, y, 0.3, 0.025, 0.32, 0.006, dark)
			glow.call(-0.32, 0.95, 0.16, 0.06, 0.335, light)
		"stripes":
			for i in 7:
				part.call(-0.72 + i * 0.24, 0.3, 0.22, 0.24, 0.0, 0.03, Color("d8a020") if i % 2 == 0 else Color("20221c"))
			part.call(0.0, 0.46, 1.7, 0.05, 0.0, 0.05, dark)
		"rifles":
			part.call(0.0, 0.75, 1.5, 1.1, 0.0, 0.06, dark)
			for i in 5:
				if (n >> i) % 4:
					part.call(-0.56 + i * 0.28, 0.75, 0.05, 0.95, 0.08, 0.05, Color("2a2e34"))
					part.call(-0.56 + i * 0.28, 0.42, 0.08, 0.3, 0.08, 0.07, Color("6a5038"))
			part.call(0.0, 1.0, 1.5, 0.05, 0.06, 0.12, metal)
		"helmets":
			for y: float in [0.6, 1.1]:
				part.call(0.0, y - 0.04, 1.5, 0.05, 0.0, 0.34, metal)
				for i in 4:
					if (n >> (i + int(y * 10.0))) % 3:
						part.call(-0.54 + i * 0.36, y + 0.12, 0.26, 0.24, 0.04, 0.26, Color("5c6450"))
						part.call(-0.54 + i * 0.36, y + 0.1, 0.2, 0.06, 0.3, 0.012, Color("14161a"))
		"board":
			part.call(0.0, 0.85, 1.3, 0.85, 0.0, 0.05, Color("6a5038"))
			part.call(0.0, 0.85, 1.2, 0.75, 0.05, 0.01, Color("a08058"))
			for i in 6:
				var h := (n >> i) % 5
				part.call(-0.42 + (i % 3) * 0.42, 1.02 - (i / 3) * 0.34 + h * 0.01, 0.2 + h * 0.03, 0.24, 0.06, 0.006, [Color("e8e0c8"), Color("d8c878"), Color("c8dce0"), Color("e0b0a0"), Color("e8e8e0")][h])
				part.call(-0.42 + (i % 3) * 0.42, 1.12 - (i / 3) * 0.34, 0.03, 0.03, 0.066, 0.015, Color("c8322c"))
		"fuse":
			part.call(0.0, 0.8, 0.62, 0.85, 0.0, 0.16, metal)
			part.call(0.0, 0.8, 0.5, 0.7, 0.16, 0.012, metal.darkened(0.2))
			for i in 3:
				glow.call(-0.14 + i * 0.14, 1.04, 0.06, 0.06, 0.18, [Color("5dff9a"), light, Color("ff5a3c")][(n >> i) % 3])
				part.call(-0.14 + i * 0.14, 0.72, 0.05, 0.16, 0.172, 0.05, dark)
			for x: float in [-0.16, 0.16]:
				d.rod(spot.call(x, 0.2, 0.05), 0.025, 0.4, dark)
		"vent":
			part.call(0.0, 1.05, 1.2, 0.55, 0.0, 0.06, metal)
			for i in 5:
				part.call(0.0, 0.85 + i * 0.1, 1.05, 0.04, 0.06, 0.03, dark)
			part.call(0.35, 0.68, 0.05, 0.16 + (n % 3) * 0.06, 0.07, 0.006, Color("c8c0a0"))  # a strip of paper in the draft
		"cable":
			part.call(0.0, 1.2, 2.4, 0.05, 0.0, 0.2, metal)
			for i in 3:
				d.rod(spot.call(0.0, 1.26, 0.05 + i * 0.055), 0.024, 2.4, [Color("20242a"), Color("a04038"), Color("3f5f88")][i], "x" if along else "z")
			d.rod(spot.call(-0.7 + (n % 3) * 0.6, 0.6, 0.04), 0.022, 1.2, Color("20242a"))
		"glass":  # a tall mirror in a brass frame, one of them already cracked
			part.call(0.0, 0.76, 0.9, 1.2, 0.0, 0.06, metal)
			glow.call(0.0, 0.76, 0.76, 1.06, 0.07, Color("b8a8d0"), 0.4)
			if n % 5 == 0:
				part.call(0.1, 0.8, 0.02, 0.7, 0.075, 0.004, dark)
				part.call(0.2, 0.95, 0.24, 0.02, 0.075, 0.004, dark)
		"gowns":  # evening wear, and one hanger that is empty
			d.rod(spot.call(0.0, 1.32, 0.16), 0.022, 1.7, pale, "x" if along else "z")
			for i in 6:
				if i != n % 6:
					var long := 0.8 + 0.2 * float((n >> i) % 2)
					part.call(-0.7 + i * 0.28, 1.28 - long / 2.0, 0.2, long, 0.05, 0.2, [Color("a02850"), Color("2c2858"), Color("d8c8b0"), Color("18181e"), Color("6a2a78"), Color("b08838")][(n + i) % 6])
		"torso":  # an alcove with half a model in it
			part.call(0.0, 0.72, 1.0, 1.2, 0.0, 0.05, Color("2a1c28"))
			part.call(0.0, 0.2, 0.5, 0.12, 0.05, 0.3, metal)
			part.call(0.0, 0.56, 0.34, 0.6, 0.08, 0.18, Color("e8d8cc"))
			if n % 3:
				part.call(0.0, 1.03, 0.2, 0.24, 0.08, 0.18, Color("e8d8cc"))
			glow.call(0.0, 1.27, 0.8, 0.04, 0.07, light)
		"jewels":  # a case with very little in it, lit very well
			part.call(0.0, 0.3, 1.2, 0.6, 0.0, 0.3, Color("2c1c2c"))
			part.call(0.0, 0.62, 1.26, 0.05, 0.0, 0.33, metal)
			glow.call(0.0, 0.92, 1.1, 0.5, 0.02, Color("ffe8c8"), 0.6)
			for i in 3:
				part.call(-0.36 + i * 0.36, 0.72, 0.1, 0.14, 0.1, 0.1, Color("18181e"))
				glow.call(-0.36 + i * 0.36, 0.8, 0.04, 0.04, 0.21, [Color("7fe8ff"), Color("ff6aa8"), Color("ffe06a")][(n + i) % 3], 2.2)
		"poster":  # next season
			part.call(0.0, 0.8, 0.86, 1.14, 0.0, 0.04, Color("18141c"))
			var tint: Color = [Color("d83a78"), Color("3a78c8"), Color("e0a030")][n % 3]
			glow.call(0.0, 0.8, 0.78, 1.06, 0.045, tint.darkened(0.45), 0.5)
			part.call(0.0, 0.7, 0.2, 0.62, 0.055, 0.01, Color("f0e4dc"))
			part.call(0.0, 1.1, 0.13, 0.15, 0.055, 0.01, Color("f0e4dc"))
			glow.call(0.0, 0.34, 0.6, 0.07, 0.06, tint.lightened(0.3), 1.2)
		"shoes":  # always one missing
			for row in 3:
				part.call(0.0, 0.35 + row * 0.38, 1.3, 0.04, 0.0, 0.24, metal)
				for i in 4:
					if (n >> (row * 2 + i)) % 5:
						part.call(-0.45 + i * 0.3, 0.42 + row * 0.38, 0.09, 0.1, 0.05, 0.17, [Color("c03050"), Color("18181e"), Color("e0d0b8"), Color("3a3a88")][(n + i + row) % 4])
		"price":  # what a life costs, monthly
			part.call(0.0, 0.85, 1.1, 0.5, 0.0, 0.05, Color("18141c"))
			for i in 4:
				glow.call(-0.36 + i * 0.24, 0.9, 0.14, 0.2, 0.055, light, 1.3)
			glow.call(0.0, 0.7, 0.8, 0.03, 0.055, metal.lightened(0.3), 0.9)
		"mirror":
			part.call(0.0, 0.8, 1.6, 1.0, 0.0, 0.08, metal.darkened(0.2))
			glow.call(0.0, 0.8, 1.42, 0.82, 0.09, light, 0.75)
			part.call(0.0, 0.8, 0.04, 0.84, 0.095, 0.02, metal)
		"goggles":
			part.call(0.0, 1.05, 1.3, 0.06, 0.0, 0.08, Color("6a5038"))
			for i in 4:
				if (n >> i) % 4:
					part.call(-0.48 + i * 0.32, 0.94, 0.02, 0.16, 0.05, 0.02, dark)
					for x: float in [-0.055, 0.055]:
						part.call(-0.48 + i * 0.32 + x, 0.82, 0.09, 0.09, 0.04, 0.05, Color("2a2420"))
			part.call(0.0, 0.42, 0.9, 0.4, 0.0, 0.03, Color("e8c040"))
			part.call(0.0, 0.42, 0.26, 0.26, 0.03, 0.01, Color("20221c"))
		"gauge":
			for i in 2:
				var x := -0.3 + i * 0.6
				d.rod(spot.call(x, 0.95 - i * 0.15, 0.07), 0.2, 0.14, metal, "z" if along else "x")
				glow.call(x, 0.95 - i * 0.15, 0.24, 0.24, 0.145, Color("f0ead8"), 0.7)
				part.call(x + 0.03, 0.98 - i * 0.15, 0.03, 0.13, 0.155, 0.008, Color("c8322c"))
				d.rod(spot.call(x, 0.35, 0.05), 0.035, 0.75, dark)
		"pipes":
			for i in 3:
				d.rod(spot.call(0.0, 0.35 + i * 0.32, 0.14), 0.07 + i * 0.015, 2.5, [metal, pale, metal.darkened(0.2)][i], "x" if along else "z")
			for x: float in [-0.85, 0.85]:
				part.call(x, 0.7, 0.07, 1.1, 0.0, 0.26, dark)
			d.rod(spot.call(0.1, 0.67, 0.3), 0.15, 0.04, Color("c0392b"), "z" if along else "x")
		"bottles":
			for i in 3:
				d.rod(spot.call(-0.4 + i * 0.4, 0.55, 0.19), 0.15, 1.1, [Color("3f6a88"), Color("a84a34"), Color("b8b0a0")][(n >> i) % 3])
				d.rod(spot.call(-0.4 + i * 0.4, 1.16, 0.19), 0.05, 0.12, dark)
			part.call(0.0, 0.8, 1.3, 0.05, 0.34, 0.03, metal)
		"cards":
			part.call(0.0, 0.8, 1.5, 0.95, 0.0, 0.1, Color("5a4634"))
			for i in 10:
				part.call(-0.56 + (i % 5) * 0.28, 1.0 - (i / 5) * 0.42, 0.17, 0.24 if (n >> i) % 3 else 0.1, 0.1, 0.02, Color("f0e4c0"))
		"tube":
			part.call(0.0, 1.12, 1.9, 0.14, 0.0, 0.06, dark)
			glow.call(0.0, 1.12, 1.7, 0.06, 0.075, light, 1.5)
		"clock":
			d.rod(spot.call(0.0, 0.95, 0.04), 0.34, 0.08, dark, "z" if along else "x")
			d.rod(spot.call(0.0, 0.95, 0.075), 0.29, 0.03, Color("ece8dc"), "z" if along else "x")
			part.call(0.0, 1.03, 0.035, 0.2, 0.092, 0.01, Color("20242a"))
			part.call(0.08, 0.95, 0.17, 0.035, 0.092, 0.01, Color("20242a"))
		"aprons", "coats", "suits":
			part.call(0.0, 1.25, 1.6, 0.07, 0.0, 0.07, metal)
			for i in 4:
				if (n >> i) % 4:
					var color := Color("e4ecee") if kind == "suits" else cloth[(n >> (i * 2)) % cloth.size()]
					var long := 0.62 + (n >> i) % 3 * 0.12
					part.call(-0.6 + i * 0.4, 1.2 - long / 2.0, 0.3, long, 0.05, 0.12, color)
					part.call(-0.6 + i * 0.4, 1.16, 0.36, 0.1, 0.04, 0.14, color.darkened(0.12))
		"hose":
			part.call(0.0, 0.8, 0.8, 0.8, 0.0, 0.14, Color("a82c28"))
			d.rod(spot.call(0.0, 0.82, 0.17), 0.29, 0.08, Color("d8d0bc"), "z" if along else "x")
			d.rod(spot.call(0.0, 0.82, 0.2), 0.12, 0.08, Color("a82c28"), "z" if along else "x")
			part.call(0.2, 0.36, 0.06, 0.3, 0.14, 0.05, Color("d8d0bc"))
		"radiator":
			for i in 8:
				part.call(-0.56 + i * 0.16, 0.42, 0.11, 0.62, 0.05, 0.13, pale)
			part.call(0.0, 0.76, 1.4, 0.05, 0.0, 0.24, metal)
		"rack":
			part.call(0.0, 0.68, 1.1, 1.36, 0.0, 0.3, Color("16222a"))
			for i in 9:
				if (n >> i) % 4:
					glow.call(-0.3 + (i % 3) * 0.3, 0.42 + (i / 3) * 0.32, 0.16, 0.05, 0.315, [Color("5dff9a"), light, Color("ffb13c")][(n >> i) % 3])
				part.call(0.0, 0.3 + (i / 3) * 0.32, 1.0, 0.02, 0.3, 0.02, metal)
		"ring":  # a lifebelt, for all the good it did
			for i in 10:
				var turn := i * TAU / 10.0
				part.call(cos(turn) * 0.32, 0.8 + sin(turn) * 0.32, 0.2, 0.2, 0.02, 0.12, Color("d8583c") if i % 5 < 3 else Color("e8e4d8"))
		"screen":
			part.call(0.0, 0.95, 1.1, 0.7, 0.0, 0.08, dark)
			glow.call(0.0, 0.95, 0.98, 0.58, 0.09, light.darkened(0.55), 0.8)
			for i in 4:
				glow.call(-0.36 + (n >> i) % 3 * 0.05, 1.14 - i * 0.12, 0.24 + (n >> (i * 2)) % 4 * 0.1, 0.035, 0.105, light, 1.3)
		"pane":  # something moves behind it, or it is the light
			part.call(0.0, 0.7, 1.5, 0.8, 0.0, 0.04, pale)
			glow.call(0.0, 0.7, 1.36, 0.66, 0.05, Color("3c7f98"), 0.9)
			part.call(-0.3 + (n % 4) * 0.2, 0.62, 0.22, 0.46, 0.055, 0.006, Color("1c4454"))
		"sink":
			part.call(0.0, 0.62, 1.2, 0.2, 0.0, 0.42, Color("dce8ec"))
			part.call(0.0, 0.725, 1.0, 0.012, 0.06, 0.3, Color("6a8a94"))
			for x: float in [-0.28, 0.28]:
				d.rod(spot.call(x, 0.9, 0.1), 0.025, 0.35, pale)
				part.call(x, 1.06, 0.045, 0.045, 0.1, 0.16, pale)
			part.call(0.0, 0.27, 0.12, 0.54, 0.0, 0.14, metal)
		"tubes":
			for i in 3:
				var x := -0.42 + i * 0.42
				d.rod(spot.call(x, 0.1, 0.2), 0.18, 0.2, metal)
				d.rod(spot.call(x, 1.24, 0.2), 0.18, 0.14, metal)
				d.lit(spot.call(x, 0.68, 0.2), Vector3(0.18, 0.96, 0.18), light.darkened(0.35), 0.7)
		"shelf":
			for y: float in [0.08, 0.55, 1.02]:
				part.call(0.0, y, 2.2, 0.05, 0.0, 0.34, metal)
				for i in 6:
					var h := absi(hash(Vector3(at.x + i, y, at.y)))
					if h % 6:
						var high := 0.14 + h % 5 * 0.05
						part.call(-0.9 + i * 0.36, y + 0.025 + high / 2.0, 0.18 + h / 5 % 3 * 0.05, high, 0.04, 0.22, cloth[h / 7 % cloth.size()])
			for x: float in [-1.08, 1.08]:
				part.call(x, 0.7, 0.05, 1.35, 0.0, 0.34, dark)
		"umbrellas":
			for i in 6:
				d.rod(spot.call(-0.55 + i * 0.22, 0.52, 0.12), 0.045, 0.85, cloth[(n >> i) % cloth.size()])
				d.rod(spot.call(-0.55 + i * 0.22, 1.0, 0.12), 0.018, 0.16, Color("6a5038"))
			part.call(0.0, 0.18, 1.4, 0.3, 0.02, 0.24, metal)
		"cases":
			var y := 0.0
			for i in 4:
				var high := 0.24 + (n >> i) % 3 * 0.05
				part.call(((n >> (i * 2)) % 5 - 2) * 0.05, y + high / 2.0, 0.95 - i * 0.12, high - 0.02, 0.03, 0.36 - i * 0.03, cloth[(n >> (i * 3)) % cloth.size()])
				part.call(0.0, y + high / 2.0, 0.18, 0.05, 0.36 - i * 0.03, 0.05, Color("2a2420"))
				y += high
		"night":  # a lit window, and the city going past
			part.call(0.0, 0.9, 1.6, 0.86, 0.0, 0.05, pale)
			part.call(0.0, 0.9, 1.44, 0.7, 0.05, 0.006, Color("141c34"))
			for i in 6:
				var high := 0.12 + (n >> i) % 5 * 0.07
				part.call(-0.6 + i * 0.24, 0.55 + high / 2.0, 0.2, high, 0.056, 0.004, Color("24304c"))
				if (n >> i) % 3 == 0:
					glow.call(-0.6 + i * 0.24, 0.55 + high * 0.6, 0.05, 0.05, 0.068, light, 1.6)
			part.call(0.0, 0.44, 1.7, 0.05, 0.0, 0.12, metal)
		"seat":
			part.call(0.0, 0.42, 1.3, 0.14, 0.0, 0.42, Color("5a2f3c"))
			part.call(0.0, 0.82, 1.3, 0.6, 0.0, 0.12, Color("6a3a48"))
			for x: float in [-0.68, 0.0, 0.68]:
				part.call(x, 0.62, 0.06, 0.26, 0.0, 0.4, metal)
		"map":
			part.call(0.0, 0.95, 1.4, 0.6, 0.0, 0.03, Color("e4e0d0"))
			for i in 3:
				part.call(0.0, 1.1 - i * 0.15, 1.2, 0.03, 0.03, 0.006, cloth[i])
				for k in 5:
					part.call(-0.5 + k * 0.25, 1.1 - i * 0.15, 0.05, 0.05, 0.036, 0.005, Color("20242a"))
		"rack_bags":
			part.call(0.0, 1.0, 1.9, 0.05, 0.0, 0.4, metal)
			for i in 4:
				if (n >> i) % 3:
					part.call(-0.66 + i * 0.44, 1.15, 0.34, 0.24, 0.05, 0.3, cloth[(n >> (i * 2)) % cloth.size()])
		"curtain":
			part.call(0.0, 1.34, 1.7, 0.05, 0.0, 0.12, Color("b8903c"))
			for i in 9:
				part.call(-0.72 + i * 0.18, 0.68, 0.15, 1.28, 0.02, 0.07 + (i % 2) * 0.05, Color("6a2436").lightened((i % 2) * 0.06))
		"plates":  # those that passed, and one that did not
			for i in 3:
				part.call(-0.6 + i * 0.6, 0.75, 0.52, 0.85, 0.0, 0.07, metal.lightened(0.15 - i * 0.08))
				for k in 4:
					part.call(-0.6 + i * 0.6 + (0.19 if k % 2 else -0.19), 0.42 + (k / 2) * 0.66, 0.05, 0.05, 0.07, 0.02, dark)
			glow.call(-0.6 + (n % 3) * 0.6, 0.78, 0.05, 0.6, 0.085, light, 1.5)
		"arms":  # spare ones, on hooks
			part.call(0.0, 1.25, 1.6, 0.06, 0.0, 0.08, dark)
			for i in 3:
				part.call(-0.5 + i * 0.5, 1.0, 0.18, 0.42, 0.04, 0.18, metal)
				d.rod(spot.call(-0.5 + i * 0.5, 0.76, 0.13), 0.08, 0.1, dark)
				part.call(-0.5 + i * 0.5, 0.52, 0.14, 0.38, 0.06, 0.14, pale)
				part.call(-0.5 + i * 0.5, 0.27, 0.2, 0.12, 0.05, 0.16, dark)
		"portrait":  # someone who used to matter
			part.call(0.0, 0.88, 0.95, 0.98, 0.0, 0.06, Color("b8903c"))
			part.call(0.0, 0.88, 0.8, 0.82, 0.06, 0.01, Color("2a2030"))
			part.call(0.0, 0.62, 0.5, 0.3, 0.07, 0.008, cloth[n % cloth.size()].darkened(0.3))
			part.call(0.0, 0.94, 0.22, 0.28, 0.07, 0.01, [Color("d8b8a0"), Color("8a6248"), Color("c49a78")][n % 3])
			part.call(0.0, 1.07, 0.26, 0.1, 0.075, 0.01, Color("3a302c") if n % 2 else Color("b8b4ac"))
			part.call(0.0, 0.33, 0.3, 0.06, 0.0, 0.03, Color("d8b860"))
		"drawers":
			part.call(0.0, 0.5, 1.6, 1.0, 0.0, 0.32, metal)
			for i in 6:
				part.call(-0.52 + (i % 3) * 0.52, 0.28 + (i / 3) * 0.42, 0.46, 0.36, 0.32, 0.02, metal.lightened(0.1))
				part.call(-0.52 + (i % 3) * 0.52, 0.28 + (i / 3) * 0.42, 0.12, 0.03, 0.34, 0.03, Color("d8b860"))
			part.call(-0.4 + (n % 3) * 0.3, 1.06, 0.4, 0.1, 0.06, 0.24, Color("e8e0c8"))
		"lamp":
			part.call(0.0, 0.95, 0.12, 0.4, 0.0, 0.06, Color("b8903c"))
			for x: float in [-0.2, 0.2]:
				part.call(x, 0.9, 0.2, 0.03, 0.05, 0.08, Color("b8903c"))
				d.lit(spot.call(x * 1.3, 1.05, 0.12), Vector3(0.13, 0.2, 0.13), light, 1.5)
		"chart":  # it goes down
			part.call(0.0, 0.9, 1.3, 0.8, 0.0, 0.04, Color("e8e4d8"))
			for i in 6:
				part.call(-0.48 + i * 0.19, 0.58 + (0.5 - i * 0.08) / 2.0, 0.13, 0.5 - i * 0.08, 0.04, 0.01, Color("3f6a88") if i < 5 else Color("c0392b"))
			part.call(0.0, 0.57, 1.16, 0.02, 0.04, 0.01, Color("20242a"))
		"books":
			part.call(0.0, 0.7, 1.7, 1.38, 0.0, 0.08, dark)
			for y: float in [0.05, 0.5, 0.95]:
				part.call(0.0, y, 1.7, 0.05, 0.08, 0.24, metal)
				for i in 11:
					var h := absi(hash(Vector3(at.x + i * 0.5, y, at.y)))
					if h % 8:
						part.call(-0.75 + i * 0.15, y + 0.17 + h % 4 * 0.02, 0.1 + h % 3 * 0.015, 0.28 + h % 4 * 0.04, 0.1, 0.18, cloth[h / 9 % cloth.size()].darkened(0.25))
		"bust":
			part.call(0.0, 0.4, 0.46, 0.8, 0.02, 0.42, Color("8a8478"))
			part.call(0.0, 0.93, 0.44, 0.26, 0.1, 0.24, Color("d0ccc0"))
			part.call(0.0, 1.17, 0.2, 0.26, 0.12, 0.2, Color("d0ccc0"))


# --- On tables and counters ------------------------------------------------------------------------------------------

## Something about every meter, never the same as one of the last three.
static func table(parent: Node3D, r: Rect2, top: float, kinds: Array) -> void:
	var along := r.size.x >= r.size.y
	var count := maxi(1, int(maxf(r.size.x, r.size.y)))
	var before: Array[String] = []
	var d := Detail.new()
	for i in count:
		var at := r.position + (Vector2((i + 0.5) * r.size.x / count, r.size.y / 2.0) if along else Vector2(r.size.x / 2.0, (i + 0.5) * r.size.y / count))
		var kind := pick(kinds, at, before)
		before.append(kind)
		if kind:
			_lay(d, kind, Vector3(at.x, top, at.y), absi(hash(at * 3.0)))
	d.build(parent, false)


static func _lay(d: Detail, kind: String, at: Vector3, n: int) -> void:
	var turn := (n % 9 - 4) * 0.12
	var put := func(x: float, y: float, z: float, size: Vector3, color: Color) -> void:
		d.box(at + Vector3(x, y, z).rotated(Vector3.UP, turn), size, color, turn)
	var colors: Array[Color] = [Color("a04038"), Color("3f5f88"), Color("6a7a4a"), Color("b89048"), Color("5a4a68")]
	var color := colors[n % colors.size()]
	match kind:
		"laptop":
			put.call(0.0, 0.02, 0.08, Vector3(0.44, 0.03, 0.3), Color("2a3038"))
			put.call(0.0, 0.17, -0.08, Vector3(0.44, 0.28, 0.03), Color("2a3038"))
			d.lit(at + Vector3(0, 0.17, -0.055).rotated(Vector3.UP, turn), Vector3(0.36, 0.2, 0.02), Color("8fd0ff"), 0.8)
		"papers", "papers2":
			for i in 3 + n % 3:
				put.call((n >> i) % 3 * 0.03, 0.015 + i * 0.03, (n >> (i + 2)) % 3 * 0.03, Vector3(0.3, 0.025, 0.4), Color("e8e2d0") if i % 2 == 0 else Color("cfc8b4"))
			if kind == "papers2":
				put.call(0.05, 0.17, 0.0, Vector3(0.1, 0.05, 0.1), color)  # what holds them down
		"lamp":
			d.rod(at + Vector3(0, 0.02, 0), 0.12, 0.04, Color("b8903c"))
			d.rod(at + Vector3(0, 0.18, 0), 0.02, 0.32, Color("b8903c"))
			d.lit(at + Vector3(0, 0.36, 0), Vector3(0.36, 0.1, 0.16), Color("5dc890"), 0.9)
		"files":
			for i in 4:
				put.call(-0.18 + i * 0.12, 0.17, 0.0, Vector3(0.1, 0.32, 0.26), colors[(n >> i) % colors.size()].darkened(0.2))
				put.call(-0.18 + i * 0.12, 0.2, 0.135, Vector3(0.06, 0.1, 0.01), Color("e8e2d0"))
		"mug":
			d.rod(at + Vector3(0.1, 0.07, 0.05), 0.06, 0.14, color)
			put.call(-0.14, 0.01, 0.0, Vector3(0.24, 0.015, 0.32), Color("e8e2d0"))
			put.call(-0.12, 0.03, 0.02, Vector3(0.02, 0.02, 0.2), Color("20242a"))
		"phone":
			put.call(0.0, 0.05, 0.0, Vector3(0.28, 0.1, 0.24), Color("20242a"))
			put.call(0.0, 0.13, -0.04, Vector3(0.34, 0.05, 0.08), Color("34383f"))
			d.lit(at + Vector3(0.08, 0.105, 0.07).rotated(Vector3.UP, turn), Vector3(0.04, 0.02, 0.04), Color("ff5a4a"), 1.6)
		"plant":
			d.rod(at + Vector3(0, 0.08, 0), 0.1, 0.16, Color("9a5a3c"))
			for i in 5:
				d.box(at + Vector3(cos(i * 1.26) * 0.09, 0.27, sin(i * 1.26) * 0.09), Vector3(0.06, 0.26, 0.02), Color("4a7a42").lightened(i % 2 * 0.1), -i * 1.26, 0.35)
		"tray":
			for i in 2:
				put.call(0.0, 0.02 + i * 0.13, 0.0, Vector3(0.36, 0.02, 0.44), Color("4a5058"))
				put.call(0.0, 0.05 + i * 0.13, 0.0, Vector3(0.28, 0.03, 0.36), Color("e8e2d0"))
			for x: float in [-0.17, 0.17]:
				put.call(x, 0.1, -0.2, Vector3(0.02, 0.2, 0.02), Color("4a5058"))
		"case", "case2":
			var wide := 0.5 if kind == "case" else 0.34
			put.call(0.0, 0.15, 0.0, Vector3(wide, 0.3, 0.2), color)
			for x: float in [-0.3, 0.3]:
				put.call(x * wide, 0.15, 0.0, Vector3(0.04, 0.31, 0.215), Color("4a3428"))
			put.call(0.0, 0.33, 0.0, Vector3(0.14, 0.05, 0.04), Color("2a2420"))
		"bear":
			var fur := Color("a87848") if n % 2 else Color("8a8078")
			put.call(0.0, 0.12, 0.0, Vector3(0.2, 0.22, 0.16), fur)
			put.call(0.0, 0.3, 0.0, Vector3(0.18, 0.16, 0.16), fur.lightened(0.08))
			for x: float in [-0.1, 0.1]:
				put.call(x, 0.39, 0.0, Vector3(0.07, 0.07, 0.05), fur)
				put.call(x * 1.3, 0.05, 0.11, Vector3(0.09, 0.09, 0.14), fur)
		"hat":
			d.rod(at + Vector3(0, 0.02, 0), 0.22, 0.03, color.darkened(0.3))
			d.rod(at + Vector3(0, 0.1, 0), 0.13, 0.15, color.darkened(0.3))
			d.rod(at + Vector3(0, 0.05, 0), 0.136, 0.04, Color("d8c8a0"))
		"radio":
			put.call(0.0, 0.13, 0.0, Vector3(0.46, 0.26, 0.16), Color("6a4a34"))
			put.call(-0.1, 0.13, 0.085, Vector3(0.2, 0.18, 0.01), Color("c8b088"))
			d.lit(at + Vector3(0.12, 0.17, 0.09).rotated(Vector3.UP, turn), Vector3(0.14, 0.05, 0.01), Color("ffc870"), 1.2)
			put.call(0.18, 0.4, 0.0, Vector3(0.012, 0.3, 0.012), Color("b8bcc4"))
		"boots":
			for x: float in [-0.08, 0.08]:
				put.call(x, 0.13, -0.03, Vector3(0.1, 0.26, 0.12), Color("4a3428"))
				put.call(x, 0.04, 0.07, Vector3(0.1, 0.08, 0.2), Color("4a3428"))
		"box":
			put.call(0.0, 0.14, 0.0, Vector3(0.42, 0.28, 0.32), Color("a8804c"))
			put.call(0.0, 0.285, 0.0, Vector3(0.08, 0.01, 0.33), Color("d8c8a0"))
		"skull":  # nobody has come for it yet
			put.call(0.0, 0.15, 0.0, Vector3(0.18, 0.16, 0.2), Color("e0dac8"))
			put.call(0.0, 0.05, 0.03, Vector3(0.13, 0.06, 0.14), Color("d0c8b4"))
			for x: float in [-0.045, 0.045]:
				put.call(x, 0.15, 0.1, Vector3(0.05, 0.05, 0.02), Color("1c1a18"))
		"clock":
			d.rod(at + Vector3(0, 0.14, 0), 0.13, 0.08, Color("b8903c"), "z")
			d.rod(at + Vector3(0, 0.14, 0.035), 0.11, 0.03, Color("ece8dc"), "z")
			d.box(at + Vector3(0, 0.17, 0.055), Vector3(0.015, 0.08, 0.01), Color("20242a"))
		"toolbox":
			put.call(0.0, 0.1, 0.0, Vector3(0.44, 0.2, 0.2), Color("c0392b"))
			put.call(0.0, 0.26, 0.0, Vector3(0.3, 0.03, 0.04), Color("20242a"))
			for x: float in [-0.14, 0.14]:
				put.call(x, 0.22, 0.0, Vector3(0.03, 0.08, 0.03), Color("20242a"))
		"crate":
			put.call(0.0, 0.19, 0.0, Vector3(0.6, 0.38, 0.6), Color("a2714a"))
			for z: float in [-0.2, 0.2]:
				put.call(0.0, 0.2, z, Vector3(0.62, 0.39, 0.08), Color("c08c5c"))
		"drum":
			d.rod(at + Vector3(0, 0.24, 0), 0.22, 0.48, color)
			for y: float in [0.05, 0.24, 0.43]:
				d.rod(at + Vector3(0, y, 0), 0.232, 0.03, color.darkened(0.35))
		"parts":
			put.call(0.0, 0.06, 0.0, Vector3(0.56, 0.12, 0.44), Color("4a5058"))
			for i in 4:
				d.rod(at + Vector3(-0.18 + (i % 2) * 0.34, 0.17, -0.1 + (i / 2) * 0.2), 0.07, 0.14, Color("b8bcc4"))
		"sack":
			put.call(0.0, 0.13, 0.0, Vector3(0.6, 0.26, 0.4), Color("b8a884"))
			put.call(0.0, 0.28, 0.0, Vector3(0.44, 0.08, 0.28), Color("a89874"))
			put.call(0.0, 0.14, 0.205, Vector3(0.24, 0.14, 0.01), Color("6a4a34"))
