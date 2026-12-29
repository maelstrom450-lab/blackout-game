extends SceneTree
## Turns the drawings of the four free-shaped Dims (design/dims_shapes.html, 10 pixels a tile) into data/plans/*.json.
## Every district gets fourteen nodes, as far from each other as they go, and one beacon. The safe streets are pieces of the ground.
## godot --headless --path . -s res://design/dims.gd            add a map's name after -- to make only that one

const NODES := 14
const ROOM := 18.0  # pixels free around every node: three guards stand there

var d: Variant
var pieces: Array
var solids: Array
var marks: Dictionary
var labels: Dictionary
var doors: Array
var landmarks: Array
var shapes: Array  # [rank or 0 for safe, outline in pixels]
var blocks: Array  # outlines of what stands there, in pixels


func _init() -> void:
	var only := OS.get_cmdline_user_args()
	for make: Callable in [fallentower, stadium, starport, overlook]:
		if only.is_empty() or str(make.get_method()) in only:
			d = load("res://design/drawing.gd").new()
			d.scale = 10.0
			for list: Array in [pieces, solids, doors, landmarks, shapes, blocks]:
				list.clear()
			marks = {}
			labels = {}
			make.call()
	quit()


# --- The four ------------------------------------------------------------------------------

## A tower that fell over and broke in six. The safe path runs along the inside of the horseshoe it lies in.
func fallentower() -> void:
	d.shift = Vector2(2, 30)
	var c := Vector2(930, 830)
	var spine := oval(c, 780, 670, 153, 387, 120)
	var street := oval(c, 550, 445, 150, 386, 80)
	safe_line(street, 56)
	for i in 6:
		var rank := 11 + i
		var at := along(spine, (i + 0.5 + (0.1 if i == 5 else 0.0)) / 6.0)
		var mid := Vector2(at[0], at[1])
		var turn: float = at[2]
		var half := 133.0 - i
		var long := 394.0 if i == 5 else 398.0
		var dice := RandomNumberGenerator.new()
		dice.seed = i * 7 + 3
		var wide := func(u: float) -> float: return half * (1.0 - 0.75 * (u - 0.6) / 0.4) if i == 5 and u > 0.6 else half
		var out: Array = []
		for k in 25:
			out.append(Vector2(long * (k / 24.0 - 0.5), -wide.call(k / 24.0)))
		if i < 5:
			torn(out, dice, long / 2.0, half, 1.0)
		for k in 25:
			out.append(Vector2(long * (0.5 - k / 24.0), wide.call(1.0 - k / 24.0)))
		torn(out, dice, -long / 2.0, half, -1.0)
		district(rank, "poly", out.map(func(v: Vector2) -> Vector2: return mid + v.rotated(deg_to_rad(turn))), {"turn": turn, "mid": d.t([mid.x, mid.y])})
		labels[rank] = mid
		var toward := mid + (c - mid) * (0.13 if i == 5 else 0.17)  # the last one lies askew
		door(nearest(street, toward), toward, 40, rank)
		var put := func(kind: String, u: float, v: float, long2: float, wide2: float, more := 0.0, tall := false) -> void:
			var p := mid + Vector2(u, v).rotated(deg_to_rad(turn))
			stand(rank, kind, p, long2, wide2, turn + more, tall)
		for u: float in [-102.0, 102.0]:  # what is left of the walls between the floors, with the middle broken out
			for side: float in [-1.0, 1.0]:
				var reach := half * (0.925 if i == 5 and u > 0.0 else 1.0)
				put.call("bulkhead", u, side * (reach / 2.0 + 24.5), 12, reach - 39.0, 0.0, true)
		match i:
			0:
				for u: float in [-160, -60, 0, 60, 160]:
					for v: float in [-78, 78]:
						put.call("pillar", u, v, 20, 0, 0.0, true)
				put.call("reception", 0, 0, 74, 18)
				put.call("turnstile", -150, 0, 14, 60)
			1:
				for u: float in [-150, -52, 0, 52, 150]:
					for v: float in [-84, -40, 40, 84]:
						put.call("cubicle", u, v, 24, 16)
			2:
				for u: float in [-150, 150]:
					for v: float in [-72, 0, 72]:
						put.call("tradedesk", u, v, 16, 40)
				put.call("pit", 0, 0, 66, 0)
				for v: float in [-88, 88]:
					put.call("tradedesk", 0, v, 60, 14)
			3:
				for u: float in [-168, -136, -52, -18, 18, 52, 136, 168]:
					for v: float in [-68, 68]:
						put.call("rack", u, v, 11, 74, 0.0, true)
			4:
				put.call("boardtable", 0, 0, 92, 26)
				for u: float in [-150, 150]:
					for v: float in [-66, 66]:
						put.call("bigdesk", u, v, 32, 20)
				for v: float in [-88, 88]:
					put.call("sofa", 0, v, 50, 14)
			5:
				put.call("bell", 0, 0, 44, 0, 0.0, true)
				for at2: Array in [[-150, -70], [-150, 70], [0, -86], [0, 86], [140, 0]]:
					put.call("antenna", at2[0], at2[1], 22, 0, 0.0, true)
	finish("fallentower", 190, along(street, 0.01), along(street, 0.99), along(street, 0.5))


