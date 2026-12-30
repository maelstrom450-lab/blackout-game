class_name ErrandView
extends Node3D
## Draws what is special about a place with a job of its own: scrap piles, shutters and letters, the lamp and what guards it.

const LETTERS := 24

var main: GameMain
var _arena: Arena
var _piles: Array[Node3D] = []
var _glints: Array[MeshInstance3D] = []
var _shutters: Array[Node3D] = []
var _levers: Array[MeshInstance3D] = []
var _letters: Array[MeshInstance3D] = []
var _lamp: Node3D
var _cone: MeshInstance3D
var _sign: Label3D
var _ring: MeshInstance3D
var _growl_in := 2.0
var _heist: HeistView
var _den: DenView
var _academy: AcademyView
var _exchange: ExchangeView
var _road: RoadView
var _coast: CoastView
var _nodes: Array[Dictionary] = []  # {core, ring, light}


static func make(for_main: GameMain, world: Node3D) -> ErrandView:
	var v := ErrandView.new()
	v.main = for_main
	v._arena = for_main.sim.arena
	world.add_child(v)
	v._build()
	return v


func _build() -> void:
	match Errands.kind(main.sim):
		"surge":
			for spot in Surge.spots(_arena):
				_node(spot.pos)
		"dig":
			for pile: Dictionary in main.sim.place.piles:
				_pile(pile)
		"thief":
			for s in main.sim.arena.shutters:
				_shutter(s.rect)
			for l: Dictionary in main.sim.arena.marks.lever:
				_lever(l.pos)
			for i in LETTERS:
				var paper := RoomBuilder.box(self, Rect2(-0.16, -0.11, 0.32, 0.22), 0.03, 0.02, Color("f6efdc"))
				RoomBuilder._glow(paper, Color("f6efdc"), 0.5)
				paper.visible = false
				_letters.append(paper)
		"hunter":
			_build_hunt()
		"heist":
			_heist = HeistView.make(main, self)
		"den":
			_den = DenView.make(main, self)
		"academy":
			_academy = AcademyView.make(main, self)
		"exchange":
			_exchange = ExchangeView.make(main, self)
		"road", "chores":
			if _arena.map_id == "cornices":
				CorniceView.make(main, self)
			elif _arena.map_id in ["spincycle", "sealedlot"]:
				HallsView.make(main, self)
			elif _arena.map_id == "unbuilt":
				SuburbView.make(main, self)
			elif _arena.land:
				_coast = CoastView.make(main, self)
			else:
				_road = RoadView.make(main, self)
		"minute":
			MinuteView.make(main, self)


# --- The Dim Blocks ----------------------------------------------------------------

## Dim while asleep, green when yours, blue when someone else woke it, dark while it is burnt out.
static func node_color(for_main: GameMain, i: int) -> Color:
	var node: Dictionary = for_main.sim.place.nodes[i]
	if node.by == for_main.player_id:
		return Color("5dff9a")
	if node.by != 0:
		return Color("6fb8ff")
	return Color("4a4038") if node.rest > for_main.sim.tick else Color("ff9a3c")


func _node(at: Vector2) -> void:
	RoomBuilder.box(self, Rect2(at - Vector2(0.75, 0.75), Vector2(1.5, 1.5)), 0.0, 0.12, Color("2b3038"))
	for side: Vector2 in [Vector2(-0.62, -0.62), Vector2(0.62, -0.62), Vector2(-0.62, 0.62), Vector2(0.62, 0.62)]:
		RoomBuilder.box(self, Rect2(at + side - Vector2(0.09, 0.09), Vector2(0.18, 0.18)), 0.0, 0.75, Color("4a535e"))
	var core := RoomBuilder.box(self, Rect2(at - Vector2(0.28, 0.28), Vector2(0.56, 0.56)), 0.12, 0.95, Color("20262d"))
	RoomBuilder._glow(core, Color("ff9a3c"), 0.5)
	var light := OmniLight3D.new()
	light.position = Vector3(at.x, 1.6, at.y)
	light.omni_range = 5.0
	light.light_energy = 0.0
	add_child(light)
	_nodes.append({"core": core, "light": light})


func _show_nodes() -> void:
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 350.0)
	for i in _nodes.size():
		var node: Dictionary = main.sim.place.nodes[i]
		var color := node_color(main, i)
		var mat := (_nodes[i].core as MeshInstance3D).material_override as StandardMaterial3D
		mat.emission = color
		mat.emission_energy_multiplier = 2.6 if node.by != 0 else 0.1 if node.rest > main.sim.tick else 0.35 + 0.35 * beat
		var light: OmniLight3D = _nodes[i].light
		light.light_color = color
		light.light_energy = 1.6 if node.by != 0 else 0.0
		light.visible = node.by != 0


