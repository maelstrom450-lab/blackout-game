class_name AcademyView
extends Node3D
## The Academy: a mock street with plywood dummies, a riot hall with a water cannon over it, a crime scene, kennels, and a
## ward in the basement where three chargers keep the top of the class alive.

const BLUE := Color("5ab8ff")
const AMBER := Color("ffb84a")
const GREEN := Color("5dff9a")
const RED := Color("ff4a3c")

var main: GameMain
var _arena: Arena
var _desk: MeshInstance3D
var _podium: MeshInstance3D
var _bell: MeshInstance3D
var _tank: MeshInstance3D
var _clues: Array[Node3D] = []
var _radio: Node3D
var _radio_light: MeshInstance3D
var _eyes: Array[MeshInstance3D] = []
var _chargers: Array[Dictionary] = []  # {core, light}
var _tag: Node3D
var _lift: MeshInstance3D
var _wet: MeshInstance3D


static func make(for_main: GameMain, parent: Node3D) -> AcademyView:
	var v := AcademyView.new()
	v.main = for_main
	v._arena = for_main.sim.arena
	parent.add_child(v)
	v._build()
	return v


func _light(at: Vector2, color: Color, reach := 4.5) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = Vector3(at.x, 1.5, at.y)
	l.light_color = color
	l.light_energy = 1.4
	l.omni_range = reach
	add_child(l)
	return l


func _lamp(at: Vector2, size: Vector2, bottom: float, height: float, color: Color) -> MeshInstance3D:
	var m := RoomBuilder.box(self, Rect2(at - size / 2.0, size), bottom, height, color)
	RoomBuilder._glow(m, color, 1.6)
	return m


