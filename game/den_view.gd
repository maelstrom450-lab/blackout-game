class_name DenView
extends Node3D
## The Dream Den: pods with people asleep in them, the live cables, the mixing desk, and a room that isn't really there.

const CALM := Color("9a7cff")
const HOT := Color("ff3b30")
const SETTLED := Color("5dffb0")
const HERS := Color("ff4fc0")
const LIVE := Color("58e8ff")
const SKIN: Array[Color] = [Color("e0b898"), Color("b98262"), Color("8a5a42"), Color("d8a888")]

var main: GameMain
var _arena: Arena
var _pods: Dictionary = {}  # "pod 3" -> {glass, body, light}
var _cables: Array[Dictionary] = []  # {wires, light}
var _faders: Array[MeshInstance3D] = []
var _beams: Array[MeshInstance3D] = []


static func make(for_main: GameMain, parent: Node3D) -> DenView:
	var v := DenView.new()
	v.main = for_main
	v._arena = for_main.sim.arena
	parent.add_child(v)
	var d := Detail.new()
	for kind: String in ["pod", "sleep", "feed", "friend"]:
		for m: Dictionary in v._arena.marks[kind]:
			v._pod(d, m.pos, "%s %d" % [kind, m.index], {"pod": CALM, "sleep": CALM.darkened(0.25), "feed": HERS, "friend": Color("fff4d8")}[kind])
	# Empty ones you can lie down in, and the one you wake up in.
	v._pod(d, v._arena.marks.under[0].pos + Vector2(0, -1.5), "under", Color("5dff9a"), true)
	v._pod(d, v._arena.marks.wake[0].pos + Vector2(0, -1.7), "wake", Color("5dff9a"), true)
	v._suite(d)
	v._desk(d, v._arena.marks.board[0].pos)
	for m: Dictionary in v._arena.marks.live:
		v._cable(d, m.pos)
	d.build(v, true)
	return v


## A padded bed in a shell, with a glass lid and someone under it.
func _pod(d: Detail, at: Vector2, key: String, color: Color, empty := false) -> void:
	var p := Vector3(at.x, 0, at.y)
	d.box(p + Vector3(0, 0.14, 0), Vector3(1.6, 0.28, 1.96), Color("2c2a3a"))
	d.box(p + Vector3(0, 0.33, 0), Vector3(1.45, 0.1, 1.82), Color("56506e"))
	d.box(p + Vector3(0, 0.4, 0.05), Vector3(1.1, 0.06, 1.6), Color("cfc8dc"))
	d.box(p + Vector3(0, 0.47, -0.6), Vector3(0.6, 0.1, 0.32), Color("f4f0fa"))
	d.box(p + Vector3(0, 0.42, -0.92), Vector3(1.4, 0.7, 0.16), Color("3c384e"))
	d.lit(p + Vector3(0, 0.3, 0.96), Vector3(1.0, 0.05, 0.02), color, 1.4)
	d.lit(p + Vector3(0.81, 0.3, 0), Vector3(0.02, 0.05, 1.5), color, 1.4)
	for x: float in [-0.5, 0.5]:
		d.rod(p + Vector3(x, 0.06, -1.05), 0.05, 0.5, Color("17151f"), "z")
	var pick := absi(hash(at))
	var body: MeshInstance3D = null
	if not empty:
		var sheet: Color = [Color("8a9ac8"), Color("a88ab8"), Color("7fa8a8"), Color("b8a0a0")][pick % 4]
		body = _shape(self, _ball(0.33, 0.6), p + Vector3(0, 0.5, 0.05), sheet)
		body.scale = Vector3(1.0, 0.7, 2.4)
		var head := _shape(body, _ball(0.125, 0.27), Vector3.ZERO, SKIN[pick / 4 % 4])
		head.position = Vector3(0, 0.1, -0.265)
		head.scale = Vector3(1.0, 1.4, 0.42)
		var hair := _shape(body, _ball(0.13, 0.2), Vector3(0, 0.12, -0.31), [Color("2a2020"), Color("6a4228"), Color("d8c8a0"), Color("8a3a5a")][pick / 16 % 4])
		hair.scale = Vector3(1.0, 1.3, 0.36)
		# A band over the eyes, plugged in.
		var band := _shape(body, ActorView._box(Vector3(0.27, 0.07, 0.03)), Vector3(0, 0.23, -0.265), color)
		RoomBuilder._glow(band, color, 1.6)
	var tube := CylinderMesh.new()
	tube.top_radius = 0.68
	tube.bottom_radius = 0.68
	tube.height = 1.7
	tube.radial_segments = 20
	tube.rings = 1
	var glass := _shape(self, tube, p + Vector3(0, 0.36, 0.02), color)
	glass.rotation.x = PI / 2.0
	glass.scale.z = 0.95
	var mat := glass.material_override as StandardMaterial3D
	mat.albedo_color = Color(color, 0.16)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.1
	RoomBuilder._glow(glass, color, 0.25)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if empty:  # the lid stands open
		glass.position += Vector3(-0.75, 0.5, 0)
		glass.rotation.z = 0.0
		glass.scale.x = 0.25
	var light: OmniLight3D = null
	if key.begins_with("pod") or key.begins_with("feed") or empty or key.begins_with("friend"):
		light = OmniLight3D.new()
		light.position = p + Vector3(0, 1.3, 0.4)
		light.light_color = color
		light.light_energy = 1.2
		light.omni_range = 4.0
		add_child(light)
	_pods[key] = {"glass": glass, "body": body, "light": light, "color": color, "pos": at}