# --- Scrap -----------------------------------------------------------------------

func _pile(pile: Dictionary) -> void:
	var node := Node3D.new()
	node.position = GameMain.to_world(pile.pos)
	add_child(node)
	_piles.append(node)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(pile.key)
	for i in 13:
		var out := Vector2(rng.randf_range(0.0, 0.85), 0).rotated(rng.randf() * TAU)
		var size := Vector3(rng.randf_range(0.25, 0.7), rng.randf_range(0.08, 0.3), rng.randf_range(0.2, 0.5))
		var tone := [Color("8a5a38"), Color("6d7378"), Color("5a4a3c"), Color("9a7a4a")][rng.randi_range(0, 3)] as Color
		var part := ActorView._box(size)
		var m := Scenery._mesh(node, part, Vector3(out.x, (0.85 - out.length()) * 0.6 + 0.08, out.y), tone)
		m.rotation = Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))
	# A bearing glints, a hound's eyes show between the parts, and the rest stays dark.
	var glint := RoomBuilder.box(node, Rect2(-0.09, 0.3, 0.18, 0.18), 0.62, 0.18, Color("fff2c0"))
	RoomBuilder._glow(glint, {"good": Color("ffd23f"), "hound": Color("ff3b20"), "junk": Color.BLACK}[pile.kind], 0.0)
	glint.visible = pile.kind != "junk"
	if pile.kind == "hound":
		glint.position += Vector3(-0.12, -0.25, 0.35)
		var other := glint.duplicate() as MeshInstance3D
		other.position.x += 0.26
		node.add_child(other)
	_glints.append(glint)