func _build() -> void:
	var marks := _arena.marks
	var d := Detail.new()
	# The desk machine and the podium.
	var at: Vector2 = marks.desk[0].pos
	d.box(Vector3(at.x, 0.55, at.y - 0.5), Vector3(1.1, 1.1, 0.6), Color("4a5664"))
	d.box(Vector3(at.x, 1.35, at.y - 0.6), Vector3(1.0, 0.7, 0.14), Color("28303a"))
	_desk = _lamp(at + Vector2(0, -0.52), Vector2(0.86, 0.03), 1.06, 0.56, AMBER)
	at = marks.podium[0].pos
	d.box(Vector3(at.x, 0.08, at.y - 0.4), Vector3(2.4, 0.16, 1.6), Color("6a5440"))
	d.box(Vector3(at.x, 0.65, at.y - 0.5), Vector3(0.9, 1.1, 0.5), Color("7a5c3c"))
	d.box(Vector3(at.x, 1.24, at.y - 0.45), Vector3(1.1, 0.08, 0.7), Color("9a7850"), 0.0, 0.2)
	for x: float in [-1.0, 1.0]:  # flags
		d.rod(Vector3(at.x + x * 1.05, 1.1, at.y - 0.9), 0.035, 2.2, Color("c8a850"))
		d.box(Vector3(at.x + x * 1.05 + 0.02, 1.75, at.y - 0.86), Vector3(0.5, 0.8, 0.04), Color("2f5a90") if x < 0 else Color("8a2f38"))
	_podium = _lamp(at + Vector2(0, -0.23), Vector2(0.5, 0.03), 0.55, 0.4, RED)
	# The bell at the end of the street.
	at = marks.street[0].pos
	d.rod(Vector3(at.x, 1.0, at.y - 0.5), 0.06, 2.0, Color("56606c"))
	d.box(Vector3(at.x, 2.0, at.y - 0.3), Vector3(0.1, 0.1, 0.6), Color("56606c"))
	d.rod(Vector3(at.x, 1.72, at.y - 0.1), 0.24, 0.36, Color("d8a840"))
	d.rod(Vector3(at.x, 1.53, at.y - 0.1), 0.3, 0.06, Color("f0c860"))
	_bell = _lamp(at + Vector2(0, -0.44), Vector2(0.3, 0.03), 1.0, 0.3, RED)
	_valve(d, marks.valve[0].pos)
	for m: Dictionary in marks.clue:
		_clue(m)
	_smash(marks.radio[0].pos)
	for m: Dictionary in marks.cage:  # the door of each cage, and what looks out of it
		at = m.pos
		d.box(Vector3(at.x, 0.45, at.y), Vector3(0.35, 0.9, 0.3), Color("5a626c"))
		d.rod(Vector3(at.x, 1.05, at.y), 0.05, 0.5, Color("e04a3a"))
		d.rod(Vector3(at.x - 1.5, 0.05, at.y + 1.0), 0.04, 3.0, Color("2a2f36"), "x")
		at += Vector2(-4.4, 5.0)
		var both := Node3D.new()
		add_child(both)
		for x: float in [-0.13, 0.13]:
			_eyes.append(RoomBuilder.box(both, Rect2(at.x + x - 0.05, at.y, 0.1, 0.04), 0.42, 0.08, RED))
			RoomBuilder._glow(_eyes[-1], RED, 5.0)
	for m: Dictionary in marks.charger:
		_charger(d, m.pos)
	# The crate of prototypes, and the lift home.
	at = marks.tag[0].pos
	d.box(Vector3(at.x, 0.4, at.y - 0.4), Vector3(1.6, 0.8, 0.9), Color("5a6a58"))
	d.box(Vector3(at.x, 0.83, at.y - 0.4), Vector3(1.7, 0.06, 1.0), Color("7a8a74"))
	_tag = Node3D.new()
	_tag.position = Vector3(at.x, 1.25, at.y - 0.4)
	add_child(_tag)
	for i in 2:
		var plate := RoomBuilder.box(_tag, Rect2(-0.13 + i * 0.09, -0.02 + i * 0.05, 0.22, 0.03), -0.2 - i * 0.06, 0.36, Color("dfe8f0"))
		RoomBuilder._glow(plate, Color("bfe0ff"), 0.6)
		RoomBuilder._glow(RoomBuilder.box(_tag, Rect2(-0.1 + i * 0.09, 0.0 + i * 0.05, 0.16, 0.03), -0.06 - i * 0.06, 0.04, RED), RED, 2.0)
	_light(at, Color("cfe8ff"), 4.0)
	at = marks.lift[0].pos
	for x: float in [-1.0, 1.0]:
		d.box(Vector3(at.x + x, 1.0, at.y + 0.9), Vector3(0.2, 2.0, 0.2), Color("7a848e"))
	d.box(Vector3(at.x, 0.04, at.y), Vector3(2.0, 0.08, 1.8), Color("6a747e"))
	_lift = _lamp(at + Vector2(0, 0.9), Vector2(1.8, 0.1), 1.95, 0.14, RED)
	# Water on the floor of the hall after the cannon.
	var hall := Academy.ground(main.sim, "hall")
	_wet = Surface.box(self, hall.grow(-0.3), 0.0, 0.02, "water", Color("3a78a0"), 1.2, 0.0, 0.0)
	_wet.visible = false
	d.build(self, true)
	_dummies()


## The harmless ones look the same as the others. Except that they never breathe.
func _dummies() -> void:
	for m: Dictionary in _arena.marks.dummy + _arena.marks.fake:
		_stand(m.pos)
	var wood: Array = main.sim.place.get("plywood", [])
	for i in wood.size():
		var a := SimActor.new()
		a.id = i
		a.look = "target dummy"
		a.tier = "grunt"
		var f := Figure.new(Wardrobe.of(a, Color("c8a070"), "academy dummy %d" % (i % 4)))
		f.position = GameMain.to_world(wood[i])
		f.rotation.y = PI
		add_child(f)


func _stand(at: Vector2) -> void:
	RoomBuilder.box(self, Rect2(at - Vector2(0.35, 0.35), Vector2(0.7, 0.7)), 0.0, 0.05, Color("5a4634"))


