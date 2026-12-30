class_name RoomBuilder
extends RefCounted
## Gray-box visuals made from the map data. Everything goes under one node, so a map can be swapped.


static func build(arena: Arena) -> Node3D:
	var parent := Node3D.new()
	arena.without_shrine(func() -> void: _fill(parent, arena))
	return parent


static func _fill(parent: Node3D, arena: Arena) -> void:
	var floor_color := Color(str(arena.data.get("floor", "4a4f58")))
	var wall_color := Color(str(arena.data.get("wall", "565d68")))
	var light_color := Color(str(arena.data.get("light", "b9ffe9")))
	_surroundings(parent, arena, light_color)
	var h := arena.half
	var slab := 0.01 if arena.data.has("plan") else 0.2
	var looks: Dictionary = arena.data.get("surface", {})
	match str(arena.data.get("look", "")) if arena.land else "":
		"grow":
			CaveView.ground(parent, arena)
		"cornices":
			CorniceView.ground(parent, arena)
		"breakwater":
			CoastView.ground(parent, arena)
		"spincycle", "sealedlot":
			HallsView.ground(parent, arena)
		"unbuilt":
			SuburbView.ground(parent, arena)
		"fallentower", "stadium", "starport", "overlook":
			DimsView.ground(parent, arena)
	for part in ([] as Array[Rect2] if arena.land else Subway.around(Rect2(-h, -h, h * 2, h * 2), Subway.trench(arena))):
		var ground := box(parent, part, -slab, slab, floor_color)
		if looks.has("floor"):
			ground.material_override = Surface.make(looks.floor, floor_color, looks.get("size", 1.0), looks.get("wet", 0.0), looks.get("grime", 0.5))
	for r in ([] as Array[Rect2] if arena.land else arena.solid_ground):
		(box(parent, r, 0.0, 0.02, Color("020305")).material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for r in arena.low:
		if not Scenery.low(parent, r, arena, wall_color):
			box(parent, r.grow(-0.05), 0.0, 1.0, wall_color.lightened(0.2))
	var text_map := not arena.data.has("half_size")
	var rim := h - arena.margin * Arena.CELL
	for r in arena.tall:
		if r in arena.trains or r in arena.buildings or arena.is_door(r):
			continue
		# The two walls nearest the camera are left out, so nothing hides the edge rooms.
		if text_map and ((is_equal_approx(r.end.x, rim) and r.size.x <= Arena.CELL) or (is_equal_approx(r.end.y, rim) and r.size.y <= Arena.CELL)):
			continue
		wall(parent, arena, r, 0.45 if _hides_room(arena, r) else 1.5 if text_map else 2.4)
	if not text_map:
		for edge: Rect2 in [Rect2(-h - 0.5, -h - 0.5, h * 2 + 0.5, 0.5), Rect2(-h - 0.5, -h, 0.5, h * 2)]:
			if looks.has("wall"):
				Surface.box(parent, edge, 0.0, 3.0, looks.wall, wall_color)
				Dressing.cap(parent, edge, 3.0, Color(str(looks.get("cap", "6a7480"))))
			else:
				box(parent, edge, 0.0, 3.0, Color("3d434c"))
	for d in ([] as Array[Dictionary] if arena.land else arena.districts):
		for part in Subway.around(d.rect, Subway.trench(arena).intersection(d.rect)):
			Surface.box(parent, part, 0.0, 0.012, d.get("kind", "concrete"), Color(str(d.floor)).lightened(0.2), d.get("size", 1.0), 0.3)
	if RoadView.look_of(arena) == "road" or arena.enemy_land:
		pass  # the lamps of the road come and go, and these streets are part of the land
	elif arena.safe_too:
		_street(parent, arena)
	elif not arena.data.has("safe"):
		var safe := arena.safe_zone.grow(-0.1)
		Surface.box(parent, safe, 0.0, 0.03, "paving", Color("3c7a6e"), 1.0, 0.3, 0.3)
		for edge: Rect2 in [Rect2(safe.position, Vector2(safe.size.x, 0.12)), Rect2(safe.position.x, safe.end.y - 0.12, safe.size.x, 0.12), Rect2(safe.position, Vector2(0.12, safe.size.y)), Rect2(safe.end.x - 0.12, safe.position.y, 0.12, safe.size.y)]:
			_glow(box(parent, edge, 0.03, 0.03, Color("2d9f88")), Color("2fd0ac"), 1.1)
		_lamp(parent, arena.safe_zone.get_center(), Color("b9ffe9"), 11.0, 5.0, true)
	if arena.no_magic.has_area():
		# Violet stone with a glowing line around it, so you see where your buffs end.
		var ring := arena.no_magic
		Surface.box(parent, ring, 0.0, 0.03, "paving", Color("575070"), 1.3, 0.35, 0.4)
		for edge: Rect2 in [Rect2(ring.position, Vector2(ring.size.x, 0.12)), Rect2(ring.position.x, ring.end.y - 0.12, ring.size.x, 0.12), Rect2(ring.position, Vector2(0.12, ring.size.y)), Rect2(ring.end.x - 0.12, ring.position.y, 0.12, ring.size.y)]:
			_glow(box(parent, edge, 0.03, 0.03, Color("8f78e0")), Color("a08aff"), 1.1)
	for s in ([] as Array[Dictionary] if arena.data.has("veils") or RoadView.look_of(arena) == "road" or arena.data.get("look", "") == "shift" else arena.spawns):
		_lamp(parent, s.pos, light_color.lerp(Color.WHITE, 0.35), 12.0, 2.2, false)
	for e in arena.exits:
		if e.has("next"):  # RiftView draws that one
			continue
		_glow(box(parent, Rect2(e.pos - Vector2(0.9, 0.9), Vector2(1.8, 1.8)), 0.0, 0.06, Color("8a6cff")), Color("8a6cff"), 1.4)
		_sign(parent, e.pos, e.get("name", GameData.maps[e.to].name), Color("cbbcff"), 1.3)
	for s in arena.shut:
		box(parent, Rect2(s.pos - Vector2(0.9, 0.9), Vector2(1.8, 1.8)), 0.0, 0.05, Color("3a332c"))
		_sign(parent, s.pos, s.name, Color("8d8a86"), 1.3)
	for n in arena.npcs:
		_person(parent, n)
	Scenery.dress(parent, arena)
	Dressing.dress(parent, arena)


const SILL := 0.8


## Where the walls of this area have glass in them.
static func panes(arena: Arena) -> Array[Rect2]:
	var all: Array[Rect2] = []
	for w: Array in arena.data.get("windows", []):
		all.append(Rect2(arena._spot([w[0], w[1]]) - Vector2.ONE * Arena.CELL / 2.0, Vector2(w[2], w[3]) * Arena.CELL))
	return all


## The wall on both sides, a low sill in between, and glass over it. You look through it, nothing else gets through.
static func _wall_with_window(parent: Node3D, arena: Arena, r: Rect2, pane: Rect2, height: float) -> void:
	var tall_way := r.size.y > r.size.x
	var before := Rect2(r.position, Vector2(r.size.x, pane.position.y - r.position.y) if tall_way else Vector2(pane.position.x - r.position.x, r.size.y))
	var from := Vector2(r.position.x, pane.end.y) if tall_way else Vector2(pane.end.x, r.position.y)
	for part: Rect2 in [before, Rect2(from, r.end - from)]:
		if part.size.x > 0.05 and part.size.y > 0.05:
			wall(parent, arena, part, height)
	wall(parent, arena, pane, SILL)
	var middle := pane.get_center()
	var thin := Vector2(0.08, pane.size.y) if tall_way else Vector2(pane.size.x, 0.08)
	var glass := box(parent, Rect2(middle - thin / 2.0, thin), SILL, height - SILL - 0.1, Color("9fe0f0"))
	var mat := glass.material_override as StandardMaterial3D
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color.a = 0.22
	mat.roughness = 0.2
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var frame := Color("d8d2dc")
	var bar := Vector2(0.16, pane.size.y) if tall_way else Vector2(pane.size.x, 0.16)
	for at: float in [SILL, height - 0.12]:
		box(parent, Rect2(middle - bar / 2.0, bar), at, 0.12, frame)
	for share: float in [0.0, 0.5, 1.0]:
		var post := pane.position + pane.size * share
		var spot := Vector2(middle.x, post.y) if tall_way else Vector2(post.x, middle.y)
		box(parent, Rect2(spot - Vector2(0.08, 0.08), Vector2(0.16, 0.16)), SILL, height - SILL, frame)


## One wall, in the stone and colors of its area.
static func wall(parent: Node3D, arena: Arena, r: Rect2, height: float) -> void:
	for pane in panes(arena):
		if height > SILL and r.encloses(pane):
			_wall_with_window(parent, arena, r, pane, height)
			return
	var usual := Color(str(arena.data.get("wall", "565d68")))
	var looks: Dictionary = arena.data.get("surface", {})
	var own := Themes.wall_color(arena, r.get_center(), usual)
	var m := box(parent, r, 0.0, height, own)
	if looks.has("wall"):
		m.material_override = Surface.make(looks.wall, own, looks.get("wall_size", 1.0), 0.0, looks.get("grime", 0.5))
	if looks.has("cap"):
		Dressing.cap(parent, r, height, Color(str(looks.cap)) if own == usual else own.lightened(0.18))


## A safe street: pale paving, a green line where it ends, and lamps all along it.
static func _street(parent: Node3D, arena: Arena) -> void:
	for r: Rect2 in [arena.safe_zone] + arena.safe_too:
		Surface.box(parent, r, 0.0, 0.02, "paving", Color("6a6f70"), 1.0, 0.6)
		var wide := r.size.x > r.size.y
		for side in 2:
			# Not across the junction with another street.
			var cuts: Array[float] = [0.0, r.size.x if wide else r.size.y]
			for other: Rect2 in [arena.safe_zone] + arena.safe_too:
				# A street that only touches this side from within leaves the far side whole.
				var line := side * (r.size.y if wide else r.size.x) + (r.position.y if wide else r.position.x)
				var past := other.position.y < line - 0.1 and other.end.y > line + 0.1 if wide else other.position.x < line - 0.1 and other.end.x > line + 0.1
				if other != r and other.intersects(r) and past:
					cuts.append_array([other.position.x - r.position.x, other.end.x - r.position.x] if wide else [other.position.y - r.position.y, other.end.y - r.position.y])
			cuts.sort()
			for i in range(0, cuts.size(), 2):
				var from := Vector2(cuts[i], side * (r.size.y - 0.12)) if wide else Vector2(side * (r.size.x - 0.12), cuts[i])
				var long := cuts[i + 1] - cuts[i]
				if long < 0.1:
					continue
				_glow(box(parent, Rect2(r.position + from, Vector2(long, 0.12) if wide else Vector2(0.12, long)), 0.0, 0.035, Color("2d6f63")), Color("1f8f78"), 0.9)
		var length := maxf(r.size.x, r.size.y)
		var count := roundi(length / 15.0)
		for i in count:
			var along := (i + 0.5) * length / count
			var at := r.position + (Vector2(along, r.size.y / 2.0) if wide else Vector2(r.size.x / 2.0, along))
			_lamp(parent, at, Color("b9ffe9"), 9.0, 2.2, false)


static func relay_boxes(parent: Node3D, arena: Arena) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for r in arena.relays:
		# A cabinet with its lit core between two rails, cables running out over the floor.
		box(parent, Rect2(r.pos - Vector2(0.42, 0.42), Vector2(0.84, 0.84)), 0.0, 0.28, Color("2b3038"))
		box(parent, Rect2(r.pos - Vector2(0.38, 0.38), Vector2(0.76, 0.76)), 1.3, 0.16, Color("39424c"))
		box(parent, Rect2(r.pos + Vector2(-0.3, -0.3), Vector2(0.05, 0.05)), 1.46, 0.5, Color("6a7480"))
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			box(parent, Rect2(r.pos + corner * 0.31 - Vector2(0.06, 0.06), Vector2(0.12, 0.12)), 0.28, 1.02, Color("4a535e"))
		box(parent, Rect2(r.pos + Vector2(0.42, 0.1), Vector2(0.7, 0.09)), 0.0, 0.05, Color("15181d"))
		box(parent, Rect2(r.pos + Vector2(-0.2, 0.42), Vector2(0.09, 0.9)), 0.0, 0.05, Color("15181d"))
		var b := box(parent, Rect2(r.pos - Vector2(0.2, 0.2), Vector2(0.4, 0.4)), 0.28, 1.02, Color("30363f"))
		_glow(b, Color("ff8a3c"), 0.6)
		out.append(b)
	return out


static func beacons(parent: Node3D, arena: Arena) -> Array[BeaconView]:
	var out: Array[BeaconView] = []
	for l in arena.landmarks:
		out.append(BeaconView.make(parent, l))
	return out


## A box with a wheel for a valve, a lever for a breaker.
static func switch_boxes(parent: Node3D, arena: Arena) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for s in arena.switches:
		box(parent, Rect2(s.pos - Vector2(0.45, 0.3), Vector2(0.9, 0.6)), 0.0, 1.2, Color("39424c"))
		if arena.data.get("look", "") == "baths":
			var torus := TorusMesh.new()
			torus.inner_radius = 0.26
			torus.outer_radius = 0.38
			Scenery._mesh(parent, torus, Vector3(s.pos.x, 1.35, s.pos.y), Color("c0392b"))
		else:
			box(parent, Rect2(s.pos + Vector2(0.15, -0.05), Vector2(0.1, 0.1)), 1.2, 0.55, Color("c0392b"))
		var light := box(parent, Rect2(s.pos + Vector2(-0.35, 0.28), Vector2(0.7, 0.06)), 0.7, 0.25, Color("30363f"))
		_glow(light, Color("ffb13c"), 1.6)
		out.append(light)
	return out


## True for an outer wall between the camera and a room of a hand-made zone. Those are kept low.
static func _hides_room(arena: Arena, r: Rect2) -> bool:
	if not arena.data.has("plan"):
		return false
	var wide := r.size.x >= r.size.y
	var beyond := Vector2(r.position.x + 1.0, r.end.y + 1.0) if wide else Vector2(r.end.x + 1.0, r.position.y + 1.0)
	for i in int(maxf(r.size.x, r.size.y) / Arena.CELL):
		var at := beyond + (Vector2(i, 0) if wide else Vector2(0, i)) * Arena.CELL
		if maxf(at.x, at.y) < arena.half and not arena.solid_ground.any(func(s: Rect2) -> bool: return s.has_point(at)) and not arena.tall.any(func(s: Rect2) -> bool: return s.has_point(at)):
			return false
	return true


static func gate_color(key: String) -> Color:
	return {Locker.KEY: Color("a08aff"), "": Color("59d185"), "1": Color("f0c838"), "2": Color("4fa3ff"), Shrines.KEY: ShrineView.RED}[key]


## One node for each gate, with its light strip in the key's color. An open one sinks into the floor.
static func gates(parent: Node3D, arena: Arena) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for g in arena.gates:
		var node := Node3D.new()
		parent.add_child(node)
		out.append(node)
		var r: Rect2 = g.rect
		if g.wet:
			Scenery.deep_water(parent, node, r)
			if g.open:
				node.position.y = -2.2
			continue
		if arena.lock(g.key).has("drives"):
			SuburbView.roadblock(node, r)
			if g.open:
				node.position.z = -40.0
				node.visible = false
			continue
		if arena.lock(g.key).has("lifts"):
			Scenery.wreck(node, r)
			if g.open:
				node.position.y = 7.0
				node.visible = false
			continue
		if g.key == Shrines.KEY:
			ShrineView.door(node, r, g.inward.x == 0.0)
		else:
			_door(node, r, gate_color(g.key), g.inward.x == 0.0)
		if g.open:
			node.position.y = -2.2
			node.visible = false
	return out


## A steel double door between two posts. Its lights have the color of the key, so they can be told apart from any side.
## Wide when you walk through it from north to south. Its size alone does not tell: some doorways are as deep as they are wide.
static func _door(node: Node3D, r: Rect2, color: Color, wide: bool) -> void:
	var d := Detail.new()
	var long := r.size.x if wide else r.size.y
	var thick := (r.size.y if wide else r.size.x) - 1.1
	var middle := r.get_center()
	var at := func(along: float, up: float, across: float) -> Vector3:
		return Vector3(middle.x + (along if wide else across), up, middle.y + (across if wide else along))
	var size := func(along: float, up: float, across: float) -> Vector3:
		return Vector3(along if wide else across, up, across if wide else along)
	var steel := Color("4a5460")
	color = color.srgb_to_linear()  # or it washes out to white
	for side: float in [-1.0, 1.0]:
		var leaf := side * (long / 4.0)
		d.box(at.call(leaf, 0.84, 0.0), size.call(long / 2.0 - 0.06, 1.68, thick), steel)
		d.box(at.call(side * (long / 2.0 - 0.17), 0.95, 0.0), size.call(0.34, 1.9, thick + 0.3), Color("2b3038"))
		d.lit(at.call(side * (long / 2.0 - 0.17), 1.92, 0.0), size.call(0.18, 0.05, thick * 0.6), color, 1.5)
		for face: float in [-1.0, 1.0]:
			d.box(at.call(leaf, 0.86, face * thick / 2.0), size.call(long / 2.0 - 0.8, 1.1, 0.08), steel.lightened(0.14))
			d.box(at.call(leaf, 0.16, face * thick / 2.0), size.call(long / 2.0 - 0.36, 0.26, 0.1), Color("20242a"))
			d.lit(at.call(leaf, 1.5, face * thick / 2.0), size.call(long / 2.0 - 0.6, 0.09, 0.1), color, 1.5)
			d.lit(at.call(side * 0.2, 0.92, face * (thick / 2.0 + 0.03)), size.call(0.16, 0.4, 0.1), color, 1.5)
	# From above: a dark lid with ribs, and one strip of light down the middle.
	d.box(at.call(0.0, 1.7, 0.0), size.call(long - 0.5, 0.1, thick + 0.1), Color("343c46"))
	for i in int(long / 0.8):
		d.box(at.call((i + 0.5) * 0.8 - int(long / 0.8) * 0.4, 1.77, 0.0), size.call(0.09, 0.06, thick - 0.1), Color("5b6672"))
	d.lit(at.call(0.0, 1.8, 0.0), size.call(long - 1.0, 0.05, 0.14), color, 1.5)
	d.build(node, true)


## A heavy strongbox with a glowing lock. The door part disappears while it is empty.
static func vault(parent: Node3D, arena: Arena) -> MeshInstance3D:
	if arena.vault.is_empty():
		return null
	var at: Vector2 = arena.vault.pos
	Surface.box(parent, Rect2(at - Vector2(0.9, 0.6), Vector2(1.8, 1.2)), 0.0, 1.5, "panels", Color("4a5562"), 0.5)
	box(parent, Rect2(at - Vector2(0.96, 0.66), Vector2(1.92, 1.32)), 1.5, 0.1, Color("6a7684"))
	box(parent, Rect2(at + Vector2(-0.72, 0.58), Vector2(1.44, 0.04)), 0.12, 1.26, Color("0c0e12"))
	var door := box(parent, Rect2(at + Vector2(-0.66, 0.6), Vector2(1.32, 0.12)), 0.18, 1.14, Color("8a6f30"))
	var wheel := TorusMesh.new()
	wheel.inner_radius = 0.2
	wheel.outer_radius = 0.28
	var turning := Scenery._mesh(door, wheel, Vector3(0.0, 0.0, 0.1), Color("ffc94a"))
	turning.rotation_degrees.x = 90
	_glow(turning, Color("ffc94a"), 1.4)
	for side: float in [-0.55, 0.55]:
		_glow(box(door, Rect2(side - 0.03, 0.05, 0.06, 0.03), -0.45, 0.9, Color("ffc94a")), Color("ffc94a"), 1.1)
	return door


static func cache_boxes(parent: Node3D, arena: Arena) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for c in arena.caches:
		# A strapped supply case. Its parts hang on the body, so they come and go together.
		var b := box(parent, Rect2(c.pos - Vector2(0.5, 0.33), Vector2(1.0, 0.66)), 0.0, 0.46, Color("7a6533"))
		_glow(b, Color("ffcf5a"), 0.06)
		box(b, Rect2(-0.54, -0.37, 1.08, 0.74), 0.23, 0.13, Color("9a8040"))
		for side: float in [-0.3, 0.3]:
			box(b, Rect2(side - 0.06, -0.39, 0.12, 0.78), -0.22, 0.6, Color("2a2c30"))
		_glow(box(b, Rect2(-0.1, 0.34, 0.2, 0.06), 0.02, 0.2, Color("ffcf5a")), Color("ffcf5a"), 2.2)
		_glow(box(b, Rect2(-0.38, -0.02, 0.76, 0.04), 0.36, 0.015, Color("ffcf5a")), Color("ffcf5a"), 1.2)
		out.append(b)
	return out


## A clump of glowing caps on thin stalks, small until it has grown back.
static func glowcaps(parent: Node3D, arena: Arena) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for c in Glowcaps.all(arena):
		var clump := Node3D.new()
		clump.position = Vector3(c.pos.x, 0, c.pos.y)
		parent.add_child(clump)
		var color := Color("ff5468") if c.kind == "red_cap" else Color("4f9dff")
		for part: Array in [[0.0, 0.0, 0.95, 0.46], [0.5, 0.24, 0.6, 0.31], [-0.44, 0.34, 0.5, 0.27], [0.1, -0.5, 0.42, 0.22]]:
			box(clump, Rect2(part[0] - 0.05, part[1] - 0.05, 0.1, 0.1), 0.0, part[2], Color("d8d2c0"))
			var top := MeshInstance3D.new()
			var dome := SphereMesh.new()
			dome.radius = part[3]
			dome.height = part[3]
			dome.is_hemisphere = true
			top.mesh = dome
			top.position = Vector3(part[0], part[2], part[1])
			var mat := StandardMaterial3D.new()
			mat.albedo_color = color
			top.material_override = mat
			clump.add_child(top)
			_glow(top, color, 0.35)
		out.append(clump)
	return out


static func _surroundings(parent: Node3D, arena: Arena, light_color: Color) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("020305")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("7f9cc9").lerp(light_color, 0.4)
	env.ambient_light_energy = 0.55 if arena.lit else 0.16 if arena.data.has("veils") else 0.7 if arena.districts else 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	Atmosphere.grade(env)
	var world := WorldEnvironment.new()
	world.environment = env
	parent.add_child(world)
	Atmosphere.add(parent, arena, light_color)
	if arena.lit:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-55, 20, 0)
		sun.light_color = light_color
		sun.light_energy = float(arena.data.get("sun", 0.8))
		sun.shadow_enabled = true
		parent.add_child(sun)


