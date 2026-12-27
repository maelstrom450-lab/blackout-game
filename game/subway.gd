class_name Subway
extends RefCounted
## A real stretch of subway: a trench beside the platform, rails, a tunnel at both ends and a whole train.
## A map says "subway": which side of the tracks its platform is on ("n" or "s"), where the train goes, and,
## when the train doesn't fill its tiles, where it starts along the tracks and how long it is.

const DEEP := 1.15  # how far the rails lie below the platform
const CONCRETE := Color("6a6862")
const TILE := Color("c8c0a8")
const STEEL := Color("9aa6b2")
const PAINT := Color("d0622b")


## The ground the tracks lie in, or nothing.
static func trench(arena: Arena) -> Rect2:
	if not arena.data.has("subway"):
		return Rect2()
	var out := arena.trains[0]
	for r in arena.pits:
		if r.position.y < out.end.y + 0.1 and r.end.y > out.position.y - 0.1:
			out = out.merge(r)
	return out


## What is left of a floor around the trench.
static func around(whole: Rect2, hole: Rect2) -> Array[Rect2]:
	if not hole.has_area():
		return [whole]
	var out: Array[Rect2] = []
	for r: Rect2 in [Rect2(whole.position, Vector2(whole.size.x, hole.position.y - whole.position.y)), Rect2(whole.position.x, hole.end.y, whole.size.x, whole.end.y - hole.end.y),
			Rect2(whole.position.x, hole.position.y, hole.position.x - whole.position.x, hole.size.y), Rect2(hole.end.x, hole.position.y, whole.end.x - hole.end.x, hole.size.y)]:
		if r.size.x > 0.01 and r.size.y > 0.01:
			out.append(r)
	return out


static func dress(parent: Node3D, arena: Arena) -> void:
	var r := trench(arena)
	var how: Dictionary = arena.data.subway
	var south: bool = how.side == "s"
	var d := Detail.new()
	_bed(d, r, arena.trains[0].get_center().y)
	_edge(d, parent, r, south)
	_tunnel(d, parent, r, -1.0, south)
	_tunnel(d, parent, r, 1.0, south)
	for t in arena.trains:
		if how.has("train"):
			t = Rect2(t.position.x + how.train[0], t.position.y, how.train[1], t.size.y)
		_train(d, parent, t, str(how.to), south)
	d.build(parent, true)


# --- Tracks ---------------------------------------------------------------------

static func _bed(d: Detail, r: Rect2, line: float) -> void:
	var mid := r.get_center()
	d.box(Vector3(mid.x, -DEEP - 0.15, mid.y), Vector3(r.size.x, 0.1, r.size.y), Color("1e1c1a"))
	# The platform's side of the trench is the one that shows.
	d.box(Vector3(mid.x, -DEEP / 2.0 - 0.02, r.position.y + 0.04), Vector3(r.size.x, DEEP, 0.08), TILE.darkened(0.45))
	d.box(Vector3(mid.x, -0.34, r.position.y + 0.1), Vector3(r.size.x, 0.14, 0.05), PAINT.darkened(0.25))
	for i in 3:
		d.rod(Vector3(mid.x, -0.6 - i * 0.12, r.position.y + 0.14), 0.035, r.size.x, [Color("26282c"), Color("5a3a28"), Color("26282c")][i], "x")
	for i in int(r.size.x / 0.85):
		var x := r.position.x + 0.4 + i * 0.85
		d.box(Vector3(x, -DEEP - 0.04, line), Vector3(0.3, 0.12, 2.7), Color("4a3a2e").darkened(absi(hash(i)) % 3 * 0.1))
		if i % 2 == 0:  # gravel
			for k in 3:
				var pick := absi(hash(i * 7 + k))
				d.box(Vector3(x + pick % 9 * 0.08, -DEEP - 0.07, r.position.y + 0.3 + pick % 53 * 0.1), Vector3(0.16, 0.09, 0.13), Color("4a4844").darkened(pick % 4 * 0.09), pick % 6)
	for side: float in [-0.75, 0.75]:
		d.box(Vector3(mid.x, -DEEP + 0.03, line + side), Vector3(r.size.x, 0.05, 0.16), Color("5a4238"))
		d.box(Vector3(mid.x, -DEEP + 0.1, line + side), Vector3(r.size.x, 0.12, 0.08), Color("c0c8d0"))
	d.box(Vector3(mid.x, -DEEP + 0.1, line + 1.7), Vector3(r.size.x, 0.1, 0.1), Color("d8a828"))  # live
	for i in int(r.size.x / 12.0):  # signal lamps
		var x := r.position.x + 7.0 + i * 12.0
		d.box(Vector3(x, -0.72, r.end.y - 0.5), Vector3(0.18, 0.75, 0.18), Color("20242a"))
		d.lit(Vector3(x, -0.42, r.end.y - 0.39), Vector3(0.1, 0.1, 0.04), Color("5dff9a") if i % 3 else Color("ff4a3a"), 2.4)