## A nozzle on a tripod, aimed over the railing, with its tank.
func _valve(d: Detail, at: Vector2) -> void:
	d.rod(Vector3(at.x + 1.3, 0.7, at.y), 0.5, 1.4, Color("35506a"))
	for y: float in [0.2, 1.2]:
		d.rod(Vector3(at.x + 1.3, y, at.y), 0.54, 0.1, Color("7f93a6"))
	d.rod(Vector3(at.x, 0.5, at.y + 0.5), 0.12, 1.0, Color("7f93a6"))
	d.rod(Vector3(at.x, 1.1, at.y + 0.9), 0.14, 1.3, Color("d8483c"), "z")
	d.rod(Vector3(at.x, 1.1, at.y + 1.55), 0.19, 0.2, Color("e8c040"), "z")
	d.rod(Vector3(at.x + 0.65, 0.35, at.y + 0.3), 0.07, 1.2, Color("2a3038"), "x")
	_tank = _lamp(at + Vector2(1.3, 0.5), Vector2(0.16, 0.06), 0.3, 0.8, BLUE)


## A numbered yellow marker, as the police use them.
func _clue(m: Dictionary) -> void:
	var node := Node3D.new()
	node.position = GameMain.to_world(m.pos)
	add_child(node)
	var tent := RoomBuilder.box(node, Rect2(-0.2, -0.05, 0.4, 0.1), 0.0, 0.5, Color("ffd030"))
	RoomBuilder._glow(tent, Color("ffd030"), 0.9)
	var number := Label3D.new()
	number.text = str(int(m.index) + 1)
	number.font_size = 96
	number.pixel_size = 0.004
	number.modulate = Color("15181c")
	number.outline_size = 0
	number.position = Vector3(0, 0.27, 0.06)
	node.add_child(number)
	for i in 14:  # tape around it, on the floor
		var way := Vector2.RIGHT.rotated(i * TAU / 14.0) * 1.05
		var piece := RoomBuilder.box(node, Rect2(way - Vector2(0.2, 0.03), Vector2(0.4, 0.06)), 0.01, 0.015, Color("ffd030") if i % 2 else Color("15181c"))
		piece.rotation.y = -(i * TAU / 14.0 + PI / 2.0)
	_clues.append(node)


func _smash(at: Vector2) -> void:
	_radio = Node3D.new()
	_radio.position = GameMain.to_world(at) + Vector3(0, 0, -0.7)
	add_child(_radio)
	RoomBuilder.box(_radio, Rect2(-0.9, -0.4, 1.8, 0.8), 0.0, 0.8, Color("4a5240"))
	RoomBuilder.box(_radio, Rect2(-0.7, -0.35, 1.4, 0.6), 0.8, 0.6, Color("38402f"))
	_radio_light = RoomBuilder.box(_radio, Rect2(-0.5, 0.25, 0.5, 0.04), 1.05, 0.2, AMBER)
	RoomBuilder._glow(_radio_light, AMBER, 2.0)
	for x: float in [0.2, 0.45]:
		RoomBuilder.box(_radio, Rect2(x, 0.25, 0.14, 0.05), 1.05, 0.14, Color("d8d8c8"))
	RoomBuilder.box(_radio, Rect2(0.55, -0.2, 0.05, 0.05), 1.4, 1.6, Color("aab4bc"))


func _charger(d: Detail, at: Vector2) -> void:
	d.rod(Vector3(at.x, 0.1, at.y - 0.6), 0.75, 0.2, Color("dfe6e8"))
	d.rod(Vector3(at.x, 1.95, at.y - 0.6), 0.6, 0.25, Color("dfe6e8"))
	for i in 4:
		var way := Vector2(0.5, 0).rotated(PI / 4.0 + i * PI / 2.0)
		d.rod(Vector3(at.x + way.x, 1.0, at.y - 0.6 + way.y), 0.05, 1.7, Color("9aa8b0"))
	var tube := CylinderMesh.new()
	tube.top_radius = 0.32
	tube.bottom_radius = 0.32
	tube.height = 1.6
	var core := Scenery._mesh(self, tube, Vector3(at.x, 1.0, at.y - 0.6), GREEN.darkened(0.5))
	RoomBuilder._glow(core, GREEN, 2.0)
	_chargers.append({"core": core, "light": _light(at, GREEN, 6.0)})


