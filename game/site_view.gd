class_name SiteView
extends Node3D
## Draws what is special about the Cold Sites.

var main: GameMain
var _arena: Arena
var _valves: Array[MeshInstance3D] = []
var _tanks: Array[MeshInstance3D] = []
var _pools: Array[MeshInstance3D] = []
var _pipe: MeshInstance3D
var _fan: Node3D
var _panel: Array[MeshInstance3D] = []
var _cameras: Array[Node3D] = []
var _stands: Array[MeshInstance3D] = []
var _vats: Array[MeshInstance3D] = []
var _papers: Array[MeshInstance3D] = []
var _lights: Dictionary = {}  # every light in the place, and how strong it is
var _sheets: Array[MeshInstance3D] = []
var _dim := 0.0  # 1 while the lights are out


static func make(for_main: GameMain, world: Node3D) -> SiteView:
	var v := SiteView.new()
	v.main = for_main
	v._arena = for_main.sim.arena
	world.add_child(v)
	match Errands.kind(for_main.sim):
		"cleanroom":
			v._build_cleanroom()
		"showroom":
			v._build_showroom()
		"payroll":
			v._build_payroll()
		"coldsite":
			v._score_board(v._arena.marks.override[0].pos)
			ColdSiteView.make(for_main, world)
	if v._arena.data.get("site", {}).has("warning"):
		RoomBuilder._sign(v, v._arena.marks.override[0].pos, str(Site.rules(v._arena).warning), Color("ffe6a0"), 2.6).font_size = 34
	v._build_notes()
	return v


## A sheet under a small lamp on a stand. It glows until you have read it.
func _build_notes() -> void:
	for m: Dictionary in _arena.marks.get("note", []):
		var color := Color(str(GameData.notes[_arena.map_id].color))
		_tube(m.pos, 0.3, 0.0, 0.06, Color("2b3440"))
		_tube(m.pos, 0.05, 0.06, 0.95, Color("56636f"))
		var board := Node3D.new()
		board.position = GameMain.to_world(m.pos) + Vector3(0.05, 1.12, 0.05)
		board.rotation_degrees = Vector3(-38, 45, 0)
		add_child(board)
		var back := RoomBuilder.box(board, Rect2(-0.4, -0.05, 0.8, 0.06), -0.5, 1.0, Color("2b3440"))
		back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var sheet := RoomBuilder.box(board, Rect2(-0.33, 0.01, 0.66, 0.02), -0.43, 0.86, Color("f4f0dc"))
		RoomBuilder._glow(sheet, color, 1.0)
		_sheets.append(sheet)
		for i in 5:
			RoomBuilder.box(board, Rect2(-0.24, 0.03, 0.48 if i % 3 else 0.3, 0.012), 0.28 - i * 0.14, 0.05, Color("3a3a40"))


func _show_notes() -> void:
	for i in _sheets.size():
		var read := Notes.has(main.player(), _arena.map_id, i)
		(_sheets[i].material_override as StandardMaterial3D).emission_energy_multiplier = 0.12 if read else 0.9 + 0.6 * sin(Time.get_ticks_msec() / 350.0)


func _box(at: Vector2, size: Vector2, bottom: float, height: float, color: Color, glow := 0.0, parent: Node3D = self) -> MeshInstance3D:
	var m := RoomBuilder.box(parent, Rect2(at - size / 2.0, size), bottom, height, color)
	if glow > 0.0:
		RoomBuilder._glow(m, color, glow)
	return m


func _tube(at: Vector2, radius: float, bottom: float, height: float, color: Color, glow := 0.0, parent: Node3D = self) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	var m := Scenery._mesh(parent, mesh, Vector3(at.x, bottom + height / 2.0, at.y), color)
	if glow > 0.0:
		RoomBuilder._glow(m, color, glow)
	return m


static func _shine(m: MeshInstance3D, color: Color, energy: float) -> void:
	var mat := m.material_override as StandardMaterial3D
	mat.emission = color
	mat.emission_energy_multiplier = energy