static func _ball(radius: float, height: float) -> SphereMesh:
	var b := SphereMesh.new()
	b.radius = radius
	b.height = height
	b.radial_segments = 14
	b.rings = 7
	return b


static func _shape(parent: Node3D, mesh: Mesh, at: Vector3, color: Color) -> MeshInstance3D:
	return Scenery._mesh(parent, mesh, at, color)


## Fat cables from her four pods run to the middle of the suite.
func _suite(d: Detail) -> void:
	var at: Vector2 = _arena.marks.friend[0].pos + Vector2(0, -10)
	d.rod(Vector3(at.x, 0.03, at.y), 1.7, 0.06, Color("3a2440"))
	d.rod(Vector3(at.x, 0.05, at.y), 1.45, 0.06, Color("6a3a74"))
	for m: Dictionary in _arena.marks.feed:
		var side: float = signf(at.x - m.pos.x)
		var bend := Vector2(at.x, m.pos.y)
		d.box(Vector3((m.pos.x + side * 0.7 + bend.x) / 2.0, 0.05, m.pos.y), Vector3(absf(bend.x - m.pos.x) - 0.7, 0.08, 0.14), Color("1c1826"))
		d.box(Vector3(bend.x, 0.05, (bend.y + at.y) / 2.0), Vector3(0.14, 0.08, absf(bend.y - at.y)), Color("1c1826"))
		var line := RoomBuilder.box(self, Rect2(minf(m.pos.x, bend.x), m.pos.y - 0.025, absf(bend.x - m.pos.x), 0.05), 0.09, 0.02, HERS)
		RoomBuilder._glow(line, HERS, 1.6)
		_beams.append(line)


