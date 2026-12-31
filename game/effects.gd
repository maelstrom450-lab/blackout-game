class_name Effects
extends RefCounted
## Short-lived tracers and damage numbers.


const SPIKE := Color("9ff2ff")
const SPIKE_EDGE := Color("7a6bff")

static var _looks := {}  # one paint of each sort


## The first paint of each sort is never let go. Without it the engine throws the sort away with the last flash that used it,
## and has to build it again for the next: about 2 ms at every swing.
static func _kept(mat: StandardMaterial3D) -> StandardMaterial3D:
	var sort := [mat.shading_mode, mat.transparency, mat.blend_mode, mat.cull_mode, mat.vertex_color_use_as_albedo, mat.no_depth_test, mat.emission_enabled, mat.billboard_mode]
	if not _looks.has(sort):
		_looks[sort] = mat.duplicate()
		(_looks[sort] as StandardMaterial3D).get_rid()  # asking for it builds it
	return mat


## A crooked line of light from the fingertips into a head. The ring shows how far it catches others.
static func spike(parent: Node3D, from: Vector3, to: Vector3, reach: float) -> void:
	var head := to + Vector3.UP * 1.55
	bolt(parent, from, head, 1.0)
	_pop(parent, from, 0.14, SPIKE, 0.12)
	_pop(parent, head, 0.42, SPIKE_EDGE, 0.24)
	arc(parent, Vector3(to.x, 0.1, to.z), Vector2.RIGHT, reach, 360.0, SPIKE_EDGE)
	sparks(parent, head, 6, 0.8, SPIKE)
	flicker(parent, head)


## It jumps from the first one to those beside them.
static func spike_on(parent: Node3D, from: Vector3, to: Vector3) -> void:
	bolt(parent, from + Vector3.UP * 1.55, to + Vector3.UP * 1.55, 0.55)
	flicker(parent, to + Vector3.UP * 1.55)


## A lamp behind the eyes that goes on and off.
static func flicker(parent: Node3D, at: Vector3) -> void:
	for i in 3:
		var t := parent.create_tween()
		t.tween_interval(0.08 + i * 0.1)
		t.tween_callback(func() -> void: _pop(parent, at, 0.2 - i * 0.04, SPIKE, 0.07))


## Lightning that bends a few times on the way: a white core with a wider, colored edge.
static func bolt(parent: Node3D, from: Vector3, to: Vector3, strength: float) -> void:
	var long := from.distance_to(to)
	if long < 0.2:
		return
	var way := (to - from) / long
	var side := way.cross(Vector3.UP).normalized() if absf(way.y) < 0.95 else Vector3.RIGHT
	var over := side.cross(way)
	var points: Array[Vector3] = [from]
	var bends := clampi(roundi(long / 0.7), 3, 12)
	for i in range(1, bends):
		var off := (0.24 if i % 2 else -0.24) * randf_range(0.4, 1.0) * strength
		points.append(from + way * long * (i + randf_range(-0.25, 0.25)) / bends + side * off + over * randf_range(-0.14, 0.14) * strength)
	points.append(to)
	for layer: Array in [[0.13, SPIKE_EDGE, 0.55, 0.3], [0.05, Color("f2fdff"), 1.0, 0.24]]:
		var tool := SurfaceTool.new()
		for i in points.size() - 1:
			var box := BoxMesh.new()
			box.size = Vector3(layer[0], layer[0], points[i].distance_to(points[i + 1]) + float(layer[0]) * 0.6) * Vector3(strength, strength, 1.0)
			var along := points[i + 1] - points[i]
			tool.append_from(box, 0, Transform3D(Basis.looking_at(along, Vector3.UP if absf(along.normalized().y) < 0.95 else Vector3.RIGHT), (points[i] + points[i + 1]) / 2.0))
		var m := MeshInstance3D.new()
		m.mesh = tool.commit()
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(layer[1], layer[2])
		m.material_override = _kept(mat)
		parent.add_child(m)
		var t := m.create_tween()
		t.tween_property(mat, "albedo_color:a", 0.0, layer[3]).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t.tween_callback(m.queue_free)


## A muzzle flash, a bright tracer, and an explosive round that catches everyone within `reach`.
static func pistol_shot(parent: Node3D, from: Vector3, to: Vector3, reach: float) -> void:
	tracer(parent, from, to, Color("fff0b8"), false)
	arc(parent, Vector3(to.x, 0.1, to.z), Vector2.RIGHT, reach, 360.0, Color("ff9a3c"))
	_pop(parent, from, 0.24, Color("fff3c4"), 0.09)
	_pop(parent, to, 0.75, Color("ffb454"), 0.2)
	sparks(parent, to, 7, 1.5)


static func sparks(parent: Node3D, at: Vector3, count: int, reach := 0.7, color := Color("ffd98a")) -> void:
	for i in count:
		var way := Vector3(randf_range(-1, 1), randf_range(0.1, 0.9), randf_range(-1, 1)).normalized()
		tracer(parent, at + way * reach * 0.25, at + way * randf_range(0.6, 1.0) * reach, color, false)


