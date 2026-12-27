class_name BeaconView
extends Node3D
## An exploration pole. One nobody has lit calls for you: its head flickers, a short beam stands over it and rings run out over the ground.
## Lighting it is a moment of its own. After that it burns steady, with a tall beam.

const BLUE := Color("6fe0ff")
const CALL := 1.9  # seconds between two rings on the ground
const REACH := 3.6  # how far they run

var key := ""
var _found := false
var _known := false  # seen once, so coming back to one that is lit doesn't light it again
var _age := 0.0
var _head := Node3D.new()
var _gem: StandardMaterial3D
var _strips: Array[StandardMaterial3D] = []
var _beam: MeshInstance3D
var _beam_mat: StandardMaterial3D
var _rings: Array[MeshInstance3D] = []
var _light := OmniLight3D.new()
var _burst := 0.0


static func make(parent: Node3D, spot: Dictionary) -> BeaconView:
	var b := BeaconView.new()
	b.key = spot.key
	b.position = Vector3(spot.pos.x, 0.0, spot.pos.y)
	parent.add_child(b)
	return b


func _ready() -> void:
	var dark := Color("2b323c")
	RoomBuilder.box(self, Rect2(-0.62, -0.62, 1.24, 1.24), 0.0, 0.14, dark)
	RoomBuilder.box(self, Rect2(-0.42, -0.42, 0.84, 0.84), 0.14, 0.26, Color("3b4552"))
	RoomBuilder.box(self, Rect2(-0.13, -0.13, 0.26, 0.26), 0.4, 2.5, Color("4a5664"))
	# Strips of light: around the foot and up all four sides, so it reads from every side.
	for r: Rect2 in [Rect2(-0.63, 0.5, 1.26, 0.13), Rect2(-0.63, -0.63, 1.26, 0.13), Rect2(0.5, -0.63, 0.13, 1.26), Rect2(-0.63, -0.63, 0.13, 1.26)]:
		_strip(r, 0.1, 0.07)
	for r: Rect2 in [Rect2(-0.04, 0.12, 0.08, 0.03), Rect2(-0.04, -0.15, 0.08, 0.03), Rect2(0.12, -0.04, 0.03, 0.08), Rect2(-0.15, -0.04, 0.03, 0.08)]:
		_strip(r, 0.5, 2.3)
	# Four arms hold the head, a cut stone that turns.
	for r: Rect2 in [Rect2(-0.45, -0.04, 0.9, 0.08), Rect2(-0.04, -0.45, 0.08, 0.9)]:
		RoomBuilder.box(self, r, 2.84, 0.09, dark)
	for corner: Vector2 in [Vector2(-0.43, 0), Vector2(0.43, 0), Vector2(0, -0.43), Vector2(0, 0.43)]:
		RoomBuilder.box(self, Rect2(corner - Vector2(0.045, 0.045), Vector2(0.09, 0.09)), 2.9, 0.75, dark)
	_head.position.y = 3.4
	add_child(_head)
	var stone := MeshInstance3D.new()
	var cut := SphereMesh.new()
	cut.radius = 0.36
	cut.height = 1.0
	cut.radial_segments = 4
	cut.rings = 1
	stone.mesh = cut
	_gem = StandardMaterial3D.new()
	_gem.albedo_color = Color("24424e")
	RoomBuilder._glow_material(_gem, BLUE, 1.0)
	stone.material_override = _gem
	_head.add_child(stone)
	_beam = MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = 0.5
	tube.bottom_radius = 0.2
	tube.height = 1.0
	tube.cap_top = false
	tube.cap_bottom = false
	_beam.mesh = tube
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fade := GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.set_color(0, Color(1, 1, 1, 0))
	fade.gradient.set_color(1, Color.WHITE)
	fade.fill_to = Vector2(0, 0.5)  # the side of a cylinder uses the upper half of its texture
	_beam_mat = _air(Color(BLUE, 0.3))
	_beam_mat.albedo_texture = fade
	_beam.material_override = _beam_mat
	add_child(_beam)
	for i in 2:
		var ring := MeshInstance3D.new()
		var hoop := TorusMesh.new()
		hoop.inner_radius = 0.93
		hoop.outer_radius = 1.0
		hoop.ring_segments = 4
		hoop.rings = 40
		ring.mesh = hoop
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.material_override = _air(BLUE)
		ring.position.y = 0.09
		add_child(ring)
		_rings.append(ring)
	_light.position.y = 3.2
	_light.light_color = BLUE
	_light.omni_range = 8.0
	add_child(_light)


func _strip(r: Rect2, bottom: float, height: float) -> void:
	var m := RoomBuilder.box(self, r, bottom, height, Color("24424e"))
	RoomBuilder._glow(m, BLUE, 1.0)
	_strips.append(m.material_override)


## Light without a body: it adds to what is behind it.
static func _air(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = color
	return mat


func show_state(found: bool, delta: float) -> void:
	if found and _known and not _found:
		_burst = 1.0
		for i in 3:
			_wave(i * 0.16, 3.0 + i * 2.2)
	_found = found
	_known = true
	_age += delta
	_burst = move_toward(_burst, 0.0, delta / 1.6)
	var beat := pow(0.5 + 0.5 * sin(_age * TAU / CALL), 2.0)
	var power := 3.2 if found else 0.7 + 2.6 * beat
	_gem.emission_energy_multiplier = power + 5.0 * _burst
	for s in _strips:
		s.emission_energy_multiplier = power * 0.75 + 3.0 * _burst
	_light.light_energy = (2.6 if found else 0.8 + 2.0 * beat) + 7.0 * _burst
	_head.rotation.y += delta * (0.9 + 14.0 * _burst)
	_head.position.y = 3.4 + 0.07 * sin(_age * 1.6)
	var tall := lerpf(10.0 if found else 5.0, 16.0, _burst)
	_beam.scale = Vector3(1.0 + 1.6 * _burst, tall, 1.0 + 1.6 * _burst)
	_beam.position.y = 3.3 + tall / 2.0
	_beam_mat.albedo_color.a = (0.34 if found else 0.1 + 0.22 * beat) + 0.5 * _burst
	for i in _rings.size():
		var way := fposmod(_age / CALL / 2.0 + i * 0.5, 1.0)
		_rings[i].visible = not found
		_rings[i].scale = Vector3(lerpf(0.7, REACH, way), 0.35, lerpf(0.7, REACH, way))
		(_rings[i].material_override as StandardMaterial3D).albedo_color.a = 0.75 * (1.0 - way)


## One ring that runs out over the ground as it comes on.
func _wave(after: float, far: float) -> void:
	var m := MeshInstance3D.new()
	m.mesh = _rings[0].mesh
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := _air(Color(BLUE, 0.0))
	m.material_override = mat
	m.position.y = 0.12
	m.scale = Vector3(0.6, 0.6, 0.6)
	add_child(m)
	var t := m.create_tween()
	t.tween_interval(after)
	t.tween_property(mat, "albedo_color:a", 1.0, 0.05)
	t.tween_property(m, "scale", Vector3(far, 0.6, far), 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.8)
	t.tween_callback(m.queue_free)