## A desk full of faders. One lamp for each room the dream can play in.
func _desk(d: Detail, at: Vector2) -> void:
	var p := Vector3(at.x, 0, at.y - 1.2)
	d.box(p + Vector3(0, 0.4, 0), Vector3(3.2, 0.8, 0.9), Color("2a2838"))
	d.box(p + Vector3(0, 0.86, 0.05), Vector3(3.4, 0.1, 1.05), Color("4a4660"), 0.0, 0.18)
	for i in 14:
		d.lit(p + Vector3(-1.4 + i * 0.215, 0.95, 0.25), Vector3(0.05, 0.03, 0.05), [LIVE, HERS, Color("ffd060")][i % 3], 1.3)
		d.box(p + Vector3(-1.4 + i * 0.215, 0.96, -0.05 + absi(hash(i)) % 5 * 0.05), Vector3(0.1, 0.06, 0.06), Color("e8e4f0"))
	for x: float in [-1.25, 1.25]:  # speakers
		d.box(p + Vector3(x * 1.45, 0.75, -0.1), Vector3(0.7, 1.5, 0.6), Color("1c1a26"))
		for y: float in [0.45, 1.05]:
			d.rod(p + Vector3(x * 1.45, y, 0.21), 0.24, 0.04, Color("3c3850"), "z")
	for i in Den.rules().rooms.size():
		var lamp := RoomBuilder.box(self, Rect2(p.x - 1.0 + i * 0.44, p.z - 0.42, 0.3, 0.06), 1.0, 0.3, LIVE)
		RoomBuilder._glow(lamp, LIVE, 0.1)
		_faders.append(lamp)


func _cable(d: Detail, at: Vector2) -> void:
	var r := Den.cable(main.sim, _cables.size())
	var middle := r.get_center()
	for x: float in [-1.0, 1.0]:  # hazard stripes on both sides
		for i in 8:
			d.box(Vector3(middle.x + x, 0.012, r.position.y + 0.25 + i * 0.5), Vector3(0.16, 0.012, 0.3), Color("e8b820") if i % 2 else Color("15151a"))
	for z: float in [r.position.y, r.end.y]:
		d.box(Vector3(middle.x, 0.6, z), Vector3(1.4, 1.2, 0.2), Color("3a3f4c"))
	var wires := Node3D.new()
	add_child(wires)
	for i in 3:
		d.rod(Vector3(middle.x - 0.5 + i * 0.5, 0.07, middle.y), 0.07, r.size.y, Color("17151f"), "z")
		for k in 7:
			var arc := RoomBuilder.box(wires, Rect2(middle.x - 0.53 + i * 0.5 + (k % 2) * 0.12 - 0.06, r.position.y + k * r.size.y / 7.0, 0.05, r.size.y / 7.0 + 0.05), 0.16 + (k * 5 + i * 3) % 4 * 0.12, 0.05, LIVE)
			arc.rotation.y = 0.35 if k % 2 else -0.35
			arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			RoomBuilder._glow(arc, LIVE, 4.0)
	var light := OmniLight3D.new()
	light.position = Vector3(middle.x, 1.0, middle.y)
	light.light_color = LIVE
	light.omni_range = 5.5
	add_child(light)
	_cables.append({"wires": wires, "light": light})


func _process(_delta: float) -> void:
	if main.sim.arena != _arena or not main.sim.place.has("pods"):
		return
	var sim := main.sim
	var now := Time.get_ticks_msec() / 1000.0
	for key: String in _pods:
		var pod: Dictionary = _pods[key]
		var kind := key.get_slice(" ", 0)
		if not pod.body:
			pod.light.light_energy = 1.0 + 0.6 * sin(now * 2.0)
			continue
		var n := int(key.get_slice(" ", 1))
		var color: Color = pod.color
		var power := 0.2 + 0.1 * sin(now * 1.3 + n)
		match kind:
			"pod":
				var it: Dictionary = sim.place.pods[n]
				if it.blows:
					var left: float = (it.blows - sim.tick) * Simulation.DT
					color = HOT
					power = 1.4 if fmod(now, 0.22 if left < 4.0 else 0.5) < (0.11 if left < 4.0 else 0.25) else 0.2
				elif it.calm > sim.tick:
					color = SETTLED
			"sleep":
				pod.body.visible = Den.asleep(sim, n)
			"feed":
				if not sim.place.feed[n]:
					color = Color("5a5468")
					power = 0.0
				_beams[n].visible = sim.place.feed[n]
			"friend":
				pod.body.visible = not sim.place.freed
		pod.body.scale.y = 0.7 + 0.035 * sin(now * 1.6 + n * 1.7)  # breathing
		var mat := (pod.glass as MeshInstance3D).material_override as StandardMaterial3D
		mat.emission = color
		mat.emission_energy_multiplier = power
		mat.albedo_color = Color(color, 0.16)
		if pod.light:
			pod.light.light_color = color
			pod.light.light_energy = 0.4 + power * 2.0
	for i in _cables.size():
		var time := Den.cable_time(sim, i)
		var on := time < 0.0
		_cables[i].wires.visible = on and fmod(now * 17.0 + i, 1.0) < 0.85 or (not on and time < 0.6 and fmod(now, 0.12) < 0.05)
		_cables[i].light.light_energy = 2.6 + sin(now * 40.0) if on else 0.0
	for i in _faders.size():
		SiteView._shine(_faders[i], LIVE, 3.0 if sim.place.desk == i else 0.1)


