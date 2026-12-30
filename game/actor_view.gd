class_name ActorView
extends Node3D
## Body, health bar and lamp for one actor. Wardrobe makes the body and Figure moves it.

const COLORS := {"bruiser": Color("ffb03a"), "operator": Color("4aa8ff"), "breaker": Color("b07cff"), "paragon": Color("fff0c0"), "stray": Color("a08a6a"),
	"grunt": Color("d0823c"), "regular": Color("d94f3d"), "elite": Color("ff2d6f"), "boss": Color("b01030")}
const SIZES := {"stray": 0.75, "grunt": 0.9, "elite": 1.2, "boss": 1.55}

var shown_outfit := ""  # rebuilt when gear changes
var _ring: MeshInstance3D
var _bar: Node3D
var _fill: MeshInstance3D
var _back: MeshInstance3D
var _light: OmniLight3D
var _mark: RankMark  # only on enemies
var _body: Node3D
var _cracks: Array[MeshInstance3D] = []
var _barrier: MeshInstance3D
var _figure: Figure
var _who: SimActor
var _last := Vector3.INF
var _plate: MeshInstance3D  # a guard, shown while it is up
var _swing_time := 1.0  # seconds since the last swing
var _swing_side := 1.0
var _early := false
var _cast := ""  # the last skill shown, and when
var _cast_at := 0
var _local := false
var _flash := 0.0
var _knock := Vector3.ZERO
var _soar := 0.0
var _soar_long := 1.0
var _soar_to := Vector3.ZERO
var _stone := ""
var _loading := ""  # the spell that is on its way


## Changes whenever something visible about the actor's gear does.
static func outfit(a: SimActor) -> String:
	var text := a.origin + a.look + a.folk + a.arch
	for slot: String in ["main", "off", "body", "head", "back", "arms", "feet"]:
		if a.worn.has(slot):
			text += "/%s%d" % [a.worn[slot].family, a.worn[slot].kindled() if a.worn[slot].family == "lanternbrand" else a.worn[slot].tier]
	return text + ("|%s" % [a.face.values()] if a.face else "")