static func _lamp(parent: Node3D, at: Vector2, color: Color, reach: float, energy: float, shadows: bool) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(at.x, 5.0, at.y)
	lamp.omni_range = reach
	lamp.light_energy = energy
	lamp.light_color = color
	lamp.shadow_enabled = shadows
	parent.add_child(lamp)


static func _glow(m: MeshInstance3D, color: Color, energy: float) -> void:
	_glow_material(m.material_override, color, energy)


static func _glow_material(mat: StandardMaterial3D, color: Color, energy: float) -> void:
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy


static func _sign(parent: Node3D, at: Vector2, text: String, color: Color, height: float) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.modulate = color
	l.font_size = 44
	l.outline_size = 12
	l.pixel_size = 0.008
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = Vector3(at.x, height, at.y)
	Nameplates.adopt(l)
	parent.add_child(l)
	return l


static func _person(parent: Node3D, n: Dictionary) -> void:
	var color := Color(str(n.color))
	if n.role == "transit":
		Ward.transit_map(parent, n.pos, color)
	elif n.role == "amps":
		box(parent, Rect2(n.pos - Vector2(2.0, 1.4), Vector2(4.0, 1.6)), 0.0, 2.4, Color("39424c"))
		_glow(box(parent, Rect2(n.pos + Vector2(-1.3, 0.2), Vector2(2.6, 0.12)), 0.2, 1.9, Color("8a6d2c")), color, 0.35)
		_glow(box(parent, Rect2(n.pos + Vector2(-0.3, 0.32), Vector2(0.6, 0.12)), 0.85, 0.6, Color("c9a13c")), color, 1.2)
	elif n.role == "lift":
		ExchangeView.lift(parent, n.pos, color)
	elif n.role == "light":
		AscentView.terminal(parent, n.pos)
	elif n.role == "loom":
		Scenery.loom(parent, n.pos, Color("39434d") if Loom.is_off() else color)
	else:
		Scenery.person(parent, n.pos, n.key, color)
	_sign(parent, n.pos, n.name, color.lightened(0.4), 2.3)


static func box(parent: Node3D, r: Rect2, bottom: float, height: float, color: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(r.size.x, height, r.size.y)
	m.mesh = mesh
	var c := r.get_center()
	m.position = Vector3(c.x, bottom + height / 2.0, c.y)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	m.material_override = mat
	parent.add_child(m)
	return m