func _process(delta: float) -> void:
	var sim := main.sim
	if sim.arena != _arena or not sim.place.has("chargers"):
		return
	var now := Time.get_ticks_msec() / 1000.0
	var beat := 1.2 + 0.8 * sin(now * 4.0)
	var p := main.player()
	var ready := Academy.count(p) >= int(Academy.rules().needed)
	SiteView._shine(_desk, GREEN if Academy.enrolled(sim) else AMBER, 1.2 if Academy.enrolled(sim) else beat)
	SiteView._shine(_podium, GREEN if Gates.is_open(_arena, "2") else BLUE if ready else RED, beat if ready else 0.8)
	SiteView._shine(_bell, GREEN if Academy.has(p, 0) else RED, 1.6)
	SiteView._shine(_tank, BLUE, beat if sim.tick >= int(sim.place.cannon) else 0.1)
	_wet.visible = sim.tick < int(sim.place.soaked)
	for i in _clues.size():
		_clues[i].scale = Vector3.ONE * (1.0 if i in sim.place.case.found else 1.25 + 0.1 * sin(now * 3.0))
		SiteView._shine(_clues[i].get_child(0), Color("ffd030"), 0.1 if i in sim.place.case.found else beat)
	var on := Academy.radio_on(sim)
	_radio.rotation.z = 0.0 if on else 0.22
	SiteView._shine(_radio_light, AMBER, beat if on else 0.0)
	for i in _eyes.size():
		_eyes[i].visible = sim.place.cages[int(i / 2.0)] and fmod(now + i / 2 * 1.3, 3.1) > 0.15
	for i in _chargers.size():
		var runs: bool = sim.place.chargers[i]
		SiteView._shine(_chargers[i].core, GREEN, 1.6 + beat if runs else 0.0)
		_chargers[i].light.visible = runs
	var done := Gates.guard(sim) == null
	_tag.visible = not Academy.has_tag(p)
	_tag.rotation.y += delta * 1.2
	SiteView._shine(_lift, GREEN if done else RED, 1.8)


func show_event(e: Dictionary) -> void:
	match str(e.type):
		"cannon":
			var hall := Academy.ground(main.sim, "hall")
			for i in 26:
				var at := hall.position + Vector2(hall.size.x * (i + 0.5) / 26.0, hall.size.y * (0.5 + 0.38 * sin(i * 0.9)))
				var drop := func() -> void:
					Effects._pop(self, GameMain.to_world(at) + Vector3.UP * 0.5, 1.7, Color("9fdcff"), 0.5)
				create_tween().tween_callback(drop).set_delay(i * 0.035)
			main._shake = maxf(main._shake, 0.6)
		"sip":
			var boss: ActorView = main.views.get(e.actor)
			if boss:
				Effects.arc(self, boss.position + Vector3.UP * 0.2, Vector2.RIGHT, 2.4, 360.0, GREEN)


# --- Furniture ------------------------------------------------------------------

static func _tile(arena: Arena, r: Rect2) -> Vector2:
	return (r.get_center() + Vector2(arena.half, arena.half)) / Arena.CELL


