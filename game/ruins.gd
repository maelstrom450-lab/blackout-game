class_name Ruins
extends RefCounted
## What is left lying around in the Dims: heaps of rubble, dead cars, craters, and the machines that beam you from one area to the next.

const PAINT: Array[Color] = [Color("7a4038"), Color("4a6070"), Color("7c7458"), Color("565c50"), Color("8a8684")]
const DARK := Color("1b1f25")


## Everything of a map made of letters, drawn in one go.
static func scatter(parent: Node3D, arena: Arena) -> void:
	var d := Detail.new()
	for r in arena.rubble:
		_debris(d, arena, r)
	for i in arena.wrecks.size():
		var r := arena.wrecks[i]
		wreck(d, r.get_center(), 0.0 if r.size.x >= r.size.y else PI / 2.0, i)
	craters(d, arena)
	d.build(parent, true)


## Rubble comes in rows of tiles, so every tile gets its share, higher where more of it lies around.
static func _debris(d: Detail, arena: Arena, r: Rect2) -> void:
	for x in int(r.size.x / Arena.CELL):
		for y in int(r.size.y / Arena.CELL):
			var c := r.position + (Vector2(x, y) + Vector2(0.5, 0.5)) * Arena.CELL
			var around := 0
			for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				if arena.rubble.any(func(o: Rect2) -> bool: return o.has_point(c + way * Arena.CELL)):
					around += 1
			_chunks(d, c, 0.95, 5, 0.35 + 0.17 * around, _stone(arena, c), hash(c))


static func _stone(arena: Arena, at: Vector2) -> Color:
	for part in arena.districts:
		if part.rect.has_point(at) and part.get("wall", "") != "":
			return Color(str(part.wall)).lerp(Color("8a867c"), 0.45)
	return Color("7c7a74")


