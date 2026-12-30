class_name Scenery
extends RefCounted
## Dressing that gives a map its own look. Nothing here blocks or changes play: the map data does that.


## Draws a low wall in the map's style. Returns false when the map has none, so a plain box is used.
static func low(parent: Node3D, r: Rect2, arena: Arena, color: Color) -> bool:
	if r in arena.rubble or r in arena.wrecks:
		return true  # drawn all at once, by Ruins
	if arena.data.get("look", "") == "den":
		DenView.low(parent, r, arena)
		return true
	if arena.data.get("look", "") == "academy":
		AcademyView.low(parent, r, arena, color)
		return true
	if arena.data.get("look", "") in ExchangeView.LOOKS:
		ExchangeView.low(parent, r, arena)
		return true
	if RoadView.look_of(arena) in RoadView.LOOKS:
		RoadView.low(parent, r, arena)
		return true
	if arena.data.get("look", "") == "minute":
		MinuteView.person(parent, r)
		return true
	if arena.data.get("errand", "") == "coldsite" and ColdSiteView.low(parent, r, arena):
		return true
	if Themes.low(parent, r, arena):
		return true
	if r in arena.crates:
		if arena.data.get("look", "") == "canal":
			if _district(arena, r.get_center()) == 8:
				_tram(parent, r)
			else:
				_kegs(parent, r)
		elif arena.data.get("look", "") == "yard":
			_wrecks(parent, r)
		elif arena.data.get("look", "") == "mall":
			HeistView.block(parent, r, arena, color)
		elif arena.data.get("look", "") == "town" and r.get_center().distance_to(arena.spawn) < 20.0:
			pass  # the ticket booth, which Ward draws
		else:
			_crates(parent, r, color)
		return true
	match str(arena.data.get("look", "")):
		"blocks":
			_barrier(parent, r)
		"canal":
			var here := _district(arena, r.get_center())
			if here == 7:
				_washers(parent, r)
			else:
				return false
		"town":
			_bench(parent, r)
		"theatre":
			_seats(parent, r)
		"crypt":
			_tomb(parent, r)
		"pipes":
			_big_pipe(parent, r)
		"depot":
			_conveyor(parent, r)
		"tickets":
			_ticket_row(parent, r)
		"gym":
			_gym_low(parent, r)
		"butcher":
			_table(parent, r)
		"glass":
			_planter(parent, r)
		"archive":
			_shelf(parent, r)
		"cleanroom":
			SiteView.bench(parent, r)
		"showroom":
			SiteView.sofa(parent, r)
		"payroll":
			SiteView.desks(parent, r)
		"mall":
			HeistView.shelf(parent, r, arena)
		"street", "training":
			_barrier(parent, r)
		_:
			return Dressing.low(parent, r, str(arena.data.get("look", "")), color)
	return true


static func dress(parent: Node3D, arena: Arena) -> void:
	for r in ([] as Array[Rect2] if arena.data.has("subway") or RoadView.look_of(arena) in RoadView.LOOKS else arena.trains):
		_track(parent, r)
	if arena.data.get("errand", "") == "coldsite":
		ColdSiteView.dress(parent, arena)
	for r in ([] as Array[Rect2] if arena.data.get("errand", "") == "coldsite" else arena.water):
		_water(parent, r, {"road": Color("0f3038"), "dam": Color("14505e")}.get(RoadView.look_of(arena), Color("24807a")))
	for r in arena.pits:
		if arena.gates.any(func(g: Dictionary) -> bool: return g.rect == r):
			continue
		if arena.data.get("look", "") == "town":
			Ward.canal(parent, r, arena)
			continue
		if arena.data.get("look", "") in ExchangeView.LOOKS:
			ExchangeView.pit(parent, r, arena)
			continue
		if RoadView.look_of(arena) == "dam":
			continue
		if arena.data.get("look", "") == "road":
			Surface.box(parent, r, 0.0, 0.025, "water", Color("0f2c3a"), 1.0, 0.0, 0.0)
			continue
		if arena.data.get("look", "") in ["den", "academy"]:
			StairsView.drop(parent, r, Color(str(arena.data.light)))
			continue
		_pit(parent, r, Color(str(arena.data.pit)))
	StairsView.dress(parent, arena)
	match str(arena.data.get("look", "")):
		"den":
			DenView.dress(parent, arena)
		"academy":
			AcademyView.dress(parent, arena)
		"exchange", "coldracks", "glasscore":
			ExchangeView.dress(parent, arena)
		"road", "drivein", "motel", "farm", "mile19", "dam":
			RoadView.dress(parent, arena)
		"town":
			Ward.dress(parent, arena)
		"theatre":
			_wall_row(parent, arena, 3.4, _curtain)
		"crypt":
			_wall_row(parent, arena, 2.0, _drawers)
		"pipes", "baths":
			for r in arena.tall:
				_wall_pipes(parent, r, arena.half)
		"archive":
			_wall_row(parent, arena, 0.5, _books)
		"blocks", "burnt":
			Ruins.scatter(parent, arena)
			_district_signs(parent, arena)
		"live":
			_wall_row(parent, arena, 3.2, func(node: Node3D, at: Vector2, along: bool, _height: float) -> void:
				if _district(arena, at + (Vector2(0, 0.5) if along else Vector2(0.5, 0))) == 24:
					Ward._on_wall(node, at, along, 3.2, 0.04, 0.0, 0.34, Color("1f5a50")))  # where the water stood
			_district_signs(parent, arena)
		"canal":
			_canal(parent, arena)
			Ruins.scatter(parent, arena)
			_district_signs(parent, arena)
		"cleanroom":
			SiteView.dress_cleanroom(parent, arena)
		"showroom":
			SiteView.dress_showroom(parent, arena)
		"payroll":
			SiteView.dress_payroll(parent, arena)
		"street":
			_wall_row(parent, arena, 2.6, _window)
		"depot":
			_wall_row(parent, arena, 1.4, _slots)
		"yard":
			_wall_row(parent, arena, 1.0, _sheet)
		"tickets":
			_wall_row(parent, arena, 4.0, func(node: Node3D, at: Vector2, along: bool, height: float) -> void:
				if not arena.marks.window.any(func(w: Dictionary) -> bool: return w.pos.distance_to(at) < 2.4):
					_timetable(node, at, along, height))
		"gym":
			_wall_row(parent, arena, 2.2, _wall_bars)
		"butcher":
			_wall_row(parent, arena, 1.0, _tiles)
		"mall":
			HeistView.dress(parent, arena)
		"glass":
			_wall_row(parent, arena, 1.1, _pane)
			_ferns(parent, arena)
			_shards(parent, arena)