static func low(parent: Node3D, r: Rect2, arena: Arena, color: Color) -> void:
	var t := _tile(arena, r)
	if r in arena.crates:
		if t.x > 43.0 and t.y > 24.0 and t.y < 30.0:
			HeistView._cages(parent, r)
		elif t.y < 34.0 or t.x < 16.0:
			Scenery._wrecks(parent, r)
		else:
			Scenery._crates(parent, r, color)
	elif t.y > 45.0 and t.x < 92.0:
		if t.x > 76.0:
			_shelf(parent, r)
		else:
			_bed(parent, r, true)
	elif Rect2(23, 3, 24, 12).has_point(t):
		_barrier(parent, r)
	elif Rect2(107, 18, 18, 15).has_point(t):
		_bed(parent, r, false)
	elif Rect2(50, 3, 12, 12).has_point(t):
		_canteen(parent, r)
	elif Rect2(23, 18, 16, 15).has_point(t):
		_planter(parent, r)
	elif Rect2(43, 17, 18, 5).has_point(t):
		DenView._lockers(parent, r)
	elif Rect2(2, 3, 19, 30).has_point(t) or Rect2(66, 18, 18, 15).has_point(t):
		_furniture(parent, r)
	else:
		SiteView.desks(parent, r)


## Crowd barriers with a row of riot shields leaning on them.
static func _barrier(parent: Node3D, r: Rect2) -> void:
	var d := Detail.new()
	var c := r.get_center()
	var along := r.size.x > r.size.y
	var long := maxf(r.size.x, r.size.y)
	d.box(Vector3(c.x, 0.3, c.y), Vector3(long, 0.6, 0.9) if along else Vector3(0.9, 0.6, long), Color("8a8f94"))
	d.box(Vector3(c.x, 0.75, c.y), Vector3(long, 0.3, 0.45) if along else Vector3(0.45, 0.3, long), Color("a4a9ae"))
	for i in int(long / 1.0):
		var k := -long / 2.0 + 0.5 + i
		var at := Vector3(c.x + k, 0.55, c.y + 0.62) if along else Vector3(c.x + 0.62, 0.55, c.y + k)
		var size := Vector3(0.74, 1.05, 0.06) if along else Vector3(0.06, 1.05, 0.74)
		d.box(Vector3(at.x, 0.92, at.z) if i % 4 == 9 else at, size, Color("2c4f7c") if i % 2 else Color("3a6496"))
		d.lit(at + (Vector3(0, 0.22, 0.04) if along else Vector3(0.04, 0.22, 0)), Vector3(0.5, 0.12, 0.02) if along else Vector3(0.02, 0.12, 0.5), Color("cfe4ff"), 0.7)
	d.build(parent, true)


## Bunks for recruits, or hospital beds with a drip.
static func _bed(parent: Node3D, r: Rect2, hospital: bool) -> void:
	var d := Detail.new()
	var c := r.get_center()
	var along := r.size.x > r.size.y
	var long := maxf(r.size.x, r.size.y) - 0.2
	var turn := 0.0 if along else PI / 2.0
	d.box(Vector3(c.x, 0.32, c.y), Vector3(long, 0.14, 1.3), Color("9aa6ae") if hospital else Color("5a6048"), turn)
	d.box(Vector3(c.x, 0.48, c.y), Vector3(long - 0.1, 0.2, 1.2), Color("eef4f4") if hospital else Color("8a927a"), turn)
	var head := Vector3(-long / 2.0 + 0.4, 0, 0).rotated(Vector3.UP, turn)
	d.box(Vector3(c.x, 0.64, c.y) + head, Vector3(0.5, 0.14, 0.9), Color.WHITE if hospital else Color("d8d8c8"), turn)
	d.box(Vector3(c.x, 0.6, c.y) - head * 0.4, Vector3(long * 0.55, 0.06, 1.24), Color("58a8a0") if hospital else Color("4a5a3a"), turn)
	for end: float in [-1.0, 1.0]:
		var foot := Vector3(end * long / 2.0, 0.45, 0).rotated(Vector3.UP, turn)
		d.box(Vector3(c.x, 0, c.y) + foot, Vector3(0.07, 0.9, 1.3), Color("c4ced4") if hospital else Color("3c4238"), turn)
	if hospital:
		var by := Vector3(-long / 2.0 + 0.3, 0, 0.75).rotated(Vector3.UP, turn)
		d.rod(Vector3(c.x, 0.9, c.y) + by, 0.025, 1.8, Color("c8d2d8"))
		d.lit(Vector3(c.x, 1.65, c.y) + by, Vector3(0.18, 0.28, 0.08), Color("8fffc0"), 0.9)
	d.build(parent, true)