func show_event(e: Dictionary) -> void:
	match str(e.type):
		"shock":
			var at := GameMain.to_world(e.pos)
			Effects.sparks(self, at + Vector3.UP, 14)
			Effects.arc(self, at + Vector3.UP * 0.3, Vector2.RIGHT, 1.6, 360.0, LIVE)
			main.sounds.play_at("zap", e.pos, 0.0)
			if e.actor == main.player_id:
				main._shake = maxf(main._shake, 0.45)
		"sip":
			var boss: ActorView = main.views.get(e.actor)
			if boss:
				for from: Vector2 in e.from:
					Effects.tracer(self, GameMain.to_world(from) + Vector3.UP * 0.6, boss.position + Vector3.UP * 1.2, HERS, true)


# --- Furniture ------------------------------------------------------------------

## Pods are drawn by the view, because they change. This is for the rest: bar counters, sofas, lockers.
static func low(parent: Node3D, r: Rect2, arena: Arena) -> void:
	for kind: String in ["pod", "sleep", "feed", "friend"]:
		for m: Dictionary in arena.marks[kind]:
			if r.has_point(m.pos):
				return
	if r in arena.crates:
		_lockers(parent, r)
		return
	var tile := (r.get_center() + Vector2(arena.half, arena.half)) / Arena.CELL
	if tile.y > 30.0:  # the bar and the front desk
		RoomBuilder.box(parent, r.grow(-0.15), 0.0, 0.95, Color("3a2a44"))
		RoomBuilder.box(parent, r.grow(0.05), 0.95, 0.08, Color("8a6a9a"))
		RoomBuilder._glow(RoomBuilder.box(parent, r.grow(-0.1), 0.12, 0.05, HERS), HERS, 1.6)
		var d := Detail.new()
		for i in int(maxf(r.size.x, r.size.y) / 0.45):
			var pick := absi(hash(r.position + Vector2(i, 2)))
			var at := r.position + (Vector2(0.3 + i * 0.45, 0.6 + pick % 5 * 0.15) if r.size.x > r.size.y else Vector2(0.6 + pick % 5 * 0.15, 0.3 + i * 0.45))
			if pick % 3 == 0:
				d.rod(Vector3(at.x, 1.16, at.y), 0.05, 0.26, [LIVE.darkened(0.3), HERS.darkened(0.3), Color("e8c860")][pick / 3 % 3])
			elif pick % 3 == 1:
				d.rod(Vector3(at.x, 1.08, at.y), 0.06, 0.1, Color("e8e8f4"))
		d.build(parent, false)
	else:
		SiteView.sofa(parent, r)


