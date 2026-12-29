class_name Atmosphere
extends Node3D
## The air of a place: haze below, mist on the floor, light shafts, vents, and whatever drifts by. Only for the eye.

## mist: how thick. air: what drifts. city: lights far below. vents: how many.
const MOODS := {
	"town": {"mist": 0.07, "air": "dust", "city": 1.0, "vents": 12},
	"mall": {"mist": 0.12, "air": "dust", "city": 0.8, "vents": 8},
	"blocks": {"mist": 0.08, "air": "rain", "city": 1.0, "vents": 12}, "canal": {"mist": 0.11, "air": "rain", "city": 1.0, "vents": 8},
	"fallentower": {"mist": 0.03, "air": "dust"}, "stadium": {"mist": 0.04, "air": "rain"}, "starport": {"mist": 0.03, "air": "dust"}, "overlook": {"mist": 0.0, "air": "fireflies"},
	"docks": {"mist": 0.16, "air": "rain", "city": 0.8, "vents": 6}, "yard": {"mist": 0.11, "air": "rain", "city": 0.7, "vents": 6},
	"spire": {"mist": 0.06, "air": "dust", "city": 1.3, "vents": 4},
	"foundry": {"mist": 0.09, "air": "embers", "vents": 14}, "reactor": {"mist": 0.12, "air": "embers", "vents": 12}, "substation": {"mist": 0.08, "air": "sparks", "vents": 10},
	"pipes": {"mist": 0.2, "air": "dust", "vents": 14}, "baths": {"mist": 0.2, "air": "spores", "vents": 12}, "glass": {"mist": 0.14, "air": "spores"},
	"crypt": {"mist": 0.2, "air": "dust"}, "threshold": {"mist": 0.2, "air": "dust"}, "archive": {"mist": 0.08, "air": "dust"},
	"theatre": {"mist": 0.1, "air": "dust"}, "butcher": {"mist": 0.0, "air": "dust"},
	"exchange": {"mist": 0.08, "air": "sparks", "vents": 8}, "coldracks": {"mist": 0.2, "air": "snow", "vents": 10}, "glasscore": {"mist": 0.14, "air": "glints", "vents": 6},
	"road": {"mist": 0.13, "air": "fireflies"}, "drivein": {"mist": 0.12, "air": "fireflies"}, "motel": {"mist": 0.1, "air": "rain", "vents": 3}, "farm": {"mist": 0.12, "air": "chaff"}, "mile19": {"mist": 0.08, "air": "embers", "vents": 6}, "breakwater": {"mist": 0.0, "air": "rain"}, "grow": {"mist": 0.025, "air": "spores"}, "cornices": {"mist": 0.0, "air": "rain"}, "spincycle": {"mist": 0.04, "air": "bubbles"}, "sealedlot": {"mist": 0.04, "air": "dust"}, "unbuilt": {"mist": 0.05, "air": "fireflies"}, "dam": {"mist": 0.18, "air": "dust", "vents": 4},
	"cleanroom": {"mist": 0.1, "air": "", "vents": 10}, "showroom": {"mist": 0.05, "air": "dust"}, "payroll": {"mist": 0.05, "air": "dust"},
	"hush": {"mist": 0.14, "air": "dust"}, "army": {"mist": 0.09, "air": "dust", "vents": 10}, "noon": {"mist": 0.05, "air": "embers"}, "shift": {"mist": 0.07, "air": "dust", "vents": 8}, "claims": {"mist": 0.07, "air": "dust"}, "quietcar": {"mist": 0.1, "air": "dust", "vents": 6}, "pressure": {"mist": 0.06, "air": "sparks", "vents": 8}, "review": {"mist": 0.05, "air": "dust"}, "minute": {"mist": 0.1, "air": "glints"}, "waterline": {"mist": 0.18, "air": "bubbles", "vents": 6},
}
const PLAIN := {"mist": 0.09, "air": "dust", "vents": 5}
## amount, seconds, size, gravity, how fast it scatters, color, how bright
const AIR := {
	"dust": [70, 9.0, Vector2(0.045, 0.045), Vector3(0.05, -0.02, 0.03), 0.16, Color("fff0d8"), 0.5],
	"embers": [60, 5.0, Vector2(0.05, 0.05), Vector3(0.1, 0.35, 0.05), 0.4, Color("ff8a3a"), 1.0],
	"sparks": [36, 2.6, Vector2(0.04, 0.04), Vector3(0, -0.5, 0), 0.7, Color("8fdcff"), 1.0],
	"spores": [70, 9.0, Vector2(0.06, 0.06), Vector3(0.04, 0.05, 0.02), 0.2, Color("b8ffb0"), 0.7],
	"fireflies": [46, 8.0, Vector2(0.07, 0.07), Vector3(0.03, 0.03, -0.03), 0.35, Color("d8ff8a"), 1.5],
	"chaff": [80, 7.0, Vector2(0.07, 0.03), Vector3(0.3, -0.02, 0.12), 0.25, Color("e8d080"), 0.6],
	"snow": [90, 8.0, Vector2(0.05, 0.05), Vector3(0.05, -0.06, 0.03), 0.2, Color("e8f8ff"), 0.8],
	"bubbles": [90, 5.0, Vector2(0.07, 0.07), Vector3(0.0, 0.5, 0.0), 0.15, Color("a8ecff"), 0.9],
	"glints": [70, 7.0, Vector2(0.05, 0.05), Vector3(0.02, 0.12, 0.02), 0.25, Color("c0a0ff"), 1.0],
	"rain": [420, 0.55, Vector2(0.02, 0.75), Vector3(0, -8, 0), 0.0, Color("a8c8e8"), 0.5],
}