# --- The Blocks ----------------------------------------------------------------

## The rank of the district a spot is in, or 0.
static func _district(arena: Arena, at: Vector2) -> int:
	for d in arena.districts:
		if d.rect.has_point(at):
			return d.rank
	return 0


static func _district_signs(parent: Node3D, arena: Arena) -> void:
	for d: Dictionary in arena.data.districts:
		if d.has("sign"):
			RoomBuilder._sign(parent, Vector2(d.sign[0], d.sign[1]) * Arena.CELL - Vector2(arena.half, arena.half), "%s\n%s" % [d.name, GameData.rank_names[int(d.rank)]], Color("c8d4ff"), 2.8)
			continue
		for at in doorways(arena, Rect2i(d.at[0], d.at[1], d.at[2], d.at[3])):
			RoomBuilder._sign(parent, at, "%s\n%s" % [d.name, GameData.rank_names[int(d.rank)]], Color("c8d4ff"), 2.8)


## The middle of every opening between a district and the street around it. `r` is in tiles.
static func doorways(arena: Arena, r: Rect2i) -> Array[Vector2]:
	var rows: Array = GameData.plans[arena.data.plan].rows
	var tile := func(p: Vector2i) -> String: return str(rows[p.y])[p.x] if p.y >= 0 and p.y < rows.size() and p.x >= 0 and p.x < str(rows[p.y]).length() else " "
	var out: Array[Vector2] = []
	# Along each side in turn: where it starts, which way it runs, and which way is out.
	for side: Array in [[r.position, Vector2i(1, 0), Vector2i(0, -1), r.size.x], [Vector2i(r.position.x, r.end.y - 1), Vector2i(1, 0), Vector2i(0, 1), r.size.x],
			[r.position, Vector2i(0, 1), Vector2i(-1, 0), r.size.y], [Vector2i(r.end.x - 1, r.position.y), Vector2i(0, 1), Vector2i(1, 0), r.size.y]]:
		var from := -1
		for i in int(side[3]) + 1:
			var at: Vector2i = side[0] + side[1] * i
			var open: bool = i < int(side[3]) and tile.call(at) == "." and tile.call(at + side[2]) == ","
			if open and from < 0:
				from = i
			elif not open and from >= 0:
				var middle := Vector2(side[0]) + Vector2(side[1]) * ((from + i - 1) / 2.0)
				out.append((middle + Vector2(0.5, 0.5)) * Arena.CELL - Vector2(arena.half, arena.half))
				from = -1
	return out


## Washing machines, tram windows, brass pipes or curtains on the walls, vats in the brewery, light on the water.
static func _canal(parent: Node3D, arena: Arena) -> void:
	_wall_row(parent, arena, 1.6, _canal_wall.bind(arena))
	for r in arena.tall:
		if _district(arena, r.get_center()) == 9 and not RoomBuilder._hides_room(arena, r):
			_wall_pipes(parent, r, arena.half)
	# The core of a thick block is solid ground, with walls all around it.
	for r in arena.solid_ground:
		if _district(arena, r.get_center()) == 9 and is_equal_approx(r.size.x, 2.0) and is_equal_approx(r.size.y, 2.0):
			_vat(parent, r)
	for r in arena.pits:
		for i in int(r.size.x / 12.0):
			RoomBuilder._lamp(parent, Vector2(r.position.x + 6.0 + i * 12.0, r.get_center().y), Color("5f9fe0"), 10.0, 0.9, false)


static func _canal_wall(parent: Node3D, at: Vector2, along: bool, height: float, arena: Arena) -> void:
	var some := absi(hash(at)) % 2 == 0
	match _district(arena, at + (Vector2(0, 0.5) if along else Vector2(0.5, 0))):
		7:
			_washer(parent, at, along)
		8 when some:
			_window(parent, at, along, height)


## A white front with a dark round door.
static func _washer(parent: Node3D, at: Vector2, along: bool) -> void:
	RoomBuilder.box(parent, Rect2(at - Vector2(0.65, 0), Vector2(1.3, 0.22)) if along else Rect2(at - Vector2(0, 0.65), Vector2(0.22, 1.3)), 0.0, 1.25, Color("b9c4c8").darkened(absi(hash(at)) % 3 * 0.1))
	var door := CylinderMesh.new()
	door.top_radius = 0.36
	door.bottom_radius = 0.36
	door.height = 0.06
	var m := _mesh(parent, door, Vector3(at.x, 0.62, at.y + 0.24) if along else Vector3(at.x + 0.24, 0.62, at.y), Color("1c2a33"))
	m.rotation_degrees = Vector3(90, 0, 0) if along else Vector3(0, 0, 90)


## A row of machines back to back, with a folding top.
static func _washers(parent: Node3D, r: Rect2) -> void:
	RoomBuilder.box(parent, r.grow(-0.25), 0.0, 0.85, Color("93a0a6"))
	RoomBuilder.box(parent, r.grow(-0.12), 0.85, 0.08, Color("d5dcdc"))
	for i in int(r.size.x / 1.5):
		var at := r.position + Vector2(0.75 + i * 1.5, r.size.y - 0.22)
		RoomBuilder.box(parent, Rect2(at - Vector2(0.3, 0), Vector2(0.6, 0.05)), 0.15, 0.55, Color("1c2a33"))
		if absi(hash(at)) % 3 == 0:
			RoomBuilder.box(parent, Rect2(at - Vector2(0.4, 1.2), Vector2(0.8, 0.6)), 0.93, 0.22, [Color("8a5a5a"), Color("c9c0a8"), Color("5a6f8a")][absi(hash(at)) / 3 % 3] as Color)


