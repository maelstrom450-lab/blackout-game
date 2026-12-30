class_name LaundryPieces
extends RefCounted
## What stands in the laundrette, each thing as big as in real life next to somebody of 1.8 m.
## The space a piece blocks is often larger than one thing, so it is filled with several.

const WHITE := Color("dfe8ea")
const STEEL := Color("8a949a")
const DARK := Color("20262a")
const CLOTHS := HallsView.CLOTHS


## Draws one piece. False when it is not one of ours.
static func draw(d: Detail, s: Dictionary, size: Vector2, i: int, spot: Callable, turn: float, open: Array) -> bool:
	var put := func(x: float, y: float, z: float, part: Vector3, color: Color, more := 0.0, tip := 0.0) -> void: d.box(spot.call(x, y, z), part, color, turn + more, tip)
	var glow := func(x: float, y: float, z: float, part: Vector3, color: Color, power := 1.6) -> void: d.lit(spot.call(x, y, z), part, color, power, turn)
	var rod := func(x: float, y: float, z: float, radius: float, long: float, color: Color) -> void: d.rod(spot.call(x, y, z), radius, long, color)
	match str(s.kind):
		"washers":
			_mat(put, size, Color("3c5058"))
			_washers(put, glow, rod, size, i, open)
		"vending":
			var many := floori(size.y / 1.06)
			for k in many:
				_vending(put, glow, size.x / 2.0 - 0.45, (k + 0.5) * size.y / many - size.y / 2.0, k)
			for k in 4:  # what they are filled from, behind them
				put.call(-size.x / 2.0 + 0.6, 0.3 + 0.25 * (k % 2), (k - 1.5) * size.y * 0.23, Vector3(0.7, 0.6 + 0.5 * (k % 2), 0.8), Color("8a6a44"), 0.1 * (k - 1))
		"counter":
			_island(put, glow, size, i)
		"chairs":
			var many := floori(size.x / 0.66)
			for k in many:
				var x := (k + 0.5) * size.x / many - size.x / 2.0
				put.call(x, 0.43, 0.1, Vector3(0.52, 0.06, 0.5), Color("d8743c"))
				put.call(x, 0.72, 0.36, Vector3(0.52, 0.44, 0.06), Color("d8743c"))
			put.call(0, 0.32, 0.12, Vector3(size.x - 0.2, 0.06, 0.08), STEEL)
			for x: float in [-size.x * 0.4, 0.0, size.x * 0.4]:
				put.call(x, 0.16, 0.12, Vector3(0.07, 0.32, 0.5), STEEL)
			put.call(size.x * 0.12, 0.47, 0.05, Vector3(0.3, 0.03, 0.22), Color("e8dcb0"), 0.4)
		"basket":
			_cart(put, rod, -size.x * 0.27, -0.2, 0.2, i)
			_cart(put, rod, size.x * 0.06, 0.32, -0.25, i + 1)
			_cart(put, rod, size.x * 0.32, -0.3, 0.5, i + 2)
		"press":
			_mat(put, size, Color("44545c"))
			var many := floori(size.x / 2.4)
			for k in many:
				_press(put, glow, rod, (k + 0.5) * size.x / many - size.x / 2.0, -0.3, (k + i) % 2 == 0)
			_cart(put, rod, -size.x * 0.17, size.y * 0.3, 0.1, i)
			_cart(put, rod, size.x * 0.3, size.y * 0.3, -0.2, i + 3)
		"hockey":
			var paint: Color = [Color("c83a7a"), Color("3a78c8")][i % 2]
			put.call(0, 0.4, 0, Vector3(2.0, 0.6, 1.0), Color("2a2c4a"))
			put.call(0, 0.78, 0, Vector3(2.5, 0.16, 1.36), paint)
			glow.call(0, 0.85, 0, Vector3(2.3, 0.05, 1.16), Color("a8d8e8"), 0.45)
			glow.call(0, 0.89, 0, Vector3(0.04, 0.02, 1.16), Color("ff4a8a"), 1.4)
			for side: float in [-1.0, 1.0]:
				put.call(side * 0.8, 0.92, side * 0.2, Vector3(0.14, 0.07, 0.14), Color("ff9a3c"))
		"folding":  # a long table, clean washing on it
			put.call(0, 0.86, 0, Vector3(size.x - 0.2, 0.07, 1.1), Color("e4ecee"))
			put.call(0, 0.3, 0, Vector3(size.x - 0.6, 0.05, 0.8), Color("6c8088"))
			for x: float in [-0.5, 0.0, 0.5]:
				for side: float in [-1.0, 1.0]:
					put.call(x * (size.x - 0.5), 0.43, side * 0.42, Vector3(0.08, 0.86, 0.08), STEEL)
			var many := floori(size.x / 0.8)
			for k in many:
				for j in (k * 3 + i) % 5:
					put.call((k + 0.5) * size.x / many - size.x / 2.0, 0.94 + j * 0.08, 0.18 * (k % 3 - 1), Vector3(0.42, 0.07, 0.34), CLOTHS[(k + j) % CLOTHS.size()], 0.07 * (j - 1))
		"cabinets":  # back to back
			var many := floori(size.x / 0.95)
			for k in many:
				var x := (k + 0.5) * size.x / many - size.x / 2.0
				for side: float in open:
					cabinet(put, glow, x, side * 0.62, side, k + i + int(side))
		"bar":
			put.call(0, 0.52, size.y * 0.3, Vector3(size.x, 1.04, 0.5), Color("4a3020"))
			put.call(0, 1.07, size.y * 0.3, Vector3(size.x + 0.1, 0.06, 0.68), Color("8a5a34"))
			glow.call(0, 0.16, size.y * 0.3 + 0.27, Vector3(size.x - 0.4, 0.05, 0.04), Color("ffb060"), 1.6)
			for side: float in [-1.0, 1.0]:
				put.call(side * (size.x / 2.0 - 0.25), 0.52, -0.1, Vector3(0.5, 1.04, size.y * 0.7), Color("4a3020"))
			put.call(0, 0.8, -size.y * 0.36, Vector3(size.x - 1.2, 1.6, 0.32), Color("3a2418"))
			var many := floori(size.x / 0.24)
			for k in many:
				for shelf in 2:
					if (k * 7 + shelf * 3) % 5:
						rod.call((k + 0.5) * (size.x - 1.6) / many - (size.x - 1.6) / 2.0, 1.12 + shelf * 0.62, -size.y * 0.36 + 0.02 + 0.18 * (1 - shelf), 0.045, 0.3, [Color("4a8a5a"), Color("b8793a"), Color("7a3440"), Color("c8d8d0")][(k + shelf) % 4])
			for k in 8:
				rod.call((k - 3.5) * size.x * 0.115, 1.17, size.y * 0.3 + 0.1 * (k % 3 - 1), 0.04, 0.13, Color("d8e8ec"))
		"table":  # cards, chips and somebody's chair pushed back
			d.rod(spot.call(0, 0.03, 0), 1.75, 0.03, Color("5a2430")).rod(spot.call(0, 0.05, 0), 1.6, 0.02, Color("7a3440"))
			rod.call(0, 0.36, 0, 0.12, 0.72, Color("3a2a22"))
			rod.call(0, 0.74, 0, 0.86, 0.08, Color("6a4630"))
			rod.call(0, 0.79, 0, 0.74, 0.03, Color("2f7a54"))
			for k in 5:
				var way := Vector2.from_angle(TAU * k / 5.0 + 0.3)
				var out := way * (1.24 if k != 2 else 1.42)
				put.call(out.x, 0.44, out.y, Vector3(0.44, 0.06, 0.44), Color("5a3a28"), -way.angle())
				var back := way * (1.44 if k != 2 else 1.62)
				put.call(back.x, 0.72, back.y, Vector3(0.05, 0.56, 0.44), Color("5a3a28"), -way.angle())
				put.call(out.x, 0.2, out.y, Vector3(0.36, 0.4, 0.36), Color("2e2018"), -way.angle())
				var hand := way * 0.52
				put.call(hand.x, 0.82, hand.y, Vector3(0.16, 0.01, 0.1), Color("f4f0e4"), k * 1.1)
				rod.call(hand.x * 0.6, 0.84, hand.y * 0.6 + 0.1, 0.05, 0.03 + 0.03 * (k % 3), [Color("c83a3a"), Color("3a6ac8"), Color("e0c03a")][k % 3])
		"cage":  # a cashier behind bars, with three hatches
			put.call(0, 0.5, size.y * 0.25, Vector3(size.x, 1.0, 0.6), Color("4a5648"))
			put.call(0, 1.03, size.y * 0.25, Vector3(size.x + 0.06, 0.06, 0.74), Color("8a7a50"))
			var bars := floori(size.x / 0.17)
			for k in bars:
				var x := (k + 0.5) * size.x / bars - size.x / 2.0
				if absf(fposmod(x + size.x / 6.0, size.x / 3.0) - size.x / 6.0) < size.x / 6.0 - 0.36:
					put.call(x, 1.5, size.y * 0.25, Vector3(0.03, 0.9, 0.03), Color("c0a860"))
			put.call(0, 1.96, size.y * 0.25, Vector3(size.x, 0.06, 0.08), Color("c0a860"))
			for side: float in [-1.0, 1.0]:
				put.call(side * (size.x / 2.0 - 0.05), 0.98, -0.2, Vector3(0.1, 1.96, size.y * 0.8), Color("4a5648"))
			for k in 6:  # drawers along the back
				put.call((k - 2.5) * size.x / 6.2, 0.6, -size.y * 0.34, Vector3(1.0, 1.2, 0.5), Color("5a645a"))
				for j in 3:
					put.call((k - 2.5) * size.x / 6.2, 0.3 + j * 0.36, -size.y * 0.34 + 0.26, Vector3(0.24, 0.05, 0.03), Color("c0a860"))
		"desk":
			_mat(put, size, Color("4a3c2a"))
			var many := floori(size.x / 2.5)
			for k in many:
				_desk(put, glow, (k + 0.5) * size.x / many - size.x / 2.0, k)
		"safe":  # the safe, and what no longer fits into it
			put.call(-size.x * 0.12, 0.72, 0, Vector3(1.1, 1.44, 1.1), Color("3c4448"))
			put.call(-size.x * 0.12 - 0.57, 0.74, 0, Vector3(0.05, 1.2, 0.9), Color("566068"))
			for tip: float in [0.0, 1.05, -1.05]:
				put.call(-size.x * 0.12 - 0.64, 0.84, 0.05, Vector3(0.05, 0.4, 0.05), Color("d8b858"), 0.0, tip)
			for side: float in [-1.0, 1.0]:
				_money(put, side * 0.25, side * size.y * 0.33, 3 if side > 0.0 else 2)
				_money(put, size.x * 0.32, side * size.y * 0.16, 2)
		"van":  # 5.4 m long, 2 m wide
			var paint := Color("e8eef0") if i % 2 else Color("6fb8d0")
			put.call(-0.7, 1.2, 0, Vector3(3.9, 1.7, 2.0), paint)
			put.call(1.9, 0.82, 0, Vector3(1.4, 0.94, 1.94), paint.darkened(0.06))
			put.call(1.5, 1.55, 0, Vector3(0.7, 0.66, 1.8), Color("22303a"), 0.0)
			put.call(1.36, 1.92, 0, Vector3(0.7, 0.1, 1.9), paint)
			put.call(0, 0.36, 0, Vector3(5.3, 0.12, 1.9), DARK)
			for x: float in [-1.7, 1.75]:
				for z: float in [-0.94, 0.94]:
					d.rod(spot.call(x, 0.34, z), 0.34, 0.2, Color("16181a"), "z").rod(spot.call(x, 0.34, z * 1.06), 0.18, 0.16, STEEL, "z")
			glow.call(-0.9, 1.35, 1.02, Vector3(2.2, 0.42, 0.02), Color("3fc0e0"), 0.8)
			put.call(-2.66, 1.2, 0, Vector3(0.03, 1.5, 0.03), paint.darkened(0.3))
			for z: float in [-0.7, 0.7]:
				glow.call(2.61, 0.82, z, Vector3(0.04, 0.16, 0.3), Color("fff0c0"), 1.4)
				glow.call(-2.66, 0.7, z * 1.2, Vector3(0.04, 0.24, 0.1), Color("ff4a3c"), 1.3)
		"bin":
			put.call(-0.35, 0.6, 0, Vector3(1.7, 0.96, 1.05), Color("3a5a50"))
			put.call(-0.35, 1.12, -0.05, Vector3(1.76, 0.07, 1.1), Color("2a4038"), 0.0, 0.07)
			for x: float in [-0.95, 0.25]:
				put.call(x, 0.62, 0.54, Vector3(0.08, 0.8, 0.05), Color("2a4038"))
				rod.call(x, 0.08, 0.35, 0.08, 0.14, DARK)
			for k in 3:
				put.call(0.85 + 0.12 * (k % 2), 0.2, (k - 1) * 0.46, Vector3(0.46, 0.4, 0.42), Color("22242a").lightened(0.05 * k), k * 0.7)
		"boiler":  # two tall kettles and a small one, piped together
			d.rod(spot.call(0, 0.05, 0), 1.5, 0.1, Color("4a443c"))
			for k in 3:
				var way := Vector2.from_angle(TAU * k / 3.0 + 0.5) * 0.76
				var tall: float = [1.9, 1.7, 1.15][k]
				rod.call(way.x, tall / 2.0 + 0.1, way.y, 0.52, tall, Color("a0523c").darkened(0.08 * k))
				rod.call(way.x, tall + 0.14, way.y, 0.4, 0.12, Color("d88a50"))
				for y: float in [0.4, tall - 0.2]:
					rod.call(way.x, y, way.y, 0.54, 0.06, Color("5a3a30"))
				rod.call(way.x, tall + 0.34, way.y, 0.06, 0.4, STEEL)
				glow.call(way.x, 0.8, way.y + 0.52, Vector3(0.26, 0.18, 0.05), Color("ff8a3c"), 2.0)
				rod.call(way.x + 0.3, 1.2 if k < 2 else 0.8, way.y + 0.46, 0.07, 0.05, Color("e8f0f0"))
		_:
			return false
	return true