## A horseshoe of stands around a field full of tents. The safe ring runs between the two.
func stadium() -> void:
	d.shift = Vector2(2, 17)
	var c := Vector2(620, 430)
	var at := func(rx: float, ry: float, a: float) -> Vector2: return c + Vector2(cos(deg_to_rad(a)) * rx, sin(deg_to_rad(a)) * ry)
	var ring := oval(c, 318, 224, 0, 360, 120)
	safe_line(oval(c, 318, 224, -2, 182, 60), 44)
	safe_line(oval(c, 318, 224, 178, 362, 60), 43)  # a little narrower, so the two halves meet inside one another
	safe_line([Vector2(20, 430), Vector2(300, 430)], 54)
	safe_line([at.call(318, 224, 145), at.call(440, 350, 145)], 44)
	district(17, "poly", hoop(c, 418, 322, 50, -122, 122, 70))
	labels[17] = Vector2(1036, 424)
	for a: float in [-90, 0, 90]:
		door(at.call(318, 224, a), at.call(376, 282, a), 38, 17)
	for i in 15:
		var a := -105.0 + 15.0 * i
		if absf(fposmod(a + 45.0, 90.0) - 45.0) < 1.0:
			continue  # the way in from the ring stays open
		var rx := 434.0 if i % 2 else 400.0
		stand(17, "seats", at.call(rx, rx - 96.0, a), 54, 13, rad_to_deg(Vector2(-sin(deg_to_rad(a)) * rx, cos(deg_to_rad(a)) * (rx - 96.0)).angle()))
	district(18, "poly", oval(c, 268, 176, 0, 356, 90))
	labels[18] = c
	for a: float in [180, -45, 45]:
		door(at.call(318, 224, a), at.call(255, 163, a), 38, 18)
	stand(18, "stage", c, 70, 34, 0)
	for i in 9:
		var a := 20.0 + 40.0 * i
		stand(18, "tent", at.call(190, 122, a), 30, 0, a, true)
	for i in 5:
		stand(18, "fire", at.call(104, 74, 36.0 + 72.0 * i), 12, 0, 0)
	finish("stadium", 120, [42, 430], at.call(425, 335, 145), at.call(318, 224, -145))
	ring.clear()


## Three gates of two arms each around a round hall, with a shuttle waiting between every two arms.
func starport() -> void:
	d.shift = Vector2(0, 5)
	var c := Vector2(650, 600)
	var hex: Array = []
	for i in 7:
		hex.append(point(c, 146, 30 + 60 * i))
	safe_line(hex.slice(0, 4), 42)
	safe_line(hex.slice(3, 7), 41.5)
	safe_line([point(c, 146, -120), point(c, 570, -120)], 44)
	for i in 3:
		var rank := 19 + i
		var a := -90.0 + 120.0 * i
		for turn: float in [a, a + 60.0]:
			district(rank, "line", [point(c, 190, turn), point(c, 520, turn)], {"width": 84.0, "round": true, "arm": turn})
			for branch: Array in [[300, 130], [430, 92]]:
				for side: float in [-60, 60]:
					var from := point(c, branch[0], turn)
					district(rank, "line", [from, point(from, branch[1], turn + side)], {"width": 60.0, "round": true})
			door(point(c, 130, turn), point(c, 185, turn), 38, rank)
			for r: float in [262, 348, 392, 474]:
				var kind: String = ["bench", "scanner", "gatedesk"][i]
				stand(rank, kind, point(c, r, turn), 34 if i == 1 else 40, 18 if i == 1 else 13, turn, i == 1)
		district(rank, "line", [point(point(c, 300, a), 130, a + 60), point(point(c, 300, a + 60), 130, a)], {"width": 54.0, "round": true})
		labels[rank] = point(c, 262, a)
	var door_at: Array = [16, 91]
	pieces.append(d.room(door_at, Vector2i(-4, -3), Vector2i(1, 4)))
	finish("starport", 130, point(c, 560, -120), point(c, 142, 120), point(c, 142, 0), {"gates_at": [-60, 0, 60, 120, 180].map(func(a: float) -> Array: var p := point(c, 490, a); return d.t([p.x, p.y]) + [a])})