static func _canteen(parent: Node3D, r: Rect2) -> void:
	var d := Detail.new()
	var c := r.get_center()
	d.box(Vector3(c.x, 0.72, c.y), Vector3(r.size.x - 0.2, 0.08, 0.9), Color("c8bfa8"))
	for x: float in [-r.size.x / 2.0 + 0.6, r.size.x / 2.0 - 0.6]:
		d.box(Vector3(c.x + x, 0.36, c.y), Vector3(0.1, 0.72, 0.7), Color("56606a"))
	for z: float in [-0.78, 0.78]:
		d.box(Vector3(c.x, 0.4, c.y + z), Vector3(r.size.x - 0.4, 0.07, 0.35), Color("8a7a5a"))
	for i in int(r.size.x / 1.1):
		var pick := absi(hash(r.position + Vector2(i, 9)))
		if pick % 3:
			var at := Vector3(r.position.x + 0.7 + i * 1.1, 0.78, c.y - 0.15 + pick % 3 * 0.14)
			d.box(at, Vector3(0.5, 0.03, 0.34), Color("4a8a9a"))
			d.box(at + Vector3(-0.08, 0.05, 0), Vector3(0.16, 0.07, 0.16), Color("d88a3a") if pick % 2 else Color("b8c860"))
			d.rod(at + Vector3(0.17, 0.07, 0.05), 0.05, 0.13, Color("e8ecf0"))
	d.build(parent, true)


static func _planter(parent: Node3D, r: Rect2) -> void:
	Surface.box(parent, r.grow(-0.2), 0.0, 0.7, "concrete", Color("8d949a"), 0.7)
	var d := Detail.new()
	d.box(Vector3(r.get_center().x, 0.72, r.get_center().y), Vector3(r.size.x - 0.8, 0.06, r.size.y - 0.8), Color("3c3026"))
	for i in int(r.get_area() * 1.6):  # nobody waters them any more
		var pick := absi(hash(r.position + Vector2(i, 1)))
		var at := r.position + Vector2(0.5 + (pick % 100) * 0.01 * (r.size.x - 1.0), 0.5 + (pick / 100 % 100) * 0.01 * (r.size.y - 1.0))
		d.box(Vector3(at.x, 0.92, at.y), Vector3(0.05, 0.3 + pick % 4 * 0.09, 0.16), [Color("6a7a3a"), Color("8a8440"), Color("4f6a3a")][pick % 3], pick % 30 * 0.2, 0.3)
	d.build(parent, false)


## Household things for a street and a flat that nobody ever lived in: a price tag still hangs on some of them.
static func _furniture(parent: Node3D, r: Rect2) -> void:
	var pick := absi(hash(r.position))
	if pick % 2:
		SiteView.sofa(parent, r)
		return
	Surface.box(parent, r.grow(-0.2), 0.0, 0.75, "planks", Color("8a6a48"), 0.7)
	RoomBuilder.box(parent, r.grow(-0.1), 0.75, 0.07, Color("b08a5c"))
	var c := r.get_center()
	RoomBuilder._glow(RoomBuilder.box(parent, Rect2(c.x - 0.15, r.end.y - 0.18, 0.3, 0.03), 0.45, 0.2, Color("ffe060")), Color("ffe060"), 0.5)


static func _shelf(parent: Node3D, r: Rect2) -> void:
	var d := Detail.new()
	var c := r.get_center()
	for y: float in [0.1, 0.55, 1.0]:
		d.box(Vector3(c.x, y, c.y), Vector3(r.size.x - 0.3, 0.05, r.size.y - 0.2), Color("a8b2b8"))
		for i in int(r.size.y / 0.6):
			var pick := absi(hash(r.position + Vector2(i, y * 10.0)))
			if pick % 4:
				d.box(Vector3(c.x - 0.2 + pick % 5 * 0.1, y + 0.16, r.position.y + 0.4 + i * 0.6), Vector3(0.6, 0.26, 0.42), [Color("e4ecee"), Color("d85a4a"), Color("6a9ab0")][pick % 3])
	d.build(parent, true)