# --- Things that stand there more than once -------------------------------------------------

## A rubber mat or a rug, so furniture belongs to a spot in the room.
static func _mat(put: Callable, size: Vector2, color: Color) -> void:
	put.call(0, 0.035, 0, Vector3(size.x + 1.3, 0.03, size.y + 1.3), color.lightened(0.1))
	put.call(0, 0.045, 0, Vector3(size.x + 1.1, 0.03, size.y + 1.1), color)


## One front loader, 0.8 m wide, its door on the side `face` points to.
static func washer(put: Callable, glow: Callable, x: float, z: float, face: float, n: int, steel := false) -> void:
	var front := z + face * 0.36
	put.call(x, 0.5, z, Vector3(0.78, 1.0, 0.7), WHITE if not steel else Color("a8b4ba"))
	put.call(x, 0.9, front, Vector3(0.74, 0.15, 0.03), Color("5a7680"))
	for part: Vector2 in [Vector2(0.5, 0.21), Vector2(0.21, 0.5), Vector2(0.42, 0.42)]:  # together nearly round
		put.call(x, 0.46, front + face * 0.01, Vector3(part.x, part.y, 0.05), Color("7a8a92"))
	glow.call(x, 0.46, front + face * 0.035, Vector3(0.3, 0.3, 0.03), CLOTHS[n % CLOTHS.size()].darkened(0.2), 0.6)
	glow.call(x + 0.24, 0.9, front + face * 0.02, Vector3(0.1, 0.05, 0.03), Color("7dff9a") if n % 3 else Color("ff6a5a"), 2.0)


