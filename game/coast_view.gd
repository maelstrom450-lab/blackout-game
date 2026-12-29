class_name CoastView
extends Node3D
## The Breakwater: open sea, a long curved wall people live on, piers, a stranded barge, and a lighthouse that burns again
## once its lens is back. The ground is drawn from the same outlines people walk on. The rules are in sim/tide.gd and sim/chores.gd.

const SEA := -1.35
const CONCRETE := Color("8a8f90")
const WOOD := Color("7a5c40")
const RUST := Color("8a4a2c")
const STEEL := Color("8a96a2")
const DARK := Color("20262c")
const WARM := Color("ffd08a")
const FOAM := Color("d8f0f4")
const LANE_Y := 0.3  # just over the kerbs, so nothing cuts through it
const WAVE_SPEED := 11.0  # meters a second
const PAINTS: Array[Color] = [Color("b8502e"), Color("3f7f8a"), Color("c8a040"), Color("5a7a4a"), Color("7a4a5a")]
## How each kind of ground looks: material, color, size of its pattern, how high its top lies, how far its foot reaches out.
const GROUND := {
	"sand": ["grass", Color("a8936a"), 0.5, -0.03, 3.4], "wall": ["concrete", CONCRETE, 1.0, 0.0, 0.5], "deck": ["plate", Color("7a5648"), 1.0, 0.03, 0.0],
	"planks": ["planks", WOOD, 1.0, 0.045, 0.0], "pad": ["paving", Color("8c8a80"), 1.2, 0.015, 0.25], "tower": ["paving", Color("9a978c"), 1.6, 0.02, 1.0],
	"blocks": ["concrete", Color("6e7476"), 0.6, -0.12, 0.0], "rock": ["concrete", Color("5a5f5c"), 0.7, -0.08, 0.8],
}

## The marked lane. Its long axis is the way the wave runs.
const LANE := "
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec2 size;
uniform float filled;
uniform float wet;
uniform float front;
uniform float now;
float grain(vec2 p) { return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453); }
float smooth_grain(vec2 p) {
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(grain(p), grain(p + vec2(1, 0)), f.x), mix(grain(p + vec2(0, 1)), grain(p + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 at = vec2(UV.x * size.x, (UV.y - 0.5) * size.y);  // meters from the water, meters from the middle
	float side = size.y * 0.5 - abs(at.y);
	float end = min(at.x, size.x - at.x);
	float ends = smoothstep(0.0, 1.2, at.x);
	if (wet >= 0.0) {  // foam that runs off
		float bubbles = smooth_grain(at * vec2(1.6, 3.0)) * 0.6 + smooth_grain(at * 6.0 + 7.0) * 0.4;
		ALBEDO = vec3(0.86, 0.96, 0.98);
		ALPHA = smoothstep(0.95 - wet * 0.75, 1.2 - wet * 0.75, bubbles) * 0.5 * smoothstep(front, front - 1.5, at.x) * smoothstep(0.0, 0.5, side) * ends * smoothstep(0.0, 0.6, end);
	} else {
		float edge = max(1.0 - smoothstep(0.1, 0.16, side), 1.0 - smoothstep(0.1, 0.16, size.x - at.x));
		float bend = fract((at.x + abs(at.y) * 0.75 - now * (2.5 + filled * 3.0)) / 2.0);
		float arrow = smoothstep(0.0, 0.05, bend) * (1.0 - smoothstep(0.24, 0.29, bend)) * smoothstep(0.35, 0.45, side);
		float water = 1.0 - smoothstep(filled * size.x - 0.1, filled * size.x + 0.1, at.x);
		ALBEDO = mix(vec3(0.35, 0.8, 0.92), vec3(0.95, 1.0, 1.0), max(edge, arrow));
		ALPHA = max(max(edge * 0.95, arrow * 0.75), 0.14 + water * 0.26) * ends;
	}
}
"


## The wave itself: dark water with streaks running up its back, foam on the crest and at its foot.
const WATER := "
shader_type spatial;
render_mode cull_disabled, depth_draw_always;
uniform float now;
varying vec3 at;
float grain(vec2 p) { return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453); }
float smooth_grain(vec2 p) {
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(grain(p), grain(p + vec2(1, 0)), f.x), mix(grain(p + vec2(0, 1)), grain(p + vec2(1, 1)), f.x), f.y);
}
void vertex() { at = VERTEX; }
void fragment() {
	float up = clamp(at.y / 1.7, 0.0, 1.0);
	float streaks = smooth_grain(vec2(at.z * 3.2, (at.x - at.y) * 0.7 - now * 1.5));
	float froth = smooth_grain(vec2(at.z * 5.0, at.y * 5.0 + at.x * 3.0 + now * 4.0));
	float crest = smoothstep(1.2, 1.55, at.y + froth * 0.45 - 0.1);
	float foot = smoothstep(0.55, 0.15, at.y - froth * 0.35) * smoothstep(-0.2, 0.3, at.x);
	float foam = max(max(crest, foot), smoothstep(0.62, 0.8, streaks) * 0.55 * up);
	ALBEDO = mix(mix(vec3(0.015, 0.11, 0.16), vec3(0.05, 0.3, 0.36), up), vec3(0.62, 0.72, 0.74), foam);
	ROUGHNESS = mix(0.35, 0.95, foam);
	SPECULAR = 0.3;
	ALPHA = smoothstep(-3.4, -1.8, at.x + froth * 0.4) * 0.97;
}
"


