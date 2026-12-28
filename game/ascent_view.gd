class_name AscentView
extends Node3D
## The light in the Gatekeeper's room. Dark while he lives, a faint ring once he is dead, and a pillar for whoever asked for it.

const PALE := Color("cfe9ff")

var main: GameMain
var _pillar: MeshInstance3D
var _shine: StandardMaterial3D
var _ring: StandardMaterial3D
var _lamp := OmniLight3D.new()
var _strength := 0.0


static func make(for_main: GameMain, world: Node3D) -> void:
	if for_main.sim.arena.no_magic.has_area():
		var v := AscentView.new()
		v.main = for_main
		v.position = GameMain.to_world(for_main.sim.arena.light)
		world.add_child(v)


func _ready() -> void:
	_ring = _tube(1.0, 0.06, 0.03)
	_shine = _tube(0.85, 7.0, 3.5)
	_shine.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shine.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_shine.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shine.cull_mode = BaseMaterial3D.CULL_DISABLED
	_pillar = get_child(1)
	_lamp.position.y = 2.2
	_lamp.omni_range = 9.0
	_lamp.light_color = PALE
	_lamp.light_specular = 0.1
	add_child(_lamp)


func _tube(radius: float, high: float, at: float) -> StandardMaterial3D:
	var m := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = high
	m.mesh = mesh
	m.position.y = at
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("2c3040")
	mat.emission_enabled = true
	mat.emission = PALE
	m.material_override = mat
	add_child(m)
	return mat


func _process(delta: float) -> void:
	var goal := 0.0
	if Locker.won(main.sim):
		goal = 1.0 if main.player().said_yes else 0.25
	_strength = move_toward(_strength, goal, delta * 0.7)
	var beat := _strength * (0.9 + 0.1 * sin(Time.get_ticks_msec() / 400.0))
	_ring.emission_energy_multiplier = beat * 2.0
	_pillar.visible = _strength > 0.02
	_shine.albedo_color = Color(PALE, beat * 0.4)
	_shine.emission_enabled = false
	_lamp.light_energy = beat * 3.0


## A tall old screen on a stand.
static func terminal(parent: Node3D, at: Vector2) -> void:
	RoomBuilder.box(parent, Rect2(at - Vector2(0.55, 0.35), Vector2(1.1, 0.6)), 0.0, 1.0, Color("30343f"))
	RoomBuilder.box(parent, Rect2(at - Vector2(0.6, 0.3), Vector2(1.2, 0.35)), 1.0, 0.95, Color("23262f"))
	RoomBuilder._glow(RoomBuilder.box(parent, Rect2(at + Vector2(-0.48, 0.05), Vector2(0.96, 0.04)), 1.1, 0.72, Color("2b5a66")), Color("9fe8ff"), 1.1)