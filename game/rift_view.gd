class_name RiftView
extends Node3D
## The way into the Cold Sites: a tear in time on the market square, with a broken clock of black stone around it.
## Asleep it is grey and slow. Once your next site is open to you, it wakes.

const VIOLET := Color("9a6cff")
const PALE := Color("9fe8ff")
const HALF := Vector2(1.75, 2.45)  # of the tear
const HOURS := 12

var main: GameMain
var _way: Dictionary
var _tear: ShaderMaterial
var _light: OmniLight3D
var _hours: Array[MeshInstance3D] = []
var _hand: Node3D
var _ring: StandardMaterial3D
var _motes: GPUParticles3D
var _awake := 0.0
var _wait := 0.0
var _open := false


static func make(for_main: GameMain, world: Node3D) -> void:
	for e in for_main.sim.arena.exits:
		if e.has("next"):
			var v := RiftView.new()
			v.main = for_main
			v._way = e
			v.position = GameMain.to_world(e.pos)
			world.add_child(v)


func _ready() -> void:
	# A round floor of dark stone with a ring of light let into it.
	_disc(3.1, 0.05, Color("20222e"), 0.0)
	_ring = _disc(2.75, 0.07, VIOLET, 1.6)
	_disc(2.62, 0.09, Color("191a24"), 0.0)
	var face := Node3D.new()  # stands upright, turned to the camera
	face.position.y = 3.0
	face.rotation_degrees.y = 45.0
	add_child(face)
	var tear := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = HALF * 2.0
	tear.mesh = quad
	tear.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tear = ShaderMaterial.new()
	_tear.shader = preload("res://game/rift.gdshader")
	tear.material_override = _tear
	face.add_child(tear)
	for i in HOURS:
		var angle := TAU * i / HOURS
		var stone := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.34, 0.95 if i % 3 == 0 else 0.6, 0.3)
		stone.mesh = box
		stone.position = Vector3(sin(angle) * (HALF.x + 0.42), cos(angle) * (HALF.y + 0.42), 0.0)
		stone.rotation.z = -angle
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("2a2c3a")
		mat.roughness = 0.5
		mat.emission_enabled = true
		mat.emission = VIOLET
		mat.emission_energy_multiplier = 0.0
		stone.material_override = mat
		stone.set_meta("home", stone.position)
		face.add_child(stone)
		_hours.append(stone)
	_hand = Node3D.new()
	_hand.position.z = 0.12
	face.add_child(_hand)
	var blade := MeshInstance3D.new()
	var thin := BoxMesh.new()
	thin.size = Vector3(0.07, HALF.y * 0.72, 0.03)
	blade.mesh = thin
	blade.position.y = HALF.y * 0.34
	blade.material_override = _shine(Color.WHITE)
	blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hand.add_child(blade)
	_light = OmniLight3D.new()
	_light.position = Vector3(1.2, 2.6, 1.2)
	_light.light_color = VIOLET.lightened(0.15)
	_light.omni_range = 13.0
	add_child(_light)
	_motes = GPUParticles3D.new()
	_motes.amount = 40
	_motes.lifetime = 3.0
	_motes.position.y = 3.0
	_motes.visibility_aabb = AABB(Vector3(-5, -4, -5), Vector3(10, 9, 10))
	var drift := ParticleProcessMaterial.new()
	drift.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	drift.emission_sphere_radius = 3.6
	drift.gravity = Vector3.ZERO
	drift.radial_accel_min = -1.1  # everything near it falls in
	drift.radial_accel_max = -0.6
	drift.tangential_accel_min = 0.4
	drift.tangential_accel_max = 0.8
	drift.scale_min = 0.5
	_motes.process_material = drift
	var speck := BoxMesh.new()
	speck.size = Vector3.ONE * 0.07
	speck.material = _shine(PALE)
	_motes.draw_pass_1 = speck
	add_child(_motes)
	RoomBuilder._sign(self, Vector2.ZERO, _way.get("name", ""), Color("d9ccff"), 6.35)


func _disc(radius: float, high: float, color: Color, glow: float) -> StandardMaterial3D:
	var m := MeshInstance3D.new()
	var round := CylinderMesh.new()
	round.top_radius = radius
	round.bottom_radius = radius
	round.height = high
	round.radial_segments = 48
	m.mesh = round
	m.position.y = high / 2.0
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.45
	m.material_override = mat
	if glow > 0.0:
		RoomBuilder._glow(m, color, glow)
	add_child(m)
	return m.material_override


func _shine(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	return mat


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.5
		var p := main.player()
		_open = p != null and main.sim.map_locked(p, Descent.behind(p, _way)) == ""
	_awake = move_toward(_awake, 1.0 if _open else 0.0, delta * 0.7)
	var now := Time.get_ticks_msec() / 1000.0
	_tear.set_shader_parameter("awake", _awake)
	_light.light_energy = lerpf(0.5, 3.0 + 0.4 * sin(now * 1.7), _awake)
	_motes.emitting = _awake > 0.3
	_ring.emission_energy_multiplier = lerpf(0.05, 1.6, _awake)
	_ring.albedo_color = Color("2c2840").lerp(VIOLET, _awake)
	# The hand runs backwards, a jerk a second. Now and then it can't decide.
	var second := floorf(now)
	var jerk := smoothstep(0.0, 0.16, now - second)
	_hand.rotation.z = (second - 1.0 + jerk) * TAU / HOURS * (1.0 if _awake > 0.5 else 0.0) + (sin(now * 40.0) * 0.05 if fmod(second, 7.0) == 3.0 else 0.0)
	_hand.visible = _awake > 0.05
	var at := posmod(-roundi(second), HOURS)
	for i in HOURS:
		var home: Vector3 = _hours[i].get_meta("home")
		_hours[i].position = home + home.normalized() * sin(now * 0.8 + i * 1.7) * 0.07 * (0.3 + _awake)
		(_hours[i].material_override as StandardMaterial3D).emission_energy_multiplier = _awake * (2.4 if i == at else 0.35)