## One ramp that winds up around a tower. The safe stairs run along the inside of it.
func overlook() -> void:
	d.shift = Vector2(1, 1)
	var c := Vector2(560, 560)
	var reach := func(a: float) -> float: return 435.0 - 240.0 * a / 360.0
	var gone := func(a: float) -> float: return 435.0 * a - 120.0 * a * a / 360.0
	var ends: Array[float] = [4.0]
	for i in [1, 2, 3]:
		var a := 0.0
		while gone.call(a) < gone.call(450.0) * i / 3.0:
			a += 0.5
		ends.append(a)
	var stairs: Array = []
	for i in 78:
		stairs.append(point(c, reach.call(-10.0 + i * 5.0) - 120.0, -10.0 + i * 5.0))
	safe_line(stairs, 40)
	safe_line([point(c, 505, -10), point(c, reach.call(-10.0) - 120.0, -10)], 44)
	for i in 3:
		var rank := 22 + i
		var from: float = ends[i] + (2.0 if i else 0.0)
		var to: float = ends[i + 1] - (0.0 if i == 2 else 2.0)
		var out: Array = []
		var steps := ceili((to - from) / 4.0)
		for k in steps + 1:
			var a := lerpf(from, to, float(k) / steps)
			out.append(point(c, reach.call(a) + 80.0, a))
		for k in steps + 1:
			var a := lerpf(to, from, float(k) / steps)
			out.append(point(c, reach.call(a) - 80.0, a))
		district(rank, "poly", out)
		var middle := (from + to) / 2.0
		labels[rank] = point(c, reach.call(middle), middle)
		for t: float in [0.2, 0.75]:
			var a := lerpf(ends[i], ends[i + 1], t)
			var r: float = reach.call(a) - 120.0
			if r >= 62.0:
				door(point(c, r, a), point(c, r + 60.0, a), 36, rank)
		var a := from + 9.0
		var n := 0
		while a < to - 6.0:  # things stand by turns near the outer and the inner edge
			var r: float = reach.call(a) + (34.0 if n % 2 else -30.0)
			var kind: String = [["limousine", "barrier"], ["hedge", "fountain" if n % 5 == 1 else "hedge"], ["piano" if n % 4 == 0 else "loungers", "bar"]][i][n % 2]
			var size: Array = {"limousine": [48, 17], "barrier": [30, 9], "hedge": [34, 0], "fountain": [34, 0], "piano": [26, 0], "loungers": [30, 18], "bar": [40, 13]}[kind]
			stand(rank, kind, point(c, r, a), size[0], size[1], a + 90.0, kind == "hedge")
			a += rad_to_deg((62.0 if size[1] else 54.0) / reach.call(a))
			n += 1
	finish("overlook", 114, point(c, 495, -10), Vector2.INF, stairs[-2])


# --- Shapes --------------------------------------------------------------------------------

static func point(c: Vector2, r: float, a: float) -> Vector2:
	return c + Vector2.from_angle(deg_to_rad(a)) * r


static func oval(c: Vector2, rx: float, ry: float, from: float, to: float, steps: int) -> Array:
	return range(steps + 1).map(func(i: int) -> Vector2:
		var a := deg_to_rad(lerpf(from, to, float(i) / steps))
		return c + Vector2(cos(a) * rx, sin(a) * ry))