## A ball of light that swells and fades.
static func _pop(parent: Node3D, at: Vector3, radius: float, color: Color, seconds: float) -> void:
	var m := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.0
	ball.radial_segments = 12
	ball.rings = 6
	m.mesh = ball
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color, 0.85)
	m.material_override = _kept(mat)
	m.position = at
	m.scale = Vector3.ONE * 0.4
	parent.add_child(m)
	var t := m.create_tween()
	t.tween_property(m, "scale", Vector3.ONE, seconds)
	t.parallel().tween_property(mat, "albedo_color:a", 0.0, seconds).set_ease(Tween.EASE_IN)
	t.tween_callback(m.queue_free)


## A light in someone's hand that swells, stays with the hand and goes out.
static func glow(parent: Node3D, who: Figure, color: Color, seconds: float) -> void:
	var m := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.11
	ball.height = 0.22
	ball.radial_segments = 10
	ball.rings = 5
	m.mesh = ball
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.material_override = _kept(mat)
	m.top_level = true
	parent.add_child(m)
	var id := who.get_instance_id()  # new gear means a new body, maybe before the light is out
	var follow := func(share: float) -> void:
		var body := instance_from_id(id) as Figure
		if body:
			m.global_position = body.hand()
		m.scale = Vector3.ONE * (0.4 + 1.3 * sin(minf(share, 0.95) * PI))
		mat.albedo_color = Color(color, 0.85 * (1.0 - share * share))
	follow.call(0.0)
	var t := m.create_tween()
	t.tween_method(follow, 0.0, 1.0, seconds)
	t.tween_callback(m.queue_free)


static func tracer(parent: Node3D, from: Vector3, to: Vector3, color: Color, thick: bool) -> void:
	if from.distance_to(to) < 0.1:
		return
	var m := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	var w := 0.16 if thick else 0.05
	mesh.size = Vector3(w, w, from.distance_to(to))
	m.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = color
	m.material_override = _kept(mat)
	parent.add_child(m)
	m.look_at_from_position((from + to) / 2.0, to)
	var t := m.create_tween()
	t.tween_property(mat, "albedo_color:a", 0.0, 0.3 if thick else 0.14)
	t.tween_callback(m.queue_free)


## A thin line that brightens while an enemy aims at you.
static func aim(parent: Node3D, from: Node3D, to: Node3D, seconds: float) -> void:
	var m := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.04, 0.04, 1.0)
	m.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.25, 0.2, 0.15)
	m.material_override = _kept(mat)
	parent.add_child(m)
	# Kept as ids, since either of them can be gone before the shot.
	var from_id := from.get_instance_id()
	var to_id := to.get_instance_id()
	var follow := func(share: float) -> void:
		var shooter := instance_from_id(from_id) as Node3D
		var target := instance_from_id(to_id) as Node3D
		if not shooter or not target:
			m.hide()
			return
		var a := shooter.position + Vector3.UP * 1.1
		var b := target.position + Vector3.UP * 1.0
		if a.distance_to(b) < 0.1:
			return
		m.look_at_from_position((a + b) / 2.0, b)
		m.scale = Vector3(1, 1, a.distance_to(b))
		mat.albedo_color.a = 0.15 + share * 0.75
	follow.call(0.0)
	var t := m.create_tween()
	t.tween_method(follow, 0.0, 1.0, seconds)
	t.tween_callback(m.queue_free)


## A circle that fills up while an enemy winds up a slam. Leave it before it is full.
static func warning(parent: Node3D, at: Vector3, radius: float, seconds: float, whose := 0) -> void:
	for ring: Array in [[1.0, 0.18, false], [0.05, 0.3, true]]:
		var m := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = radius
		disc.bottom_radius = radius
		disc.height = 0.02
		m.mesh = disc
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(1.0, 0.3, 0.15, ring[1])
		m.material_override = _kept(mat)
		m.position = at + Vector3.UP * (0.08 if ring[2] else 0.05)
		m.scale = Vector3(ring[0], 1, ring[0])
		parent.add_child(m)
		if whose:
			m.add_to_group("mark_%d" % whose)
		var t := m.create_tween()
		if ring[2]:
			t.tween_property(m, "scale", Vector3.ONE, seconds)
		else:
			t.tween_interval(seconds)
		t.tween_callback(m.queue_free)


## Takes someone's marks off the floor, because the attack won't come.
static func unmark(parent: Node3D, whose: int) -> void:
	for m in parent.get_tree().get_nodes_in_group("mark_%d" % whose):
		m.queue_free()