var _drift: GPUParticles3D
static var _soft: GradientTexture2D
static var _clouds: NoiseTexture2D


static func add(parent: Node3D, arena: Arena, light: Color) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var a := Atmosphere.new()
	parent.add_child(a)
	var mood: Dictionary = MOODS.get(str(arena.data.get("look", "")), PLAIN)
	var dark: bool = arena.data.has("veils")
	a._below(arena, light, float(mood.get("city", 0.0)))
	if float(mood.mist) > 0.0 and not dark:
		# A little above everything that is 35 cm tall. Level with it, the two flicker.
		a._sheet(Vector2.ONE * arena.half * 2.0, 0.372, _material("mist", {"tint": light.lerp(Color("9fb4d0"), 0.45), "strength": mood.mist}))
	if not dark and not arena.land and not arena.safe_too and not str(arena.data.get("look", "")) in ["farm", "drivein"]:
		for s in arena.spawns:
			a._shaft(s.pos, light.lerp(Color.WHITE, 0.35))
	if AIR.has(mood.air):
		a._air(AIR[mood.air], str(mood.air))
	a._vents(arena, 0 if dark else int(mood.get("vents", 0)), light)
	a._corners()


static func grade(env: Environment) -> void:
	env.glow_intensity = 1.0
	env.glow_strength = 1.08
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 0.95
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.07
	env.adjustment_saturation = 1.14
	env.adjustment_brightness = 1.03