func _show_piles(delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var near_hound := false
	for i in _piles.size():
		var pile: Dictionary = main.sim.place.piles[i]
		_piles[i].scale.y = 0.18 if Digs.is_dug(main.sim, pile) else 1.0
		var dug := Digs.is_dug(main.sim, pile)
		_glints[i].get_parent().get_child(-1).visible = not dug and pile.kind != "junk"
		_glints[i].visible = not dug and pile.kind != "junk"
		var beat := fmod(now + i * 0.63, 1.9)
		(_glints[i].material_override as StandardMaterial3D).emission_energy_multiplier = (5.0 if beat < 0.22 else 0.25) if pile.kind == "good" else 1.2 + sin(now * 2.0 + i)
		if pile.kind == "hound" and not dug:
			var close: bool = pile.pos.distance_to(main.player().pos) < 8.0
			near_hound = near_hound or close
			_piles[i].position.x = pile.pos.x + (sin(now * 40.0) * 0.03 if close and fmod(now, 3.0) < 0.7 else 0.0)
	for d: Dictionary in main.sim.place.digs.values():
		var pile: Node3D = _piles[main.sim.place.piles.find(d.pile)]
		pile.rotation.y = sin(now * 18.0) * 0.06
	_growl_in -= delta
	if near_hound and _growl_in <= 0.0:
		_growl_in = 3.0
		main.sounds.play("growl")


# --- The depot -------------------------------------------------------------------

func _shutter(r: Rect2) -> void:
	var stripe := RoomBuilder.box(self, r.grow(-0.1), 0.0, 0.025, Color("d8a02c"))
	RoomBuilder._glow(stripe, Color("d8a02c"), 0.35)
	var wide := main.sim.arena.runs_wide(r)
	var door := Node3D.new()
	add_child(door)
	_shutters.append(door)
	var slab := r.grow_individual(0, -0.7, 0, -0.7) if wide else r.grow_individual(-0.7, 0, -0.7, 0)
	RoomBuilder.box(door, slab, 0.0, 1.7, Color("6c757e"))
	for i in 5:
		RoomBuilder.box(door, slab.grow(0.04), 0.12 + i * 0.34, 0.07, Color("464e56"))
	RoomBuilder._glow(RoomBuilder.box(door, slab.grow(0.05), 1.55, 0.12, Color("d8a02c")), Color("d8a02c"), 0.8)
	door.position.y = 5.0
	door.visible = false


func _lever(at: Vector2) -> void:
	RoomBuilder.box(self, Rect2(at - Vector2(0.35, 0.25), Vector2(0.7, 0.5)), 0.0, 1.1, Color("39424c"))
	RoomBuilder.box(self, Rect2(at + Vector2(0.1, -0.05), Vector2(0.1, 0.1)), 1.1, 0.5, Color("c0392b"))
	var light := RoomBuilder.box(self, Rect2(at + Vector2(-0.28, 0.23), Vector2(0.56, 0.06)), 0.6, 0.25, Color("30363f"))
	RoomBuilder._glow(light, Color("ffb13c"), 1.8)
	_levers.append(light)


func _show_depot(delta: float) -> void:
	var arena := main.sim.arena
	for i in _shutters.size():
		if arena.shutters[i].down:
			_shutters[i].visible = true
			if _shutters[i].position.y > 0.0:
				_shutters[i].position.y = maxf(0.0, _shutters[i].position.y - delta * 14.0)
				if _shutters[i].position.y == 0.0:
					main.sounds.play("slam")
					main._shake = maxf(main._shake, 0.3)
		elif _shutters[i].visible:  # up again, for the next chase
			_shutters[i].visible = false
			_shutters[i].position.y = 5.0
	for i in _levers.size():
		(_levers[i].material_override as StandardMaterial3D).emission = Color("5dff9a") if Thief.lever_shutter(arena, arena.marks.lever[i]).down else Color("ffb13c")
	var letters: Array = main.sim.place.letters
	for i in LETTERS:
		_letters[i].visible = i < letters.size()
		if i < letters.size():
			var l: Dictionary = letters[-1 - i]
			_letters[i].position = Vector3(l.pos.x, 0.04, l.pos.y)
			_letters[i].rotation.y = float(l.tick) * 1.7


# --- The glasshouse ----------------------------------------------------------------

func _build_hunt() -> void:
	var at: Vector2 = main.sim.arena.marks.lamp[0].pos
	RoomBuilder.box(self, Rect2(at - Vector2(0.4, 0.4), Vector2(0.8, 0.8)), 0.0, 0.7, Color("6e6a5c"))
	_lamp = Node3D.new()
	add_child(_lamp)
	RoomBuilder.box(_lamp, Rect2(-0.16, -0.16, 0.32, 0.32), 0.0, 0.06, Color("4a3c22"))
	RoomBuilder._glow(RoomBuilder.box(_lamp, Rect2(-0.12, -0.12, 0.24, 0.24), 0.06, 0.34, Color("ffe2a0")), Color("ffc04a"), 3.5)
	RoomBuilder.box(_lamp, Rect2(-0.16, -0.16, 0.32, 0.32), 0.4, 0.06, Color("4a3c22"))
	var light := OmniLight3D.new()
	light.position.y = 1.0
	light.light_color = Color("ffc870")
	light.omni_range = 7.0
	light.light_energy = 2.4
	_lamp.add_child(light)
	_cone = MeshInstance3D.new()
	_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cone.material_override = _flat(Color(1, 1, 1, 0.2))
	add_child(_cone)
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.985
	torus.outer_radius = 1.0
	torus.rings = 48
	_ring.mesh = torus
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.material_override = _flat(Color(1, 1, 1, 0.35))
	add_child(_ring)
	_sign = RoomBuilder._sign(self, Vector2.ZERO, "", Color("ffd23f"), 3.4)
	_sign.font_size = 150


static func _flat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = color
	return mat


func _show_hunt() -> void:
	var place := main.sim.place
	var p := main.player()
	var carrier := main.sim.find(place.lamp) if place.lamp > 0 else null
	var spot: Vector2 = main.sim.arena.marks.lamp[0].pos
	_lamp.visible = place.lamp >= 0
	_lamp.position = Vector3(spot.x, 0.7, spot.y)
	if carrier and main.views.has(carrier.id):
		_lamp.position = (main.views[carrier.id] as ActorView).position + Vector3(0.45, 0.9, 0)
	# How far your steps carry: a faint ring, brighter when the ground is loud.
	var loud := Hunter.noise(main.sim, p)
	_ring.visible = loud > 0.0 and main.views.has(p.id)
	if _ring.visible:
		_ring.position = (main.views[p.id] as ActorView).position + Vector3.UP * 0.06
		var size := lerpf(_ring.scale.x, loud, 0.2)
		_ring.scale = Vector3(size, 1, size)
		(_ring.material_override as StandardMaterial3D).albedo_color = Color("ff9a5a", 0.6) if loud > 9.0 else Color("cfe8ff", 0.25)
	var e := main.sim.find(place.hunter)
	var shown := e != null and main.views.has(e.id) and main.sim.can_see(p, e)
	_cone.visible = shown
	_sign.visible = shown
	if not shown:
		return
	var at := (main.views[e.id] as ActorView).position
	_sign.position = at + Vector3.UP * 3.6
	var hunting: bool = place.mode == Hunter.Mode.CHASE
	_sign.text = "!" if hunting else "?" if place.mode != Hunter.Mode.WALK or place.alert > 0.15 else ""
	_sign.modulate = Color("ff4a3c") if hunting else Color("ffd23f")
	(_cone.material_override as StandardMaterial3D).albedo_color = Color("ff4a3c", 0.24) if hunting else Color("ffd23f", 0.22) if _sign.text else Color("fff6d8", 0.13)
	_cone.position = Vector3(e.pos.x, 0.07, e.pos.y)
	_cone.mesh = _fan(main.sim.arena, e)


## The ground it can see: a fan cut off by walls.
func _fan(arena: Arena, e: SimActor) -> ArrayMesh:
	var rules := Errands.rules("hunter")
	var angle := deg_to_rad(float(rules.sight_angle))
	var reach := float(rules.sight) * float(main.player().pace_now().notice)
	var points := PackedVector3Array()
	var last := Vector2.ZERO
	var steps := 28
	for i in steps + 1:
		var way := e.facing.rotated(lerpf(-angle, angle, i / float(steps)))
		var far := reach
		for r in arena.tall:
			var hit := Arena.crossing(e.pos, e.pos + way * reach, r)
			if hit.x >= 0.0:
				far = minf(far, hit.x * reach)
		if i > 0:
			points.append_array([Vector3.ZERO, Vector3(last.x, 0, last.y), Vector3(way.x * far, 0, way.y * far)])
		last = way * far
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


# --- Every frame -------------------------------------------------------------------

func _process(delta: float) -> void:
	if main.sim.arena != _arena:
		return
	match Errands.kind(main.sim):
		"surge":
			_show_nodes()
		"dig":
			_show_piles(delta)
		"thief":
			_show_depot(delta)
		"hunter":
			_show_hunt()


func show_event(e: Dictionary) -> void:
	if e.type == "tide":
		if _coast and e.landed:
			_coast.landed(e)
		if main.player().pos.distance_to(e.pos) < 26.0:
			main.sounds.play("heavy" if e.landed else "raise")
			if e.landed:
				main._shake = maxf(main._shake, 0.35)
		return
	if _road or _coast:
		match str(e.type):
			"lamps":
				_road.light_up(e.stretch)
				main.sounds.play("power")
			"chore", "find":
				main.sounds.play("beacon")
				Effects.arc(self, GameMain.to_world(main.sim.find(e.actor).pos) + Vector3.UP * 0.2, Vector2.RIGHT, 2.4, 360.0, Color("ffd488"))
			"wakes":
				main.sounds.play("alarm")
				main._shake = maxf(main._shake, 0.7)
				if main.views.has(e.actor):
					Effects.arc(self, (main.views[e.actor] as ActorView).position + Vector3.UP * 0.3, Vector2.RIGHT, 7.0, 360.0, Color("fff3c0"))
		return
	if _exchange:
		_exchange.show_event(e)
	if e.type == "crash":
		if _heist:
			_heist.show_event(e)
		return
	if e.type in ["shock", "sip", "cannon"]:
		if _den:
			_den.show_event(e)
		elif _academy:
			_academy.show_event(e)
		return
	var view: ActorView = main.views.get(e.actor)
	if view == null:
		return
	match str(e.type):
		"node":
			var at: Vector2 = Surge.spots(_arena)[e.node].pos
			Effects.arc(self, GameMain.to_world(at) + Vector3.UP * 0.2, Vector2.RIGHT, 3.0, 360.0, node_color(main, e.node))
			main.sounds.play("heavy")
		"surge":
			for spot in Surge.spots(_arena):
				if spot.pos.distance_to(main.player().pos) < 45.0:
					Effects.arc(self, GameMain.to_world(spot.pos) + Vector3.UP * 0.3, Vector2.RIGHT, 7.0, 360.0, Color("fff3c0"))
			main.sounds.play("slam")
			main._shake = maxf(main._shake, 0.8)
		"smoke":
			for i in 14:
				_puff(view.position + Vector3(randf_range(-1, 1), 0.5, randf_range(-1, 1)) * float(e.radius) * 0.5)
			main.sounds.play("heavy")
		"corner":
			Effects.number(self, view.position + Vector3.UP * 2.6, "!", Color("ff7a4d"))
			main.sounds.play("alarm")
		"spotted":
			if not e.has("unsure"):
				main.sounds.play("alarm")
				main._shake = maxf(main._shake, 0.3)
		"caught":
			main.sounds.play("heavy")
			main._shake = maxf(main._shake, 0.6)


func _puff(at: Vector3) -> void:
	var ball := SphereMesh.new()
	ball.radius = 0.7
	ball.height = 1.4
	var m := MeshInstance3D.new()
	m.mesh = ball
	m.position = at
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := _flat(Color(0.75, 0.75, 0.78, 0.55))
	m.material_override = mat
	add_child(m)
	var t := m.create_tween()
	t.tween_property(m, "scale", Vector3.ONE * 2.4, 1.3)
	t.parallel().tween_property(mat, "albedo_color:a", 0.0, 1.3)
	t.tween_callback(m.queue_free)