func setup(a: SimActor, is_local: bool) -> void:
	_local = is_local
	_who = a
	_last = Vector3.INF
	position = GameMain.to_world(a.pos)
	for c in get_children():
		c.queue_free()
	_plate = null
	_mark = null
	shown_outfit = outfit(a)
	var color: Color = COLORS.get(a.tier if a.team == 1 else a.origin, Color.WHITE)
	if a.team == 0 and not is_local and not a.is_player:
		color = Color("63d69a")
	_body = Node3D.new()
	var local := Folk.def(a.folk) if a.look == "" else {}
	if local:
		color = Folk.color(a)
	var kind: Dictionary = GameData.enemies.variants.kinds.get(a.variant, {})
	if kind:
		color = Color(str(kind.color))
	_body.scale = Vector3.ONE * SIZES.get(a.tier, 1.0) * float(kind.get("size", 1.1 if kind else 1.0))
	add_child(_body)
	_figure = Figure.new(Wardrobe.of(a, color, shown_outfit + "|%s %s" % [a.tier, a.display_name if a.is_player else str(a.id % 4)]))
	_body.add_child(_figure)
	if a.look in ["nell", "replacement operator", "commandant"]:
		_plate = _mesh(_body, _box(Vector3(1.15, 1.35, 0.06)), Vector3(0, 1.0, -0.85), Color("ffd23f" if a.look == "commandant" else "5fa8ff", 0.45), 1.3)
		(_plate.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var torus := TorusMesh.new()
	torus.inner_radius = 0.6
	torus.outer_radius = 0.72
	_ring = _mesh(self, torus, Vector3(0, 0.05, 0), Color("ffe27a"), 2.0)
	var sphere := SphereMesh.new()
	sphere.radius = 0.95
	sphere.height = 1.9
	_barrier = _mesh(self, sphere, Vector3(0, 0.9, 0), Color(0.6, 0.45, 1.0, 0.22), 0.4)
	var shine := ShaderMaterial.new()
	shine.shader = load("res://game/barrier.gdshader")
	_barrier.material_override = shine
	_barrier.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The camera never turns, so the bar can simply share its rotation.
	_bar = Node3D.new()
	_bar.position.y = 2.2 * maxf(1.0, SIZES.get(a.tier, 1.0))
	_bar.rotation_degrees = Vector3(-35.264, 45, 0)
	add_child(_bar)
	_back = _bar_quad(Vector2(1.28, 0.2), Color("0b0e12"), 1)
	_fill = _bar_quad(Vector2(1.2, 0.12), Color("5fd07a") if a.team == 0 else Color("ff5a3c"), 2)
	if a.is_player:  # a player's is drawn on the screen, over everything in the world (see Nameplates)
		_back.layers = 0
		_fill.layers = 0
	if a.team == 1:
		_mark = RankMark.new(a.rank(), a.tier)
		_mark.position.y = 0.36
		_bar.add_child(_mark)
	if a.is_player and not is_local:
		var name_tag := Label3D.new()
		name_tag.text = a.display_name
		name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		name_tag.font_size = 44
		name_tag.outline_size = 12
		name_tag.modulate = Color("8dffb0")
		name_tag.position.y = 2.65
		Nameplates.adopt(name_tag)
		add_child(name_tag)
	_light = OmniLight3D.new()
	_light.position = Vector3(0.35, 3.2, 0)
	_light.light_color = Color("ffe9c4")
	_light.light_specular = 0.0  # or water and wet floors mirror it as a white ball
	_light.shadow_enabled = a.team == 0
	add_child(_light)


## Where a shot leaves the pistol, or a Spike the fingertips.
func muzzle() -> Vector3:
	if _figure.plan.get("off_kind", "") == "jack":
		return (_figure.bones.fore_l as Node3D).global_transform * Vector3(0, -0.5, 0)
	if _figure.bones.has("off"):
		return (_figure.bones.off as Node3D).global_transform * Vector3(0, 0.08, -0.5)
	return _figure.global_transform * (_figure.plan.get("muzzle", Vector3(-0.42, 1.05, -0.72)) as Vector3)


static func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


func _mesh(parent: Node3D, mesh: Mesh, at: Vector3, color: Color, emission: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = at
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if emission > 0.0:
		mat.emission_enabled = true
		mat.emission = Color(color, 1.0)
		mat.emission_energy_multiplier = emission
	m.material_override = mat
	parent.add_child(m)
	return m


## Where the life bar is on the screen, or nothing while it is hidden.
func bar_on(camera: Camera3D) -> Rect2:
	if _back == null or not _back.is_visible_in_tree():
		return Rect2()
	var from := camera.unproject_position(_back.to_global(Vector3(-0.64, 0.1, 0)))
	var to := camera.unproject_position(_back.to_global(Vector3(0.64, -0.1, 0)))
	return Rect2(from, to - from).abs()


func _bar_quad(size: Vector2, color: Color, order: int) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	var m := _mesh(_bar, quad, Vector3.ZERO, color, 0.0)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := m.material_override as StandardMaterial3D
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.no_depth_test = true
	mat.render_priority = order
	return m


## Draws your own character ahead of the simulation, so input shows on the next frame.
## Any difference is blended away instead of snapping.
func predict(a: SimActor, velocity: Vector2, ahead: Vector2, arena: Arena, delta: float, far := false, bodies: Array[Vector2] = []) -> void:
	var drawn := Vector2(position.x, position.z)
	var truth := a.pos + ahead
	if drawn.distance_to(truth) > 3.0:
		drawn = a.pos
	drawn += velocity * delta
	# Over a line the truth itself wobbles a little. While you walk, small differences are taken in slowly so they never show.
	var pull := 12.0
	if far:
		pull = 1.5 if velocity != Vector2.ZERO and drawn.distance_to(truth) < 0.6 else 7.0
	drawn = drawn.lerp(truth, 1.0 - exp(-pull * delta))
	for body in bodies:  # enemies in the way stop you at once here too
		drawn += Simulation.into_body(drawn, body)
	position = GameMain.to_world(arena.resolve(drawn, GameData.num("actor_radius"), false))


## Starts a swing on the click itself; the matching simulation event then does not repeat it.
func swing_now() -> void:
	swing()
	_early = true


## The move for a skill, with a light in the hand of whoever casts it.
func perform(skill: String, seconds := 0.0, on_friend := false) -> void:
	# One cast can reach several people. The first of them, usually yourself, decides.
	if not visible or not Gestures.SKILLS.has(skill) or (skill == _cast and Time.get_ticks_msec() - _cast_at < 100):
		return
	_cast = skill
	_cast_at = Time.get_ticks_msec()
	_figure.act("give" if on_friend and skill in Gestures.GIFTS else Gestures.SKILLS[skill], seconds)
	if Gestures.LIGHTS.has(skill):
		Effects.glow(self, _figure, Gestures.LIGHTS[skill], maxf(0.4, seconds))


## Any other move, by its own name.
func gesture(what: String, seconds := 0.0) -> void:
	if visible:
		_figure.act(what, seconds)


## A blade or a shield in the way. Your own swing goes first.
func parried() -> void:
	if visible and _swing_time > 0.22 and _figure.move in ["", "parry", "block"]:
		_figure.act("block" if _figure.plan.get("off_kind", "") == "shield" else "parry")


## Plays the strike itself. The wind-up before it follows the simulation's attack timer.
func swing() -> void:
	if _early and _swing_time < 0.15:
		_early = false
		return
	_early = false
	if _figure.move and Gestures.uses_weapon(_figure.move):  # the other hand can finish its spell
		_figure.stop(true)
	_swing_time = 0.0
	_swing_side = -_swing_side


func struck(from: Vector3, heavy: bool) -> void:
	_flash = 1.0
	_knock = (position - from).normalized() * (0.32 if heavy else 0.16)


func _pose(a: SimActor, delta: float) -> void:
	const STRIKE := 0.1
	const REST := 0.9
	var angle: float
	if _swing_time < STRIKE:
		angle = lerpf(-1.5, 1.4, ease(_swing_time / STRIKE, 0.5)) * _swing_side
	else:
		# Draw back toward the next swing's starting side as the timer fills.
		var ready := smoothstep(0.35, 1.0, a.attack_progress / Simulation.TICKS_PER_SECOND) if a.attacking else 0.6 if a.is_player and a.stands_ground() and a.combat_ticks > 0 else 0.0
		var settle := smoothstep(STRIKE, STRIKE + 0.18, _swing_time)
		angle = lerpf(lerpf(1.4, REST, settle), 1.5, ready) * _swing_side
	var moved := Vector3.ZERO if _last == Vector3.INF else position - _last
	_last = position
	var speed := minf(moved.length() / maxf(delta, 0.001), 12.0)
	var ahead := moved.normalized().dot(-_body.global_basis.z.normalized()) if speed > 0.3 else 1.0
	var fights := a.attacking or _swing_time < 1.0 or a.combat_ticks > 0 or a.habit == "guard"
	if a.dash_target != 0 and a.is_player:
		_figure.act(Gestures.SKILLS.get(a.dash_move, "rush"))
	elif _figure.move in ["rush", "leap"]:
		_figure.stop()
	_figure.dazed = a.stun_ticks > 0 and a.habit != "still"
	if _figure.dazed and _figure.move in ["raise", "weave", "aim", "load"]:
		_figure.stop()  # spoiled
	_figure.pose(delta, speed / _body.scale.x, ahead, angle, fights, 0.32 if a.habit in ["rest", "done"] else 0.16 if a.sneaking else 0.0)


## The view of somebody who is gone. Those who were beaten in sight fall over first.
## While Scab works, cracks glow red on skin and chrome alike.
func _show_scab(a: SimActor) -> void:
	var on := a.find_buff("scab") != null
	if on and _cracks.is_empty():
		for spot: Array in [["torso", Vector3(0.1, 0.4, -0.23), 0.5], ["torso", Vector3(-0.08, 0.26, -0.24), -0.7], ["torso", Vector3(0.06, 0.38, 0.24), 0.9], ["fore_r", Vector3(0.0, -0.14, -0.09), 0.4], ["fore_l", Vector3(0.0, -0.16, -0.09), -0.5], ["head", Vector3(0.07, 0.12, -0.15), 0.6]]:
			var bone: Node3D = _figure.bones.get(spot[0])
			if bone:
				for turn: float in [0.0, 1.3]:
					var m := _mesh(bone, _box(Vector3(0.022, 0.17, 0.02)), spot[1] + Vector3(turn * 0.03, turn * 0.07, 0), Color("ff3a2c"), 3.5)
					m.rotation.z = spot[2] + turn
					_cracks.append(m)
	for m in _cracks:
		if is_instance_valid(m):
			m.visible = on


func leave() -> void:
	if not visible or _who.alive or _who.hp > 0.0:
		queue_free()
		return
	for extra: Node3D in [_bar, _ring, _barrier, _light]:
		extra.hide()
	_figure.flash(0.0)
	var way := 1.0 if _who.id % 2 else -1.0
	var t := create_tween()
	t.tween_property(_body, "rotation:x", PI / 2.0 * way, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(_body, "position:y", 0.16, 0.38)
	t.tween_interval(0.5)
	t.tween_property(_body, "position:y", -0.6, 0.45)
	t.tween_callback(queue_free)


## Straight up, then down on the marked spot. The simulation moves it there when it lands; until then this only looks so.
func soar(seconds: float, to: Vector3) -> void:
	_soar = seconds
	_soar_long = seconds
	_soar_to = to


func _fly(a: SimActor, delta: float) -> void:
	if _soar <= 0.0:
		return
	_soar = maxf(0.0, _soar - delta)
	if a.cast_routine != "dive" and _soar_long - _soar > 0.2:
		_soar = 0.0  # knocked out of the air, or already down
		return
	var k := 1.0 - _soar / _soar_long
	var down := smoothstep(0.78, 1.0, k)
	_body.position = (_soar_to - position) * smoothstep(0.35, 1.0, k) + Vector3.UP * 7.0 * ease(minf(1.0, k / 0.5), 0.4) * (1.0 - down * down)


## A statue: as still as stone, and gray with dust while it sleeps.
func _show_stone(a: SimActor) -> void:
	if a.statue == _stone:
		return
	_stone = a.statue
	var dust: StandardMaterial3D = null
	if _stone:
		dust = StandardMaterial3D.new()
		dust.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dust.albedo_color = Color(0.62, 0.58, 0.5, 0.72) if _stone == "asleep" else Color(0.7, 0.76, 0.8, 0.25)
	_figure.cover(dust)


func sync(a: SimActor, alpha: float, seen: bool, selected: bool, delta: float, threat := Threat.NONE, named := false, fight := false) -> void:
	if not _local:
		var here := GameMain.to_world(a.prev_pos.lerp(a.pos, alpha))
		if position != here:  # moving somebody moves every part of them, so only those who walk
			position = here
	if visible != seen:
		visible = seen
	if not seen:  # nobody watches, so nothing else has to change
		_last = Vector3.INF
		_flash = 0.0
		return
	if _mark:
		var who := a.display_name if selected and fight else "%s\n%s" % [a.display_name, GameData.rank_names[a.rank()]]
		_mark.show_threat(threat, who, named, fight and not named)
		_back.visible = named or a.hp < a.health_max  # unhurt enemies need no bar
		_fill.visible = _back.visible
		(_ring.material_override as StandardMaterial3D).albedo_color = Threat.COLORS[threat]
		(_ring.material_override as StandardMaterial3D).emission = Threat.COLORS[threat]
	_body.rotation.y = lerp_angle(_body.rotation.y, atan2(-a.facing.x, -a.facing.y), 1.0 - exp(-22.0 * delta))
	_swing_time += delta
	_flash = maxf(0.0, _flash - delta * 7.0)
	_knock = _knock.lerp(Vector3.ZERO, 1.0 - exp(-14.0 * delta))
	_body.position = _knock
	_body.rotation.z = sin(Time.get_ticks_msec() * 0.03) * 0.16 if a.stun_ticks > 0 and a.habit != "still" else 0.0
	if _plate:
		_plate.visible = a.habit == "guard" and a.stun_ticks == 0
	if a.habit == "limp":
		_body.rotation.z = sin(Time.get_ticks_msec() * 0.012) * 0.2
	_figure.flash(_flash)
	_fly(a, delta)
	_show_stone(a)
	_show_scab(a)
	if a.spell != _loading:
		_loading = a.spell
		if _loading == "blast" and a.spikes():
			gesture("load", Spells.seconds("blast"))
	if a.statue:
		_last = position
	else:
		_pose(a, delta)
	if a.look in ["gardener", "target dummy"]:
		_bar.visible = false
	_ring.visible = selected
	_barrier.visible = a.barrier > 0.0
	var share := clampf(a.hp / a.health_max, 0.001, 1.0)
	_fill.scale.x = share
	_fill.position.x = -0.6 * (1.0 - share)
	var radius := a.buff_sum("light_radius")
	_light.visible = a.team == 0 and a.owner_id == 0
	_light.omni_range = radius + 2.0 if radius > 0 else 4.0
	_light.light_energy = 4.0 if radius > 0 else 0.8