## A band along part of an oval.
static func hoop(c: Vector2, rx: float, ry: float, half: float, from: float, to: float, steps: int) -> Array:
	return oval(c, rx + half, ry + half, from, to, steps) + oval(c, rx - half, ry - half, to, from, steps)


## The torn end of a piece of the tower.
static func torn(out: Array, dice: RandomNumberGenerator, x: float, half: float, side: float) -> void:
	for k in range(1, 8):
		out.append(Vector2(x + dice.randf_range(-22, 22), side * half * (k / 4.0 - 1.0)))


## The point so far along a line, and which way the line runs there.
static func along(line: Array, share: float) -> Array:
	var whole := 0.0
	for i in line.size() - 1:
		whole += line[i].distance_to(line[i + 1])
	var left := whole * share
	for i in line.size() - 1:
		var step: float = line[i].distance_to(line[i + 1])
		if left <= step or i == line.size() - 2:
			var p: Vector2 = line[i].lerp(line[i + 1], left / step)
			return [p.x, p.y, rad_to_deg((line[i + 1] - line[i]).angle())]
		left -= step
	return []


static func nearest(line: Array, to: Vector2) -> Vector2:
	var best: Vector2 = line[0]
	for i in line.size() - 1:
		var p := Geometry2D.get_closest_point_to_segment(to, line[i], line[i + 1])
		if p.distance_to(to) < best.distance_to(to):
			best = p
	return best


static func plain(list: Array) -> Array:
	return list.map(func(v: Vector2) -> Array: return [v.x, v.y])


## Adds a piece, and keeps its outline in pixels for placing things.
func lay(rank: int, how: String, pts: Array, more: Dictionary) -> void:
	var p: Dictionary = d.piece("safe" if more.has("safe") else "district", how, plain(pts), more)
	if how == "line":
		p.bend = false
	pieces.append(p)
	var shape := PackedVector2Array(pts)
	if how == "line":
		shape = Geometry2D.offset_polyline(shape, float(more.width) / 2.0, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND if more.get("round", false) else Geometry2D.END_BUTT)[0]
	shapes.append([rank, shape])


func district(rank: int, how: String, pts: Array, more := {}) -> void:
	lay(rank, how, pts, more.merged({"rank": rank}))


func safe_line(pts: Array, width: float) -> void:
	lay(0, "line", pts, {"safe": true, "width": width, "round": pts.size() == 2 or pts.size() < 8})


## A short safe way from the street into a district. Its sign hangs where it ends.
func door(from: Vector2, to: Vector2, width: float, rank: int) -> void:
	lay(0, "line", [from, to], {"safe": true, "width": width, "spur": rank})
	doors.append(d.t([to.x, to.y]) + [rank])


## Something solid, if there is room for people around it. Without a width it is round, and `long` its full size.
func stand(rank: int, kind: String, at: Vector2, long: float, wide: float, turn: float, tall := false) -> void:
	var need := Vector2(long, wide).length() / 2.0 if wide else long / 2.0
	var shape := PackedVector2Array()
	for i in (4 if wide else 16):
		shape.append(at + ((Vector2([-1, 1, 1, -1][i] * long, [-1, -1, 1, 1][i] * wide) / 2.0).rotated(deg_to_rad(turn)) if wide else Vector2.from_angle(TAU * i / 16.0) * long / 2.0))
	if kind != "bulkhead":
		var wider: PackedVector2Array = Geometry2D.offset_polygon(shape, 15.0)[0]
		if not Array(wider).all(func(v: Vector2) -> bool: return inside(v, rank)) or blocks.any(func(b: PackedVector2Array) -> bool: return not Geometry2D.intersect_polygons(b, wider).is_empty()):
			print("  no room for a %s at %d, %d (%d)" % [kind, at.x, at.y, need])
			return
	blocks.append(shape)
	if wide:
		solids.append(d.box(kind, at.x, at.y, long, wide, turn, {"tall": tall, "rank": rank, "n": solids.size()}))
	else:
		solids.append(d.piece(kind, "circle", [at.x, at.y, long / 2.0], {"tall": tall, "rank": rank, "n": solids.size(), "turn": turn}))