## Three lights that turn green one by one.
func _score_board(at: Vector2) -> void:
	_box(at, Vector2(1.5, 0.35), 0.0, 1.5, Color("2b3440"))
	for i in Site.JOBS:
		_panel.append(_box(at + Vector2(-0.45 + i * 0.45, 0.19), Vector2(0.3, 0.05), 0.95, 0.3, Color("ff5a3c"), 1.5))


func _show_board() -> void:
	for i in _panel.size():
		_shine(_panel[i], Color("5dff9a") if Site.has(main.sim, main.player(), i) else Color("ff5a3c"), 1.8)


# --- Cleanroom Nine ---------------------------------------------------------------------

## White light in strips along the walls, and a colored line on the floor towards each hall.
static func dress_cleanroom(parent: Node3D, arena: Arena) -> void:
	Scenery._wall_row(parent, arena, 3.0, func(node: Node3D, at: Vector2, along: bool, height: float) -> void:
		var pick := absi(hash(at)) % 5
		Ward._on_wall(node, at, along, 2.6, 0.05, minf(height - 0.2, 1.2), 0.08, Color("eafcff"))
		RoomBuilder._glow(node.get_child(-1), Color("d8f8ff"), 1.6)
		if pick == 0:  # a control cabinet
			Ward._on_wall(node, at, along, 1.0, 0.35, 0.0, minf(height, 1.05), Color("54707c"))
			for i in 3:
				RoomBuilder._glow(Ward._on_wall(node, at + (Vector2(0, 0.35) if along else Vector2(0.35, 0)), along, 0.16, 0.03, 0.7, 0.1, Color.WHITE, -0.25 + i * 0.25), [Color("5dff9a"), Color("4fd0ff"), Color("ffb13c")][i], 1.8)
		elif pick == 1:  # a pane with something moving behind it
			RoomBuilder._glow(Ward._on_wall(node, at, along, 1.4, 0.04, 0.35, 0.6, Color("3c7088")), Color("3c90b0"), 0.7))
	for r in arena.tall:
		if minf(r.size.x, r.size.y) <= 2.1 and maxf(r.size.x, r.size.y) >= 8.0 and not RoomBuilder._hides_room(arena, r):
			RoomBuilder.box(parent, r.grow(0.04), 0.0, 0.18, Color("3a5662"))
	# Floor lines, as in any plant: blue for people, orange where the machines drive.
	for mark: Array in [["acid", Color("a6e03c")], ["pipe", Color("ff8a3c")], ["intake", Color("4fd0ff")]]:
		for m: Dictionary in arena.marks[mark[0]]:
			for edge: Rect2 in [Rect2(-1.5, -1.5, 3.0, 0.12), Rect2(-1.5, 1.38, 3.0, 0.12), Rect2(-1.5, -1.5, 0.12, 3.0), Rect2(1.38, -1.5, 0.12, 3.0)]:
				RoomBuilder._glow(RoomBuilder.box(parent, Rect2(edge.position + m.pos, edge.size), 0.01, 0.012, mark[1]), mark[1], 0.4)
	for room: Array in [[8, 19], [36, 19], [8, 33], [22, 7], [22, 20], [35, 32], [22, 29], [22, 37]]:
		RoomBuilder._lamp(parent, arena._spot(room), Color("e6f6ff"), 17.0, 1.5, false)


## A steel bench with trays of chips under glass.
static func bench(parent: Node3D, r: Rect2) -> void:
	RoomBuilder.box(parent, r.grow(-0.1), 0.0, 0.8, Color("6a808c"))
	RoomBuilder.box(parent, r.grow(-0.02), 0.8, 0.08, Color("dfe9ec"))
	var along := r.size.x > r.size.y
	var n := int(maxf(r.size.x, r.size.y) / 1.0)
	for i in n:
		var at := r.position + (Vector2((i + 0.5) * r.size.x / n, r.size.y / 2.0) if along else Vector2(r.size.x / 2.0, (i + 0.5) * r.size.y / n))
		var pick := absi(hash(at)) % 3
		if pick == 0:
			continue
		RoomBuilder.box(parent, Rect2(at - Vector2(0.32, 0.32), Vector2(0.64, 0.64)), 0.88, 0.05, Color("2b3a44"))
		for j in 4:
			RoomBuilder._glow(RoomBuilder.box(parent, Rect2(at + Vector2(-0.24 + j % 2 * 0.28, -0.24 + int(j / 2.0) * 0.28), Vector2(0.2, 0.2)), 0.93, 0.02, Color("d8b858")), Color("4fd0ff") if pick == 1 else Color("d8b858"), 0.6)