## The same for a wide swing: the marked fan darkens until the blow lands. Step out of it, or behind.
static func warning_fan(parent: Node3D, at: Vector3, facing: Vector2, radius: float, degrees: float, seconds: float, whose := 0) -> void:
	for ring: Array in [[1.0, 0.2, false], [0.05, 0.34, true]]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var steps := 24
		for i in steps:
			tool.add_vertex(Vector3.ZERO)
			for n: int in [i, i + 1]:
				var d := facing.rotated(deg_to_rad(degrees) * (float(n) / steps - 0.5)) * radius
				tool.add_vertex(Vector3(d.x, 0, d.y))
		var m := MeshInstance3D.new()
		m.mesh = tool.commit()
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_color = Color(1.0, 0.3, 0.15, ring[1])
		m.material_override = _kept(mat)
		m.position = at + Vector3.UP * (0.08 if ring[2] else 0.05)
		m.scale = Vector3(ring[0], 1, ring[0])
		parent.add_child(m)
		if whose:
			m.add_to_group("mark_%d" % whose)
		var t := m.create_tween()
		if ring[2]:
			t.tween_property(m, "scale", Vector3.ONE, seconds)
		else:
			t.tween_interval(seconds)
		t.tween_callback(m.queue_free)


## A flat fan on the ground that shows exactly what a swing covered.
static func arc(parent: Node3D, at: Vector3, facing: Vector2, radius: float, degrees: float, color: Color) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 20
	for i in steps:
		for corner: Array in [[i, 0.35], [i, 1.0], [i + 1, 1.0], [i, 0.35], [i + 1, 1.0], [i + 1, 0.35]]:
			var d := facing.rotated(deg_to_rad(degrees) * (float(corner[0]) / steps - 0.5)) * radius * float(corner[1])
			tool.set_color(Color(1, 1, 1, float(corner[1])))
			tool.add_vertex(Vector3(d.x, 0, d.y))
	var m := MeshInstance3D.new()
	m.mesh = tool.commit()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(color, 0.55)
	m.material_override = _kept(mat)
	m.position = at
	parent.add_child(m)
	var t := m.create_tween()
	t.tween_property(mat, "albedo_color:a", 0.0, 0.2)
	t.tween_callback(m.queue_free)


const RIGHT := Vector3(0.707, 0, -0.707)  # to the right on the screen, since the camera never turns
const TOGETHER := 450  # milliseconds in which hits on the same body add up to one number

static var _running := {}  # the number beside each body
static var _said := {}  # when each word last appeared, and where


## A word over someone. The same word in the same place doesn't pile up.
static func number(parent: Node3D, at: Vector3, text: String, color: Color, size := 44) -> void:
	var key := "%s %s" % [text, at.snappedf(1.5)]
	if Time.get_ticks_msec() - int(_said.get(key, -10000)) < 600:
		return
	if _said.size() > 200:
		_said.clear()
	_said[key] = Time.get_ticks_msec()
	_rise(_text(parent, at, text, color, size), at.y + 0.9)


## Damage beside a body. Hits in quick succession add up in one number, and a miss next to a hit says nothing.
static func tally(parent: Node3D, key: String, at: Vector3, damage: float, crit: bool, color: Color, size := 46) -> void:
	var now := Time.get_ticks_msec()
	var old: Dictionary = _running.get(key, {})
	var l: Label3D = null
	var since := now
	var parts: Array = [damage]
	if old and is_instance_valid(old.label) and now - int(old.since) < TOGETHER:
		if damage <= 0.0:
			return
		l = old.label
		(old.rise as Tween).kill()
		damage += float(old.damage)
		parts = old.parts + parts
		crit = crit or old.crit
		since = old.since
	else:
		if _running.size() > 200:
			_running.clear()
		l = _text(parent, at, "", color, size)
	l.text = "miss" if damage <= 0.0 else _sum(parts) + ("!" if crit else "")
	l.font_size = roundi(size * (0.7 if damage <= 0.0 else 1.3 if crit else 1.0))
	l.modulate = Color(0.7, 0.7, 0.7, 0.7) if damage <= 0.0 else color
	_running[key] = {"label": l, "damage": damage, "parts": parts, "crit": crit, "since": since, "rise": _rise(l, at.y + 0.7)}


## Two or three hits at once show one by one, so each number is one line of the Combat log. More than that is one sum.
static func _sum(parts: Array) -> String:
	if parts.size() > 3:
		return str(maxi(1, roundi(parts.reduce(func(a: float, b: float) -> float: return a + b, 0.0))))
	return "+".join(parts.map(func(d: float) -> String: return str(maxi(1, roundi(d)))))


static func _text(parent: Node3D, at: Vector3, text: String, color: Color, size: int) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.modulate = color
	l.font_size = size
	l.outline_size = 14
	l.pixel_size = 0.009
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = at
	parent.add_child(l)
	return l


static func _rise(l: Label3D, height: float) -> Tween:
	var t := l.create_tween()
	t.tween_property(l, "position:y", height, 0.75)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.75).set_ease(Tween.EASE_IN)
	t.tween_callback(l.queue_free)
	return t