## A tram cut down to its window sills, so you can see and shoot across it.
static func _tram(parent: Node3D, r: Rect2) -> void:
	var paint := [Color("a8492f"), Color("3f7a6a"), Color("b08a35")][absi(hash(r.position)) % 3] as Color
	var car := r.grow_individual(-0.2, -0.5, -0.2, -0.5)
	RoomBuilder.box(parent, car.grow(-0.3), 0.05, 0.25, Color("1d2126"))
	RoomBuilder.box(parent, car, 0.3, 0.65, paint)
	RoomBuilder.box(parent, car.grow(0.03), 0.62, 0.1, Color("e6dcc0"))
	RoomBuilder.box(parent, car.grow(-0.15), 0.95, 0.03, Color("2a2622"))
	for i in int(car.size.x / 1.6):
		var x := car.position.x + 0.8 + i * 1.6
		for y: float in [car.position.y + 0.35, car.end.y - 1.0]:
			RoomBuilder.box(parent, Rect2(x, y, 0.75, 0.65), 0.98, 0.18, Color("7a4a34"))
	for at: Vector2 in [car.position, Vector2(car.end.x - 0.12, car.position.y), Vector2(car.position.x, car.end.y - 0.12), car.end - Vector2(0.12, 0.12)]:
		RoomBuilder.box(parent, Rect2(at, Vector2(0.12, 0.12)), 0.95, 1.1, paint.darkened(0.3))


## Barrels on end, two by two in each cell.
static func _kegs(parent: Node3D, r: Rect2) -> void:
	for y in int(r.size.y):
		for x in int(r.size.x):
			var at := r.position + Vector2(x + 0.5, y + 0.5)
			var pick := absi(hash(at))
			var barrel := CylinderMesh.new()
			barrel.top_radius = 0.38
			barrel.bottom_radius = 0.42
			barrel.height = 0.95
			barrel.radial_segments = 14
			_mesh(parent, barrel, Vector3(at.x, 0.475, at.y), [Color("7a5230"), Color("6a4628"), Color("8a939a")][pick % 3] as Color)


## A copper vat on a stone base.
static func _vat(parent: Node3D, r: Rect2) -> void:
	var c := r.get_center()
	for ring: Array in [[2.85, 1.3, 0.75, "8a5a3a"], [2.7, 0.3, 1.5, "b06a3a"], [2.0, 0.3, 1.8, "c47a45"], [0.45, 0.7, 2.2, "8a5530"]]:
		var lid := CylinderMesh.new()
		lid.top_radius = float(ring[0]) * 0.9
		lid.bottom_radius = ring[0]
		lid.height = ring[1]
		lid.radial_segments = 28
		var m := _mesh(parent, lid, Vector3(c.x, ring[2], c.y), Color(str(ring[3])))
		(m.material_override as StandardMaterial3D).metallic = 0.6
		(m.material_override as StandardMaterial3D).roughness = 0.4


# --- The town ------------------------------------------------------------------

## Streets, gardens, lit rooms, and dark buildings with a flat roof and a few windows.
static func _shrubs(parent: Node3D, r: Rect2, arena: Arena) -> void:
	for i in int(r.get_area() / 14.0):
		var pick := absi(hash(r.position + Vector2(i, 3)))
		var at := r.position + Vector2(0.5 + (pick % 100) / 100.0 * (r.size.x - 1.0), 0.5 + (pick / 100) % 100 / 100.0 * (r.size.y - 1.0))
		if (arena.shut + arena.exits + arena.landmarks).any(func(e: Dictionary) -> bool: return e.pos.distance_to(at) < 1.5):
			continue
		var ball := SphereMesh.new()
		ball.radius = 0.25 + pick % 3 * 0.1
		ball.height = ball.radius * 1.5
		_mesh(parent, ball, Vector3(at.x, 0.12, at.y), Color("3f5c40").darkened(pick % 4 * 0.08))


# --- The Mail Depot, the Scrapyard and the Glasshouse -------------------------------

## A rack of pigeonholes. Some still hold letters.
static func _slots(parent: Node3D, at: Vector2, along: bool, _height: float) -> void:
	var pick := absi(hash(at))
	if pick % 4 == 0:
		return
	RoomBuilder.box(parent, Rect2(at - Vector2(0.6, 0), Vector2(1.2, 0.16)) if along else Rect2(at - Vector2(0, 0.6), Vector2(0.16, 1.2)), 0.35, 1.0, Color("6b4f34"))
	for i in 3:
		for j in 2:
			var shift := (i - 1) * 0.36 - 0.14
			var full := (pick >> (i * 2 + j)) % 3 == 0
			var hole := Rect2(at + Vector2(shift, 0.13), Vector2(0.28, 0.066)) if along else Rect2(at + Vector2(0.13, shift), Vector2(0.066, 0.28))
			RoomBuilder.box(parent, hole, 0.45 + j * 0.44, 0.32, Color("e8dcc0") if full else Color("2c2119"))


## Rusty corrugated fence.
static func _sheet(parent: Node3D, at: Vector2, along: bool, _height: float) -> void:
	var tone := [Color("7a5236"), Color("6a6258"), Color("85603c")][absi(hash(at)) % 3] as Color
	for i in 2:
		var shift := (i - 0.5) * 0.5
		RoomBuilder.box(parent, Rect2(at + Vector2(shift - 0.14, 0), Vector2(0.28, 0.08)) if along else Rect2(at + Vector2(0, shift - 0.14), Vector2(0.08, 0.28)), 0.0, 1.45 + absi(hash(at + Vector2(i, 0))) % 3 * 0.12, tone.darkened(i * 0.12))