## A row on either side, tall dryers down the middle and the pipes between them.
static func _washers(put: Callable, glow: Callable, rod: Callable, size: Vector2, i: int, open: Array) -> void:
	var many := floori(size.x / 0.86)
	var edge := size.y / 2.0 - 0.36
	put.call(0, 0.4, 0, Vector3(size.x - 0.3, 0.8, size.y - 1.3), Color("6c8088"))  # a low deck over the pipes, so nobody expects a way through
	for k in many:
		var x := (k + 0.5) * size.x / many - size.x / 2.0
		for side: float in open:
			washer(put, glow, x, side * edge, side, k * 3 + i + int(side))
		if k % 4 == 1:
			put.call(x, 1.06, edge, Vector3(0.36, 0.12, 0.28), CLOTHS[(k + i) % CLOTHS.size()], 0.3)
		elif k % 4 == 3:
			rod.call(x, 1.12, edge - 0.05, 0.07, 0.24, [Color("e0683c"), Color("3c8ac8"), Color("e0c03c")][k % 3])
	if size.y < 4.0:
		return
	var tall := floori((size.x - 1.6) / 0.92)
	for k in tall:
		var x := (k + 0.5) * 0.92 - tall * 0.46
		put.call(x, 0.92, 0, Vector3(0.88, 1.84, 1.5), Color("b4c0c4") if k % 2 else Color("a6b4ba"))
		put.call(x, 1.87, 0, Vector3(0.9, 0.06, 1.52), Color("5a7680"))
		for y: float in [0.52, 1.32]:
			for side: float in [-1.0, 1.0]:
				put.call(x, y, side * 0.77, Vector3(0.52, 0.52, 0.04), Color("6a7a82"))
				glow.call(x, y, side * 0.8, Vector3(0.34, 0.34, 0.02), CLOTHS[(k + int(y * 3.0)) % CLOTHS.size()].darkened(0.3), 0.7)
		if k % 3 == 1:
			rod.call(x, 2.1, 0, 0.12, 0.44, STEEL)
	for side: float in [-1.0, 1.0]:  # water in and out
		for k in 2:
			put.call(0, 0.86 + k * 0.13, side * (edge - 0.62), Vector3(size.x - 0.9, 0.1, 0.1), [Color("b0683c"), Color("5a8aa8")][k])


