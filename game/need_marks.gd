class_name NeedMarks
extends Node3D
## A turning diamond, a ring and over things a faint shaft of light, for everything here that your job still needs. Gone once it is done.

const NEAR := 30.0

var main: GameMain
var _marks: Array[Node3D] = []
var _wait := 0.0


static func make(for_main: GameMain, world: Node3D) -> NeedMarks:
	var v := NeedMarks.new()
	v.main = for_main
	world.add_child(v)
	return v


## Everything still to be used here: {pos, color}.
static func needed(sim: Simulation, p: SimActor) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var kind := Errands.kind(sim)
	for s in Errands.spots(sim):
		if (s.on and kind != "minute") or kind == "chores":  # a shrine is bright enough by itself
			out.append(s)
	if kind == "road":
		out.append_array(Road.spots(sim, p))
	if Quests.wants_switch(p, sim.arena.map_id):
		for s in sim.arena.switches:
			if not Gates.is_open(sim.arena, s.key):
				out.append({"pos": s.pos, "color": "ffb13c"})
	return out


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.25
		_place()
	var now := Time.get_ticks_msec() / 1000.0
	for m in _marks:
		if m.visible:
			var under: ActorView = main.views.get(m.get_meta("on", 0))
			if under:
				m.position = under.position
			var gem: Node3D = m.get_child(0)
			gem.rotation.y = now * 1.6
			gem.position.y = 2.5 + sin(now * 2.2 + m.position.x) * 0.12
			m.get_child(1).scale = Vector3.ONE * (1.0 + 0.08 * sin(now * 3.0))


func _place() -> void:
	var p := main.player()
	if p == null or main.sim.arena == null:
		return
	var list := needed(main.sim, p).filter(func(s: Dictionary) -> bool: return s.pos.distance_to(p.pos) < NEAR)
	while _marks.size() < list.size():
		_marks.append(_mark())
	for i in _marks.size():
		_marks[i].visible = i < list.size()
		if i < list.size():
			_marks[i].position = GameMain.to_world(list[i].pos)
			_marks[i].set_meta("on", 0)
			for a in main.sim.actors:  # over somebody, it goes along with them
				if a.team == 1 and a.alive and a.pos.distance_to(list[i].pos) < 0.05:
					_marks[i].set_meta("on", a.id)
			_marks[i].get_child(2).visible = _marks[i].get_meta("on") == 0  # in the light an enemy is hard to see
			var color := Color(str(list[i].color))
			for n in 3:
				((_marks[i].get_child(n) as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = Color(color.lightened(0.25), [1.0, 0.85, 0.13][n])


func _mark() -> Node3D:
	var node := Node3D.new()
	add_child(node)
	var gem := CylinderMesh.new()  # two four-sided points, base to base
	gem.top_radius = 0.0
	gem.bottom_radius = 0.2
	gem.height = 0.3
	gem.radial_segments = 4
	gem.rings = 0
	var upper := _part(node, gem)
	var lower := MeshInstance3D.new()
	lower.mesh = gem
	lower.material_override = upper.material_override
	lower.rotation.x = PI
	lower.position.y = -0.3
	lower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	upper.add_child(lower)
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.92
	hoop.outer_radius = 1.0
	hoop.rings = 32
	_part(node, hoop).position.y = 0.06
	var shaft := CylinderMesh.new()
	shaft.top_radius = 0.55
	shaft.bottom_radius = 0.85
	shaft.height = 3.2
	shaft.cap_top = false
	shaft.cap_bottom = false
	var light := _part(node, shaft)
	light.position.y = 1.6
	(light.material_override as StandardMaterial3D).blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return node


func _part(node: Node3D, mesh: Mesh) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mat
	node.add_child(m)
	return m