## Flattened cars, stacked. One to a cell, each with its own paint.
static func _wrecks(parent: Node3D, r: Rect2) -> void:
	for y in int(r.size.y / Arena.CELL):
		for x in int(r.size.x / Arena.CELL):
			var at := r.position + Vector2(x, y) * Arena.CELL
			for i in 2 + absi(hash(at)) % 2:
				var pick := absi(hash(at + Vector2(0, i * 13)))
				var paint := [Color("8c3b2e"), Color("3f5f78"), Color("9a8a5a"), Color("5c6b52"), Color("77706a")][pick % 5] as Color
				var inset := 0.1 + (pick / 5) % 4 * 0.05
				var body := Rect2(at + Vector2(inset, inset + 0.15), Vector2(Arena.CELL - inset * 2, Arena.CELL - inset * 2 - 0.3))
				RoomBuilder.box(parent, body, i * 0.42, 0.3, paint)
				RoomBuilder.box(parent, body.grow_individual(-0.35, -0.12, -0.35, -0.12), i * 0.42 + 0.3, 0.12, Color("1c2024"))


## The wreck across the back gate hangs in the node, so the crane can lift it away.
static func wreck(node: Node3D, r: Rect2) -> void:
	_wrecks(node, r)
	RoomBuilder._glow(RoomBuilder.box(node, Rect2(r.get_center() - Vector2(0.25, 0.25), Vector2(0.5, 0.5)), 1.3, 0.35, Color("f0c838")), Color("f0c838"), 0.9)
	RoomBuilder.box(node, Rect2(r.get_center() - Vector2(0.05, 0.05), Vector2(0.1, 0.1)), 1.6, 9.0, Color("20242a"))


## A long bed of soil with something growing in it.
static func _planter(parent: Node3D, r: Rect2) -> void:
	RoomBuilder.box(parent, r.grow(-0.15), 0.0, 0.6, Color("6d6250"))
	RoomBuilder.box(parent, r.grow(-0.3), 0.6, 0.06, Color("33281e"))
	var spots: Array[Transform3D] = []
	for i in int(r.get_area() * 3.0):
		var pick := absi(hash(r.position + Vector2(i, 5)))
		spots.append(_leaf(r.position + Vector2(0.4 + (pick % 1000) / 1000.0 * (r.size.x - 0.8), 0.4 + (pick / 1000) % 1000 / 1000.0 * (r.size.y - 0.8)), 0.62, pick, 0.55))
	_scatter(parent, spots, Vector3(0.16, 0.7, 0.05), Color("6fae5a"))


## A pane in a white frame. Moonlight stands behind most of them.
static func _pane(parent: Node3D, at: Vector2, along: bool, _height: float) -> void:
	var pick := absi(hash(at))
	var glass := RoomBuilder.box(parent, Rect2(at - Vector2(0.45, 0), Vector2(0.9, 0.06)) if along else Rect2(at - Vector2(0, 0.45), Vector2(0.06, 0.9)), 0.2, 1.05, Color("8fc4cc") if pick % 7 else Color("20302f"))
	if pick % 7:
		RoomBuilder._glow(glass, Color("7fb8c8"), 0.35 + pick % 3 * 0.12)
	RoomBuilder.box(parent, Rect2(at + Vector2(0.47, 0), Vector2(0.1, 0.09)) if along else Rect2(at + Vector2(0, 0.47), Vector2(0.09, 0.1)), 0.0, 1.5, Color("e6ece6"))


static func _ferns(parent: Node3D, arena: Arena) -> void:
	var spots: Array[Transform3D] = []
	for r in arena.greens:
		RoomBuilder.box(parent, r, 0.0, 0.03, Color("22402a"))
		for i in int(r.get_area() * 9.0):
			var pick := absi(hash(r.position * 7.0 + Vector2(i, 11)))
			spots.append(_leaf(r.position + Vector2((pick % 1000) / 1000.0 * r.size.x, (pick / 1000) % 1000 / 1000.0 * r.size.y), 0.0, pick, 0.75))
	_scatter(parent, spots, Vector3(0.2, 1.1, 0.05), Color("3f9a4c"))


static func _shards(parent: Node3D, arena: Arena) -> void:
	var spots: Array[Transform3D] = []
	for r in arena.glass:
		RoomBuilder.box(parent, r, 0.0, 0.02, Color("55666a"))
		for i in int(r.get_area() * 6.0):
			var pick := absi(hash(r.position * 3.0 + Vector2(i, 17)))
			var turn := Basis(Vector3.UP, pick % 628 / 100.0) * Basis(Vector3.RIGHT, 1.2 + pick % 5 * 0.12)
			spots.append(Transform3D(turn, Vector3(r.position.x + (pick % 1000) / 1000.0 * r.size.x, 0.05, r.position.y + (pick / 1000) % 1000 / 1000.0 * r.size.y)))
	var bits := _scatter(parent, spots, Vector3(0.22, 0.3, 0.02), Color("cdeef4"))
	if bits:
		RoomBuilder._glow_material(bits.material_override, Color("9fdcec"), 0.6)


## Where one leaf stands: turned any way and leaning over.
static func _leaf(at: Vector2, height: float, pick: int, tall: float) -> Transform3D:
	var turn := Basis(Vector3.UP, (pick / 7) % 628 / 100.0) * Basis(Vector3.RIGHT, 0.25 + (pick / 11) % 5 * 0.13)
	var size := tall * (0.8 + pick % 5 * 0.12)
	return Transform3D(turn.scaled(Vector3.ONE * size), Vector3(at.x, height + size * 0.45, at.y))


## Many copies of one small box, drawn at once.
static func _scatter(parent: Node3D, spots: Array[Transform3D], size: Vector3, color: Color) -> MultiMeshInstance3D:
	if spots.is_empty():
		return null
	var box := BoxMesh.new()
	box.size = size
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = box
	many.instance_count = spots.size()
	for i in spots.size():
		many.set_instance_transform(i, spots[i])
	var m := MultiMeshInstance3D.new()
	m.multimesh = many
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.8
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


# --- Under the town ---------------------------------------------------------------

