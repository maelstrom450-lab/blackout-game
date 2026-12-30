class_name WallRun
extends RefCounted
## Walls along the edge of a shaped floor, with corners that close. A high wall slopes down to a low one before they meet.

const FALL := 1.3  # how steeply a wall comes down, meters a meter
const LEAST := 2.4  # a high wall whose flat top would be shorter than this stays low
const LOWEST := 1.0  # walls under this count as low


## Every piece of wall: {a, b, n, wide, high, usual, top_a, top_b, out_a, out_b}. `high` is its flat top and `usual` what that would be without its neighbors.
## `high.call(way out, spot)` says how tall a side is, and no wall is thicker than half the room behind it.
static func pieces(arena: Arena, high: Callable, thickest: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var at := {}
	for r: Array in CaveView.rims(arena):
		var a: Vector2 = r[0]
		var b: Vector2 = r[1]
		var n := (b - a).normalized().orthogonal()
		if n.dot(r[2] + r[3]) < 0.0:
			n = -n
		var tall: float = high.call(n, (a + b) / 2.0 - n * 0.15)
		for v: Vector2 in [a, b]:
			if not at.has(_key(v)):
				at[_key(v)] = []
			at[_key(v)].append(out.size())
		out.append({"a": a, "b": b, "n": n, "high": tall, "usual": tall, "wide": _thick(arena, a, b, n, thickest)})
	var tops := _tops(out, at)
	var stubs := out.filter(func(p: Dictionary) -> bool: return p.high >= LOWEST and _is_stub(p, out, at, tops))
	if stubs:
		for p in stubs:
			p.high = maxf(tops[_key(p.a)], tops[_key(p.b)])
		tops = _tops(out, at)
	for i in out.size():
		var p := out[i]
		for end: String in ["a", "b"]:
			var v: Vector2 = p[end]
			var near: Array = at[_key(v)].filter(func(k: int) -> bool: return k != i)
			var wide: float = p.wide
			for k: int in near:
				wide = minf(wide, out[k].wide)
			p["top_" + end] = tops[_key(v)]
			p["out_" + end] = v + p.n * wide
			if near.size() == 1:
				var middle: Vector2 = p.n + out[near[0]].n
				if middle.length() > 0.2:
					middle = middle.normalized()
					p["out_" + end] = v + middle * minf(wide / maxf(middle.dot(p.n), 0.3), wide * 2.5)
	return out


static func _key(v: Vector2) -> Vector2:
	return v.snapped(Vector2.ONE * 0.02)


## How high the walls are at each corner, so that none has to come down more steeply than FALL.
static func _tops(all: Array[Dictionary], at: Dictionary) -> Dictionary:
	var tops := {}
	for v: Vector2 in at:
		tops[v] = (at[v] as Array).reduce(func(least: float, k: int) -> float: return minf(least, all[k].high), INF)
	var moved := true
	while moved:
		moved = false
		for p in all:
			var drop: float = p.a.distance_to(p.b) * FALL
			for ends: Array in [[_key(p.a), _key(p.b)], [_key(p.b), _key(p.a)]]:
				if tops[ends[0]] > tops[ends[1]] + drop + 0.001:
					tops[ends[0]] = tops[ends[1]] + drop
					moved = true
	return tops


## A short high wall with low ones on both sides would stand there like a tooth.
static func _is_stub(p: Dictionary, all: Array[Dictionary], at: Dictionary, tops: Dictionary) -> bool:
	for v: Vector2 in [_key(p.a), _key(p.b)]:
		if not (at[v] as Array).any(func(k: int) -> bool: return all[k].high < LOWEST):
			return false
	return p.a.distance_to(p.b) - (p.high - tops[_key(p.a)] + p.high - tops[_key(p.b)]) / FALL < LEAST


static func _thick(arena: Arena, a: Vector2, b: Vector2, n: Vector2, thickest: float) -> float:
	var wide := 0.15
	var many := maxi(1, ceili(a.distance_to(b)))
	while wide < thickest and not range(many).any(func(k: int) -> bool: return arena.land.on(a.lerp(b, (k + 0.5) / many) + n * (wide * 2.0 + 0.2))):
		wide += 0.1
	return minf(wide, thickest)


## How high this piece is `along` meters from its first end.
static func top_at(p: Dictionary, along: float) -> float:
	return minf(p.high, minf(p.top_a + along * FALL, p.top_b + (p.a.distance_to(p.b) - along) * FALL))


## Whether the wall has its full height for half a meter or more to both sides of a spot, so that something can hang there.
static func holds(p: Dictionary, along: float, half: float) -> bool:
	var long: float = p.a.distance_to(p.b)
	return minf(top_at(p, clampf(along - half, 0.0, long)), top_at(p, clampf(along + half, 0.0, long))) > p.usual - 0.05


## Where the flat top of this piece begins and ends. The two are the same if it has none.
static func _flat(p: Dictionary) -> Vector2:
	var long: float = p.a.distance_to(p.b)
	var from := clampf((p.high - p.top_a) / FALL, 0.0, long)
	var to := clampf(long - (p.high - p.top_b) / FALL, 0.0, long)
	if from > to:
		from = clampf((long + (p.top_b - p.top_a) / FALL) / 2.0, 0.0, long)
		to = from
	return Vector2(from, to)


static func build(side: SurfaceTool, top: SurfaceTool, p: Dictionary) -> void:
	var long: float = p.a.distance_to(p.b)
	var n: Vector2 = p.n
	var flat := _flat(p)
	var stops: Array[float] = [0.0, flat.x, flat.y, long]
	for i in 3:
		if stops[i + 1] - stops[i] < 0.005:
			continue
		var s := stops[i] / long
		var t := stops[i + 1] / long
		var a: Vector2 = p.a.lerp(p.b, s)
		var b: Vector2 = p.a.lerp(p.b, t)
		var far_a: Vector2 = p.out_a.lerp(p.out_b, s)
		var far_b: Vector2 = p.out_a.lerp(p.out_b, t)
		var y_a := top_at(p, stops[i])
		var y_b := top_at(p, stops[i + 1])
		CaveView.quad(side, CoastView._v(a, -0.1), CoastView._v(b, -0.1), CoastView._v(b, y_b), CoastView._v(a, y_a), Vector3(-n.x, 0, -n.y))
		CaveView.quad(top, CoastView._v(a, y_a), CoastView._v(b, y_b), CoastView._v(far_b, y_b), CoastView._v(far_a, y_a), Vector3.UP)
		CaveView.quad(side, CoastView._v(far_a, y_a), CoastView._v(far_b, y_b), CoastView._v(far_b, -0.9), CoastView._v(far_a, -0.9), Vector3(n.x, 0, n.y))


## A lit strip a little under the flat top of a wall.
static func strip(d: Detail, p: Dictionary, color: Color, power: float) -> void:
	var flat := _flat(p)
	if p.high >= LOWEST and flat.y - flat.x > 0.05:
		var way: Vector2 = (p.b - p.a).normalized()
		d.lit(CoastView._v(p.a + way * (flat.x + flat.y) / 2.0 - p.n * 0.02, p.high - 0.12), Vector3(flat.y - flat.x, 0.05, 0.05), color, power, CoastView._turn(way))