static func _lockers(parent: Node3D, r: Rect2) -> void:
	var d := Detail.new()
	for y in int(r.size.y / 2.0):
		for x in int(r.size.x / 1.0):
			var at := r.position + Vector2(x + 0.5, y * 2.0 + 1.0)
			var pick := absi(hash(at))
			var tone: Color = [Color("5a4a78"), Color("48587e"), Color("6a4468")][pick % 3]
			d.box(Vector3(at.x, 0.7, at.y), Vector3(0.94, 1.4, 1.5), tone)
			d.box(Vector3(at.x, 0.72, at.y + 0.76), Vector3(0.8, 1.26, 0.03), tone.lightened(0.12))
			for k in 3:
				d.box(Vector3(at.x, 1.12 + k * 0.07, at.y + 0.785), Vector3(0.4, 0.025, 0.02), Color("201c2c"))
			d.lit(Vector3(at.x + 0.28, 0.72, at.y + 0.79), Vector3(0.07, 0.07, 0.02), Color("ff5a4a") if pick % 4 else Color("5dff9a"), 1.4)
	d.build(parent, true)


static func dress(parent: Node3D, arena: Arena) -> void:
	for s: Dictionary in arena.data.signs:
		Ward._neon(parent, arena, s)
	# Soft light over the walls, with waves in it that never quite repeat.
	Scenery._wall_row(parent, arena, 1.0, func(node: Node3D, at: Vector2, along: bool, _height: float) -> void:
		var pick := absi(hash(at))
		var wave := 0.75 + 0.22 * sin((at.x + at.y) * 0.9)
		var color := HERS if pick % 7 == 0 else CALM
		var m := Ward._on_wall(node, at, along, 0.9, 0.04, wave, 0.05, color)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		RoomBuilder._glow(m, color, 1.3))
	_dream_room(parent, arena, Site.area(arena, Den.rules().dream_room))


## The room you know. Everything in it is a little too big and stands on water.
static func _dream_room(parent: Node3D, arena: Arena, r: Rect2) -> void:
	Surface.box(parent, r, 0.0, 0.03, "water", Color("4a4468"), 1.4, 0.0, 0.2)
	var d := Detail.new()
	var c := Vector3(r.position.x, 0, r.position.y)
	d.box(c + Vector3(4.2, 0.45, 1.3), Vector3(5.0, 0.5, 2.2), Color("6a4a3a"))  # a child's bed
	d.box(c + Vector3(4.2, 0.8, 1.3), Vector3(4.8, 0.3, 2.0), Color("5a78c8"))
	d.box(c + Vector3(2.3, 1.05, 1.3), Vector3(0.9, 0.3, 1.5), Color("f4f0fa"))
	d.box(c + Vector3(1.65, 1.0, 1.3), Vector3(0.2, 1.9, 2.3), Color("5a3c30"))
	d.box(c + Vector3(15.0, 0.9, 0.9), Vector3(2.4, 1.8, 1.2), Color("3a3040"))  # a television nobody switched on
	d.lit(c + Vector3(15.0, 1.0, 1.52), Vector3(1.9, 1.2, 0.03), Color("b8d0ff"), 1.8)
	d.box(c + Vector3(22.5, 1.6, 0.4), Vector3(2.2, 3.2, 0.3), Color("7a5a48"))  # a door in the wall that leads nowhere
	d.lit(c + Vector3(22.5, 1.6, 0.57), Vector3(1.5, 2.6, 0.03), Color("ffdf9a"), 1.6)
	d.rod(c + Vector3(0.9, 1.5, 9.0), 0.9, 0.2, Color("e8e0d0"), "x")  # a clock without hands
	for i in 9:  # stars on the floor, like the ones on the ceiling back then
		var pick := absi(hash(i * 7 + 3))
		d.lit(c + Vector3(3.0 + pick % 26, 0.05, 5.0 + pick / 26 % 11), Vector3(0.22, 0.02, 0.22), Color("ffe9a0"), 1.6)
	d.build(parent, false)
	for x: float in [0.25, 0.75]:
		RoomBuilder._lamp(parent, r.position + Vector2(r.size.x * x, r.size.y * 0.4), Color("a890ff"), 12.0, 2.4, false)