static func _chunks(d: Detail, c: Vector2, reach: float, many: int, high: float, stone: Color, dice: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = dice
	d.box(_v(c, high * 0.28), Vector3(reach * 1.7, high * 0.56, reach * 1.6), stone.darkened(0.3), rng.randf() * TAU, 0.06)
	for i in many:
		var out := Vector2.from_angle(TAU * i / many + rng.randf()) * reach * rng.randf_range(0.2, 0.72)
		var size := Vector3(rng.randf_range(0.45, 1.0), rng.randf_range(0.3, 0.6), rng.randf_range(0.4, 0.8))
		var up := high * (1.0 - out.length() / reach * 0.8)
		d.box(_v(c + out, maxf(0.14, up)), size, stone.lightened(rng.randf_range(-0.08, 0.14)), rng.randf() * TAU, rng.randf_range(-0.5, 0.5))
	if rng.randf() < 0.4:  # bent steel sticking out
		d.box(_v(c, high + 0.25), Vector3(0.07, 1.1, 0.07), Color("7a4a34"), rng.randf() * TAU, 0.6)


## A round heap.
static func heap(d: Detail, c: Vector2, reach: float, n: int) -> void:
	var stone: Color = [Color("8a867c"), Color("7c8086"), Color("8c8272")][n % 3]
	_chunks(d, c, reach * 0.62, 7, 1.0, stone, n * 31 + 7)
	for i in 6:
		_chunks(d, c + Vector2.from_angle(TAU * i / 6.0 + n) * reach * 0.62, reach * 0.36, 3, 0.38, stone, n * 31 + i)


## A car somebody left years ago: burnt out, on its rims, one door gone.
static func wreck(d: Detail, c: Vector2, turn: float, n: int) -> void:
	var paint := PAINT[n % PAINT.size()]
	var put := func(x: float, y: float, z: float, size: Vector3, color: Color, more := 0.0, tip := 0.0) -> void:
		d.box(_v(c, y) + Vector3(x, 0, z).rotated(Vector3.UP, turn), size, color, turn + more, tip)
	put.call(0, 0.5, 0, Vector3(3.7, 0.5, 1.6), paint)
	put.call(0, 0.24, 0, Vector3(3.4, 0.2, 1.4), DARK)
	put.call(-0.15, 0.95, 0, Vector3(1.8, 0.46, 1.34), DARK)
	put.call(-0.15, 1.2, 0, Vector3(1.66, 0.07, 1.36), paint.darkened(0.15))
	for x: float in [-0.95, 0.7]:
		for z: float in [-0.64, 0.64]:
			put.call(x, 0.96, z, Vector3(0.09, 0.5, 0.09), paint.darkened(0.2))
	for x: float in [-1.2, 1.2]:
		for z: float in [-0.76, 0.76]:
			put.call(x, 0.26, z, Vector3(0.62, 0.5, 0.18), Color("101216"))
	put.call(1.35, 0.82, 0.1, Vector3(1.0, 0.06, 1.4), paint.lightened(0.06), 0.12, 0.1)  # the hood never closed again
	put.call(0.3, 0.12, 1.0, Vector3(0.9, 0.06, 0.5), paint.darkened(0.1), 0.5)
	for spot: Vector2 in [Vector2(-0.7, 0.81), Vector2(1.5, -0.81)]:
		put.call(spot.x, 0.55, spot.y, Vector3(0.6, 0.26, 0.02), Color("6a4028"))


## Holes from whatever hit the place. You walk right through them.
static func craters(d: Detail, arena: Arena) -> void:
	for n in arena.craters.size():
		var c: Vector2 = arena.craters[n].pos
		var r: float = arena.craters[n].reach * 0.8
		var rng := RandomNumberGenerator.new()
		rng.seed = n + 5
		d.rod(_v(c, 0.02), r, 0.03, Color("35332f")).rod(_v(c, 0.028), r * 0.72, 0.03, Color("25241f")).rod(_v(c, 0.036), r * 0.42, 0.03, Color("171715"))
		for i in 14:
			var a := TAU * i / 14.0 + rng.randf_range(-0.15, 0.15)
			d.box(_v(c + Vector2.from_angle(a) * r * rng.randf_range(0.92, 1.12), 0.06), Vector3(rng.randf_range(0.25, 0.6), 0.14, rng.randf_range(0.2, 0.45)), Color("6c6860").lightened(rng.randf() * 0.12), a, rng.randf_range(-0.3, 0.3))
		for i in 5:  # cracks running out from it
			var a := TAU * i / 5.0 + rng.randf()
			d.box(_v(c + Vector2.from_angle(a) * r * 1.35, 0.018), Vector3(r * 0.7, 0.02, 0.07), Color("201f1c"), -a)


## Two rings between three pylons, and a column of light you step into.
static func dematerializer(parent: Node3D, at: Vector2, color: Color) -> void:
	var d := Detail.new()
	d.rod(_v(at, 0.07), 1.15, 0.14, Color("2c333d")).rod(_v(at, 0.16), 0.95, 0.06, Color("414b58"))
	for i in 18:
		var out := Vector2.from_angle(TAU * i / 18.0)
		d.lit(_v(at + out * 1.02, 0.17), Vector3(0.2, 0.05, 0.1), color, 1.8, -TAU * i / 18.0 - PI / 2.0)
	for i in 3:
		var out := Vector2.from_angle(TAU * i / 3.0 + PI / 6.0 + PI)
		var turn := -out.angle()
		d.box(_v(at + out * 1.12, 1.1), Vector3(0.3, 2.2, 0.36), Color("4c5866"), turn).box(_v(at + out * 0.98, 2.25), Vector3(0.6, 0.16, 0.3), Color("2c333d"), turn)
		d.lit(_v(at + out * 0.95, 1.1), Vector3(0.04, 1.7, 0.1), color, 1.8, turn)
	for y: float in [0.75, 2.0]:
		for i in 24:
			var a := TAU * i / 24.0
			d.box(_v(at + Vector2.from_angle(a) * 0.86, y), Vector3(0.24, 0.1, 0.1), Color("8a96a4"), -a - PI / 2.0)
			if i % 2:
				d.lit(_v(at + Vector2.from_angle(a) * 0.8, y), Vector3(0.14, 0.04, 0.06), color, 2.0, -a - PI / 2.0)
	d.build(parent, true)
	var light := MeshInstance3D.new()
	var column := CylinderMesh.new()
	column.top_radius = 0.5
	column.bottom_radius = 0.62
	column.height = 2.1
	light.mesh = column
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(color, 0.22)
	light.material_override = mat
	light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light.position = _v(at, 1.2)
	parent.add_child(light)
	RoomBuilder._lamp(parent, at, color, 7.0, 2.0, false)


static func _v(at: Vector2, up: float) -> Vector3:
	return Vector3(at.x, up, at.y)