var main: GameMain
var _arena: Arena
var _things: Dictionary = {}  # kind to its nodes, by number
var _beam := Node3D.new()
var _lamp := OmniLight3D.new()
var _glass: StandardMaterial3D
var _lane: MeshInstance3D  # where the next wave runs, with arrows the way it goes
var _paint: ShaderMaterial
var _wave: MeshInstance3D
var _water: ShaderMaterial
var _run := -9.0  # seconds since the wave landed, below zero while it is still coming
var _spray: GPUParticles3D
var _from := Vector2.ZERO
var _to := Vector2.DOWN


static func _v(at: Vector2, y: float) -> Vector3:
	return Vector3(at.x, y, at.y)


## A spot of the drawing the plan was made from.
static func drawn(arena: Arena, x: float, y: float) -> Vector2:
	var f: Array = GameData.plans[arena.map_id].land.frame
	return Vector2(x / float(f[0]) + float(f[1]), y / float(f[0]) + float(f[2])) * Arena.CELL - Vector2(arena.half, arena.half)


# --- Ground ---------------------------------------------------------------------

static func ground(parent: Node3D, arena: Arena) -> void:
	var sea := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * (arena.half * 2.0 + 140.0)
	sea.mesh = plane
	sea.position.y = SEA
	sea.material_override = Surface.make("water", Color("1a4a52"), 1.3)
	parent.add_child(sea)
	var foam := RoadView._strips()
	for p in arena.land.pieces:
		if p.kind != "planks":
			var look: Array = GROUND[p.kind]
			var near: float = look[4] - (0.75 if p.kind == "sand" else 0.05)
			_hem(foam, p.shape, near, 0.34, SEA + 0.05)
			_hem(foam, p.shape, near, 0.95, SEA + 0.03)
			if p.kind == "sand":
				_hem(foam, p.shape, near + 1.6, 0.22, SEA + 0.04)
		slab(parent, p, GROUND[p.kind], GROUND[p.kind][3] - 0.12 if p.kind == "planks" else SEA - 0.3)
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(FOAM, 0.17)
	white.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	RoadView._lay(parent, foam, white)
	var d := Detail.new()
	for p in arena.land.pieces:
		_edge(d, arena, p)
	for s in arena.land.solids:
		_solid(parent, d, s, arena)
	_homes(parent, d, arena)
	_stop(parent, d, arena)
	_wrecks(d, arena)
	d.build(parent, true)