static func _vending(put: Callable, glow: Callable, x: float, z: float, k: int) -> void:
	var paint: Color = [Color("b8483c"), Color("3c6ab0"), Color("d8d8d0"), Color("3c8a6a"), Color("c8963c")][k % 5]
	put.call(x, 0.92, z, Vector3(0.84, 1.84, 0.96), paint)
	put.call(x + 0.43, 1.06, z - 0.12, Vector3(0.03, 1.2, 0.6), DARK)
	for row in 4:
		glow.call(x + 0.45, 0.58 + row * 0.28, z - 0.12, Vector3(0.02, 0.02, 0.56), Color("e8f8ff"), 1.2)
		for j in 4:
			put.call(x + 0.45, 0.69 + row * 0.28, z - 0.33 + j * 0.14, Vector3(0.04, 0.17, 0.08), CLOTHS[(j + k + row) % CLOTHS.size()])
	glow.call(x + 0.43, 1.2, z + 0.34, Vector3(0.03, 0.14, 0.12), Color("7dff9a"), 1.6)
	put.call(x + 0.43, 0.26, z - 0.1, Vector3(0.04, 0.18, 0.56), Color("14161a"))
	glow.call(x + 0.43, 1.75, z, Vector3(0.03, 0.12, 0.84), paint.lightened(0.4), 1.2)


