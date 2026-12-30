class_name Land
extends RefCounted
## Ground with any outline: curved walls, round platforms, winding tunnels. A map made of land lists pieces to walk on and
## solid things that stand on them. Pieces may overlap: where two meet, you simply walk across.

const SQUARE := 4.0  # meters, edges are looked up by the square they run through

static var _made: Dictionary = {}

var pieces: Array[Dictionary] = []  # {kind, shape, box, line, width}
var solids: Array[Dictionary] = []  # the same. "tall" ones block sight too
var edges: Array[PackedVector2Array] = []  # pairs of points: where walking ends
var open: Array[Vector2i] = []  # cells of the path grid
var _near: Dictionary = {}  # square to the edges around it
var _under: Dictionary = {}  # square to the pieces that may lie there
var _upon: Dictionary = {}  # and to the solids
var _hides := PackedByteArray()  # for every edge, whether it blocks sight
var _closed := false  # underground: the ground ends at rock, so every edge hides what is behind it
var rims := 0  # so many of the edges are where the ground ends; the rest go around solid things


## The same land as enemies know it: the safe parts are not ground for them, but something in the way.
static func for_enemies(id: String, def: Dictionary, half: float) -> Land:
	var safe: Array = def.pieces.filter(func(p: Dictionary) -> bool: return p.get("safe", false))
	return Land.of(id + " enemies", {"pieces": def.pieces.filter(func(p: Dictionary) -> bool: return not p.get("safe", false)), "solids": def.get("solids", []) + safe}, half) if safe else null


## The land of a plan. Its measures are in tiles from the corner of the map, like everything else in a plan.
static func of(id: String, def: Dictionary, half: float) -> Land:
	if not _made.has(id):
		_made[id] = Land.new()
		(_made[id] as Land)._read(def, half)
	return _made[id]


func _read(def: Dictionary, half: float) -> void:
	_closed = def.get("walls", false)
	for part: Array in [["pieces", pieces], ["solids", solids]]:
		for p: Dictionary in def.get(part[0], []):
			var one := p.duplicate()
			one.shape = _shape(one, half)
			one.box = _box(one.shape)
			(part[1] as Array[Dictionary]).append(one)
	_by_square(pieces, _under)
	_by_square(solids, _upon)
	for i in pieces.size():
		_outline(pieces[i].shape, i, false)
	rims = edges.size()
	_hides.resize(rims)
	_hides.fill(1 if _closed else 0)
	for i in solids.size():
		_outline(solids[i].shape, i, true)
		while _hides.size() < edges.size():
			_hides.append(1 if solids[i].get("tall", false) else 0)
	var lists := {}
	for i in edges.size():
		var r := Rect2(edges[i][0], Vector2.ZERO).expand(edges[i][1]).grow(2.0)
		for x in range(floori(r.position.x / SQUARE), floori(r.end.x / SQUARE) + 1):
			for y in range(floori(r.position.y / SQUARE), floori(r.end.y / SQUARE) + 1):
				(lists.get_or_add(Vector2i(x, y), []) as Array).append(i)
	for square: Vector2i in lists:
		_near[square] = PackedInt32Array(lists[square])
	var seen := {}
	var plain := {}  # squares without an edge anywhere near are ground throughout, or not at all
	for p in pieces:
		var box: Rect2 = p.box
		for x in range(floori(box.position.x), ceili(box.end.x)):
			for y in range(floori(box.position.y), ceili(box.end.y)):
				var c := Vector2i(x, y)
				if not seen.has(c):
					seen[c] = true
					var at := Vector2(c) + Vector2(0.5, 0.5)
					var square := Vector2i((at / SQUARE).floor())
					if _near.has(square):
						if on(at) and gap(at) >= 0.45:
							open.append(c)
						continue
					if not plain.has(square):
						plain[square] = on(at)
					if plain[square]:
						open.append(c)


## A piece is a polygon, a circle, or a line with a width. "bend" rounds off a line or a polygon.
static func _shape(p: Dictionary, half: float) -> PackedVector2Array:
	var at := func(t: Array) -> Vector2: return Vector2(t[0], t[1]) * Arena.CELL - Vector2(half, half)
	if p.has("circle"):
		var out := PackedVector2Array()
		var middle: Vector2 = at.call(p.circle)
		var reach := float(p.circle[2]) * Arena.CELL
		var sides := clampi(roundi(reach * 5.0), 8, 48)
		for i in sides:
			out.append(middle + Vector2.from_angle(TAU * i / sides) * reach)
		return out
	var points := PackedVector2Array((p.get("line", p.get("poly", [])) as Array).map(at))
	if p.has("poly"):
		return _bent(points, true) if p.get("bend", false) else points
	if p.get("bend", true):
		points = _bent(points, false)
	p.path = points
	var strips := Geometry2D.offset_polyline(points, float(p.width) * Arena.CELL / 2.0, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND if p.get("round", false) else Geometry2D.END_BUTT)
	return strips[0]


## A smooth curve through all the points.
static func _bent(points: PackedVector2Array, closed: bool) -> PackedVector2Array:
	var n := points.size()
	var out := PackedVector2Array()
	for i in n if closed else n - 1:
		var a := points[posmod(i - 1, n) if closed else maxi(0, i - 1)]
		var b := points[i]
		var c := points[(i + 1) % n]
		var d := points[posmod(i + 2, n) if closed else mini(n - 1, i + 2)]
		var steps := maxi(2, roundi(b.distance_to(c) / 1.6))
		for k in steps:
			out.append(b.cubic_interpolate(c, a, d, float(k) / steps))
	if not closed:
		out.append(points[n - 1])
	return out