## The basin stays. The water in the node sinks when someone opens the valve.
static func deep_water(parent: Node3D, node: Node3D, r: Rect2) -> void:
	RoomBuilder.box(parent, r, 0.0, 0.015, Color("2c4046"))
	for x in int(r.size.x / 2.0):
		RoomBuilder.box(parent, Rect2(r.position.x + x * 2.0, r.position.y, 0.08, r.size.y), 0.015, 0.006, Color("567078"))
	Surface.box(node, r, 0.0, 0.4, "water", Color("1b5f92"), 1.0, 0.0, 0.0)


static func _seats(parent: Node3D, r: Rect2) -> void:
	for i in int(r.size.x / 1.0):
		var at := Vector2(r.position.x + i + 0.1, r.get_center().y - 0.4)
		RoomBuilder.box(parent, Rect2(at, Vector2(0.8, 0.7)), 0.0, 0.5, Color("7a2430"))
		RoomBuilder.box(parent, Rect2(at + Vector2(-0.01, 0.6), Vector2(0.82, 0.18)), 0.0, 1.0, Color("8c2c3a"))


static func _tomb(parent: Node3D, r: Rect2) -> void:
	# Steel tables end to end. Most of them are taken.
	var wide := r.size.x > r.size.y
	var d := Detail.new()
	for i in int(maxf(r.size.x, r.size.y) / 2.0):
		var c := Vector3(r.position.x + (i * 2.0 + 1.0 if wide else r.size.x / 2.0), 0, r.position.y + (r.size.y / 2.0 if wide else i * 2.0 + 1.0))
		var part := func(at: Vector3, size: Vector3, color: Color) -> void:
			d.box(c + (at if wide else Vector3(at.z, at.y, at.x)), size if wide else Vector3(size.z, size.y, size.x), color)
		part.call(Vector3(0, 0.36, 0), Vector3(0.5, 0.72, 0.6), Color("7c8a8e"))
		part.call(Vector3(0, 0.76, 0), Vector3(1.84, 0.1, 1.1), Color("b4c0c4"))
		var pick := absi(hash(c))
		if pick % 4:
			part.call(Vector3(0.1, 0.9, 0), Vector3(1.2, 0.2, 0.62), Color("dfe8e6"))
			part.call(Vector3(-0.68, 0.92, 0), Vector3(0.28, 0.22, 0.3), Color("dfe8e6"))
			part.call(Vector3(0.1, 0.83, 0), Vector3(1.4, 0.08, 0.96), Color("cdd8d6"))
		else:
			part.call(Vector3(0, 0.83, 0), Vector3(1.6, 0.03, 0.86), Color("8c989c"))
	d.build(parent, true)


## Cold drawers, three high. Here and there one stands open, and one is lit from inside.
static func _drawers(parent: Node3D, at: Vector2, along: bool, _height: float) -> void:
	var pick := absi(hash(at))
	if pick % 4 == 0:
		return
	for i in 2:
		for j in 3:
			var one := pick / (i * 3 + j + 2) % 13
			var out := 0.75 if one == 5 else 0.06
			var spot := at + (Vector2(i * 0.86 - 0.43, 0) if along else Vector2(0, i * 0.86 - 0.43))
			Ward._on_wall(parent, spot, along, 0.8, out, 0.1 + j * 0.45, 0.4, Color("a8b6b8") if one != 7 else Color("8fa0a2"))
			Ward._on_wall(parent, spot + (Vector2(0, out) if along else Vector2(out, 0)), along, 0.26, 0.05, 0.3 + j * 0.45, 0.05, Color("4a565a"))
			if one == 7:
				RoomBuilder._glow(Ward._on_wall(parent, spot + (Vector2(0, 0.06) if along else Vector2(0.06, 0)), along, 0.8, 0.02, 0.08 + j * 0.45, 0.04, Color("9affe4")), Color("9affe4"), 2.2)


static func _curtain(parent: Node3D, at: Vector2, along: bool, _height: float) -> void:
	for i in 4:
		var shift := (i - 1.5) * 0.42
		var size := Vector2(0.38, 0.1 + i % 2 * 0.08) if along else Vector2(0.1 + i % 2 * 0.08, 0.38)
		RoomBuilder.box(parent, Rect2(at + (Vector2(shift - 0.19, 0) if along else Vector2(0, shift - 0.19)), size), 0.1, 1.35, Color("7a1f2b"))


# --- The Ticket Hall, the Old Gym and Butcher's Hall ---------------------------------

## Long rows of waiting-room seats one way, counters the other.
static func _ticket_row(parent: Node3D, r: Rect2) -> void:
	if r.size.x > r.size.y:
		RoomBuilder.box(parent, r.grow(-0.3), 0.0, 0.95, Color("6b4a2e"))
		RoomBuilder.box(parent, r.grow(-0.15), 0.95, 0.1, Color("a5793f"))
		for i in int(r.size.x / 2.0):
			RoomBuilder._glow(RoomBuilder.box(parent, Rect2(r.position.x + 0.8 + i * 2.0, r.get_center().y - 0.12, 0.24, 0.24), 1.05, 0.35, Color("3f7a5a")), Color("5fe0a0"), 0.5)
		return
	var x := r.get_center().x
	RoomBuilder.box(parent, Rect2(x - 0.08, r.position.y + 0.2, 0.16, r.size.y - 0.4), 0.0, 1.05, Color("4a3a2a"))
	for side: float in [-0.62, 0.1]:
		RoomBuilder.box(parent, Rect2(x + side, r.position.y + 0.2, 0.52, r.size.y - 0.4), 0.4, 0.1, Color("8a5f35"))
	for i in int(r.size.y / 2.0) + 1:
		RoomBuilder.box(parent, Rect2(x - 0.6, minf(r.position.y + 0.2 + i * 2.0, r.end.y - 0.35), 1.2, 0.14), 0.0, 0.62, Color("33373c"))