## A counter all the way round, with somebody's workplace inside.
static func _island(put: Callable, glow: Callable, size: Vector2, i: int) -> void:
	put.call(0, 0.05, 0, Vector3(size.x - 0.4, 0.06, size.y - 0.4), Color("3a4a50"))
	for side: float in [-1.0, 1.0]:
		put.call(0, 0.48, side * (size.y / 2.0 - 0.3), Vector3(size.x, 0.96, 0.5), Color("5a7680"))
		put.call(0, 0.98, side * (size.y / 2.0 - 0.3), Vector3(size.x + 0.08, 0.05, 0.66), Color("e4ecee"))
		put.call(side * (size.x / 2.0 - 0.3), 0.48, 0, Vector3(0.5, 0.96, size.y - 0.8), Color("5a7680"))
		put.call(side * (size.x / 2.0 - 0.3), 0.99, 0, Vector3(0.66, 0.05, size.y - 0.6), Color("e4ecee"))
	var front := size.y / 2.0 - 0.3
	put.call(-size.x * 0.28, 1.13, front, Vector3(0.36, 0.26, 0.34), Color("3a4248"))  # the till
	glow.call(-size.x * 0.28, 1.2, front + 0.18, Vector3(0.24, 0.1, 0.02), Color("7dff9a"), 1.6)
	for k in 7:  # folded washing, waiting for its owner
		for j in 1 + (k * 2 + i) % 3:
			put.call(-size.x * 0.12 + k * 0.62, 1.05 + j * 0.08, front + 0.05 * (k % 2), Vector3(0.36, 0.07, 0.28), CLOTHS[(k + j + i) % CLOTHS.size()], 0.08 * (j - 1))
	for k in 5:
		put.call((k - 2) * size.x * 0.15, 1.05, -front, Vector3(0.34, 0.09, 0.28), CLOTHS[(k * 2 + i) % CLOTHS.size()], 0.12 * (k - 2))
	put.call(size.x * 0.18, 0.75, 0, Vector3(size.x * 0.3, 1.5, 0.34), Color("6c8088"))  # shelves inside
	for k in 6:
		put.call(size.x * 0.18 + (k - 2.5) * size.x * 0.047, 1.58, 0, Vector3(0.3, 0.16, 0.26), CLOTHS[(k + i) % CLOTHS.size()])
	put.call(-size.x * 0.24, 0.5, 0, Vector3(0.4, 0.08, 0.4), Color("d8743c"), 0.5)
	put.call(-size.x * 0.24, 0.25, 0, Vector3(0.08, 0.5, 0.08), STEEL)