static func _box(shape: PackedVector2Array) -> Rect2:
	var r := Rect2(shape[0], Vector2.ZERO)
	for v in shape:
		r = r.expand(v)
	return r


## Only what lies at the rim counts: not where one piece runs into another, and of a solid only what stands on ground.
func _outline(shape: PackedVector2Array, own: int, solid: bool) -> void:
	var loop := shape.duplicate()
	loop.append(shape[0])
	var parts: Array[PackedVector2Array] = [loop]
	if not solid:
		for i in pieces.size():
			if i != own and (pieces[i].box as Rect2).intersects(_box(shape)):
				var left: Array[PackedVector2Array] = []
				for part in parts:
					left.append_array(Geometry2D.clip_polyline_with_polygon(part, pieces[i].shape))
				parts = left
	for part in parts:
		for n in part.size() - 1:
			if part[n].distance_squared_to(part[n + 1]) > 0.0001:
				edges.append(PackedVector2Array([part[n], part[n + 1]]))


## Whether there is ground here with nothing standing on it.
func on(at: Vector2) -> bool:
	var square := Vector2i((at / SQUARE).floor())
	return _within(at, _under.get(square, [])) and not _within(at, _upon.get(square, []))


static func _within(at: Vector2, list: Array) -> bool:
	for p: Dictionary in list:
		if (p.box as Rect2).has_point(at) and Geometry2D.is_point_in_polygon(at, p.shape):
			return true
	return false


static func _by_square(list: Array[Dictionary], out: Dictionary) -> void:
	for p in list:
		var box: Rect2 = p.box
		for x in range(floori(box.position.x / SQUARE), floori(box.end.x / SQUARE) + 1):
			for y in range(floori(box.position.y / SQUARE), floori(box.end.y / SQUARE) + 1):
				(out.get_or_add(Vector2i(x, y), []) as Array).append(p)


func _around(at: Vector2) -> PackedInt32Array:
	return _near.get(Vector2i((at / SQUARE).floor()), PackedInt32Array())


## How far it is to the nearest edge, up to 2 meters.
func gap(at: Vector2) -> float:
	var best := 2.0
	for i in _around(at):
		best = minf(best, Geometry2D.get_closest_point_to_segment(at, edges[i][0], edges[i][1]).distance_to(at))
	return best


## Keeps a body on the ground. Along an edge it slides, whatever way that edge runs.
func hold(at: Vector2, radius: float) -> Vector2:
	if not on(at) and not on(at + Vector2(0.0037, 0.0013)):  # the engine misjudges a rare point that lines up with a corner, so ask twice
		var nearest := Vector2.INF
		var list := _around(at)
		for i in (range(edges.size()) if list.is_empty() else Array(list)):
			var c := Geometry2D.get_closest_point_to_segment(at, edges[i][0], edges[i][1])
			if c.distance_squared_to(at) < nearest.distance_squared_to(at):
				nearest = c
		if nearest == Vector2.INF:
			return at
		var inward := (nearest - at).normalized() if nearest.distance_squared_to(at) > 0.000001 else Vector2.ZERO
		at = nearest + inward * radius
	for again in 3:
		var moved := false
		for i in _around(at):
			var c := Geometry2D.get_closest_point_to_segment(at, edges[i][0], edges[i][1])
			var away := at - c
			if away.length_squared() < radius * radius - 0.0001 and away.length_squared() > 0.000001:
				at = c + away.normalized() * radius
				moved = true
		if not moved:
			break
	return at


## A straight way from one point to another with room for a body.
func clear(a: Vector2, b: Vector2, pad: float) -> bool:
	if not on(a) or not on(b):
		return false
	var way := Rect2(a, Vector2.ZERO).expand(b).grow(pad)
	for e in edges:
		if way.intersects(Rect2(e[0], Vector2.ZERO).expand(e[1]).grow(0.01)):
			var c := Geometry2D.get_closest_points_between_segments(a, b, e[0], e[1])
			if c[0].distance_to(c[1]) < pad - 0.03:  # someone sliding along an edge is not in its way
				return false
	return true


func blocks(a: Vector2, b: Vector2) -> bool:
	var steps := ceili(a.distance_to(b) / 1.5) + 1
	var seen := {}
	for k in steps + 1:
		var square := Vector2i((a.lerp(b, float(k) / steps) / SQUARE).floor())
		if seen.has(square):
			continue
		seen[square] = true
		for i: int in _near.get(square, PackedInt32Array()):
			if _hides[i] and Geometry2D.segment_intersects_segment(a, b, edges[i][0], edges[i][1]) != null:
				return true
	return false


## Whether this is on a safe street, where no enemy can go.
func is_safe(at: Vector2) -> bool:
	return pieces.any(func(p: Dictionary) -> bool: return p.get("safe", false) and (p.box as Rect2).has_point(at) and Geometry2D.is_point_in_polygon(at, p.shape))


## What kind of ground this is. The piece that comes last in the plan lies on top.
func kind_at(at: Vector2) -> String:
	for i in range(pieces.size() - 1, -1, -1):
		if (pieces[i].box as Rect2).has_point(at) and Geometry2D.is_point_in_polygon(at, pieces[i].shape):
			return pieces[i].kind
	return ""


## The nearest point where the ground ends.
func shore(at: Vector2) -> Vector2:
	var best := Vector2.INF
	for e in edges:
		var c := Geometry2D.get_closest_point_to_segment(at, e[0], e[1])
		if c.distance_squared_to(at) < best.distance_squared_to(at):
			best = c
	return best