## Old timetables. A few still glow.
static func _timetable(parent: Node3D, at: Vector2, along: bool, _height: float) -> void:
	var pick := absi(hash(at))
	if pick % 3 == 0:
		return
	RoomBuilder.box(parent, Rect2(at - Vector2(0.75, 0), Vector2(1.5, 0.08)) if along else Rect2(at - Vector2(0, 0.75), Vector2(0.08, 1.5)), 0.45, 0.85, Color("25303a"))
	for i in 4:
		var line := RoomBuilder.box(parent, Rect2(at + Vector2(-0.62, 0.07), Vector2(0.6 + (pick >> i) % 5 * 0.14, 0.04)) if along else Rect2(at + Vector2(0.07, -0.62), Vector2(0.04, 0.6 + (pick >> i) % 5 * 0.14)), 0.56 + i * 0.18, 0.08, Color("e8c468"))
		RoomBuilder._glow(line, Color("ffcf5a"), 1.4 if pick % 5 == 1 else 0.15)


## Ring posts, weight racks one way, stands for the crowd the other.
static func _gym_low(parent: Node3D, r: Rect2) -> void:
	var middle := r.get_center()
	if r.size.x <= Arena.CELL and r.size.y <= Arena.CELL:
		RoomBuilder.box(parent, Rect2(middle - Vector2(0.28, 0.28), Vector2(0.56, 0.56)), 0.0, 1.5, Color("a83232"))
		RoomBuilder.box(parent, Rect2(middle - Vector2(0.34, 0.34), Vector2(0.68, 0.68)), 0.0, 0.2, Color("2c3138"))
	elif r.size.y > r.size.x:
		RoomBuilder.box(parent, r.grow_individual(-0.55, -0.2, -0.55, -0.2), 0.0, 0.7, Color("30353c"))
		for i in int(r.size.y / 0.9):
			var y := r.position.y + 0.5 + i * 0.9
			var tone := [Color("b8402e"), Color("3a6ea8"), Color("d0a030"), Color("6d747c")][absi(hash(Vector2(middle.x, y))) % 4] as Color
			RoomBuilder.box(parent, Rect2(middle.x - 0.8, y - 0.04, 1.6, 0.08), 0.85, 0.08, Color("c0c8d0"))
			for side: float in [-0.75, 0.55]:
				RoomBuilder.box(parent, Rect2(middle.x + side, y - 0.28, 0.2, 0.56), 0.62, 0.56, tone)
	else:
		for i in 3:
			RoomBuilder.box(parent, Rect2(r.position.x + 0.1, r.position.y + 0.1 + i * 0.6, r.size.x - 0.2, 0.55), 0.0, 0.9 - i * 0.28, Color("7a5a38").darkened(i * 0.1))


## Wall bars and a mirror here and there.
static func _wall_bars(parent: Node3D, at: Vector2, along: bool, _height: float) -> void:
	var pick := absi(hash(at))
	if pick % 4 == 0:
		return
	if pick % 4 == 1:
		var glass := RoomBuilder.box(parent, Rect2(at - Vector2(0.8, 0), Vector2(1.6, 0.05)) if along else Rect2(at - Vector2(0, 0.8), Vector2(0.05, 1.6)), 0.15, 1.15, Color("9ab8c4"))
		RoomBuilder._glow(glass, Color("8fb4c8"), 0.25)
		return
	for i in 5:
		RoomBuilder.box(parent, Rect2(at - Vector2(0.7, -0.06), Vector2(1.4, 0.066)) if along else Rect2(at - Vector2(-0.06, 0.7), Vector2(0.066, 1.4)), 0.2 + i * 0.26, 0.06, Color("b98a50"))
	for side: float in [-0.72, 0.66]:
		RoomBuilder.box(parent, Rect2(at + Vector2(side, 0), Vector2(0.07, 0.14)) if along else Rect2(at + Vector2(0, side), Vector2(0.14, 0.07)), 0.0, 1.45, Color("8a6238"))


## A steel table with a chopping board, a tray and something red.
static func _table(parent: Node3D, r: Rect2) -> void:
	RoomBuilder.box(parent, r.grow(-0.5), 0.0, 0.75, Color("3c4448"))
	var top := RoomBuilder.box(parent, r.grow(-0.25), 0.75, 0.1, Color("aab6ba"))
	(top.material_override as StandardMaterial3D).metallic = 0.5
	(top.material_override as StandardMaterial3D).roughness = 0.35
	for y in int(r.size.y / 2.0):
		for x in int(r.size.x / 2.0):
			var at := r.position + Vector2(x, y) * 2.0 + Vector2(1, 1)
			var pick := absi(hash(at))
			RoomBuilder.box(parent, Rect2(at - Vector2(0.4, 0.28), Vector2(0.8, 0.56)), 0.85, 0.07, Color("9a7448"))
			if pick % 3:
				RoomBuilder.box(parent, Rect2(at - Vector2(0.22, 0.14), Vector2(0.4 + pick % 3 * 0.08, 0.26)), 0.92, 0.14, Color("8c2f35"))


## White tiles with a dark rail, and an empty hook now and then.
static func _tiles(parent: Node3D, at: Vector2, along: bool, _height: float) -> void:
	var pick := absi(hash(at))
	RoomBuilder.box(parent, Rect2(at - Vector2(0.48, 0), Vector2(0.96, 0.04)) if along else Rect2(at - Vector2(0, 0.48), Vector2(0.04, 0.96)), 0.0, 1.05, Color("c4ced0").darkened(pick % 4 * 0.06))
	RoomBuilder.box(parent, Rect2(at - Vector2(0.5, 0), Vector2(1.0, 0.08)) if along else Rect2(at - Vector2(0, 0.5), Vector2(0.08, 1.0)), 1.2, 0.08, Color("3a4448"))
	if pick % 4 == 0:
		RoomBuilder.box(parent, Rect2(at + Vector2(-0.04, 0.1), Vector2(0.08, 0.08)) if along else Rect2(at + Vector2(0.1, -0.04), Vector2(0.08, 0.08)), 0.85, 0.36, Color("d8e0e2"))