## A canvas cart on wheels, heaped with washing.
static func _cart(put: Callable, rod: Callable, x: float, z: float, more: float, n: int) -> void:
	put.call(x, 0.48, z, Vector3(0.84, 0.56, 0.58), Color("c8b48a"), more)
	put.call(x, 0.77, z, Vector3(0.9, 0.05, 0.64), STEEL, more)
	put.call(x, 0.82, z, Vector3(0.66, 0.14, 0.42), CLOTHS[n % CLOTHS.size()], more + 0.15)
	put.call(x + 0.08, 0.92, z, Vector3(0.36, 0.1, 0.3), CLOTHS[(n + 2) % CLOTHS.size()], more - 0.5)
	for a: float in [-0.3, 0.3]:
		for b: float in [-0.2, 0.2]:
			rod.call(x + a, 0.1, z + b, 0.07, 0.16, DARK)


## A steam press: a table, the padded board and a lid that comes down on it.
static func _press(put: Callable, glow: Callable, rod: Callable, x: float, z: float, open: bool) -> void:
	put.call(x, 0.4, z, Vector3(1.0, 0.8, 0.6), Color("8a989e"))
	put.call(x, 0.85, z + 0.05, Vector3(1.5, 0.09, 0.62), Color("e8dcc0"))
	put.call(x, 1.02 if not open else 1.34, z + (0.05 if not open else -0.26), Vector3(1.46, 0.12, 0.6), Color("4a6a76"), 0.0, 0.0 if not open else -0.95)
	put.call(x, 1.0, z - 0.42, Vector3(0.34, 1.3, 0.2), Color("6a7a82"))
	rod.call(x - 0.6, 0.95, z - 0.4, 0.09, 1.2, Color("b0683c"))
	glow.call(x + 0.36, 0.6, z + 0.32, Vector3(0.14, 0.1, 0.03), Color("ff6a4a") if open else Color("7dff9a"), 1.8)
	if open:
		put.call(x, 0.91, z + 0.1, Vector3(0.7, 0.03, 0.4), Color("e8f0f0"), 0.1)