func _build_cleanroom() -> void:
	var marks := _arena.marks
	for v: Dictionary in marks.valve:
		_tube(v.pos, 0.16, 0.0, 1.0, Color("5b7a88"))
		var wheel := TorusMesh.new()
		wheel.inner_radius = 0.26
		wheel.outer_radius = 0.38
		_valves.append(Scenery._mesh(self, wheel, Vector3(v.pos.x, 1.08, v.pos.y), Color("2f9fd0")))
		RoomBuilder._glow(_valves[-1], Color("4fd0ff"), 1.0)
	for s: Dictionary in marks.spill:  # the outlet: a grille, so you can see where it will come out
		_box(s.pos, Vector2(1.5, 1.5), 0.005, 0.03, Color("3c5a68"))
		for i in 4:
			_box(s.pos + Vector2(-0.5 + i * 0.33, 0), Vector2(0.08, 1.3), 0.03, 0.02, Color("8fb8c8"))
	for t: Dictionary in marks.acid:
		_tube(t.pos, 0.85, 0.0, 0.2, Color("39424c"))
		_tanks.append(_tube(t.pos, 0.68, 0.2, 1.5, Color("86c83a"), 0.9))
		_tube(t.pos, 0.8, 1.7, 0.14, Color("39424c"))
	for t: Dictionary in marks.pool:
		_box(t.pos, Vector2(1.2, 1.2), 0.005, 0.03, Color("4a5a30"))
	var pipe: Vector2 = marks.pipe[0].pos
	_pipe = _tube(pipe, 0.8, 0.0, 2.0, Color("d8743a"))
	for y: float in [0.25, 1.65]:
		_tube(pipe, 0.95, y, 0.16, Color("5a4038"))
	RoomBuilder._sign(self, pipe, "MAIN PIPE", Color("ffb080"), 2.5).font_size = 40
	var intake: Vector2 = marks.intake[0].pos
	_box(intake, Vector2(2.0, 2.0), 0.0, 0.12, Color("39424c"))
	_fan = Node3D.new()
	_fan.position = GameMain.to_world(intake) + Vector3.UP * 0.18
	add_child(_fan)
	for i in 4:
		var blade := RoomBuilder.box(_fan, Rect2(-0.13, 0.1, 0.26, 0.75), 0.0, 0.05, Color("b8c8d0"))
		blade.position = blade.position.rotated(Vector3.UP, i * PI / 2.0)
		blade.rotation.y = i * PI / 2.0
	RoomBuilder._sign(self, intake, "AIR INTAKE", Color("d8f4ff"), 1.4).font_size = 40
	for v: Dictionary in marks.vent:
		_box(v.pos, Vector2(1.6, 1.6), 0.0, 0.05, Color("1c2228"))
		_box(v.pos, Vector2(1.7, 0.12), 0.05, 0.03, Color("d8a828"), 0.3)
	for x: Dictionary in marks.purge:
		_tube(x.pos, 1.1, 0.01, 0.03, Color("7a3a98"), 0.8)
		_tube(x.pos, 0.6, 0.02, 0.04, Color("c86ae0"), 1.4)
	_score_board(marks.override[0].pos)
	for i in 24:
		var disc := _tube(Vector2.ZERO, 1.0, 0.03, 0.02, Color("4fd0ff"), 0.5)
		disc.visible = false
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(disc.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_pools.append(disc)


func _show_cleanroom(delta: float) -> void:
	var place := main.sim.place
	for i in _valves.size():
		var ready: bool = int(place.valves[i]) <= main.sim.tick
		_shine(_valves[i], Color("4fd0ff"), 1.2 + sin(Time.get_ticks_msec() / 250.0) if ready else 0.0)
		if not ready:
			_valves[i].rotation.y += delta * 0.4
	for i in _tanks.size():
		var full := 0.08 if place.tanks[i] or not Site.needed(main.sim, 0) else 1.0
		_tanks[i].scale.y = lerpf(_tanks[i].scale.y, full, 1.0 - exp(-2.0 * delta))
		_tanks[i].position.y = 0.2 + 0.75 * _tanks[i].scale.y
	_pipe.rotation.x = 0.12 * int(place.pipe) if Site.needed(main.sim, 1) else 0.24
	_fan.rotation.y += delta * (22.0 if int(place.fan) > main.sim.tick else 1.0)
	for i in _pools.size():
		var shown: bool = i < place.spills.size()
		_pools[i].visible = shown
		if shown:
			var s: Dictionary = place.spills[-1 - i]
			var color: Color = {"coolant": Color("3fb8e8"), "acid": Color("a6e03c"), "oil": Color("3a3440")}[s.kind]
			var size := (0.9 if s.kind == "oil" else 2.2) * clampf(float(s.left) / 2.5, 0.25, 1.0)
			_pools[i].position = Vector3(s.pos.x, 0.05 + i * 0.001, s.pos.y)
			_pools[i].scale = Vector3(size, 1, size)
			var mat := _pools[i].material_override as StandardMaterial3D
			mat.albedo_color = Color(color, 0.72)
			mat.emission = color
			mat.emission_energy_multiplier = 0.05 if s.kind == "oil" else 0.7
	_show_board()


# --- The Showroom --------------------------------------------------------------------------

const PINK := Color("ff5fb8")
const GOLD := Color("e8b850")


## Velvet and brass: a pink line of light along every wall, framed mirrors, price cards.
static func dress_showroom(parent: Node3D, arena: Arena) -> void:
	Scenery._wall_row(parent, arena, 3.0, func(node: Node3D, at: Vector2, along: bool, height: float) -> void:
		var pick := absi(hash(at)) % 6
		RoomBuilder._glow(Ward._on_wall(node, at, along, 2.7, 0.05, 0.12, 0.06, PINK), PINK, 1.5)
		Ward._on_wall(node, at, along, 2.9, 0.07, minf(height, 1.4) - 0.12, 0.08, GOLD)
		if pick < 3:  # a tall mirror in a brass frame
			Ward._on_wall(node, at, along, 1.0, 0.05, 0.3, 0.95, GOLD.darkened(0.25))
			RoomBuilder._glow(Ward._on_wall(node, at + (Vector2(0, 0.05) if along else Vector2(0.05, 0)), along, 0.84, 0.02, 0.38, 0.79, Color("b8a8c8")), Color("a890c0"), 0.35)
		elif pick == 3:  # an alcove with half a model in it
			Ward._on_wall(node, at, along, 1.1, 0.06, 0.25, 1.0, Color("2a1c28"))
			RoomBuilder._glow(Ward._on_wall(node, at, along, 0.34, 0.16, 0.45, 0.5, Color("e8d8cc")), Color("e8d8cc"), 0.3)
			RoomBuilder._glow(Ward._on_wall(node, at, along, 0.2, 0.16, 0.99, 0.2, Color("e8d8cc")), Color("e8d8cc"), 0.3))
	# A carpet in the middle of every suite.
	for rug: Array in [[6.5, 30.0, 5, 8, "6a2440"], [7.0, 16.5, 7, 7, "2c2858"], [36.5, 30.0, 5, 8, "6a5428"], [21.0, 30.0, 11, 6, "5a2038"], [21.0, 7.0, 7, 6, "5a2038"], [35.0, 16.5, 7, 6, "383840"]]:
		var size := Vector2(rug[2], rug[3]) * Arena.CELL * 0.92
		var middle := arena._spot([rug[0], rug[1]])
		RoomBuilder.box(parent, Rect2(middle - size / 2.0, size), 0.004, 0.012, GOLD.darkened(0.35))
		RoomBuilder.box(parent, Rect2(middle - size / 2.0 + Vector2(0.25, 0.25), size - Vector2(0.5, 0.5)), 0.012, 0.012, Color(str(rug[4])))
	for lamp: Array in [[6, 27, "ffc8e4"], [6, 33, "ffc8e4"], [7, 16, "a8a0ff"], [36, 27, "ffe0a0"], [36, 33, "ffe0a0"], [17, 29, "ffd0e8"], [26, 29, "ffd0e8"], [21, 19, "ffd0e8"], [35, 16, "d0d8f0"], [21, 5, "ffb8d8"], [21, 10, "ffb8d8"], [21, 39, "ffe8c8"]]:
		RoomBuilder._lamp(parent, arena._spot([lamp[0], lamp[1]]), Color(str(lamp[2])), 13.0, 2.0, false)


## A low velvet sofa. Along a wall or in the middle of a room, it is what everything here is sold from.
static func sofa(parent: Node3D, r: Rect2) -> void:
	var cloth := Color("8a3058") if absi(hash(r.position)) % 2 else Color("4a3a78")
	RoomBuilder.box(parent, r.grow(-0.15), 0.0, 0.42, cloth)
	RoomBuilder.box(parent, r.grow(-0.06), 0.0, 0.1, GOLD.darkened(0.3))
	var along := r.size.x > r.size.y
	var back := Rect2(r.position + Vector2(0.15, 0.15), Vector2(r.size.x - 0.3, 0.35) if along else Vector2(0.35, r.size.y - 0.3))
	RoomBuilder.box(parent, back, 0.42, 0.5, cloth.lightened(0.08))
	for i in 2:
		var at := r.position + (Vector2(0.6 + i * (r.size.x - 1.2), r.size.y * 0.6) if along else Vector2(r.size.x * 0.6, 0.6 + i * (r.size.y - 1.2)))
		RoomBuilder.box(parent, Rect2(at - Vector2(0.25, 0.25), Vector2(0.5, 0.5)), 0.42, 0.2, GOLD.darkened(0.1))


func _build_showroom() -> void:
	var marks := _arena.marks
	# The front desk.
	var desk: Vector2 = marks.desk[0].pos
	_box(desk, Vector2(3.0, 0.9), 0.0, 1.0, Color("2c1c2c"))
	_box(desk, Vector2(3.2, 1.1), 1.0, 0.08, GOLD, 0.15)
	_box(desk + Vector2(0, 0.47), Vector2(2.6, 0.04), 0.3, 0.4, PINK, 1.3)
	_tube(desk + Vector2(1.0, 0), 0.14, 1.08, 0.12, GOLD, 0.4)
	RoomBuilder._sign(self, desk, "THE FULL PACKAGE", Color("ffd88a"), 2.2).font_size = 38
	# The dummy everyone protects.
	var dummy: Vector2 = marks.dummy[0].pos
	_box(dummy, Vector2(1.1, 1.1), 0.0, 0.12, GOLD.darkened(0.3))
	_tube(dummy, 0.08, 0.12, 0.7, Color("4a3a30"))
	_tube(dummy, 0.34, 0.75, 0.75, Color("c89a68"))
	_tube(dummy, 0.2, 1.5, 0.34, Color("c89a68"))
	_box(dummy + Vector2(0, 0.33), Vector2(0.34, 0.03), 0.95, 0.34, Color("d83a3a"), 0.6)
	RoomBuilder._sign(self, dummy, "PLEASE KICK", PINK, 2.4).font_size = 38
	for s: Dictionary in marks.seat:
		_tube(s.pos, 0.62, 0.0, 0.05, GOLD, 0.3)
	# A bed under a canopy of light.
	var bed: Vector2 = marks.night[0].pos
	_box(bed, Vector2(2.0, 1.5), 0.0, 0.4, Color("241c44"))
	_box(bed, Vector2(1.9, 1.4), 0.4, 0.16, Color("7a6cd8"), 0.15)
	_box(bed + Vector2(-0.7, 0), Vector2(0.4, 1.1), 0.56, 0.14, Color("e8e4f8"), 0.2)
	RoomBuilder._sign(self, bed, "SLEEP SAFE", Color("a89cff"), 2.0).font_size = 38
	for s: Dictionary in marks.dark:
		_tube(s.pos, 0.62, 0.0, 0.05, Color("7a6cff"), 0.8)
	var crowd: Vector2 = marks.crowd[0].pos
	_tube(crowd, 0.5, 0.0, 0.9, Color("3a2c20"))
	_tube(crowd, 0.65, 0.9, 0.08, GOLD, 0.2)
	RoomBuilder._sign(self, crowd, "MEET THE CROWD", Color("ffd88a"), 2.0).font_size = 38
	for s: Dictionary in marks.guest + marks.stage:
		_tube(s.pos, 0.62, 0.0, 0.05, GOLD, 0.3)
	for c: Dictionary in marks.camera:
		_tube(c.pos, 0.1, 0.0, 2.2, Color("39424c"))
		var head := Node3D.new()
		head.position = GameMain.to_world(c.pos) + Vector3.UP * 2.2
		add_child(head)
		RoomBuilder.box(head, Rect2(-0.2, -0.4, 0.4, 0.8), 0.0, 0.32, Color("20262e"))
		RoomBuilder._glow(RoomBuilder.box(head, Rect2(-0.12, 0.4, 0.24, 0.05), 0.05, 0.22, Color("4fd0ff")), Color("4fd0ff"), 3.0)
		var beam := PrismMesh.new()  # what it sees, drawn on the floor
		beam.size = Vector3(7.0, 8.0, 0.01)
		var m := Scenery._mesh(head, beam, Vector3(0, -2.17, 4.1), Color("4fd0ff", 0.05))
		m.rotation_degrees = Vector3(-90, 0, 0)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := m.material_override as StandardMaterial3D
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_cameras.append(head)
	for p: Dictionary in marks.plinth:
		_tube(p.pos, 0.95, 0.0, 0.14, Color("2a1c28"))
		_stands.append(_tube(p.pos, 0.8, 0.14, 0.05, PINK, 1.2))
	_score_board(marks.override[0].pos)
	# All the lamps go out together in a blackout, so remember how bright they were.
	for l in get_parent().find_children("*", "Light3D", true, false):
		_lights[l] = (l as Light3D).light_energy


func _show_showroom(delta: float) -> void:
	for i in _cameras.size():
		_cameras[i].rotation.y = lerp_angle(_cameras[i].rotation.y, -int(main.sim.place.cameras[i]) * PI / 2.0, 1.0 - exp(-9.0 * delta))
	for i in _stands.size():
		var e: SimActor = main.sim.find(main.sim.place.statues[i]) if i < main.sim.place.statues.size() else null
		_shine(_stands[i], Color("ff3b30") if e and e.pos.distance_to(e.home) > 0.8 else PINK, 1.6)
	_dim = move_toward(_dim, 1.0 if Showroom.dark_at(main.sim, main.player().pos) else 0.0, delta * 6.0)
	for l: Light3D in _lights:
		if is_instance_valid(l):
			l.light_energy = _lights[l] * (1.0 - 0.93 * _dim)
	_show_board()


# --- Payroll -----------------------------------------------------------------------------------

const VAT := Color("8dff6a")


## An office that has not seen daylight: strip lights, filing cabinets, motivational posters, and green pipes to the vats.
static func dress_payroll(parent: Node3D, arena: Arena) -> void:
	Scenery._wall_row(parent, arena, 2.8, _office_wall)
	for rug: Array in [[21.5, 28.0, 12, 9, "5a7080"], [21.5, 15.5, 14, 8, "8a5a4a"], [21.5, 4.5, 16, 6, "8a5a4a"]]:
		var size := Vector2(rug[2], rug[3]) * Arena.CELL
		Surface.box(parent, Rect2(arena._spot([rug[0], rug[1]]) - size / 2.0, size), 0.004, 0.012, "tiles", Color(str(rug[4])), 1.0, 0.0, 0.35)
	for lamp: Array in [[21, 38], [17, 28], [26, 28], [7, 26], [7, 32], [36, 26], [36, 32], [6, 15], [37, 15], [17, 15], [26, 15], [17, 5], [26, 5]]:
		RoomBuilder._lamp(parent, arena._spot(lamp), Color("eef8e8"), 14.0, 2.7, false)


static func _office_wall(node: Node3D, at: Vector2, along: bool, height: float) -> void:
	var out := Vector2(0, 1) if along else Vector2(1, 0)
	for y: float in [0.16, 0.3]:  # what the vats drink runs along every wall
		RoomBuilder._glow(Ward._on_wall(node, at, along, 2.8, 0.09, y, 0.06, Color("4a6a44")), VAT, 0.35 if y < 0.2 else 0.0)
	match absi(hash(at)) % 7:
		0, 1:  # filing cabinets
			for i in 3:
				Ward._on_wall(node, at, along, 0.56, 0.42, 0.0, minf(height, 1.15), Color("7c8784"), -0.62 + i * 0.62)
				for y: float in [0.3, 0.62, 0.94]:
					Ward._on_wall(node, at + out * 0.42, along, 0.2, 0.03, y, 0.05, Color("2c3434"), -0.62 + i * 0.62)
		2:
			Ward._poster(node, at, along, absi(hash(at * 5.0)))
		3:  # a clock that always says ten to five
			Ward._on_wall(node, at, along, 0.7, 0.05, 0.7, 0.6, Color("e8ece4"))
			Ward._on_wall(node, at + out * 0.05, along, 0.05, 0.02, 0.98, 0.24, Color("20242a"))
			Ward._on_wall(node, at + out * 0.05, along, 0.2, 0.02, 0.98, 0.05, Color("20242a"), 0.1)
		4:  # a water cooler
			Ward._on_wall(node, at, along, 0.45, 0.4, 0.0, 0.8, Color("d8dcd4"))
			RoomBuilder._glow(Ward._on_wall(node, at, along, 0.36, 0.34, 0.8, 0.5, Color("7fc8d8")), Color("7fc8d8"), 0.3)


## Two desks pushed together, with a screen that is still on and a tray that never gets empty.
static func desks(parent: Node3D, r: Rect2) -> void:
	RoomBuilder.box(parent, r.grow(-0.2), 0.0, 0.7, Color("5a625e"))
	RoomBuilder.box(parent, r.grow(-0.08), 0.7, 0.07, Color("b8a888"))
	var along := r.size.x > r.size.y
	var n := maxi(1, int(maxf(r.size.x, r.size.y) / 2.0))
	for i in n:
		var at := r.position + (Vector2((i + 0.5) * r.size.x / n, r.size.y / 2.0) if along else Vector2(r.size.x / 2.0, (i + 0.5) * r.size.y / n))
		RoomBuilder.box(parent, Rect2(at + Vector2(-0.35, -0.3), Vector2(0.7, 0.1)), 0.85, 0.5, Color("20262a"))
		RoomBuilder._glow(RoomBuilder.box(parent, Rect2(at + Vector2(-0.3, -0.2), Vector2(0.6, 0.02)), 0.9, 0.4, Color("a8e8b0")), Color("7fe0a0"), 0.9 if absi(hash(at)) % 4 else 0.0)
		RoomBuilder.box(parent, Rect2(at + Vector2(-0.3, 0.1), Vector2(0.55, 0.2)), 0.77, 0.04, Color("30383c"))
		RoomBuilder.box(parent, Rect2(at + Vector2(0.5, -0.2), Vector2(0.3, 0.42)), 0.77, 0.08 + absi(hash(at)) % 5 * 0.07, Color("f0ece0"))


func _vat(at: Vector2, tall: float) -> MeshInstance3D:
	_tube(at, 1.15, 0.0, 0.3, Color("39443f"))
	var glass := _tube(at, 0.95, 0.3, tall, VAT, 0.9)
	var mat := glass.material_override as StandardMaterial3D
	mat.albedo_color = Color(VAT, 0.45)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tube(at, 0.3, 0.4, tall * 0.7, Color("3c5a34"))  # someone in there
	_tube(at, 1.1, 0.3 + tall, 0.25, Color("39443f"))
	return glass


func _build_payroll() -> void:
	var marks := _arena.marks
	for v: Dictionary in marks.vat:
		_vats.append(_vat(v.pos, 2.0))
	_vat(marks.lastvat[0].pos, 2.6)
	RoomBuilder._sign(self, marks.lastvat[0].pos, "RESERVED", VAT, 3.6).font_size = 40
	for t: Dictionary in marks.tank:
		_tanks.append(_tube(t.pos, 0.5, 0.15, 1.1, Color("58e0c8"), 1.0))
		_tube(t.pos, 0.6, 0.0, 0.15, Color("39443f"))
		_tube(t.pos, 0.6, 1.25, 0.12, Color("39443f"))
	var budget: Vector2 = marks.budget[0].pos
	_box(budget, Vector2(1.2, 0.8), 0.0, 0.95, Color("5a4030"))
	_papers.append(_box(budget, Vector2(0.8, 0.55), 0.95, 0.1, Color("f0d860"), 0.9))
	RoomBuilder._sign(self, budget, "VAT BUDGET", Color("ffe08a"), 1.9).font_size = 38
	for m: Dictionary in marks.intercom:
		_box(m.pos, Vector2(0.3, 0.3), 0.0, 1.2, Color("39443f"))
		_papers.append(_box(m.pos, Vector2(0.45, 0.45), 1.2, 0.35, Color("e04fc0"), 1.2))
	var words := ["ACCOUNTS", "SECURITY", "MANAGEMENT"]
	for i in 3:
		RoomBuilder._sign(self, _arena._spot([[13, 26], [30, 26], [21, 22]][i]), words[i], Color("d8f0d0"), 2.4).font_size = 40
	for m: Dictionary in marks.personnel + marks.override:
		_score_board(m.pos)


func _show_payroll(delta: float) -> void:
	var place := main.sim.place
	for i in _vats.size():
		var busy := Site.needed(main.sim, i)
		_shine(_vats[i], VAT, (0.8 + 0.35 * sin(Time.get_ticks_msec() / (700.0 if place.cut else 260.0) + i)) if busy else 0.05)
	for i in _tanks.size():
		var full := 0.1 if place.tanks[i] else 1.0
		_tanks[i].scale.y = lerpf(_tanks[i].scale.y, full, 1.0 - exp(-5.0 * delta))
		_tanks[i].position.y = 0.15 + 0.55 * _tanks[i].scale.y
	_shine(_papers[0], Color("f0d860"), 0.0 if place.cut else 1.5 if Site.has(main.sim, main.player(), 0) else 0.4)
	for i in range(1, _papers.size()):
		_shine(_papers[i], Color("e04fc0"), 0.0 if place.met else 1.8 if Site.has(main.sim, main.player(), 2) else 0.3)
	for i in _panel.size():
		_shine(_panel[i], Color("5dff9a") if Site.has(main.sim, main.player(), i % Site.JOBS) else Color("ff5a3c"), 1.8)


# --- Every frame, and events ---------------------------------------------------------------

func _process(delta: float) -> void:
	if main.sim.arena != _arena:
		return
	_show_notes()
	match Errands.kind(main.sim):
		"cleanroom":
			_show_cleanroom(delta)
		"showroom":
			_show_showroom(delta)
		"payroll":
			_show_payroll(delta)
		"coldsite":
			_show_board()


func show_event(e: Dictionary) -> void:
	if e.sound:
		main.sounds.play(e.sound)
		if e.sound == "slam" and (e.pos == Vector2.INF or e.pos.distance_to(main.player().pos) < 25.0):
			main._shake = maxf(main._shake, 0.45)
	if e.label and e.pos != Vector2.INF:
		Effects.number(self, GameMain.to_world(e.pos) + Vector3.UP * 2.2, e.label, Color("ffe08a"))
