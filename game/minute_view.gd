class_name MinuteView
extends Node3D
## Cold Site 13: six shrines with a figure of each class on them, a stopped clock you can walk into, and people who stopped mid-step.

const PALE := Color("ffe2a8")

var main: GameMain
var _arena: Arena
var _shrines: Dictionary = {}  # class to {figure, ring, lamp}
var _hands := Node3D.new()
var _small := Node3D.new()
var _face: MeshInstance3D
var _gate: MeshInstance3D


static func make(for_main: GameMain, world: Node3D) -> void:
	var v := MinuteView.new()
	v.main = for_main
	v._arena = for_main.sim.arena
	world.add_child(v)
	for id: String in GameData.paths:
		v._shrine(id)
	v._empty(v._arena.marks.empty[0].pos)
	v._clock(v._arena.marks.clock[0].pos)


func _lamp(at: Vector2, color: Color, high: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = Vector3(at.x, high, at.y)
	l.light_color = color
	l.omni_range = reach
	l.light_energy = 1.6
	l.light_specular = 0.1
	add_child(l)
	return l


func _round(at: Vector2, radius: float, bottom: float, height: float, color: Color, glow := 0.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	var m := Scenery._mesh(self, mesh, Vector3(at.x, bottom + height / 2.0, at.y), color)
	if glow > 0.0:
		RoomBuilder._glow(m, color, glow)
	return m


func _shrine(id: String) -> void:
	var def: Dictionary = GameData.paths[id]
	var at: Vector2 = _arena.marks[id][0].pos
	var color := Color(str(def.color))
	_round(at, 1.35, 0.0, 0.14, Color("4a4f66"))
	var ring := _round(at, 1.15, 0.14, 0.03, color, 1.4)
	_round(at, 0.95, 0.14, 0.36, Color("6a708c"))
	for side: float in [-1.0, 1.0]:  # two pillars with a lit edge
		var x := at + Vector2(side * 1.55, -0.6)
		RoomBuilder.box(self, Rect2(x - Vector2(0.2, 0.2), Vector2(0.4, 0.4)), 0.0, 2.9, Color("5a607c"))
		RoomBuilder._glow(RoomBuilder.box(self, Rect2(x + Vector2(-0.05, 0.2), Vector2(0.1, 0.03)), 0.3, 2.4, color), color, 2.0)
	var one := ActorFactory.typical(def.origin, 14, id)
	if id == "blademaster":
		one.worn.off = Item.make("blade", 3)
	var figure := Figure.new(Wardrobe.of(one, ActorView.COLORS[def.origin], "shrine " + id))
	figure.position = Vector3(at.x, 0.5, at.y)
	figure.rotation.y = PI / 4.0
	add_child(figure)
	RoomBuilder._sign(self, at + Vector2(0, -0.6), def.name, color, 3.4).font_size = 40
	_shrines[id] = {"ring": ring, "lamp": _lamp(at + Vector2(0, 0.9), color, 2.4, 6.0), "figure": figure}


## One more place to stand, and nobody on it.
func _empty(at: Vector2) -> void:
	_round(at, 1.35, 0.0, 0.14, Color("4a4f66"))
	_round(at, 0.95, 0.14, 0.36, Color("8a8478"))
	_round(at, 0.6, 0.5, 0.02, Color("2c2c34"))
	_lamp(at, Color("e8dcc0"), 2.6, 5.0)
	RoomBuilder._sign(self, at, "No name on it", Color("e8dcc0"), 2.6).font_size = 32


func _clock(at: Vector2) -> void:
	_round(at, 3.1, 0.0, 0.05, Color("5a5648"))
	_face = _round(at, 2.8, 0.05, 0.02, Color("fff4d8"), 0.35)
	for i in 12:
		var out := Vector2(0, -2.45).rotated(i * TAU / 12.0)
		_round(at + out, 0.16 if i % 3 == 0 else 0.09, 0.07, 0.02, Color("2a2620"))
	for pair: Array in [[_hands, 2.2, 0.14], [_small, 1.4, 0.2]]:
		pair[0].position = Vector3(at.x, 0.1, at.y)
		RoomBuilder.box(pair[0], Rect2(-pair[2] / 2.0, -pair[1], pair[2], pair[1] + 0.3), 0.0, 0.03, Color("1c1c20"))
		add_child(pair[0])
	_hands.rotation.y = TAU / 60.0  # one minute to
	_small.rotation.y = TAU / 720.0
	_gate = _round(at, 0.9, 0.07, 4.2, PALE)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(PALE, 0.22)
	_gate.material_override = mat
	_gate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lamp(at, PALE, 3.0, 11.0)


func _process(delta: float) -> void:
	if main.sim.arena != _arena:
		return
	var me := main.player()
	var mine := Minute.own(me)
	var now := Time.get_ticks_msec() / 1000.0
	for id: String in _shrines:
		var lit := id in mine or me.arch == id
		var ready := id in mine and Paths.lacking(me, id) == ""
		_shrines[id].lamp.light_energy = (2.4 + 0.8 * sin(now * 3.0) if ready else 1.8) if lit else 0.5
		((_shrines[id].ring as MeshInstance3D).material_override as StandardMaterial3D).emission_energy_multiplier = (3.0 + sin(now * 3.0) if ready else 1.6) if lit else 0.15
	var runs := not Paths.unpromoted(me)
	_gate.visible = runs
	((_face as MeshInstance3D).material_override as StandardMaterial3D).emission_energy_multiplier = 1.1 if runs else 0.35
	if runs:
		_hands.rotation.y -= delta * 1.2
		_small.rotation.y -= delta * 0.1


## Someone on the way to somewhere, who stopped with one foot in the air. There are two to a crowd at most.
static func person(parent: Node3D, r: Rect2) -> void:
	var at := r.get_center()
	var n := absi(hash(at))
	var who: String = ["bea", "june", "doss", "ott", "tam", "nell"][n % 6]
	var figure := Figure.new(Wardrobe.townsperson(who, [Color("7a86a8"), Color("a87a6a"), Color("6a9a88"), Color("9a8a5a")][n % 4]))
	figure.position = Vector3(at.x, 0.0, at.y)
	figure.rotation.y = n % 628 / 100.0
	parent.add_child(figure)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.7
	disc.bottom_radius = 0.7
	disc.height = 0.02
	var m := Scenery._mesh(parent, disc, Vector3(at.x, 0.02, at.y), Color("9fb4ff"))
	RoomBuilder._glow(m, Color("9fb4ff"), 0.35)