static func _material(kind: String, values: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://game/%s.gdshader" % kind)
	if kind != "shaft":
		m.set_shader_parameter("clouds", _cloud_picture())
	for key: String in values:
		m.set_shader_parameter(key, values[key])
	return m


## One seamless picture of clouds, made once.
static func _cloud_picture() -> NoiseTexture2D:
	if _clouds == null:
		_clouds = NoiseTexture2D.new()
		_clouds.width = 512
		_clouds.height = 512
		_clouds.seamless = true
		_clouds.generate_mipmaps = true
		var kind := FastNoiseLite.new()
		kind.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		kind.frequency = 0.008
		kind.fractal_octaves = 4
		_clouds.noise = kind
	return _clouds


func _sheet(size: Vector2, height: float, material: Material, at := Vector2.ZERO) -> void:
	var m := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	m.mesh = plane
	m.position = Vector3(at.x, height, at.y)
	m.material_override = material
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _below(arena: Arena, light: Color, city: float) -> void:
	if arena.land:  # each of these draws what lies below it
		return
	var haze := _material("void", {"tint": light, "city": city})
	_sheet(Vector2.ONE * (arena.half * 2.0 + 120.0), -1.7 if arena.data.has("subway") else -0.6, haze)
	for r in arena.solid_ground:
		_sheet(r.size, 0.4, haze, r.get_center())
		if arena.shrine and r == arena.shrine.rect:
			get_child(-1).add_to_group("shrine_cover")


func _shaft(at: Vector2, color: Color) -> void:
	var m := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.35
	cone.bottom_radius = 2.3
	cone.height = 5.0
	cone.cap_top = false
	cone.cap_bottom = false
	cone.radial_segments = 24
	cone.rings = 1
	m.mesh = cone
	m.position = Vector3(at.x, 2.5, at.y)
	m.material_override = _material("shaft", {"tint": color, "strength": 0.13})
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


static func _puff() -> GradientTexture2D:
	if _soft == null:
		_soft = GradientTexture2D.new()
		_soft.width = 64
		_soft.height = 64
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(0.5, 0.0)
		_soft.gradient = Gradient.new()
		_soft.gradient.set_color(0, Color.WHITE)
		_soft.gradient.set_color(1, Color(1, 1, 1, 0))
	return _soft


static func _particles(size: Vector2, amount: int, seconds: float, color: Color, adds: bool, upright: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = seconds
	p.preprocess = seconds
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad := QuadMesh.new()
	quad.size = size
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if adds else BaseMaterial3D.BLEND_MODE_MIX
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if upright else BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = color
	mat.albedo_texture = _puff()
	quad.material = mat
	p.draw_pass_1 = quad
	var way := ParticleProcessMaterial.new()
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 0.7, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	way.color_ramp = ramp
	p.process_material = way
	return p


## Follows the camera, but what is in the air stays where it is.
func _air(what: Array, kind: String) -> void:
	var rain := kind == "rain"
	_drift = _particles(what[2], what[0], what[1], Color(what[5], what[6]), true, rain)
	var way: ParticleProcessMaterial = _drift.process_material
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	way.emission_box_extents = Vector3(24, 0.5 if rain else 1.8, 24)
	way.emission_shape_offset = Vector3(0, 7.5 if rain else 2.0, 0)
	way.gravity = what[3]
	way.direction = Vector3.DOWN if rain else Vector3(1, 0.3, 0.6)
	way.spread = 0.0 if rain else 180.0
	way.initial_velocity_min = 11.0 if rain else 0.0
	way.initial_velocity_max = 13.0 if rain else float(what[4])
	way.scale_min = 0.6
	way.scale_max = 1.5
	_drift.visibility_aabb = AABB(Vector3(-40, -4, -40), Vector3(80, 20, 80))
	add_child(_drift)


## Steam out of grates beside the walls, always at the same spots.
func _vents(arena: Arena, count: int, light: Color) -> void:
	if count == 0:
		return
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(arena.map_id)
	for tries in count * 40:
		var cell := arena.cell(Vector2(dice.randf_range(-arena.half, arena.half), dice.randf_range(-arena.half, arena.half)))
		if not arena.grid.is_in_boundsv(cell) or not arena.is_open(cell) or not arena.grid.is_in_boundsv(cell + Vector2i.UP) or arena.is_open(cell + Vector2i.UP):
			continue
		var at := Arena.center(cell) + Vector2(0, -0.55)
		if arena.water.any(func(r: Rect2) -> bool: return r.has_point(at)) or arena.pits.any(func(r: Rect2) -> bool: return r.has_point(at)) or at.distance_to(arena.spawn) < 4.0:
			continue
		for i in 4:
			RoomBuilder.box(self, Rect2(at.x - 0.42, at.y - 0.267 + i * 0.15, 0.837, 0.07), 0.03, 0.028, Color("1c2026"))
		var steam := _particles(Vector2(1.5, 1.5), 16, 3.8, Color(light.lerp(Color("aeb8c4"), 0.6), 0.055), false, false)
		var way: ParticleProcessMaterial = steam.process_material
		way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		way.emission_box_extents = Vector3(0.3, 0.02, 0.15)
		way.direction = Vector3(0.15, 1, 0.1)
		way.spread = 9.0
		way.gravity = Vector3(0.12, 0.05, 0.08)
		way.initial_velocity_min = 0.45
		way.initial_velocity_max = 0.75
		var grow := Curve.new()
		grow.add_point(Vector2(0, 0.35))
		grow.add_point(Vector2(1, 1.0))
		var growing := CurveTexture.new()
		growing.curve = grow
		way.scale_curve = growing
		way.scale_min = 0.8
		way.scale_max = 1.4
		steam.position = Vector3(at.x, 0.1, at.y)
		steam.visibility_aabb = AABB(Vector3(-2, 0, -2), Vector3(4, 5, 4))
		add_child(steam)
		count -= 1
		if count == 0:
			return


## Slightly darker corners, below everything you read.
func _corners() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -5
	add_child(layer)
	var shade := TextureRect.new()
	var fade := GradientTexture2D.new()
	fade.fill = GradientTexture2D.FILL_RADIAL
	fade.fill_from = Vector2(0.5, 0.5)
	fade.fill_to = Vector2(1.0, 1.0)
	fade.gradient = Gradient.new()
	fade.gradient.offsets = PackedFloat32Array([0.5, 1.0])
	fade.gradient.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0.0, 0.0, 0.02, 0.5)])
	shade.texture = fade
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(shade)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if _drift and camera:
		var ahead := -camera.global_basis.z
		if ahead.y < -0.1:
			_drift.global_position = camera.global_position + ahead * (camera.global_position.y / -ahead.y)