## Which way is out, at every corner of an outline.
static func _outward(shape: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var turn := -1.0 if Geometry2D.is_polygon_clockwise(shape) else 1.0
	for i in shape.size():
		var way := (shape[(i + 1) % shape.size()] - shape[posmod(i - 1, shape.size())]).normalized()
		out.append(Vector2(way.y, -way.x) * turn)
	return out


## A band around an outline, from `near` to `near + wide` outside of it.
static func _hem(st: SurfaceTool, shape: PackedVector2Array, near: float, wide: float, y: float) -> void:
	var out := _outward(shape)
	for i in shape.size():
		var n := (i + 1) % shape.size()
		var ripple := wide * (0.75 + 0.5 * absf(sin(shape[i].x * 0.9 + shape[i].y * 1.3)))
		var after := wide * (0.75 + 0.5 * absf(sin(shape[n].x * 0.9 + shape[n].y * 1.3)))
		var a := shape[i] + out[i] * near
		var b := shape[n] + out[n] * near
		RoadView._flat(st, a, b, b + out[n] * after, y)
		RoadView._flat(st, a, b + out[n] * after, a + out[i] * ripple, y)


static func slab(parent: Node3D, p: Dictionary, look: Array, foot: float, side_look: Material = null) -> void:
	var shape: PackedVector2Array = p.shape
	var top: float = look[3]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var order := Geometry2D.triangulate_polygon(shape)
	for i in range(0, order.size(), 3):
		var a := shape[order[i]]
		var b := shape[order[i + 1]]
		var c := shape[order[i + 2]]
		if (b - a).cross(c - a) < 0.0:
			var swap := b
			b = c
			c = swap
		for v: Vector2 in [a, b, c]:
			st.add_vertex(_v(v, top))
	var out := _outward(shape)
	for i in shape.size():
		var n := (i + 1) % shape.size()
		var low_a := _v(shape[i] + out[i] * float(look[4]), foot)
		var low_b := _v(shape[n] + out[n] * float(look[4]), foot)
		var up_a := _v(shape[i], top)
		var up_b := _v(shape[n], top)
		var side := out[i] + out[n]
		var normal := (Vector3(side.x, 0.0, side.y).normalized() * (top - foot) + Vector3.UP * float(look[4])).normalized()
		st.set_normal(normal)
		var corners := [up_a, up_b, low_b, up_a, low_b, low_a]
		if (up_b - up_a).cross(low_b - up_a).dot(normal) > 0.0:
			corners = [up_a, low_b, up_b, up_a, low_a, low_b]
		for v: Vector3 in corners:
			st.add_vertex(v)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = Surface.make(look[0], look[1], look[2], 0.35 if p.kind in ["wall", "pad", "tower", "blocks"] else 0.0, 0.6)
	parent.add_child(m)


## Points along a line, `apart` meters from each other: {at, way}.
static func _along(path: PackedVector2Array, apart: float, first := 0.0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var left := first
	for i in path.size() - 1:
		var long := path[i].distance_to(path[i + 1])
		var way := (path[i + 1] - path[i]) / maxf(long, 0.001)
		while left <= long:
			out.append({"at": path[i] + way * left, "way": way})
			left += apart
		left -= long
	return out


static func _turn(way: Vector2) -> float:
	return -way.angle()


## Whether a spot at the rim of a piece is really at the rim, and not where another piece joins it.
static func _free(arena: Arena, p: Dictionary, at: Vector2) -> bool:
	return not arena.land.pieces.any(func(o: Dictionary) -> bool: return o != p and (o.box as Rect2).has_point(at) and Geometry2D.is_point_in_polygon(at, o.shape))


static func _edge(d: Detail, arena: Arena, p: Dictionary) -> void:
	var shape: PackedVector2Array = p.shape
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(shape[0])
	match p.kind:
		"wall":  # a kerb on both sides, a worn yellow line, lamps, and heaps of wave breakers at its foot
			var half := float(p.width) * Arena.CELL / 2.0
			for spot in _along(p.path, 1.0, 0.5):
				var out := Vector2(-spot.way.y, spot.way.x)
				for side: float in [-1.0, 1.0]:
					var at: Vector2 = spot.at + out * side * (half - 0.14)
					if _free(arena, p, spot.at + out * side * (half + 0.1)):
						d.box(_v(at, 0.1), Vector3(1.12, 0.26, 0.28), CONCRETE.lightened(0.16), _turn(spot.way))
						if rng.randf() < 0.85:
							for again in 2:
								var far := half + 0.7 + rng.randf() * 1.9
								var size := rng.randf_range(0.7, 1.25)
								d.box(_v(spot.at + out * side * far, SEA + 0.35 - (far - half) * 0.22), Vector3(size, size * 0.8, size), Color("5e6668").lightened(rng.randf() * 0.16), rng.randf() * TAU, rng.randf_range(-0.5, 0.5))
				if int(rng.randf() * 100.0) % 3:
					d.box(_v(spot.at + out * (half - 0.75), 0.006), Vector3(0.7, 0.012, 0.1), Color("b89a48"), _turn(spot.way))
		"planks":  # posts into the water, a rope between them
			var rim := shape.duplicate()
			rim.append(shape[0])
			var last := Vector2.INF
			for spot in _along(rim, 2.0, 0.6):
				if not _free(arena, p, spot.at):
					last = Vector2.INF
					continue
				d.rod(_v(spot.at, -0.45), 0.1, 2.3, WOOD.darkened(0.25))
				if last != Vector2.INF and last.distance_to(spot.at) < 2.6:
					d.box(_v((last + spot.at) / 2.0, 0.56), Vector3(last.distance_to(spot.at), 0.05, 0.05), Color("c8b890"), _turn(spot.at - last))
				last = spot.at
		"deck", "tower", "pad":
			var rim := shape.duplicate()
			rim.append(shape[0])
			var color: Color = {"deck": RUST, "tower": Color("b8b4a4"), "pad": Color("a09c90")}[p.kind]
			for spot in _along(rim, 1.0, 0.5):
				if _free(arena, p, spot.at):
					d.box(_v(spot.at, 0.12), Vector3(1.1, 0.34 if p.kind == "deck" else 0.26, 0.2), color, _turn(spot.way))
		"blocks":  # big cubes the storm piled up, with flat tops to cross on
			for spot in _along(p.path, 1.5, 0.3):
				for side: float in [-1.0, 0.0, 1.0]:
					var out := Vector2(-spot.way.y, spot.way.x) * side * 1.25
					d.box(_v(spot.at + out, -0.6 - absf(side) * 0.03), Vector3(1.45, 1.16, 1.2), Color("767c7e").lightened(rng.randf() * 0.14), _turn(spot.way) + rng.randf_range(-0.22, 0.22))
		"sand":  # driftwood, pebbles and a line of weed
			var box: Rect2 = p.box
			for i in int(box.get_area() / 26.0):
				var at := box.position + Vector2(rng.randf(), rng.randf()) * box.size
				if not Geometry2D.is_point_in_polygon(at, shape):
					continue
				if i % 5 == 0:
					d.box(_v(at, 0.03), Vector3(rng.randf_range(0.7, 1.7), 0.12, 0.14), Color("b8a488"), rng.randf() * TAU)
				elif i % 5 < 3:
					d.box(_v(at, 0.0), Vector3(0.6, 0.03, 0.22), Color("3e4a34"), rng.randf() * TAU)
				else:
					d.box(_v(at, 0.02), Vector3(0.2, 0.14, 0.24), Color("8a8a84"), rng.randf() * TAU)


# --- What stands on it ------------------------------------------------------------

static func _solid(parent: Node3D, d: Detail, s: Dictionary, arena: Arena) -> void:
	var at := (Vector2(s.mid[0], s.mid[1]) if s.has("mid") else Vector2(s.circle[0], s.circle[1])) * Arena.CELL - Vector2(arena.half, arena.half)
	var size := Vector2(s.size[0], s.size[1]) * Arena.CELL if s.has("size") else Vector2.ONE * float(s.circle[2]) * Arena.CELL * 2.0
	var turn := -deg_to_rad(float(s.get("turn", 0.0)))
	var put := func(x: float, y: float, z: float, box: Vector3, color: Color) -> void: d.box(_v(at, y) + Vector3(x, 0, z).rotated(Vector3.UP, turn), box, color, turn)
	match s.kind:
		"container":
			var color := Color(str(s.color))
			put.call(0.0, 1.05, 0.0, Vector3(size.x, 2.1, size.y), color)
			for i in int(size.x / 0.4):
				var x := (i + 0.5) * 0.4 - size.x / 2.0
				put.call(x, 1.05, 0.0, Vector3(0.14, 1.9, size.y + 0.09), color.darkened(0.2))
			for y: float in [0.08, 2.1]:
				put.call(0.0, y, 0.0, Vector3(size.x + 0.08, 0.14, size.y + 0.12), color.darkened(0.35))
		"shack":  # the fishing hut
			put.call(0.0, 0.95, 0.0, Vector3(size.x - 0.3, 1.9, size.y - 0.3), Color("5f7f86"))
			put.call(0.0, 1.98, 0.0, Vector3(size.x + 0.3, 0.16, size.y + 0.4), Color("6a4434"))
			put.call(0.0, 2.16, 0.0, Vector3(size.x + 0.1, 0.24, size.y * 0.55), Color("7a5040"))
			put.call(0.5, 0.8, size.y / 2.0 - 0.13, Vector3(0.8, 1.5, 0.08), Color("3a2c24"))
			d.lit(_v(at, 1.2) + Vector3(-0.7, 0, size.y / 2.0 - 0.12).rotated(Vector3.UP, turn), Vector3(0.6, 0.5, 0.12), WARM, 2.0)
			RoomBuilder._lamp(parent, at + Vector2(0.4, 1.8), WARM, 7.0, 1.6, false)
			for i in 4:  # drying fish
				put.call(-1.2 + i * 0.35, 1.45, size.y / 2.0 + 0.24, Vector3(0.1, 0.34, 0.05), Color("a8b4b8"))
		"gun":  # nobody has fired it in eighty years
			d.rod(_v(at, 0.25), size.x / 2.0, 0.5, Color("6a6e62"))
			d.rod(_v(at, 0.75), size.x * 0.3, 0.7, Color("565c50"))
			d.box(_v(at, 1.15), Vector3(1.5, 0.8, 1.2), Color("5e6656"), 0.7)
			d.box(_v(at, 1.35) + Vector3(-1.2, 0.18, 1.0), Vector3(2.9, 0.26, 0.26), Color("484e44"), 0.7)
		"barrier":
			put.call(0.0, 0.36, 0.0, Vector3(size.x, 0.72, size.y * 0.75), Color("a8a89e"))
			put.call(0.0, 0.1, 0.0, Vector3(size.x, 0.2, size.y), Color("8a8a82"))
			for i in 3:
				put.call((i - 1) * size.x * 0.32, 0.5, 0.0, Vector3(size.x * 0.15, 0.2, size.y * 0.78), Color("c8783a"))
		"crates":
			for i in 3:
				var side := size.x * 0.46
				put.call([-0.26, 0.26, 0.0][i] * size.x, side * (0.5 if i < 2 else 1.46), 0.0, Vector3(side, side * 0.96, side), WOOD.lightened(0.08 * i))
				put.call([-0.26, 0.26, 0.0][i] * size.x, side * (0.5 if i < 2 else 1.46), 0.0, Vector3(side + 0.05, 0.08, side + 0.05), WOOD.darkened(0.3))
		"boat":  # keel up on the beach
			for i in 4:
				put.call(0.0, 0.14 + i * 0.2, 0.0, Vector3(size.x * (1.0 - i * 0.1), 0.22, size.y * (1.0 - i * 0.24)), Color("4f7f8a").lightened(0.05 * i))
			put.call(0.0, 0.9, 0.0, Vector3(size.x * 0.8, 0.12, 0.1), Color("d8d0b8"))
		"stone":
			for i in 3:
				d.box(_v(at, 0.3 + i * 0.2), Vector3(size.x * (0.8 - i * 0.16), 0.6, size.x * (0.74 - i * 0.12)), Color("5e6460").lightened(0.05 * i), i * 0.9 + at.x)
		"lighthouse":
			_tower(parent, d, at, size.x / 2.0)


static func _tower(parent: Node3D, d: Detail, at: Vector2, reach: float) -> void:
	d.rod(_v(at, 0.3), reach, 0.6, Color("8c887c"))
	for i in 6:
		var m := MeshInstance3D.new()
		var part := CylinderMesh.new()
		part.bottom_radius = lerpf(reach * 0.84, reach * 0.52, i / 6.0)
		part.top_radius = lerpf(reach * 0.84, reach * 0.52, (i + 1) / 6.0)
		part.height = 1.7
		part.radial_segments = 28
		m.mesh = part
		m.position = _v(at, 0.6 + 1.7 * (i + 0.5))
		m.material_override = Surface.make("bricks", Color("d8d4c8") if i % 2 == 0 else Color("a83228"), 0.8, 0.0, 0.7)
		parent.add_child(m)
	d.rod(_v(at, 10.95), reach * 0.78, 0.22, DARK)
	for i in 14:
		var turn := TAU * i / 14.0
		d.rod(_v(at + Vector2.from_angle(turn) * reach * 0.74, 11.4), 0.03, 0.8, STEEL)
	for i in 6:
		d.rod(_v(at + Vector2.from_angle(TAU * i / 6.0) * reach * 0.42, 12.0), 0.05, 2.0, DARK)
	d.rod(_v(at, 13.1), reach * 0.52, 0.24, Color("a83228"))
	d.rod(_v(at, 13.4), reach * 0.3, 0.4, Color("8a2820"))
	var front := Vector2(1, 1).normalized()
	d.box(_v(at + front * reach * 0.8, 1.45), Vector3(1.3, 1.9, 0.5), Color("3c2c24"), PI / 4.0)
	d.box(_v(at + front * reach * 0.8, 2.5), Vector3(1.7, 0.22, 0.6), Color("c8c4b4"), PI / 4.0)
	for i in 2:
		d.lit(_v(at + front * reach * (0.7 - i * 0.12), 4.6 + i * 3.0), Vector3(0.34, 0.6, 0.34), WARM, 1.5)


## Small houses on stilts, on the side of the wall that hides nobody, with washing out and somebody home.
static func _homes(parent: Node3D, d: Detail, arena: Arena) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var n := 0
	for p in arena.land.pieces:
		if p.kind != "wall":
			continue
		var half := float(p.width) * Arena.CELL / 2.0
		for spot in _along(p.path, 7.5, 4.0):
			var out := Vector2(-spot.way.y, spot.way.x)
			if out.x + out.y > 0.0:
				out = -out
			var at: Vector2 = spot.at + out * (half + 1.7)
			if arena.land.on(at) or arena.land.gap(spot.at + out * half) > 0.6:
				continue
			n += 1
			var turn := _turn(spot.way)
			var tone := PAINTS[n % PAINTS.size()].lerp(Color("8a8478"), 0.35)
			var put := func(x: float, y: float, z: float, box: Vector3, color: Color) -> void: d.box(_v(at + spot.way * x + out * z, y), box, color, turn)
			for x: float in [-1.2, 1.2]:
				for z: float in [-0.8, 0.9]:
					d.rod(_v(at + spot.way * x + out * z, -0.7), 0.09, 1.8, WOOD.darkened(0.35))
			var tall := rng.randf_range(1.5, 2.1)
			put.call(0.0, 0.1, 0.0, Vector3(3.0, 0.16, 2.3), WOOD)
			put.call(0.0, 0.15 + tall / 2.0, 0.1, Vector3(2.6, tall, 1.8), tone)
			put.call(0.0, 0.28 + tall, 0.0, Vector3(3.0, 0.14, 2.4), Color("5a6468") if n % 2 else Color("6a4434"))
			put.call(0.7, 0.85, -0.82, Vector3(0.66, 1.35, 0.1), Color("33281f"))
			d.box(_v(at + spot.way * -0.55 - out * 0.82, 1.15), Vector3(0.8, 0.62, 0.1), Color("3a3026"), turn)
			var pane := MeshInstance3D.new()
			pane.mesh = BoxMesh.new()
			pane.scale = Vector3(0.62, 0.46, 0.12)
			pane.rotation.y = turn
			pane.position = _v(at + spot.way * -0.55 - out * 0.84, 1.15)
			var mat := StandardMaterial3D.new()
			mat.albedo_color = WARM
			pane.material_override = mat
			RoomBuilder._glow_material(mat, WARM, 1.6)
			parent.add_child(pane)
			if n % 2:
				RoomBuilder._lamp(parent, at - out * 1.9, WARM, 7.0, 1.5, false)
			else:  # a line of washing to the next post
				var post: Vector2 = spot.at + spot.way * 3.4 + out * (half + 0.3)
				d.rod(_v(post, 0.7), 0.05, 2.4, WOOD)
				var start: Vector2 = at + spot.way * 1.4
				for i in 4:
					d.box(_v(start.lerp(post, (i + 0.8) / 5.0), 1.42), Vector3(0.36, 0.5, 0.04), PAINTS[(n + i) % PAINTS.size()].lightened(0.35), _turn(post - start))
				d.box(_v((start + post) / 2.0, 1.7), Vector3(start.distance_to(post), 0.03, 0.03), Color("c8b890"), _turn(post - start))


## The end of the bus line: a shelter with a bench, and a board that still promises a bus.
static func _stop(parent: Node3D, d: Detail, arena: Arena) -> void:
	var at := arena.spawn + Vector2(-3.2, -2.6)
	for x: float in [-1.7, 1.7]:
		d.rod(_v(at + Vector2(x, -0.7), 1.1), 0.07, 2.2, STEEL)
		d.rod(_v(at + Vector2(x, 0.6), 1.1), 0.07, 2.2, STEEL)
	d.box(_v(at, 2.24), Vector3(4.0, 0.14, 2.0), Color("2f7f78"))
	d.box(_v(at + Vector2(0, -0.75), 1.2), Vector3(3.4, 1.7, 0.06), Color("5a7a80"))
	d.box(_v(at + Vector2(0, -0.3), 0.5), Vector3(2.6, 0.1, 0.5), WOOD)
	for x: float in [-1.0, 1.0]:
		d.box(_v(at + Vector2(x, -0.3), 0.22), Vector3(0.1, 0.44, 0.4), STEEL.darkened(0.3))
	d.lit(_v(at + Vector2(0, 0.2), 2.12), Vector3(2.4, 0.06, 0.14), Color("c8fff0"), 2.0)
	RoomBuilder._lamp(parent, at + Vector2(0, 0.4), Color("c8fff0"), 8.0, 1.4, false)
	RoomBuilder._sign(parent, at, "THE BREAKWATER", Color("9ff0e0"), 2.9)

## Ships that came in without a light, and buoys that didn't help.
static func _wrecks(d: Detail, arena: Arena) -> void:
	for w: Array in [[60.0, 330.0, 0.5], [570.0, 560.0, -0.3], [830.0, 480.0, 0.9], [880.0, 120.0, 0.1], [140.0, 160.0, -0.7]]:
		var at := drawn(arena, w[0], w[1])
		if arena.land.on(at) or arena.land.gap(at) < 2.0:
			continue
		var turn: float = w[2]
		var way := Vector2.from_angle(-turn)
		d.box(_v(at, SEA + 0.2), Vector3(7.0, 1.5, 2.6), RUST.darkened(0.15), turn, 0.22)
		d.box(_v(at + way * 4.0, SEA + 0.35), Vector3(2.2, 1.3, 1.6), RUST.darkened(0.2), turn, 0.22)
		d.box(_v(at - way * 1.6, SEA + 1.4), Vector3(2.0, 1.6, 1.7), Color("b8b4a8"), turn, 0.22)
		d.rod(_v(at - way * 1.6, SEA + 2.9), 0.08, 1.8, STEEL)
	for b: Array in [[210.0, 420.0], [630.0, 400.0], [700.0, 560.0], [450.0, 110.0], [880.0, 200.0], [360.0, 580.0]]:
		var at := drawn(arena, b[0], b[1])
		if arena.land.on(at) or arena.land.gap(at) < 2.0:
			continue
		d.rod(_v(at, SEA + 0.3), 0.5, 0.6, Color("b83a2a"))
		d.rod(_v(at, SEA + 1.0), 0.16, 1.0, Color("d8d4c8"))
		d.lit(_v(at, SEA + 1.6), Vector3(0.18, 0.18, 0.18), Color("ff5a3a"), 3.0)


## Rocks over the room behind the red door, until it opens.
static func rocks(parent: Node3D, r: Rect2, color := Color("585e5c")) -> void:
	var d := Detail.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for x in range(0, int(r.size.x), 2):
		for y in range(0, int(r.size.y), 2):
			var at := r.position + Vector2(x + 1.0, y + 1.0) + Vector2(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3))
			var tall := rng.randf_range(1.2, 2.3)
			d.box(_v(at, tall / 2.0 - 0.3), Vector3(rng.randf_range(2.1, 2.7), tall, rng.randf_range(2.1, 2.7)), color.lightened(rng.randf() * 0.12), rng.randf() * TAU, rng.randf_range(-0.16, 0.16))
	d.build(parent, true)


# --- What moves -------------------------------------------------------------------

static func make(for_main: GameMain, parent: Node3D) -> CoastView:
	var v := CoastView.new()
	v.main = for_main
	v._arena = for_main.sim.arena
	parent.add_child(v)
	v._build()
	return v


func _pointer(at: Vector2, tall: float) -> Node3D:
	var node := Node3D.new()
	node.position = _v(at, 0.0)
	add_child(node)
	var tip := MeshInstance3D.new()
	tip.mesh = RoadView._cone(4)
	tip.scale = Vector3(0.44, 0.5, 0.44)
	tip.rotation_degrees.x = 180
	tip.position.y = tall
	var mat := StandardMaterial3D.new()
	mat.albedo_color = WARM
	tip.material_override = mat
	RoomBuilder._glow(tip, WARM, 2.0)
	node.add_child(tip)
	return node


func _lens(at: Vector2) -> Node3D:
	var node := _pointer(at, 1.9)
	var ball := SphereMesh.new()
	ball.radius = 0.4
	ball.height = 0.5
	var m := Scenery._mesh(node, ball, Vector3(0, 0.85, 0), Color("c8f4ff"))
	RoomBuilder._glow(m, Color("8fe8ff"), 1.8)
	var d := Detail.new()
	d.box(Vector3(0, 0.25, 0), Vector3(0.9, 0.5, 0.7), WOOD).box(Vector3(0, 0.52, 0), Vector3(0.96, 0.08, 0.76), Color("c8a040"))
	d.build(node, true)
	var light := OmniLight3D.new()
	light.position.y = 1.2
	light.light_color = Color("a8ecff")
	light.omni_range = 6.0
	light.light_energy = 1.5
	node.add_child(light)
	return node


func _build() -> void:
	_things.lens = _arena.marks.lens.map(func(m: Dictionary) -> Node3D: return _lens(m.pos))
	_things.lamp = _arena.marks.lamp.map(func(m: Dictionary) -> Node3D: return _pointer(m.pos, 2.4))
	for s in _arena.land.solids:
		if s.kind == "lighthouse":
			_beam.position = _v(Vector2(s.circle[0], s.circle[1]) * Arena.CELL - Vector2(_arena.half, _arena.half), 12.0)
	add_child(_beam)
	_glass = StandardMaterial3D.new()
	_glass.albedo_color = Color("d8ecf0")
	var bulb := CylinderMesh.new()
	bulb.top_radius = 0.75
	bulb.bottom_radius = 0.75
	bulb.height = 1.7
	var core := MeshInstance3D.new()
	core.mesh = bulb
	core.material_override = _glass
	_beam.add_child(core)
	RoomBuilder._glow_material(_glass, Color("fff0c0"), 0.0)
	_lamp.light_color = Color("fff0c8")
	_lamp.omni_range = 34.0
	_lamp.omni_attenuation = 0.8
	_lamp.position.y = -4.0
	_lamp.light_energy = 0.0
	_beam.add_child(_lamp)
	for side: float in [-1.0, 1.0]:
		var ray := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.5
		cone.bottom_radius = 3.4
		cone.height = 34.0
		cone.cap_top = false
		cone.cap_bottom = false
		ray.mesh = cone
		ray.rotation = Vector3(0, 0, side * PI / 2.0)
		ray.position.x = side * 17.5
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_color = Color(1.0, 0.92, 0.66, 0.09)
		var fade := GradientTexture2D.new()  # strong at the lamp, gone at the far end
		fade.gradient = Gradient.new()
		fade.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
		fade.fill_from = Vector2(0, 0)
		fade.fill_to = Vector2(0, 0.5)
		mat.albedo_texture = fade
		ray.material_override = mat
		ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ray.visible = false
		ray.name = "ray%d" % int(side)
		_beam.add_child(ray)
	var wide := Tide.num(main.sim, "half_wide")
	var plane := PlaneMesh.new()
	plane.size = Vector2(Tide.num(main.sim, "behind") + Tide.num(main.sim, "ahead"), wide * 2.0)
	_lane = MeshInstance3D.new()
	_lane.mesh = plane
	_paint = ShaderMaterial.new()
	_paint.shader = Shader.new()
	_paint.shader.code = LANE
	_paint.set_shader_parameter("size", plane.size)
	_lane.material_override = _paint
	_lane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lane.visible = false
	add_child(_lane)
	_wave = MeshInstance3D.new()
	_wave.mesh = _breaker(wide + 0.25)
	_water = ShaderMaterial.new()
	_water.shader = Shader.new()
	_water.shader.code = WATER
	_water.render_priority = 1  # over the foam along the shore
	_wave.material_override = _water
	_wave.visible = false
	add_child(_wave)
	_spray = GPUParticles3D.new()
	var act := ParticleProcessMaterial.new()
	act.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	act.emission_box_extents = Vector3(0.6, 0.3, wide)
	act.direction = Vector3.UP
	act.spread = 40.0
	act.initial_velocity_min = 3.0
	act.initial_velocity_max = 8.0
	act.gravity = Vector3(0, -14, 0)
	_spray.process_material = act
	var drop := BoxMesh.new()
	drop.size = Vector3.ONE * 0.12
	var shine := StandardMaterial3D.new()
	shine.albedo_color = FOAM
	shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop.material = shine
	_spray.draw_pass_1 = drop
	_spray.amount = 130
	_spray.lifetime = 0.9
	_spray.one_shot = true
	_spray.explosiveness = 0.9
	_spray.emitting = false
	add_child(_spray)


func landed(e: Dictionary) -> void:
	_from = e.pos
	_to = e.to
	_run = maxf(_run, 0.0) if _run < 0.3 else 0.0
	_spray.position = _v(_from + _to * 0.8, 0.9)
	_spray.rotation.y = -_to.angle()
	_spray.restart()


func _process(delta: float) -> void:
	if main == null or main.sim.arena != _arena:
		return
	var now := Time.get_ticks_msec() / 1000.0
	var place := main.sim.place
	var done := Chores.is_done(main.sim)
	for kind: String in _things:
		var due: bool = not done and Chores.steps(main.sim)[place.step].mark == kind
		for i: int in _things[kind].size():
			var node: Node3D = _things[kind][i]
			var left: bool = due and not i in place.did
			if kind == "lens":
				node.visible = left
			(node.get_child(0) as Node3D).visible = left
			(node.get_child(0) as Node3D).position.y = (1.9 if kind == "lens" else 2.4) + sin(now * 3.0 + i) * 0.12
	_beam.rotation.y = now * 0.7
	_lamp.light_energy = lerpf(_lamp.light_energy, 3.0 if done else 0.0, minf(1.0, delta * 1.5))
	_glass.emission_energy_multiplier = _lamp.light_energy * 1.6
	for ray in _beam.get_children():
		if ray.name.begins_with("ray"):
			(ray as Node3D).visible = _lamp.light_energy > 0.3
	var wave: Dictionary = place.get("wave", {})
	if wave:
		_from = wave.pos
		_to = wave.to
		var due := (main.sim.tick - int(wave.lands)) / float(GameData.ticks(1.0))  # its own clock, so that it glides between two ticks
		_run = minf(-0.001, _run + delta if absf(_run - due) < 0.12 else due)
	else:
		_run += delta
	_show_wave(now)


## The lane fills with water from the shore while the wave is on its way, and dries afterwards.
func _show_wave(now: float) -> void:
	var warns := Tide.num(main.sim, "warns")
	var behind := Tide.num(main.sim, "behind")
	var ahead := Tide.num(main.sim, "ahead")
	_lane.visible = _run > -warns - 0.1 and _run < 1.6
	if _lane.visible:
		_lane.position = _v(_from + _to * (ahead - behind) / 2.0, LANE_Y)
		_lane.rotation.y = -_to.angle()
		_paint.set_shader_parameter("filled", clampf(1.0 + _run / warns, 0.0, 1.0))
		_paint.set_shader_parameter("wet", clampf(1.0 - (_run - 0.1) / 1.5, 0.0, 1.0) if _run >= 0.0 else -1.0)
		_paint.set_shader_parameter("now", now)
		_paint.set_shader_parameter("front", _run * WAVE_SPEED + behind)
	var at := _run * WAVE_SPEED
	_water.set_shader_parameter("now", now)
	_wave.visible = at > -behind - 5.0 and at < ahead + 1.0
	if _wave.visible:
		var high := smoothstep(-behind - 5.0, -behind, at) * (1.0 - smoothstep(ahead - 2.5, ahead + 1.0, at))
		_wave.position = _v(_from + _to * at, lerpf(SEA, 0.05, smoothstep(-behind - 2.0, -behind + 0.5, at)))
		_wave.basis = Basis(Vector3.UP, -_to.angle()) * Basis.from_scale(Vector3(0.7 + high * 0.3, maxf(0.05, high), 1.0))


## A wave about to break: its side view, drawn out to the width of the lane, lower at both ends.
static func _breaker(half: float) -> ArrayMesh:
	var side: Array[Vector2] = [Vector2(-3.6, -1.4), Vector2(-3.0, -0.3), Vector2(-2.2, 0.15), Vector2(-1.3, 0.7), Vector2(-0.6, 1.25), Vector2(0.0, 1.6), Vector2(0.55, 1.65),
		Vector2(0.95, 1.4), Vector2(1.05, 1.05), Vector2(0.75, 1.15), Vector2(0.4, 0.95), Vector2(0.25, 0.6), Vector2(0.4, 0.25), Vector2(0.9, 0.03), Vector2(1.4, 0.0), Vector2(1.4, -1.4)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 14
	var spot := func(row: int, i: int) -> Vector3:
		var u := row * 2.0 / rows - 1.0
		var low := 1.0 - 0.55 * pow(absf(u), 3.0)
		var wobble := sin(row * 2.3) * 0.09
		return Vector3(side[i].x * low + wobble - absf(u) * 0.35, side[i].y * (low + wobble * 0.5) if side[i].y > 0.0 else side[i].y, u * half)
	for row in rows:
		for i in side.size() - 1:
			for c: Array in [[row, i], [row + 1, i], [row + 1, i + 1], [row, i], [row + 1, i + 1], [row, i + 1]]:
				st.add_vertex(spot.call(c[0], c[1]))
	for row: int in [0, rows]:  # both ends closed
		var middle := Vector3(-0.6, 0.3, (row * 2.0 / rows - 1.0) * half)
		for i in side.size() - 1:
			for p: Vector3 in [middle, spot.call(row, i), spot.call(row, i + 1)]:
				st.add_vertex(p)
	st.generate_normals()
	return st.commit()