static func _desk(put: Callable, glow: Callable, x: float, k: int) -> void:
	put.call(x, 0.74, 0.1, Vector3(1.7, 0.05, 0.8), Color("7a5a3c"))
	for side: float in [-1.0, 1.0]:
		put.call(x + side * 0.6, 0.36, 0.1, Vector3(0.4, 0.72, 0.7), Color("5a4430"))
	put.call(x - 0.1, 0.86, 0.12, Vector3(0.36, 0.2, 0.3), Color("3a4248"))  # a counting machine
	glow.call(x - 0.1, 0.9, 0.28, Vector3(0.18, 0.06, 0.02), Color("ff5a4a"), 1.8)
	for n in 7:  # and what it counts
		put.call(x + 0.3 + 0.2 * (n % 3), 0.8 + 0.07 * floorf(n / 3.0), 0.0 + 0.1 * (n % 2), Vector3(0.17, 0.07, 0.1), Color("84ac74"), 0.12 * (n - 3))
	put.call(x - 0.62, 0.78, 0.1, Vector3(0.24, 0.02, 0.32), Color("f0ead8"), 0.2 * (k - 1))
	put.call(x, 0.46, -0.72, Vector3(0.46, 0.07, 0.46), Color("3a3030"), 0.3 * (k - 1))
	put.call(x, 0.78, -0.93, Vector3(0.44, 0.5, 0.06), Color("3a3030"), 0.3 * (k - 1))
	put.call(x, 0.22, -0.72, Vector3(0.07, 0.44, 0.07), STEEL)


## A pallet of bundled notes.
static func _money(put: Callable, x: float, z: float, high: int) -> void:
	put.call(x, 0.07, z, Vector3(1.0, 0.12, 1.0), Color("8a6a44"))
	for y in high:
		for a in 3:
			for b in 4:
				if y < high - 1 or (a + b) % 3:
					put.call(x + (a - 1) * 0.3, 0.22 + y * 0.17, z + (b - 1.5) * 0.22, Vector3(0.27, 0.16, 0.19), Color("84ac74") if (a + b + y) % 2 else Color("739c66"))


## An arcade machine, 0.8 m wide. It looks along `face`.
static func cabinet(put: Callable, glow: Callable, x: float, z: float, face: float, n: int) -> void:
	var paint: Color = [Color("e04a9a"), Color("3cc8e0"), Color("e0c83c"), Color("7a5ae0")][n % 4]
	put.call(x, 0.48, z, Vector3(0.8, 0.96, 0.78), paint.darkened(0.5))
	put.call(x, 1.36, z - face * 0.16, Vector3(0.8, 0.84, 0.46), paint.darkened(0.35))
	glow.call(x, 1.3, z + face * 0.08, Vector3(0.6, 0.46, 0.03), [Color("5aff9a"), Color("ff7ac0"), Color("6ab8ff"), Color("ffd05a")][n % 4], 0.5)
	glow.call(x, 1.68, z + face * 0.08, Vector3(0.74, 0.12, 0.03), paint, 0.9)
	put.call(x, 0.99, z + face * 0.22, Vector3(0.74, 0.06, 0.34), Color("20222a"))
	glow.call(x + 0.16, 1.03, z + face * 0.24, Vector3(0.06, 0.04, 0.06), Color("ff4a4a"), 1.8)
	put.call(x - 0.16, 1.07, z + face * 0.22, Vector3(0.04, 0.12, 0.04), Color("d8d8d8"))
	glow.call(x, 0.5, z + face * 0.4, Vector3(0.2, 0.14, 0.02), Color("ff9a4a"), 0.9)


## What hangs or stands at the walls, place after place. Empty places belong to it: a wall full of one thing looks copied.
const ALONG := {
	"shop": ["soap", "", "board", "", "bench", "", "", "cart", ""],
	"dryers": ["dryer", "dryer", "dryer", "", "fold", "", "cart", "", "board", "", "soap", "", ""],
	"arcade": ["cabinet", "cabinet", "", "poster", "", "cabinet", "cabinet", "cabinet", "", "change", "", "poster", ""],
	"cards": ["shelf", "shelf", "", "picture", "", ""],
	"counting": ["shelf", "", "shelf", "shelf", "", ""],
	"coats": ["rail", "rail", "", "board", ""],
	"press": ["rail", "rail", "", "fold", "", "cart", ""],
}


