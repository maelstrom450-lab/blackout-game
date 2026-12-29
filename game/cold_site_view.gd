class_name ColdSiteView
extends Node3D
## Draws the laws of Cold Sites 4 to 12: transmitters and their reach, power cells, roof shutters, light switches, water and air bells,
## tags, rails and cracked plates,
## and the bar for heat or air under your feet.

const ORANGE := Color("ff8a3c")
const BLUE := Color("8fe0ff")
const YELLOW := Color("ffd23f")
const GREEN := Color("5dff9a")
const STEEL := Color("56636f")
const DARK := Color("2b3440")

var main: GameMain
var _arena: Arena
var _law := ""
var _things: Array[Node3D] = []
var _lights: Array[MeshInstance3D] = []
var _fields: Array[MeshInstance3D] = []
var _discs: Array[MeshInstance3D] = []
var _suits: Array[Node3D] = []
var _sheets: Array = []  # for each valve or shutter, what it covers
var _lamps: Array = []  # for each hall, its lamps
var _box: Node3D
var _wheel: Node3D
var _flood: MeshInstance3D
var _white: MeshInstance3D
var _flare: OmniLight3D
var _marks: Dictionary = {}  # who to the ring or arc under them
var _levers: Array[Node3D] = []
var _switches: Array[MeshInstance3D] = []
var _bells: Array[MeshInstance3D] = []
var _meter := Control.new()


static func make(for_main: GameMain, world: Node3D) -> void:
	var v := ColdSiteView.new()
	v.main = for_main
	v._arena = for_main.sim.arena
	v._law = ColdSite.law(for_main.sim)
	world.add_child(v)
	v.call("_build_" + v._law)
	var sheet := CanvasLayer.new()
	sheet.layer = 0
	v.add_child(sheet)
	v._meter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v._meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v._meter.draw.connect(v._draw_meter)
	sheet.add_child(v._meter)


# --- Pieces -------------------------------------------------------------------------------

func _block(at: Vector2, size: Vector2, bottom: float, height: float, color: Color, glow := 0.0, parent: Node3D = self) -> MeshInstance3D:
	var m := RoomBuilder.box(parent, Rect2(at - size / 2.0, size), bottom, height, color)
	if glow > 0.0:
		RoomBuilder._glow(m, color, glow)
	return m


func _tube(at: Vector2, radius: float, bottom: float, height: float, color: Color, glow := 0.0, parent: Node3D = self, top := -1.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius if top < 0.0 else top
	mesh.bottom_radius = radius
	mesh.height = height
	var m := Scenery._mesh(parent, mesh, Vector3(at.x, bottom + height / 2.0, at.y), color)
	if glow > 0.0:
		RoomBuilder._glow(m, color, glow)
	return m


func _hoop(at: Vector3, radius: float, thick: float, color: Color, glow := 0.0, parent: Node3D = self) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - thick
	mesh.outer_radius = radius + thick
	var m := Scenery._mesh(parent, mesh, at, color)
	if glow > 0.0:
		RoomBuilder._glow(m, color, glow)
	return m


## Something you can see through, lying flat or filling a space.
static func _glass(m: MeshInstance3D, color: Color, alpha: float, glow := 0.0) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color, alpha)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.15
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = glow
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


func _frame(at: Vector2) -> Node3D:
	var n := Node3D.new()
	n.position = GameMain.to_world(at)
	add_child(n)
	return n


static func _light_up(m: MeshInstance3D, color: Color, energy: float) -> void:
	var mat := m.material_override as StandardMaterial3D
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy


func _wheel_on(at: Vector2, color: Color) -> Node3D:
	_tube(at, 0.17, 0.0, 1.0, STEEL)
	var n := _frame(at)
	n.position.y = 1.08
	_hoop(Vector3.ZERO, 0.4, 0.07, color, 0.7, n)
	for i in 3:
		var spoke := _block(Vector2.ZERO, Vector2(0.76, 0.07), -0.03, 0.06, color, 0.3, n)
		spoke.rotation.y = i * PI / 3.0
	return n


static func _rects(arena: Arena, i: int) -> Array[Rect2]:
	return [arena.water, arena.greens, arena.glass][i]


# --- The Hush --------------------------------------------------------------------------------

func _build_hush() -> void:
	var reach := Laws.num(main.sim, "reach")
	for m: Dictionary in _arena.marks.radio:
		_block(m.pos, Vector2(1.1, 0.8), 0.0, 1.0, DARK)
		for i in 3:
			_block(m.pos + Vector2(-0.3 + i * 0.3, 0.42), Vector2(0.18, 0.05), 0.55, 0.18, Color("b8c4d0"))
		_tube(m.pos, 0.06, 1.0, 1.9, STEEL)
		for i in 3:
			_block(m.pos, Vector2(0.9 - i * 0.22, 0.05), 1.7 + i * 0.4, 0.05, Color("b8c4d0"))
		_lights.append(_tube(m.pos, 0.13, 2.9, 0.26, ORANGE, 2.0))
		var node := _frame(m.pos)
		_things.append(node)
		_fields.append(_glass(_tube(Vector2.ZERO, reach, 0.03, 0.02, ORANGE, 0.0, node), ORANGE, 0.1, 0.25))
		_glass(_hoop(Vector3(0, 0.05, 0), reach, 0.06, ORANGE, 0.0, node), ORANGE, 0.7, 1.4)
		_discs.append(_glass(_hoop(Vector3(0, 0.05, 0), 1.0, 0.03, ORANGE, 0.0, node), ORANGE, 0.55, 1.2))