# --- Station ----------------------------------------------------------------
## A sunken track with a stopped two-car train and the yellow edge of the platform.
static func _track(parent: Node3D, r: Rect2) -> void:
	RoomBuilder.box(parent, r, 0.0, 0.015, Color("15181c"))
	for side: float in [0.28, 0.72]:
		RoomBuilder.box(parent, Rect2(r.position.x, r.position.y + r.size.y * side, r.size.x, 0.12), 0.015, 0.1, Color("8a8f96"))
	for i in int(r.size.x / 1.4):
		RoomBuilder.box(parent, Rect2(r.position.x + 0.4 + i * 1.4, r.position.y + 0.7, 0.35, r.size.y - 1.4), 0.015, 0.04, Color("3a332c"))
	RoomBuilder._glow(RoomBuilder.box(parent, Rect2(r.position.x, r.end.y, r.size.x, 0.45), 0.0, 0.03, Color("e0b73c")), Color("e0b73c"), 0.25)
	var length := r.size.x * 0.42
	for i in 2:
		var x := r.position.x + 1.0 + i * (length + 0.7)
		var car := Rect2(x, r.position.y + 0.55, length, r.size.y - 1.1)
		RoomBuilder.box(parent, car.grow(-0.15), 0.12, 0.35, Color("22272e"))
		RoomBuilder.box(parent, car, 0.45, 2.1, Color("8d9aa6"))
		RoomBuilder.box(parent, car.grow(0.02), 0.95, 0.16, Color("c0562f"))
		RoomBuilder.box(parent, car.grow(-0.25), 2.55, 0.18, Color("6b7681"))
		var windows := int(length / 1.7)
		for w in windows:
			var at := Rect2(x + 0.5 + w * 1.7, car.end.y - 0.02, 1.1, 0.06)
			if w % 3 == 1:
				RoomBuilder.box(parent, at, 0.5, 1.9, Color("59636d"))  # doors
			else:
				# Only the first car still has power.
				var pane := RoomBuilder.box(parent, at, 1.35, 0.75, Color("ffdf9e") if i == 0 else Color("1a222b"))
				if i == 0:
					RoomBuilder._glow(pane, Color("ffc670"), 1.3)


static func _bench(parent: Node3D, r: Rect2) -> void:
	var middle := r.get_center()
	RoomBuilder.box(parent, Rect2(r.position.x + 0.1, middle.y - 0.6, r.size.x - 0.2, 1.2), 0.42, 0.1, Color("8a6038"))
	RoomBuilder.box(parent, Rect2(r.position.x + 0.1, middle.y - 0.06, r.size.x - 0.2, 0.12), 0.52, 0.5, Color("8a6038"))
	for x: float in [r.position.x + 0.4, r.end.x - 0.55]:
		RoomBuilder.box(parent, Rect2(x, middle.y - 0.5, 0.15, 1.0), 0.0, 0.42, Color("2c3138"))
	RoomBuilder.box(parent, Rect2(middle - Vector2(0.07, 0.07), Vector2(0.14, 0.14)), 0.0, 3.0, Color("2c3138"))
	RoomBuilder._glow(RoomBuilder.box(parent, Rect2(middle - Vector2(0.24, 0.24), Vector2(0.48, 0.48)), 3.0, 0.45, Color("ffe2b0")), Color("ffc670"), 2.2)
	RoomBuilder._lamp(parent, middle, Color("ffcf8a"), 9.0, 1.6, false)


## A stack in each cell, different from its neighbors but always the same.
static func _crates(parent: Node3D, r: Rect2, _color: Color) -> void:
	Detail.stacks(parent, r)


# --- Hand-made zones ----------------------------------------------------------

## A raised rim around something you can see and shoot across, but not walk into.
static func _pit(parent: Node3D, r: Rect2, color: Color) -> void:
	RoomBuilder.box(parent, r.grow(-0.02), 0.0, 0.03, Color("0b0d10"))
	for edge: Rect2 in [Rect2(r.position, Vector2(r.size.x, 0.3)), Rect2(r.position.x, r.end.y - 0.3, r.size.x, 0.3), Rect2(r.position, Vector2(0.3, r.size.y)), Rect2(r.end.x - 0.3, r.position.y, 0.3, r.size.y)]:
		RoomBuilder.box(parent, edge, 0.0, 0.35, Color("4a5058"))
	Surface.box(parent, r.grow(-0.3), 0.03, 0.03, "molten" if color.v > 0.7 else "water", color if color.v > 0.7 else color.lightened(0.12), 1.0, 0.0, 0.0)
	RoomBuilder._lamp(parent, r.get_center(), color, 13.0, 1.6, false)


static func _conveyor(parent: Node3D, r: Rect2) -> void:
	var along := r.size.x >= r.size.y
	RoomBuilder.box(parent, r.grow(-0.35), 0.0, 0.65, Color("3a3d42"))
	RoomBuilder.box(parent, r.grow(-0.2), 0.65, 0.12, Color("1d1f22"))
	for i in int(maxf(r.size.x, r.size.y) / 0.8):
		var at := 0.4 + i * 0.8
		RoomBuilder.box(parent, Rect2(r.position + Vector2(at, 0.25), Vector2(0.1, r.size.y - 0.5)) if along else Rect2(r.position + Vector2(0.25, at), Vector2(r.size.x - 0.5, 0.1)), 0.77, 0.03, Color("8a6a3c"))
	WallPieces.table(parent, r, 0.79, ["crate", "", "", "drum", "", "parts", "", "", "box", "", "sack"])


## A waist-high bookcase with a row of books on top.
static func _shelf(parent: Node3D, r: Rect2) -> void:
	RoomBuilder.box(parent, r.grow(-0.2), 0.0, 0.8, Color("4d3a2b"))
	RoomBuilder.box(parent, r.grow(-0.1), 0.8, 0.1, Color("6b5038"))
	for y in int(r.size.y / 1.0):
		for x in int(r.size.x / 1.0):
			_books(parent, r.position + Vector2(x + 0.15, y + 0.6), true, 0.9)