## One thing at a wall. The wall is 0.22 m behind the middle, `side` says which way the room lies.
static func at_wall(d: Detail, kind: String, spot: Callable, turn: float, side: float, n: int) -> void:
	var put := func(x: float, y: float, z: float, part: Vector3, color: Color, more := 0.0, _tip := 0.0) -> void: d.box(spot.call(x, y, z * side), part, color, turn + more)
	var glow := func(x: float, y: float, z: float, part: Vector3, color: Color, power := 1.6) -> void: d.lit(spot.call(x, y, z * side), part, color, power, turn)
	var rod := func(x: float, y: float, z: float, radius: float, long: float, color: Color) -> void: d.rod(spot.call(x, y, z * side), radius, long, color)
	match kind:
		"dryer":
			for k in 2:
				washer(put, glow, k * 0.85 - 0.425, 0.12, 1.0, n * 2 + k, true)
		"cabinet":
			for k in 2:
				cabinet(put, glow, k * 0.85 - 0.425, 0.14, 1.0, n * 2 + k)
		"cart":
			_cart(put, rod, 0.0, 0.16, 0.12, n)
		"soap", "fold":  # two boards on the wall, with bottles or with washing
			for k in 2:
				put.call(0, 0.85 + k * 0.5, 0, Vector3(1.4, 0.05, 0.36), Color("8a6a44"))
				for j in 5:
					if (j + n + k) % 4 == 0:
						continue
					var x := -0.54 + j * 0.27
					if kind == "soap":
						put.call(x, 1.01 + k * 0.5, 0, Vector3(0.17, 0.26, 0.14), [Color("e0683c"), Color("3c8ac8"), Color("e0c03c"), Color("dfe8ea")][(j + n + k) % 4])
						put.call(x, 1.17 + k * 0.5, 0, Vector3(0.07, 0.06, 0.07), WHITE)
					else:
						for up in 1 + (j + k + n) % 3:
							put.call(x, 0.91 + k * 0.5 + up * 0.08, 0, Vector3(0.24, 0.07, 0.28), CLOTHS[(j + up + n) % CLOTHS.size()])
		"board":  # notes nobody takes down
			put.call(0, 1.4, -0.18, Vector3(1.3, 0.8, 0.05), Color("8a6a44"))
			for j in 6:
				put.call(-0.42 + (j % 3) * 0.4, 1.58 - floorf(j / 3.0) * 0.34, -0.14, Vector3(0.26, 0.24, 0.02), [Color("f0ead8"), Color("e8d878"), Color("a8d0e0"), Color("e8a898")][(j * 3 + n) % 4])
		"bench":
			put.call(0, 0.45, 0.08, Vector3(1.6, 0.07, 0.42), Color("d8743c"))
			for x: float in [-0.65, 0.65]:
				put.call(x, 0.21, 0.08, Vector3(0.07, 0.42, 0.36), STEEL)
			put.call(0.4, 0.52, 0.08, Vector3(0.36, 0.08, 0.28), CLOTHS[n % CLOTHS.size()], 0.2)
		"poster":
			var paint: Color = [Color("ff4a9a"), Color("3cc8e0"), Color("ffb03c")][n % 3]
			put.call(0, 1.3, -0.18, Vector3(0.9, 1.2, 0.04), Color("181a2c"))
			glow.call(0, 1.62, -0.15, Vector3(0.7, 0.22, 0.02), paint, 1.2)
			for j in 3:
				glow.call(-0.2 + j * 0.2, 1.0 + 0.14 * j, -0.15, Vector3(0.14, 0.34, 0.02), paint.lerp(Color.WHITE, 0.25 * j), 0.7)
		"change":  # turns notes into coins
			put.call(0, 0.85, 0.06, Vector3(0.7, 1.7, 0.5), Color("b8963c"))
			glow.call(0, 1.5, 0.32, Vector3(0.56, 0.2, 0.02), Color("fff0a0"), 1.5)
			put.call(0, 1.1, 0.32, Vector3(0.3, 0.1, 0.03), DARK)
			put.call(0, 0.6, 0.33, Vector3(0.4, 0.16, 0.06), DARK)
		"picture":
			put.call(0, 1.35, -0.18, Vector3(1.3, 0.8, 0.05), Color("b8923c"))
			put.call(0, 1.35, -0.15, Vector3(1.14, 0.64, 0.03), [Color("3a5a48"), Color("5a3a34"), Color("34465e")][n % 3])
			glow.call(0, 1.82, -0.08, Vector3(0.6, 0.04, 0.05), Color("ffd890"), 1.4)