## Whether a pixel is in this district, off the street and free.
func inside(at: Vector2, rank: int) -> bool:
	return shapes.any(func(s: Array) -> bool: return s[0] == rank and Geometry2D.is_point_in_polygon(at, s[1])) \
		and not shapes.any(func(s: Array) -> bool: return s[0] == 0 and Geometry2D.is_point_in_polygon(at, s[1])) \
		and not blocks.any(func(b: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(at, b))


func roomy(at: Vector2, rank: int) -> bool:
	return inside(at, rank) and range(12).all(func(i: int) -> bool: return inside(at + Vector2.from_angle(TAU * i / 12.0) * ROOM, rank) and inside(at + Vector2.from_angle(TAU * i / 12.0) * ROOM * 0.5, rank))


func finish(id: String, wide: int, start: Variant, way: Variant, vault: Variant, more := {}) -> void:
	for rank: int in labels:
		var box := Rect2()
		for s: Array in shapes:
			if s[0] == rank:
				for v: Vector2 in s[1]:
					box = box.expand(v) if box.has_area() else Rect2(v, Vector2.ONE)
		var free: Array = []
		var x := box.position.x + 5.0
		while x < box.end.x:
			var y := box.position.y + 5.0
			while y < box.end.y:
				# Exactly the middle of a tile, as that is where the game puts it.
				var spot: Vector2 = ((Vector2(x, y) / d.scale).floor() + Vector2(0.5, 0.5)) * d.scale
				if roomy(spot, rank) and not doors.any(func(e: Array) -> bool: return ((Vector2(e[0], e[1]) - d.shift) * d.scale).distance_to(spot) < 34.0):
					free.append(spot)
				y += d.scale
			x += d.scale
		var picked: Array = [free[0]]
		while picked.size() < NODES + 1:
			var best: Vector2 = free[0]
			var gap := -1.0
			for spot: Vector2 in free:
				var near := INF
				for p: Vector2 in picked:
					near = minf(near, p.distance_to(spot))
				if near > gap:
					gap = near
					best = spot
			picked.append(best)
			if picked.size() == NODES + 1:
				print("  %d: %d free tiles, the last node %d tiles from the next" % [rank, free.size(), gap / d.scale])
		marks["R%d" % rank] = picked.slice(0, NODES).map(func(v: Vector2) -> Array: return d.tile(v.x, v.y))
		landmarks.append(d.tile(picked[-1].x, picked[-1].y))
	var spot_of := func(p: Variant) -> Array: return d.tile(p[0], p[1])
	var spots := {"n1": spot_of.call(vault)}
	if not (way is Vector2 and way == Vector2.INF):
		spots.w1 = spot_of.call(way)
	var names := {}
	for rank: int in labels:
		names[str(rank)] = d.tile(labels[rank].x, labels[rank].y)
	var land := {"frame": d.frame(), "walls": true, "pieces": pieces, "solids": solids, "doors": doors}
	land.merge(more)
	d.save(id, {"start": spot_of.call(start), "vault": [], "relays": [], "caches": [], "landmarks": landmarks, "spots": spots, "marks": marks, "labels": names, "gates": [], "groups": [], "land": land}, wide)
	_picture(id, wide)


## A plain picture to check by eye, next to this script.
func _picture(id: String, wide: int) -> void:
	var dot := 6
	var image := Image.create_empty(wide * dot, wide * dot, false, Image.FORMAT_RGB8)
	for y in wide * dot:
		for x in wide * dot:
			var at: Vector2 = (Vector2(x + 0.5, y + 0.5) / dot - d.shift) * d.scale
			var color := Color("0b1015")
			for s: Array in shapes:
				if Geometry2D.is_point_in_polygon(at, s[1]):
					color = Color("a89c84") if s[0] == 0 else Color.from_hsv(fposmod(s[0] * 0.23, 1.0), 0.25, 0.45)
					if s[0] == 0:
						break
			if color != Color("0b1015") and blocks.any(func(b: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(at, b)):
				color = Color("20262c")
			image.set_pixel(x, y, color)
	for part: Array in [[marks.values().reduce(func(a: Array, b: Array) -> Array: return a + b, []), Color("ffb454")], [landmarks, Color("5cd3e6")]]:
		for t: Array in part[0]:
			image.fill_rect(Rect2i(t[0] * dot, t[1] * dot, dot, dot), part[1])
	image.save_png("res://design/%s.png" % id)