static func dress(parent: Node3D, arena: Arena) -> void:
	for s: Dictionary in arena.data.signs:
		Ward._neon(parent, arena, s)
	# The riot hall has lanes painted on its floor, the parade ground has lines to stand on, the ward is tiled white.
	var hall := Site.area(arena, Academy.rules().hall)
	Surface.box(parent, hall, 0.0, 0.012, "tiles", Color("5c6f86"), 1.4, 0.2, 0.4)
	var d := Detail.new()
	for x in 7:
		d.box(Vector3(hall.position.x + 4.0 + x * 7.0, 0.016, hall.get_center().y), Vector3(0.14, 0.01, hall.size.y - 3.0), Color("e8c040"))
	var yard := Site.area(arena, [2, 34, 60, 8])
	for x in 17:
		for z: float in [4.0, 8.0, 12.0]:
			d.box(Vector3(yard.position.x + 6.0 + x * 6.8, 0.014, yard.position.y + z), Vector3(1.4, 0.01, 0.12), Color("d8dce0"))
			d.box(Vector3(yard.position.x + 6.0 + x * 6.8, 0.014, yard.position.y + z), Vector3(0.12, 0.01, 1.4), Color("d8dce0"))
	var road := Site.area(arena, [9, 3, 5, 30])
	Surface.box(parent, road, 0.0, 0.012, "asphalt", Color("42464e"), 1.0, 0.4, 0.6)
	for i in 13:
		d.box(Vector3(road.get_center().x, 0.016, road.position.y + 2.0 + i * 4.6), Vector3(0.2, 0.01, 2.2), Color("e8e4d0"))
	d.build(parent, false)
	for area: Array in [[52, 56, 20, 16], [56, 46, 12, 7], [36, 58, 12, 10], [23, 58, 10, 10]]:
		Surface.box(parent, Site.area(arena, area), 0.0, 0.012, "tiles", Color("a8bcc0"), 0.8, 0.3, 0.35)
	for area: Array in [[107, 18, 18, 15], [87, 36, 16, 6], [66, 3, 18, 12]]:
		Surface.box(parent, Site.area(arena, area), 0.0, 0.012, "planks", Color("8a7458"), 0.8, 0.1, 0.4)
	Scenery._wall_row(parent, arena, 2.0, func(node: Node3D, at: Vector2, along: bool, _height: float) -> void:
		_wall(node, at, along, (at + Vector2(arena.half, arena.half)) / Arena.CELL))


static func _wall(parent: Node3D, at: Vector2, along: bool, tile: Vector2) -> void:
	var pick := absi(hash(at))
	if tile.x < 21.0 and tile.y < 33.0:  # plywood fronts with painted windows
		Ward._on_wall(parent, at, along, 1.96, 0.06, 0.0, 1.45, [Color("b08a5c"), Color("a87c4c"), Color("bc9868")][pick % 3])
		if pick % 3:
			Ward._on_wall(parent, at + (Vector2(0, 0.06) if along else Vector2(0.06, 0)), along, 0.9, 0.02, 0.55, 0.6, Color("4a6a88") if pick % 2 else Color("e8dcc0"))
	elif tile.y > 45.0 and tile.x > 92.0:  # bars in front of the cells
		for i in 6:
			Ward._on_wall(parent, at + (Vector2(0, 0.1) if along else Vector2(0.1, 0)), along, 0.06, 0.06, 0.0, 1.45, Color("9aa4ae"), -0.85 + i * 0.34)
	else:  # a blue stripe runs through the whole building
		Ward._on_wall(parent, at, along, 2.0, 0.03, 0.82, 0.16, Color("3a6aa8"))
		Ward._on_wall(parent, at, along, 2.0, 0.04, 0.0, 0.14, Color("39424c"))