func _show_hush(_delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	for i in _things.size():
		var on := Laws.running(main.sim, i)
		_things[i].visible = on
		_light_up(_lights[i], ORANGE if on else Color("30363f"), 2.0 + sin(now * 6.0) if on else 0.0)
		var wave := fposmod(now * 0.4 + i * 0.3, 1.0)  # what it sends out
		_discs[i].scale = Vector3(wave * 7.0, 1.0, wave * 7.0)


# --- Standing Army -------------------------------------------------------------------------------

func _build_army() -> void:
	var folk := ActorFactory.enemy("regular", 8)
	Folk.settle(folk, _arena.map_id, false)
	for m: Dictionary in _arena.marks.cell:
		for side: float in [-1.0, 1.0]:
			_block(m.pos + Vector2(side * 0.55, 0), Vector2(0.2, 0.7), 0.0, 1.9, DARK)
		_block(m.pos, Vector2(1.3, 0.8), 1.9, 0.18, STEEL)
		_block(m.pos, Vector2(1.3, 0.8), 0.0, 0.25, STEEL)
		_lights.append(_tube(m.pos, 0.3, 0.3, 1.5, Color("4fd0ff"), 2.2))
	for m: Dictionary in _arena.marks.asleep:
		var stand := _frame(m.pos)
		var figure := Figure.new(Wardrobe.of(folk, Folk.color(folk), "asleep"))
		figure.rotation.y = PI / 4.0
		stand.add_child(figure)
		_suits.append(stand)
		_tube(m.pos, 0.75, 0.0, 0.08, STEEL)
	for i in 10:
		var disc := _glass(_hoop(Vector3.ZERO, 0.85, 0.07, YELLOW), YELLOW, 0.85, 1.6)
		_discs.append(disc)


func _show_army(_delta: float) -> void:
	for i in _lights.size():
		var on := not ColdSite.is_done(main.sim, 1, i)
		_light_up(_lights[i], Color("4fd0ff") if on else Color("20262e"), 1.8 + 0.6 * sin(Time.get_ticks_msec() / 200.0 + i) if on else 0.0)
		for k in 2:
			_suits[i * 2 + k].visible = on
	var drilled := main.sim.actors.filter(func(a: SimActor) -> bool: return a.alive and a.cooldowns.has("drilled") and main.views.has(a.id) and (main.views[a.id] as ActorView).visible)
	for i in _discs.size():  # a yellow ring under everyone whose sergeant still stands
		_discs[i].visible = i < drilled.size()
		if i < drilled.size():
			_discs[i].position = (main.views[drilled[i].id] as ActorView).position + Vector3.UP * 0.08


# --- High Noon --------------------------------------------------------------------------------------

func _build_noon() -> void:
	var white := Site.area(_arena, Site.rules(_arena).room)
	_white = _glass(RoomBuilder.box(self, white, 0.012, 0.004, Color.WHITE), Color("fffbe8"), 0.0, 0.0)
	_flare = OmniLight3D.new()
	_flare.position = Vector3(white.get_center().x, 9.0, white.get_center().y)
	_flare.omni_range = 46.0
	_flare.light_color = Color("fff6d8")
	_flare.light_energy = 0.0
	add_child(_flare)
	for r in _arena.greens:
		_glass(RoomBuilder.box(self, r, 0.02, 0.006, Color.BLACK), Color("1c2440"), 0.62)
	for i in 3:
		var node := Node3D.new()
		add_child(node)
		_sheets.append(node)
		for r in _arena.glass:
			if Laws.shutter_of(_arena, r.get_center()) == i:
				_glass(RoomBuilder.box(node, r, 0.02, 0.006, Color.BLACK), Color("1c2440"), 0.6)
				for k in int(r.size.x / 2.0):  # light through the slats
					_glass(RoomBuilder.box(node, Rect2(r.position + Vector2(k * 2.0 + 0.9, 0), Vector2(0.1, r.size.y)), 0.027, 0.004, Color.WHITE), Color("ffe8b0"), 0.35, 0.3)
		var at: Vector2 = _arena.marks.shutter[i].pos
		_block(at, Vector2(0.7, 0.5), 0.0, 1.3, DARK)
		_lights.append(_block(at + Vector2(0, 0.27), Vector2(0.45, 0.05), 0.85, 0.22, ORANGE, 1.8))
		var crank := _frame(at + Vector2(0.42, 0))
		crank.position.y = 1.0
		RoomBuilder.box(crank, Rect2(-0.03, -0.03, 0.06, 0.06), -0.05, 0.55, STEEL)
		RoomBuilder.box(crank, Rect2(0, -0.05, 0.3, 0.1), 0.45, 0.1, Color("c0392b"))
		_things.append(crank)
	_wheel = _wheel_on(_arena.marks.wheel[0].pos, Color("4fd0ff"))
	var pool := Node3D.new()
	add_child(pool)
	_box = pool
	for r in _arena.water:
		RoomBuilder.box(self, r, 0.0, 0.015, Color("5a5344"))  # the dry basin
		Scenery._water(pool, r, Color("2f8a96"))
	for m: Dictionary in _arena.marks.lens:  # where they measured the lamp
		_tube(m.pos + Vector2(1.6, -1.0), 0.45, 0.0, 0.05, STEEL)
		for turn in 3:
			var leg := _block(m.pos + Vector2(1.6, -1.0) + Vector2(0.28, 0).rotated(turn * TAU / 3.0), Vector2(0.06, 0.06), 0.0, 1.4, STEEL)
			leg.rotation.z = 0.16 * cos(turn * TAU / 3.0)
			leg.rotation.x = -0.16 * sin(turn * TAU / 3.0)
		_block(m.pos + Vector2(1.6, -1.0), Vector2(0.4, 0.3), 1.35, 0.26, YELLOW, 0.5)


func _show_noon(delta: float) -> void:
	for i in 3:
		var shut := ColdSite.is_done(main.sim, 0, i)
		_sheets[i].visible = shut
		_light_up(_lights[i], GREEN if shut else ORANGE, 1.6)
		_things[i].rotation.z = lerpf(_things[i].rotation.z, 2.6 if shut else 0.0, 1.0 - exp(-3.0 * delta))
	_box.visible = not Site.needed(main.sim, 1)
	_wheel.rotation.y += delta * (1.5 if _box.visible else 0.0)
	var now := main.sim.tick
	var warned := int(main.sim.place.get("warned", 0))
	var strong := 1.0 if Laws.is_white(main.sim) else clampf(1.0 - (warned - now) / 60.0, 0.0, 1.0) * 0.35 if warned else 0.0
	var mat := _white.material_override as StandardMaterial3D
	mat.albedo_color.a = lerpf(mat.albedo_color.a, strong * 0.85, 1.0 - exp(-9.0 * delta))
	mat.emission_enabled = true
	mat.emission = Color("fffbe8")
	mat.emission_energy_multiplier = mat.albedo_color.a * 1.6
	_flare.light_energy = mat.albedo_color.a * 14.0


# --- Double Shift --------------------------------------------------------------------------------------

func _build_shift() -> void:
	_build_lights()
	_build_clocks()


func _build_lights() -> void:
	var halls: Array = Site.rules(_arena).halls
	for i in halls.size():
		var r := Site.area(_arena, halls[i])
		var lamps: Array[OmniLight3D] = []
		var wide := maxi(1, roundi(r.size.x / 16.0))
		var tall := maxi(1, roundi(r.size.y / 16.0))
		for x in wide:
			for y in tall:
				var at := r.position + Vector2((x + 0.5) * r.size.x / wide, (y + 0.5) * r.size.y / tall)
				RoomBuilder._lamp(self, at, Color("ffe2a8"), 17.0, 3.6, false)
				lamps.append(get_child(-1))
		_lamps.append(lamps)
	for m: Dictionary in _arena.marks.switch:
		_block(m.pos, Vector2(0.75, 0.45), 0.0, 1.5, DARK)
		_block(m.pos + Vector2(0, 0.24), Vector2(0.6, 0.04), 0.5, 0.85, YELLOW)
		var lever := _frame(m.pos + Vector2(0, 0.3))
		lever.position.y = 0.92
		RoomBuilder.box(lever, Rect2(-0.05, -0.02, 0.1, 0.08), 0.0, 0.42, Color("c0392b"))
		_levers.append(lever)
		_switches.append(_block(m.pos, Vector2(0.4, 0.3), 1.5, 0.16, YELLOW, 2.0))


func _build_clocks() -> void:
	for m: Dictionary in _arena.marks.clock:
		_block(m.pos, Vector2(1.0, 0.7), 0.0, 1.7, Color("6b5038"))
		var face := _frame(m.pos + Vector2(0, 0.38))
		face.position.y = 1.95
		face.rotation.x = PI / 2.0
		_tube(Vector2.ZERO, 0.62, -0.2, 0.2, Color("6b5038"), 0.0, face)
		_tube(Vector2.ZERO, 0.52, 0.0, 0.03, Color("fff4d8"), 0.9, face)
		var hands := Node3D.new()
		hands.position.y = 0.05
		face.add_child(hands)
		RoomBuilder.box(hands, Rect2(-0.03, -0.42, 0.06, 0.46), 0.0, 0.02, Color("1c1c20"))
		var small := Node3D.new()
		small.position.y = 0.05
		face.add_child(small)
		RoomBuilder.box(small, Rect2(-0.04, -0.28, 0.08, 0.32), 0.0, 0.02, Color("a02828"))
		_suits.append(hands)
		_suits.append(small)


func _show_shift(delta: float) -> void:
	_show_lights(delta)
	for i in 3:
		if not ColdSite.is_done(main.sim, 2, i):
			_suits[i * 2].rotation.y -= delta * 2.4
			_suits[i * 2 + 1].rotation.y -= delta * 0.4


func _show_lights(delta: float) -> void:
	for i in _lamps.size():
		var on: bool = main.sim.place.shine[i]
		for lamp: OmniLight3D in _lamps[i]:
			lamp.light_energy = lerpf(lamp.light_energy, 3.6 if on else 0.9, 1.0 - exp(-10.0 * delta))
			lamp.light_color = lamp.light_color.lerp(Color("ffe2a8") if on else Color("5a48d8"), 1.0 - exp(-10.0 * delta))
		_levers[i].rotation.x = lerpf(_levers[i].rotation.x, -0.5 if on else 2.6, 1.0 - exp(-14.0 * delta))
		_light_up(_switches[i], YELLOW if on else Color("7a5cff"), 2.0)


# --- The Waterline -------------------------------------------------------------------------------------------

func _build_waterline() -> void:
	for i in 3:
		var node := Node3D.new()
		add_child(node)
		_sheets.append(node)
		for r in _rects(_arena, i):
			_glass(RoomBuilder.box(node, r, 0.9, 0.04, Color.WHITE), Color("2f9fc0"), 0.34, 0.1)
			_glass(RoomBuilder.box(node, r, 0.02, 0.01, Color.WHITE), Color("0f4a66"), 0.6)
		_things.append(_wheel_on(_arena.marks["valve%d" % (i + 1)][0].pos, ORANGE))
	for r: Rect2 in Laws.deep(_arena):
		_glass(RoomBuilder.box(self, r, 0.95, 0.04, Color.WHITE), Color("1f7fa8"), 0.42, 0.1)
		_glass(RoomBuilder.box(self, r, 0.02, 0.01, Color.WHITE), Color("0a3450"), 0.7)
	var room := Site.area(_arena, Site.rules(_arena).room)
	_flood = _glass(RoomBuilder.box(self, room, 0.0, 0.05, Color.WHITE), Color("2f9fc0"), 0.42, 0.12)
	_build_bells()
	_build_shelf()


func _build_bells() -> void:
	var dome := SphereMesh.new()
	dome.radius = 1.0
	dome.height = 1.0
	dome.is_hemisphere = true
	var reach := Laws.num(main.sim, "bell")
	for m: Dictionary in _arena.marks.air:
		var node := _frame(m.pos)
		var ball := _glass(Scenery._mesh(node, dome, Vector3.ZERO, BLUE), BLUE, 0.16, 0.5)
		ball.scale = Vector3(reach, reach * 0.8, reach)
		_glass(_hoop(Vector3(0, 0.05, 0), reach, 0.05, BLUE, 0.0, node), BLUE, 0.8, 1.6)
		_tube(Vector2.ZERO, 0.32, 0.0, 0.35, STEEL, 0.0, node)
		_bells.append(_tube(Vector2.ZERO, 0.24, 0.35, 0.12, BLUE, 2.2, node))


func _build_shelf() -> void:
	var shelf: Vector2 = _arena.marks.shelf[0].pos
	for side: float in [-0.75, 0.75]:
		_block(shelf + Vector2(side, 0), Vector2(0.08, 0.5), 0.0, 1.2, STEEL)
	for y: float in [0.45, 0.95]:
		_block(shelf, Vector2(1.6, 0.55), y, 0.06, STEEL)
	_lights.append(_block(shelf + Vector2(0, 0.29), Vector2(1.5, 0.04), 0.95, 0.06, YELLOW, 1.6))
	_box = _frame(shelf)
	RoomBuilder.box(_box, Rect2(-0.38, -0.26, 0.76, 0.52), 0.0, 0.42, Color("16181c"))
	for side: float in [-0.2, 0.2]:
		RoomBuilder._glow(RoomBuilder.box(_box, Rect2(side - 0.05, -0.27, 0.1, 0.54), 0.0, 0.43, YELLOW), YELLOW, 1.0)


func _show_bells() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	for i in _bells.size():
		_light_up(_bells[i], BLUE, 1.6 + 0.8 * sin(now * 2.0 + i))


func _show_waterline(delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	for i in 3:
		var open := ColdSite.is_done(main.sim, 0, i)
		_sheets[i].position.y = lerpf(_sheets[i].position.y, -1.2 if open else sin(now * 0.9 + i) * 0.05, 1.0 - exp(-1.4 * delta))
		_sheets[i].visible = _sheets[i].position.y > -1.0
		_things[i].rotation.y += delta * (2.0 if _sheets[i].visible and open else 0.0)
	var up: bool = int(main.sim.place.get("flood", 0)) > main.sim.tick
	_flood.position.y = lerpf(_flood.position.y, 0.95 + sin(now) * 0.04 if up else -0.3, 1.0 - exp(-2.2 * delta))
	_flood.visible = _flood.position.y > -0.1
	_show_bells()
	var box: Dictionary = main.sim.place.box
	if Site.needed(main.sim, 1):
		var carrier: ActorView = main.views.get(box.by) if box.by else null
		_box.position = carrier.position + Vector3.UP * 2.45 if carrier else GameMain.to_world(ColdSite.box_at(main.sim, 1))
	else:
		_box.position = GameMain.to_world(_arena.marks.shelf[0].pos) + Vector3.UP * 1.01


# --- Lost and Found -------------------------------------------------------------------------------------------

const TAG_NAMES: Array[String] = ["red", "yellow", "blue"]


## The thing each job is about, in the sites that have no rule of their own for it: a box with a light that goes out.
func _target(at: Vector2, size: Vector3, body: Color, light: Color) -> void:
	_block(at, Vector2(size.x, size.z), 0.0, size.y, body)
	_lights.append(_block(at + Vector2(0, size.z / 2.0), Vector2(size.x * 0.7, 0.05), size.y * 0.6, 0.12, light, 2.0))


func _build_tags() -> void:
	for m: Dictionary in _arena.marks.locker:
		_target(m.pos, Vector3(1.2, 1.9, 0.6), Color("5a6a78"), BLUE)
		for x: float in [-0.3, 0.3]:
			_block(m.pos + Vector2(x, 0.32), Vector2(0.52, 0.03), 0.1, 1.7, Color("748696"))


func _show_tags(_delta: float) -> void:
	for i in _lights.size():
		_light_up(_lights[i], Color("30363f") if ColdSite.is_done(main.sim, 1, i) else BLUE, 0.0 if ColdSite.is_done(main.sim, 1, i) else 2.0)
	_rings(func(a: SimActor) -> Array:
		var tag := Laws.tag_of(main.sim, a)
		if tag < 0:
			return []
		return [Color(Laws.TAG_COLORS[tag]), Laws.is_open(main.sim, tag)])


## A ring under everyone the law is about. The rule answers [color, whether it stands out], or nothing.
func _rings(rule: Callable) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var seen := {}
	for a in main.sim.actors:
		if a.team != 1 or not a.alive or not main.views.has(a.id):
			continue
		var how: Array = rule.call(a)
		if how.is_empty():
			continue
		seen[a.id] = true
		if not _marks.has(a.id):
			var node := Node3D.new()
			add_child(node)
			_glass(_hoop(Vector3.ZERO, 0.62, 0.045, Color.WHITE, 0.0, node), Color.WHITE, 0.9, 1.0)
			_marks[a.id] = node
		var ring: Node3D = _marks[a.id]
		ring.position = main.views[a.id].position + Vector3.UP * 0.06
		var wide := (1.5 if a.tier == "boss" else 1.0) * (1.15 + 0.12 * sin(now * 9.0) if how[1] else 1.0)
		ring.scale = Vector3(wide, 1.0, wide)
		_light_up(ring.get_child(0), how[0], 1.8 if how[1] else 0.45)
		((ring.get_child(0) as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = Color(how[0], 0.95)
	for id: int in _marks.keys():
		if not seen.has(id):
			_marks[id].queue_free()
			_marks.erase(id)


# --- The Quiet Car --------------------------------------------------------------------------------------------

func _build_brakes() -> void:
	for m: Dictionary in _arena.marks.rail:
		_tube(m.pos, 0.16, 0.0, 0.06, STEEL)
		_lights.append(_tube(m.pos, 0.055, 0.06, 2.0, YELLOW, 0.9))
		var node := _frame(m.pos)
		_things.append(node)
		var reach := Laws.num(main.sim, "reach")
		_glass(_tube(Vector2.ZERO, reach, 0.03, 0.02, YELLOW, 0.0, node), YELLOW, 0.13, 0.4)
		_glass(_hoop(Vector3(0, 0.05, 0), reach, 0.05, YELLOW, 0.0, node), YELLOW, 0.85, 1.8)
	for m: Dictionary in _arena.marks.brake:
		_block(m.pos, Vector2(0.7, 0.5), 0.0, 0.7, DARK)
		_discs.append(_wheel_on_top(m.pos))


func _wheel_on_top(at: Vector2) -> MeshInstance3D:
	var n := _frame(at)
	n.position.y = 1.05
	n.rotation.x = PI / 3.0
	_suits.append(n)
	return _hoop(Vector3.ZERO, 0.42, 0.06, ORANGE, 1.4, n)


func _show_brakes(delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var warned: bool = main.sim.place.brake > 0
	for i in _things.size():
		_things[i].visible = warned
		_light_up(_lights[i], YELLOW, 3.0 + 1.5 * sin(now * 12.0) if warned else 0.9)
	for i in _discs.size():
		var done := ColdSite.is_done(main.sim, 1, i)
		_light_up(_discs[i], GREEN if done else ORANGE, 0.5 if done else 1.6)
		_suits[i].rotation.y = lerpf(_suits[i].rotation.y, 4.0 if done else 0.0, 1.0 - exp(-3.0 * delta))


# --- Pressure Test ---------------------------------------------------------------------------------------------

func _build_plates() -> void:
	for m: Dictionary in _arena.marks.press:
		for x: float in [-1.0, 1.0]:
			_block(m.pos + Vector2(x, -0.9), Vector2(0.3, 0.4), 0.0, 3.2, Color("5a6068"))
		_block(m.pos + Vector2(0, -0.9), Vector2(2.6, 0.7), 3.0, 0.5, Color("6a7078"))
		_block(m.pos + Vector2(0, -0.9), Vector2(1.7, 0.9), 0.0, 0.5, DARK)
		var ram := _frame(m.pos + Vector2(0, -0.9))
		RoomBuilder.box(ram, Rect2(-0.75, -0.4, 1.5, 0.8), 0.0, 0.5, Color("8a9098"))
		RoomBuilder.box(ram, Rect2(-0.15, -0.15, 0.3, 0.3), 0.5, 1.4, STEEL)
		_things.append(ram)
		_lights.append(_block(m.pos + Vector2(1.0, -0.68), Vector2(0.24, 0.05), 1.2, 0.24, ORANGE, 2.0))
	for m: Dictionary in _arena.marks.dummy:
		_tube(m.pos, 0.35, 0.0, 0.1, DARK)
		_tube(m.pos, 0.05, 0.1, 0.9, STEEL)
		_tube(m.pos, 0.22, 0.8, 0.7, Color("d8b87a"))
		_tube(m.pos, 0.14, 1.55, 0.3, Color("d8b87a"))
		_discs.append(_block(m.pos + Vector2(0, 0.23), Vector2(0.24, 0.04), 1.05, 0.24, BLUE, 2.0))


func _show_plates(delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	for i in 3:
		var off := ColdSite.is_done(main.sim, 0, i)
		var high := 1.2 if off else 0.5 + absf(sin(now * 1.6 + i)) * 1.5
		_things[i].position.y = lerpf(_things[i].position.y, high, 1.0 - exp(-14.0 * delta))
		_light_up(_lights[i], Color("30363f") if off else ORANGE, 0.0 if off else 2.0)
		var taken := ColdSite.is_done(main.sim, 1, i)
		_light_up(_discs[i], Color("30363f") if taken else BLUE, 0.0 if taken else 2.0)
	_backs()


## The weak side of whoever is plated: an orange arc on the floor behind them, brighter when you stand in it.
func _backs() -> void:
	var seen := {}
	var me := main.player()
	for a in main.sim.actors:
		if a.team != 1 or not a.alive or not main.views.has(a.id) or not Laws.plated(a):
			continue
		seen[a.id] = true
		if not _marks.has(a.id):
			var arc := MeshInstance3D.new()
			arc.mesh = _fan(180.0 - float(GameData.errands.coldsite.plates.behind), 0.7, 1.5)
			_glass(arc, ORANGE, 0.55, 1.4)
			add_child(arc)
			_marks[a.id] = arc
		var m: MeshInstance3D = _marks[a.id]
		m.position = main.views[a.id].position + Vector3.UP * 0.07
		m.rotation.y = -(-a.facing).angle()
		m.scale = Vector3.ONE * (1.7 if a.tier == "boss" else 1.0)
		var there := me.pos.distance_to(a.pos) < 4.0 and Laws.behind(a, me.pos)
		(m.material_override as StandardMaterial3D).albedo_color = Color(GREEN if there else ORANGE, 0.6 if there else 0.4)
		_light_up(m, GREEN if there else ORANGE, 0.8 if there else 0.35)
	for id: int in _marks.keys():
		if not seen.has(id):
			_marks[id].queue_free()
			_marks.erase(id)


## A flat piece of a ring, pointing along +X, this many degrees to each side.
static func _fan(half: float, from: float, to: float) -> ArrayMesh:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	t.set_normal(Vector3.UP)
	for i in 12:
		var a := deg_to_rad(lerpf(-half, half, i / 12.0))
		var b := deg_to_rad(lerpf(-half, half, (i + 1) / 12.0))
		var p := Vector3(cos(a), 0, sin(a))
		var q := Vector3(cos(b), 0, sin(b))
		for v: Vector3 in [p * from, p * to, q * to, p * from, q * to, q * from]:
			t.add_vertex(v)
	return t.commit()


# --- The Review --------------------------------------------------------------------------------------------------

func _build_review() -> void:
	_build_hush()
	_build_lights()
	_build_bells()
	for r in _arena.glass:
		_glass(RoomBuilder.box(self, r, 0.9, 0.04, Color.WHITE), Color("2f9fc0"), 0.34, 0.1)
		_glass(RoomBuilder.box(self, r, 0.02, 0.01, Color.WHITE), Color("0f4a66"), 0.6)
	var at: Vector2 = _arena.marks.records[0].pos
	_block(at, Vector2(0.9, 0.6), 0.0, 0.95, Color("6b5038"))
	_box = _frame(at)
	RoomBuilder._glow(RoomBuilder.box(_box, Rect2(-0.28, -0.2, 0.56, 0.4), 1.0, 0.14, Color("f0e0b0")), Color("ffe0a0"), 1.5)


func _show_review(delta: float) -> void:
	_show_hush(delta)
	_show_lights(delta)
	_show_bells()
	_box.visible = not ColdSite.is_done(main.sim, 2, 0)


# --- Every frame ----------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if main.sim.arena != _arena or not main.sim.place.has("meter"):
		return
	call("_show_" + _law, delta)
	_meter.visible = main.hud.visible
	_meter.queue_redraw()


## Heat or air, right under you, where you look anyway.
func _draw_meter() -> void:
	if main.sim.arena != _arena:
		return
	var m := Laws.meter(main.sim, main.player())
	var view: ActorView = main.views.get(main.player_id)
	if m.is_empty() or view == null or (float(m.share) <= 0.01 and _law == "noon"):
		return
	var at := main.camera.unproject_position(view.position) + Vector2(-75, 34)
	var color := Color(str(m.color))
	if m.low and Time.get_ticks_msec() % 400 < 200:
		color = color.lightened(0.5)
	_meter.draw_rect(Rect2(at - Vector2(3, 3), Vector2(156, 18)), Color(0.03, 0.05, 0.07, 0.85))
	_meter.draw_rect(Rect2(at, Vector2(150.0 * clampf(m.share, 0.0, 1.0), 12)), color)
	var font := ThemeDB.fallback_font
	_meter.draw_string_outline(font, at + Vector2(0, 32), m.name, HORIZONTAL_ALIGNMENT_CENTER, 150, 15, 5, Color(0, 0, 0, 0.85))
	_meter.draw_string(font, at + Vector2(0, 32), m.name, HORIZONTAL_ALIGNMENT_CENTER, 150, 15, Color("f4f6f8"))


# --- The map ----------------------------------------------------------------------------------------------------------

## The parts of the floor that matter here, for the map: [where, color].
static func ground(sim: Simulation) -> Array:
	var out := []
	var arena := sim.arena
	match ColdSite.law(sim):
		"army":
			for r in arena.greens:
				out.append([r, Color("4c4a30")])
		"noon":
			for r in arena.greens:
				out.append([r, Color("27345a")])
			for r in arena.glass:
				out.append([r, Color("27345a") if ColdSite.is_done(sim, 0, maxi(0, Laws.shutter_of(arena, r.get_center()))) else Color("6a5a2c")])
			for r in arena.water:
				out.append([r, Color("1c4a4c") if not Site.needed(sim, 1) else Color("4a4436")])
		"shift":
			var halls: Array = Site.rules(arena).halls
			for i in halls.size():
				out.append([Site.area(arena, halls[i]), Color("5c4c22") if sim.place.shine[i] else Color("2c2458")])
		"review":
			out.append([Site.area(arena, Site.rules(arena).halls[0]), Color("5c4c22") if sim.place.shine[0] else Color("2c2458")])
			for r in arena.glass:
				out.append([r, Color("1d5a78")])
		"waterline":
			for r: Rect2 in Laws.deep(arena):
				out.append([r, Color("164866")])
			for i in 3:
				if not ColdSite.is_done(sim, 0, i):
					for r in _rects(arena, i):
						out.append([r, Color("1d5a78")])
	return out


# --- What stands and hangs around ------------------------------------------------------------------------------------------

static func dress(parent: Node3D, arena: Arena) -> void:
	match str(arena.data.look):
		"army":
			for r in arena.greens:  # painted lines to stand on
				RoomBuilder._glow(RoomBuilder.box(parent, r.grow(-0.75) if minf(r.size.x, r.size.y) > 1.6 else r, 0.012, 0.01, Color("b8a040")), Color("ffd23f"), 0.25)
			Scenery._wall_row(parent, arena, 3.1, func(node: Node3D, at: Vector2, along: bool, height: float) -> void:
				var pick := absi(hash(at)) % 4
				if pick == 0:  # a locker for a suit, with its number light
					Ward._on_wall(node, at, along, 1.3, 0.3, 0.0, minf(height, 1.4), Color("3c4234"))
					RoomBuilder._glow(Ward._on_wall(node, at + (Vector2(0, 0.3) if along else Vector2(0.3, 0)), along, 0.5, 0.03, 1.0, 0.1, Color("ffd23f")), Color("ffd23f"), 1.3)
				elif pick == 1:  # hazard stripes
					for i in 5:
						Ward._on_wall(node, at, along, 0.22, 0.03, 0.25, 0.3, Color("c8a020") if i % 2 == 0 else Color("20221c"), -0.5 + i * 0.25))
		"noon":
			Scenery._wall_row(parent, arena, 3.4, func(node: Node3D, at: Vector2, along: bool, height: float) -> void:
				var pick := absi(hash(at)) % 3
				if pick == 0:  # a mirror that sends the light back
					Ward._on_wall(node, at, along, 1.7, 0.08, 0.3, minf(height - 0.2, 0.95), Color("6a5a3a"))
					RoomBuilder._glow(Ward._on_wall(node, at + (Vector2(0, 0.08) if along else Vector2(0.08, 0)), along, 1.5, 0.03, 0.4, 0.75, Color("fff0c0")), Color("ffe8a0"), 0.7)
				elif pick == 1:
					Ward._on_wall(node, at, along, 0.9, 0.02, 0.0, 0.8, Color("4a3a24")))  # scorched
		"shift":
			for i in 2:
				for r: Rect2 in [arena.greens, arena.glass][i]:
					Surface.box(parent, r, 0.0, 0.014, "plate", [Color("80704a"), Color("4c4870")][i], 1.0, 0.2, 0.4)
			Scenery._wall_row(parent, arena, 3.3, func(node: Node3D, at: Vector2, along: bool, height: float) -> void:
				var pick := absi(hash(at)) % 4
				if pick == 0:  # time cards in their slots
					Ward._on_wall(node, at, along, 1.5, 0.12, 0.35, minf(height - 0.4, 0.8), Color("5a4634"))
					for i in 5:
						Ward._on_wall(node, at + (Vector2(0, 0.12) if along else Vector2(0.12, 0)), along, 0.16, 0.03, 0.5 + (i % 2) * 0.3, 0.2, Color("f0e4c0"), -0.56 + i * 0.28)
				elif pick == 1:
					RoomBuilder._glow(Ward._on_wall(node, at, along, 1.8, 0.05, 1.05, 0.08, Color("ffd890")), Color("ffd890"), 0.8))
		"claims":
			Scenery._wall_row(parent, arena, 2.6, func(node: Node3D, at: Vector2, along: bool, height: float) -> void:
				var pick := absi(hash(at)) % 3
				if pick < 2:  # shelves full of what nobody came for
					Ward._on_wall(node, at, along, 2.2, 0.34, 0.0, 0.06, Color("6a5038"))
					for y: float in [0.55, 1.1]:
						if y < height:
							Ward._on_wall(node, at, along, 2.2, 0.34, y, 0.06, Color("6a5038"))
							for i in 5:
								var h := absi(hash(at + Vector2(i, y)))
								Ward._on_wall(node, at + (Vector2(0, 0.05) if along else Vector2(0.05, 0)), along, 0.24, 0.22, y - 0.5, 0.18 + h % 4 * 0.07, [Color("b8483c"), Color("c8a040"), Color("3f6aa8"), Color("6a8a5a"), Color("8a7a6a")][h % 5], -0.86 + i * 0.43)
				else:  # umbrellas
					for i in 5:
						Ward._on_wall(node, at, along, 0.09, 0.12, 0.05, 0.95, [Color("20242c"), Color("a03838"), Color("38508a")][(i + pick) % 3], -0.5 + i * 0.25))
		"quietcar":
			Scenery._wall_row(parent, arena, 2.4, func(node: Node3D, at: Vector2, along: bool, height: float) -> void:
				if height > 0.9:  # a lit window, and the night going past
					Ward._on_wall(node, at, along, 1.5, 0.05, 0.5, minf(height - 0.55, 0.75), Color("2a3040"))
					RoomBuilder._glow(Ward._on_wall(node, at + (Vector2(0, 0.05) if along else Vector2(0.05, 0)), along, 1.3, 0.02, 0.58, minf(height - 0.7, 0.58), Color("ffdf9a")), Color("ffd890"), 0.5 if absi(hash(at)) % 3 else 0.08))
		"pressure":
			Scenery._wall_row(parent, arena, 3.0, func(node: Node3D, at: Vector2, along: bool, height: float) -> void:
				var pick := absi(hash(at)) % 4
				if pick == 0:  # plates that passed, and one that did not
					for i in 3:
						Ward._on_wall(node, at, along, 0.55, 0.07, 0.35, minf(height - 0.4, 0.8), Color("8a8e96").darkened(0.1 * i), -0.65 + i * 0.65)
					RoomBuilder._glow(Ward._on_wall(node, at + (Vector2(0, 0.08) if along else Vector2(0.08, 0)), along, 0.08, 0.02, 0.45, 0.6, ORANGE, 0.65), ORANGE, 1.6)
				elif pick == 1:
					for i in 6:
						Ward._on_wall(node, at, along, 0.22, 0.03, 0.1, 0.2, Color("d8962c") if i % 2 == 0 else Color("20221c"), -0.62 + i * 0.25))
		"review":
			Scenery._wall_row(parent, arena, 3.2, func(node: Node3D, at: Vector2, along: bool, height: float) -> void:
				var pick := absi(hash(at)) % 4
				if pick < 2 and height > 1.0:  # a portrait of someone who used to matter
					Ward._on_wall(node, at, along, 0.9, 0.07, 0.35, minf(height - 0.4, 1.1), Color("c8a040"))
					Ward._on_wall(node, at + (Vector2(0, 0.07) if along else Vector2(0.07, 0)), along, 0.74, 0.02, 0.43, minf(height - 0.56, 0.94), Color("2a2420"))
				elif pick == 2:
					Ward._on_wall(node, at, along, 1.9, 0.28, 0.0, minf(height, 1.0), Color("5a4634"))
					for i in 4:
						Ward._on_wall(node, at + (Vector2(0, 0.28) if along else Vector2(0.28, 0)), along, 0.14, 0.03, 0.45, 0.05, Color("d8b860"), -0.69 + i * 0.46))
		"waterline":
			Scenery._wall_row(parent, arena, 2.8, func(node: Node3D, at: Vector2, along: bool, height: float) -> void:
				var pick := absi(hash(at)) % 4
				Ward._on_wall(node, at, along, 2.8, 0.03, 0.0, 0.42, Color("24504a"))  # weed, up to where the water stood
				if pick == 0:  # a rack that still answers
					Ward._on_wall(node, at, along, 1.1, 0.3, 0.0, minf(height, 1.35), Color("16222a"))
					for i in 6:
						RoomBuilder._glow(Ward._on_wall(node, at + (Vector2(0, 0.3) if along else Vector2(0.3, 0)), along, 0.08, 0.02, 0.4 + (i / 3) * 0.35, 0.08, Color.WHITE, -0.3 + (i % 3) * 0.3), [Color("5dff9a"), Color("4fd0ff"), Color("ff5a4a")][(pick + i) % 3], 1.8)
				elif pick == 1:
					Scenery._pipe(node, at + (Vector2(0, 0.16) if along else Vector2(0.16, 0)), 0.95, 2.6, 0.12, along, Color("5a7a80")))


## Furniture you can look over. False when this place has nothing of its own for it.
static func low(parent: Node3D, r: Rect2, arena: Arena) -> bool:
	var along := r.size.x >= r.size.y
	var n := maxi(1, int(maxf(r.size.x, r.size.y) / 1.0))
	var spot := func(i: int) -> Vector2: return r.position + (Vector2((i + 0.5) * r.size.x / n, r.size.y / 2.0) if along else Vector2(r.size.x / 2.0, (i + 0.5) * r.size.y / n))
	var crate := r in arena.crates
	match str(arena.data.look):
		"army":
			if crate:
				return false
			RoomBuilder.box(parent, r.grow(-0.25), 0.0, 0.7, Color("3a3f34"))
			RoomBuilder.box(parent, r.grow(-0.1), 0.7, 0.08, Color("6a6f58"))
			for i in n:
				var at: Vector2 = spot.call(i)
				match absi(hash(at)) % 4:
					0:  # a chest plate
						RoomBuilder.box(parent, Rect2(at - Vector2(0.3, 0.2), Vector2(0.6, 0.4)), 0.78, 0.34, Color("6d7458"))
						RoomBuilder._glow(RoomBuilder.box(parent, Rect2(at + Vector2(-0.1, 0.18), Vector2(0.2, 0.05)), 0.9, 0.08, Color("ffd23f")), Color("ffd23f"), 1.0)
					1:  # a helmet
						RoomBuilder.box(parent, Rect2(at - Vector2(0.17, 0.17), Vector2(0.34, 0.34)), 0.78, 0.3, Color("565c46"))
						RoomBuilder.box(parent, Rect2(at + Vector2(-0.13, 0.15), Vector2(0.26, 0.04)), 0.9, 0.07, Color("14161a"))
					2:  # an arm, off its shoulder
						RoomBuilder.box(parent, Rect2(at - Vector2(0.38, 0.09), Vector2(0.76, 0.18)), 0.78, 0.16, Color("7a8068"))
		"noon":
			if crate:
				Scenery._wrecks(parent, r)
			else:
				Scenery._big_pipe(parent, r)
		"shift":
			if crate:
				return false
			Scenery._conveyor(parent, r)
		"claims":  # a counter with things on it
			RoomBuilder.box(parent, r.grow(-0.15), 0.0, 0.8, Color("6a5038"))
			RoomBuilder.box(parent, r.grow(-0.05), 0.8, 0.07, Color("9a7c54"))
			for i in n:
				var at: Vector2 = spot.call(i)
				var h := absi(hash(at))
				if h % 3:
					var size := Vector2(0.34 + h % 3 * 0.1, 0.3)
					RoomBuilder.box(parent, Rect2(at - size / 2.0, size), 0.87, 0.16 + h % 4 * 0.09, [Color("b8483c"), Color("c8a040"), Color("3f6aa8"), Color("5a4030")][h % 4])
		"quietcar":  # seats, back to back
			if crate:
				return false
			RoomBuilder.box(parent, r.grow(-0.2), 0.0, 0.45, Color("3a4668"))
			var spine := Rect2(r.position.x + 0.2, r.get_center().y - 0.1, r.size.x - 0.4, 0.2) if along else Rect2(r.get_center().x - 0.1, r.position.y + 0.2, 0.2, r.size.y - 0.4)
			RoomBuilder.box(parent, spine, 0.45, 0.6, Color("4c5c88"))
			RoomBuilder.box(parent, spine.grow(0.03), 1.05, 0.06, Color("c8a860"))
		"pressure":
			if crate:
				return false
			Scenery._conveyor(parent, r)
		"review":  # desks, with everything in its place
			if crate:
				return false
			RoomBuilder.box(parent, r.grow(-0.25), 0.0, 0.75, Color("4a3828"))
			RoomBuilder.box(parent, r.grow(-0.1), 0.75, 0.07, Color("7a5a3a"))
			for i in n:
				var at: Vector2 = spot.call(i)
				if absi(hash(at)) % 2:
					RoomBuilder._glow(RoomBuilder.box(parent, Rect2(at - Vector2(0.24, 0.05), Vector2(0.48, 0.08)), 0.86, 0.34, Color("9adfff")), Color("8fd0ff"), 0.6)
				else:
					RoomBuilder.box(parent, Rect2(at - Vector2(0.16, 0.2), Vector2(0.32, 0.4)), 0.82, 0.05 + absi(hash(at)) % 5 * 0.05, Color("e8e2d0"))
		"waterline":
			if crate:
				return false
			RoomBuilder.box(parent, r.grow(-0.15), 0.0, 0.95, Color("1a2830"))
			RoomBuilder.box(parent, r.grow(-0.05), 0.95, 0.07, Color("3f5a64"))
			for i in n:
				var at: Vector2 = spot.call(i)
				var side := Vector2(0, r.size.y / 2.0 - 0.13) if along else Vector2(r.size.x / 2.0 - 0.13, 0)
				var size := Vector2(0.7, 0.05) if along else Vector2(0.05, 0.7)
				RoomBuilder.box(parent, Rect2(at + side - size / 2.0, size), 0.2, 0.6, Color("0c1418"))
				if absi(hash(at)) % 3:
					var dot := Vector2(0.4, 0.07) if along else Vector2(0.07, 0.4)
					RoomBuilder._glow(RoomBuilder.box(parent, Rect2(at + side - dot / 2.0, dot), 0.55, 0.06, Color("4fd0ff")), [Color("4fd0ff"), Color("5dff9a"), Color("ff5a4a")][absi(hash(at)) % 3], 1.6)
		_:
			return false
	return true