## The yellow line, and the warning everyone has stopped hearing.
static func _edge(d: Detail, parent: Node3D, r: Rect2, south: bool) -> void:
	var line := r.end.y if south else r.position.y
	var out := 1.0 if south else -1.0
	d.box(Vector3(r.get_center().x, 0.03, line + out * 0.12), Vector3(r.size.x, 0.05, 0.24), Color("d8d4c8"))
	d.box(Vector3(r.get_center().x, 0.027, line + out * 0.62), Vector3(r.size.x, 0.03, 0.46), Color("e0b73c"))
	for i in int(r.size.x / 0.5):
		d.box(Vector3(r.position.x + 0.25 + i * 0.5, 0.047, line + out * 0.62), Vector3(0.24, 0.02, 0.3), Color("b8902c"))
	for i in int(r.size.x / 24.0):
		words(parent, "MIND THE GAP", Vector3(r.position.x + 12.0 + i * 24.0, 0.05, line + out * 1.25), Vector3(-90, 0, 0), Color("e8e0c8"), 0.0085)


## A square mouth in the rock, dark inside, with the tracks running into it.
static func _tunnel(d: Detail, parent: Node3D, r: Rect2, side: float, inside: bool) -> void:
	var out := r.position.x if side < 0.0 else r.end.x
	var mid := out - side * 2.0
	var z := r.get_center().y
	var tall := 2.35
	# Under a building only the mouth shows. In the open the whole tube does.
	var slab := CONCRETE.lightened(0.05) if inside else CONCRETE.darkened(0.25)
	d.box(Vector3(mid, tall + 0.4, z), Vector3(4.0, 0.8, r.size.y + 1.0), slab)
	d.box(Vector3(mid, (tall - DEEP) / 2.0, r.position.y - 0.2), Vector3(4.0, tall + DEEP, 0.5), CONCRETE)
	d.box(Vector3(mid, (tall - DEEP) / 2.0, r.end.y + 0.2), Vector3(4.0, tall + DEEP, 0.5), CONCRETE)
	var face := out - side * 4.0
	d.box(Vector3(face, tall + 0.4, z), Vector3(0.3, 1.0, r.size.y + 1.4), CONCRETE.lightened(0.15))
	for edge: float in [r.position.y - 0.25, r.end.y + 0.25]:
		d.box(Vector3(face, (tall - DEEP) / 2.0, edge), Vector3(0.3, tall + DEEP, 0.7), CONCRETE.lightened(0.15))
	for i in 10:
		d.box(Vector3(face - side * 0.17, tall - 0.02, r.position.y + 0.3 + i * (r.size.y - 0.6) / 9.0), Vector3(0.03, 0.2, 0.32), Color("e0b73c") if i % 2 else Color("1c1e22"))
	var dark := RoomBuilder.box(parent, Rect2(minf(face, out), r.position.y, 4.0, r.size.y).grow_individual(-0.6 if side > 0.0 else 0.0, 0, -0.6 if side < 0.0 else 0.0, 0), -DEEP, tall + DEEP, Color("050608"))
	(dark.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	d.lit(Vector3(face - side * 0.2, tall + 0.5, r.position.y + 0.8), Vector3(0.05, 0.22, 0.22), Color("ff4a3a"), 2.6)
	d.lit(Vector3(face - side * 0.2, tall + 0.5, r.position.y + 1.2), Vector3(0.05, 0.22, 0.22), Color("3a1a16"), 1.0)


# --- The train ------------------------------------------------------------------

static func _train(d: Detail, parent: Node3D, r: Rect2, bound_for: String, south: bool) -> void:
	var cars := maxi(2, roundi(r.size.x / 14.0))
	var long := (r.size.x - 0.5 * (cars - 1)) / cars
	var z := r.get_center().y
	for n in cars:
		var x := r.position.x + n * (long + 0.5)
		_car(d, x, long, z, r.size.y - 0.55, n)
		if n:
			d.box(Vector3(x - 0.25, 0.55, z), Vector3(0.6, 2.2, 1.8), Color("1c1e22"))
	_nose(d, parent, r.end.x, z, r.size.y - 0.55, bound_for)
	for i in cars * 2:  # light falls out of the open doors onto the platform
		var glow := OmniLight3D.new()
		glow.position = Vector3(r.position.x + (i + 0.5) * r.size.x / (cars * 2), 1.2, r.end.y + 1.0 if south else r.position.y - 1.0)
		glow.light_color = Color("ffe0a8")
		glow.light_energy = 1.3
		glow.omni_range = 5.5
		parent.add_child(glow)


static func _car(d: Detail, x: float, long: float, z: float, wide: float, n: int) -> void:
	var mid := x + long / 2.0
	d.box(Vector3(mid, -0.55, z), Vector3(long - 0.3, 0.4, wide - 0.4), Color("22262c"))
	for end: float in [0.16, 0.84]:
		for side: float in [-0.75, 0.75]:
			for w: float in [-0.65, 0.65]:
				d.rod(Vector3(x + long * end + w, -DEEP + 0.48, z + side), 0.34, 0.14, Color("50565e"), "z")
		d.box(Vector3(x + long * end, -DEEP + 0.5, z), Vector3(2.3, 0.22, 1.9), Color("2c3036"))
	d.box(Vector3(mid, 0.05, z), Vector3(long, 0.8, wide), STEEL.darkened(0.12))
	d.box(Vector3(mid, 0.32, z), Vector3(long + 0.02, 0.2, wide + 0.04), PAINT)
	d.box(Vector3(mid, 1.05, z), Vector3(long - 0.06, 1.2, wide - 0.08), Color("14181e"))
	d.box(Vector3(mid, 1.74, z), Vector3(long, 0.26, wide), STEEL)
	d.box(Vector3(mid, 1.92, z), Vector3(long - 0.1, 0.14, wide - 0.5), STEEL.lightened(0.1))
	d.box(Vector3(mid, 2.02, z), Vector3(long - 0.3, 0.08, wide - 1.2), STEEL.darkened(0.1))
	for i in 2:
		d.box(Vector3(x + long * (0.27 + i * 0.46), 2.13, z), Vector3(2.0, 0.2, 1.3), Color("7a8490"))
		for k in 5:
			d.box(Vector3(x + long * (0.27 + i * 0.46) - 0.8 + k * 0.4, 2.24, z), Vector3(0.12, 0.03, 1.1), Color("343a42"))
	# Along the side: window, window, door. A few passengers never got off.
	var steps := int(long / 1.55)
	var start := x + (long - steps * 1.55) / 2.0 + 0.775
	for i in steps:
		var at := start + i * 1.55
		var pick := absi(hash(n * 31 + i))
		for side: float in [-1.0, 1.0]:
			var face := z + side * wide / 2.0
			if i % 4 == 2:
				d.box(Vector3(at, 0.68, face), Vector3(1.36, 2.06, 0.06), STEEL.lightened(0.12))
				d.box(Vector3(at, 0.68, face + side * 0.02), Vector3(0.05, 2.0, 0.05), Color("1c2026"))
				for half: float in [-0.34, 0.34]:
					d.lit(Vector3(at + half, 1.1, face + side * 0.03), Vector3(0.42, 0.85, 0.03), Color("e8b060"), 0.35)
			elif pick % 9 != 0:
				d.lit(Vector3(at, 1.08, face), Vector3(1.24, 0.86, 0.05), Color("e8b060"), 0.35)
				if pick % 4 == 1:
					d.box(Vector3(at + 0.2, 0.92, face + side * 0.03), Vector3(0.36, 0.5, 0.02), Color("3a2c24"))
					d.box(Vector3(at + 0.2, 1.27, face + side * 0.03), Vector3(0.2, 0.22, 0.02), Color("3a2c24"))
			d.box(Vector3(at + 0.72, 1.05, face), Vector3(0.12, 1.2, 0.06), STEEL.darkened(0.1))
	# Somebody has been here with a spray can.
	var tag := Detail.NEON[n % Detail.NEON.size()]
	for i in 7:
		var pick := absi(hash(n * 17 + i))
		d.box(Vector3(x + long * 0.42 + i * 0.34, 0.02 + pick % 5 * 0.05, z + wide / 2.0 + 0.03), Vector3(0.12 + pick % 3 * 0.1, 0.42, 0.015), tag.darkened(0.2), 0.0)


static func _nose(d: Detail, parent: Node3D, x: float, z: float, wide: float, bound_for: String) -> void:
	d.box(Vector3(x + 0.25, 0.05, z), Vector3(0.6, 0.8, wide - 0.15), STEEL.darkened(0.2))
	d.box(Vector3(x + 0.2, 0.32, z), Vector3(0.74, 0.2, wide - 0.1), PAINT)
	d.box(Vector3(x + 0.14, 1.1, z), Vector3(0.4, 1.4, wide - 0.3), STEEL.darkened(0.05))
	d.box(Vector3(x + 0.35, 1.0, z), Vector3(0.05, 0.8, wide - 0.8), Color("10161e"))
	d.box(Vector3(x + 0.37, 0.72, z - 0.4), Vector3(0.04, 0.05, 0.9), Color("30363e"))
	d.lit(Vector3(x + 0.36, 1.62, z), Vector3(0.05, 0.26, 1.7), Color("ffb03a"), 0.35)
	words(parent, bound_for, Vector3(x + 0.41, 1.62, z), Vector3(0, 90, 0), Color("ffc85a"), 0.0065)
	for side: float in [-1.0, 1.0]:
		d.lit(Vector3(x + 0.57, 0.02, z + side * (wide / 2.0 - 0.5)), Vector3(0.05, 0.2, 0.34), Color("fff4d8"), 3.0)
		d.lit(Vector3(x + 0.57, -0.2, z + side * (wide / 2.0 - 0.5)), Vector3(0.05, 0.08, 0.34), Color("ff3a2a"), 1.6)
	d.box(Vector3(x + 0.6, -0.55, z), Vector3(0.5, 0.2, 0.4), Color("1c1e22"))
	var beam := SpotLight3D.new()
	beam.position = Vector3(x + 0.6, 0.1, z)
	beam.rotation_degrees = Vector3(-6, -90, 0)
	beam.light_color = Color("fff0d0")
	beam.light_energy = 5.0
	beam.spot_range = 22.0
	beam.spot_angle = 26.0
	parent.add_child(beam)


## Letters painted on something, rather than floating in front of it.
static func words(parent: Node3D, text: String, at: Vector3, turn: Vector3, color: Color, size := 0.006) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.modulate = color
	l.font_size = 48
	l.outline_size = 0
	l.pixel_size = size
	l.position = at
	l.rotation_degrees = turn
	l.double_sided = false
	parent.add_child(l)
	return l