static func _barrier(parent: Node3D, r: Rect2) -> void:
	RoomBuilder.box(parent, r.grow(-0.15), 0.0, 0.35, Color("6f6b64"))
	RoomBuilder.box(parent, r.grow(-0.4), 0.35, 0.6, Color("85807a"))
	RoomBuilder.box(parent, r.grow(-0.38), 0.65, 0.14, Color("d0622b"))


## Repeats something small along every wall face that the camera can see and people can reach.
static func _wall_row(parent: Node3D, arena: Arena, gap: float, draw: Callable) -> void:
	for r in arena.tall:
		if r in arena.trains or arena.is_door(r) or RoomBuilder._hides_room(arena, r):  # nothing stands taller than a low wall
			continue
		for along: bool in [true, false]:
			for i in int((r.size.x if along else r.size.y) / gap):
				var at := Vector2(r.position.x + (i + 0.5) * gap, r.end.y) if along else Vector2(r.end.x, r.position.y + (i + 0.5) * gap)
				if arena.is_open(arena.cell(at + (Vector2(0, 0.5) if along else Vector2(0.5, 0)))):
					draw.call(parent, at, along, 0.55)


static func _books(parent: Node3D, at: Vector2, along: bool, height: float) -> void:
	var pick := absi(hash(at))
	if pick % 5 == 0:
		return
	var tall := 0.3 + (pick / 7) % 4 * 0.07
	var size := Vector2(0.38, 0.12) if along else Vector2(0.12, 0.38)
	RoomBuilder.box(parent, Rect2(at - Vector2(size.x / 2, 0) if along else at - Vector2(0, size.y / 2), size), height, tall, [Color("6e3b35"), Color("38506e"), Color("5d5a3a"), Color("77603f")][pick % 4] as Color)


## Most windows are dark. A few still have someone behind them.
static func _window(parent: Node3D, at: Vector2, along: bool, _height: float) -> void:
	var lit := absi(hash(at)) % 6 == 0
	var pane := RoomBuilder.box(parent, Rect2(at - Vector2(0.45, 0), Vector2(0.9, 0.05)) if along else Rect2(at - Vector2(0, 0.45), Vector2(0.05, 0.9)), 0.6, 0.6, Color("ffdf9e") if lit else Color("1a222b"))
	if lit:
		RoomBuilder._glow(pane, Color("ffc670"), 1.3)


# --- Drains -----------------------------------------------------------------

static func _water(parent: Node3D, r: Rect2, color := Color("24807a")) -> void:
	var m := Surface.box(parent, r, 0.0, 0.025, "water", color, 1.0, 0.0, 0.0)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Low cover here is a fat pipe lying on two blocks.
static func _big_pipe(parent: Node3D, r: Rect2) -> void:
	var along := r.size.x >= r.size.y
	var length := maxf(r.size.x, r.size.y)
	var c := r.get_center()
	for side: float in [-0.48, 0.48]:
		var off := Vector2(0, side) if along else Vector2(side, 0)
		_pipe(parent, c + off, 0.5, length - 0.1, 0.46, along, Color("7d5a3c"))
		for end: float in [-0.5, 0.0, 0.5]:
			var shift := Vector2(end * (length - 0.4), 0) if along else Vector2(0, end * (length - 0.4))
			_pipe(parent, c + off + shift, 0.5, 0.22, 0.52, along, Color("4b4a48"))


## Thin pipes on the wall faces that the camera can see.
static func _wall_pipes(parent: Node3D, r: Rect2, half: float) -> void:
	if is_equal_approx(r.end.x, half) and r.size.x <= Arena.CELL or is_equal_approx(r.end.y, half) and r.size.y <= Arena.CELL:
		return
	var along := r.size.x >= r.size.y
	var length := maxf(r.size.x, r.size.y)
	if length < Arena.CELL * 2:
		return
	var c := r.get_center()
	var face := Vector2(c.x, r.end.y + 0.12) if along else Vector2(r.end.x + 0.12, c.y)
	_pipe(parent, face, 1.12, length, 0.11, along, Color("8a6a45"))
	_pipe(parent, face, 0.8, length, 0.07, along, Color("5d7a72"))


static func _pipe(parent: Node3D, at: Vector2, height: float, length: float, radius: float, along_x: bool, color: Color) -> void:
	var tube := CylinderMesh.new()
	tube.top_radius = radius
	tube.bottom_radius = radius
	tube.height = length
	tube.radial_segments = 16
	var m := _mesh(parent, tube, Vector3(at.x, height, at.y), color)
	(m.material_override as StandardMaterial3D).metallic = 0.3
	(m.material_override as StandardMaterial3D).roughness = 0.6
	m.rotation_degrees = Vector3(0, 0, 90) if along_x else Vector3(90, 0, 0)


# --- People -----------------------------------------------------------------

## One of the townspeople, dressed for their trade and facing the camera.
static func person(parent: Node3D, at: Vector2, key: String, color: Color) -> void:
	var body := Figure.new(Wardrobe.townsperson(key, color), true)
	body.position = Vector3(at.x, 0, at.y)
	body.rotation_degrees.y = 225
	parent.add_child(body)

## The Loom: a standing frame with threads of light.
static func loom(parent: Node3D, at: Vector2, color: Color) -> void:
	for x: float in [-0.75, 0.65]:
		RoomBuilder.box(parent, Rect2(at.x + x, at.y - 0.15, 0.12, 0.3), 0.0, 1.9, Color("343b46"))
	for y: float in [0.1, 1.8]:
		RoomBuilder.box(parent, Rect2(at.x - 0.8, at.y - 0.2, 1.6, 0.4), y, 0.14, Color("343b46"))
	for i in 9:
		RoomBuilder._glow(RoomBuilder.box(parent, Rect2(at.x - 0.58 + i * 0.14, at.y - 0.015, 0.03, 0.03), 0.24, 1.56, color), color, 1.8)


static func _mesh(parent: Node3D, mesh: Mesh, at: Vector3, color: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = at
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.85
	m.material_override = mat
	parent.add_child(m)
	return m
