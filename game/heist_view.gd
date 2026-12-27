class_name HeistView
extends Node3D
## Bargain Mile: shutters, service doors, what stands on the shelves, the vault dial, and how every store is furnished.

const LOUD := Color("ff8a3c")
const QUIET := Color("59d185")

var main: GameMain
var _arena: Arena
var _doors: Array[Node3D] = []
var _goods: Array[Node3D] = []
var _dial: MeshInstance3D
var _wheel: Node3D


static func make(for_main: GameMain, parent: Node3D) -> HeistView:
	var v := HeistView.new()
	v.main = for_main
	v._arena = for_main.sim.arena
	parent.add_child(v)
	for s in v._arena.shutters:
		v._door(s)
	for s: Dictionary in Heist.rules().stores:
		v._stash(v._arena.marks[s.mark][0].pos, Color(str(GameData.gear.families[s.part].hue)), s.folk == "")
	v._build_dial(v._arena.marks.dial[0].pos)
	return v


func _door(s: Dictionary) -> void:
	var r: Rect2 = s.rect
	var wide := _arena.runs_wide(r)
	var color := QUIET if s.quiet else LOUD
	# A strip on the floor stays when the door is up, so you always know which kind of way in it was.
	RoomBuilder._glow(RoomBuilder.box(self, r.grow_individual(0, -0.85, 0, -0.85) if wide else r.grow_individual(-0.85, 0, -0.85, 0), 0.0, 0.025, color), color, 0.6)
	var node := Node3D.new()
	add_child(node)
	_doors.append(node)
	var slab := r.grow_individual(0, -0.75, 0, -0.75) if wide else r.grow_individual(-0.75, 0, -0.75, 0)
	RoomBuilder.box(node, slab, 0.0, 1.5, Color("4b5a55") if s.quiet else Color("747c86"))
	if s.quiet:
		var face := slab.grow_individual(-0.35, 0.04, -0.35, 0.04) if wide else slab.grow_individual(0.04, -0.35, 0.04, -0.35)
		RoomBuilder.box(node, face, 0.15, 1.15, Color("39463f"))
		RoomBuilder._glow(RoomBuilder.box(node, face.grow(0.02), 1.3, 0.1, color), color, 1.6)
	else:
		for i in 6:
			RoomBuilder.box(node, slab.grow_individual(0, 0.04, 0, 0.04) if wide else slab.grow_individual(0.04, 0, 0.04, 0), 0.1 + i * 0.23, 0.05, Color("4a515a"))
		RoomBuilder._glow(RoomBuilder.box(node, slab.grow_individual(0, 0.05, 0, 0.05) if wide else slab.grow_individual(0.05, 0, 0.05, 0), 1.42, 0.1, color), color, 1.2)
	node.position.y = 0.0 if s.down else 1.55
	node.scale.y = 1.0 if s.down else 0.05


## Bottles of one kind on a small stand. They are gone until the store fills up again.
func _stash(at: Vector2, color: Color, special: bool) -> void:
	RoomBuilder.box(self, Rect2(at - Vector2(0.5, 0.35), Vector2(1.0, 0.7)), 0.0, 0.65, Color("3a3440") if not special else Color("6a5426"))
	RoomBuilder._glow(RoomBuilder.box(self, Rect2(at - Vector2(0.54, 0.39), Vector2(1.08, 0.78)), 0.65, 0.05, color.darkened(0.3)), color, 0.5)
	var node := Node3D.new()
	add_child(node)
	_goods.append(node)
	for spot: Vector2 in ([Vector2.ZERO] if special else [Vector2(-0.28, 0.08), Vector2(0.0, -0.1), Vector2(0.28, 0.1)]):
		var tall := 0.42 if special else 0.3
		RoomBuilder._glow(RoomBuilder.box(node, Rect2(at + spot - Vector2(0.09, 0.09), Vector2(0.18, 0.18)), 0.7, tall, color), color, 1.5)
		RoomBuilder.box(node, Rect2(at + spot - Vector2(0.045, 0.045), Vector2(0.09, 0.09)), 0.7 + tall, 0.12, Color("e8e4dc"))
	var light := OmniLight3D.new()
	light.position = Vector3(at.x, 1.4, at.y)
	light.light_color = color
	light.omni_range = 3.5
	light.light_energy = 1.4
	node.add_child(light)


func _build_dial(at: Vector2) -> void:
	RoomBuilder.box(self, Rect2(at - Vector2(0.55, 0.3), Vector2(1.1, 0.6)), 0.0, 1.3, Color("4a4030"))
	_dial = RoomBuilder.box(self, Rect2(at - Vector2(0.58, 0.33), Vector2(1.16, 0.66)), 1.3, 0.07, Color("ffc94a"))
	RoomBuilder._glow(_dial, Color("ffc94a"), 1.2)
	_wheel = Node3D.new()
	_wheel.position = Vector3(at.x, 0.85, at.y + 0.36)
	add_child(_wheel)
	for turn in 3:
		var bar := Scenery._mesh(_wheel, ActorView._box(Vector3(0.62, 0.07, 0.05)), Vector3.ZERO, Color("d8b45a"))
		bar.rotation.z = turn * PI / 3.0


func _process(delta: float) -> void:
	if main.sim.arena != _arena or not main.sim.place.has("tasks"):
		return
	var now := Time.get_ticks_msec() / 1000.0
	var busy := {}
	for t: Dictionary in main.sim.place.tasks.values():
		busy["%s %d" % [t.do, t.n]] = true
	for i in _doors.size():
		var down: bool = _arena.shutters[i].down
		_doors[i].scale.y = move_toward(_doors[i].scale.y, 1.0 if down else 0.05, delta * 4.0)
		_doors[i].position.y = (1.0 - _doors[i].scale.y) * 1.62
		_doors[i].position.x = sin(now * 45.0) * 0.02 if busy.has("pry %d" % i) else 0.0
	for i in _goods.size():
		_goods[i].visible = Heist.stocked(main.sim, main.player(), i)
	var free := Heist.manager(main.sim) == null
	var color := Color("5dff9a") if Gates.is_open(_arena, "1") else Color("ffc94a") if free else Color("ff4a3c")
	(_dial.material_override as StandardMaterial3D).emission = color
	if busy.has("dial 0"):
		_wheel.rotation.z += delta * 3.0


func show_event(e: Dictionary) -> void:
	var at := GameMain.to_world(e.pos)
	Effects.arc(self, at + Vector3.UP * 0.15, Vector2.RIGHT, float(Heist.rules().loud) * 0.35, 360.0, LOUD)
	main.sounds.play_at("slam", e.pos, 0.0)
	main._shake = maxf(main._shake, 0.45)


# --- Furniture ------------------------------------------------------------------

## The store a spot belongs to, or "" out on the street and below it.
static func store_at(arena: Arena, at: Vector2) -> String:
	for s: Dictionary in Heist.rules().stores:
		if room(arena, s).has_point(at):
			return s.folk if s.folk else "store"
	return ""


static func room(arena: Arena, s: Dictionary) -> Rect2:
	return Rect2(Vector2(s.room[0], s.room[1]) * Arena.CELL - Vector2(arena.half, arena.half), Vector2(s.room[2], s.room[3]) * Arena.CELL)


## Shelves with goods in the colors of the store.
static func shelf(parent: Node3D, r: Rect2, arena: Arena) -> void:
	var store := store_at(arena, r.get_center())
	if store == "":
		RoomBuilder.box(parent, r.grow(-0.2), 0.0, 0.7, Color("5a5660"))
		RoomBuilder.box(parent, r.grow(-0.1), 0.7, 0.08, Color("7a7484"))
		RoomBuilder._glow(RoomBuilder.box(parent, r.grow(-0.14), 0.2, 0.05, Color("ff5aa8")), Color("ff5aa8"), 0.7)
		return
	var hue: Color = Color(str(GameData.folk.places.bargainmile[store].color))
	RoomBuilder.box(parent, r.grow(-0.3), 0.0, 0.95, Color("3c3a44"))
	for height: float in [0.12, 0.52]:
		RoomBuilder.box(parent, r.grow(-0.12), height, 0.05, Color("9a96a4"))
	RoomBuilder.box(parent, r.grow(-0.12), 0.95, 0.05, hue.darkened(0.35))
	var lots: Array = [[], [], []]
	var number := 0
	for height: float in [0.17, 0.57, 1.0]:
		for side in 4:
			var along := side < 2
			var long := (r.size.x if along else r.size.y) - 0.4
			for i in int(long / 0.27):
				number += 1
				var pick := absi(hash(r.position + Vector2(number, 3)))
				if pick % 4 == 0:  # somebody was here before you
					continue
				var k := 0.3 + i * 0.27
				var spot := Vector2(k, 0.24 if side == 0 else r.size.y - 0.24) if along else Vector2(0.24 if side == 2 else r.size.x - 0.24, k)
				var tall := 0.6 + pick / 7 % 5 * 0.12
				(lots[pick / 3 % 3] as Array).append(Transform3D(Basis.IDENTITY.scaled(Vector3(1, tall, 1)), Vector3(r.position.x + spot.x, height + 0.15 * tall, r.position.y + spot.y)))
	for n in 3:
		var spots: Array[Transform3D] = []
		spots.assign(lots[n])
		var made := Scenery._scatter(parent, spots, Vector3(0.17, 0.3, 0.17), [hue, hue.lightened(0.45), Color("8a8490")][n])
		if made and n == 0:
			RoomBuilder._glow_material(made.material_override, hue, 0.25)


## Whatever fills the bigger blocks: washers, cages, game cabinets, cars.
static func block(parent: Node3D, r: Rect2, arena: Arena, color: Color) -> void:
	var tile := (r.get_center() + Vector2(arena.half, arena.half)) / Arena.CELL
	if tile.y >= 43.0 and tile.x < 83.0:
		Scenery._wrecks(parent, r)
	elif tile.y > 10.0 and tile.y < 21.0 and tile.x > 19.5 and tile.x < 27.5:
		Scenery._washers(parent, r)
	elif tile.y > 28.0 and tile.x > 48.0 and tile.x < 63.0:
		_cabinets(parent, r)
	elif tile.y > 9.0 and tile.y < 21.0 and tile.x < 17.0 or store_at(arena, r.get_center()) == "vet":
		_cages(parent, r)
	else:
		Scenery._crates(parent, r, color)


static func _cabinets(parent: Node3D, r: Rect2) -> void:
	for y in int(r.size.y / Arena.CELL):
		for x in int(r.size.x / 1.0):
			var at := r.position + Vector2(x + 0.5, y * Arena.CELL + 1.0)
			var pick := absi(hash(at))
			var paint := [Color("ff4fa0"), Color("3fe0ff"), Color("a878ff"), Color("ffb03a")][pick % 4] as Color
			RoomBuilder.box(parent, Rect2(at - Vector2(0.4, 0.45), Vector2(0.8, 0.9)), 0.0, 1.15, paint.darkened(0.7))
			var screen := RoomBuilder.box(parent, Rect2(at + Vector2(-0.3, 0.43), Vector2(0.6, 0.05)), 0.62, 0.38, paint if pick % 3 else Color("14161c"))
			if pick % 3:
				RoomBuilder._glow(screen, paint, 1.6)
			RoomBuilder._glow(RoomBuilder.box(parent, Rect2(at - Vector2(0.4, 0.45), Vector2(0.8, 0.9)), 1.15, 0.1, paint), paint, 0.5)


static func _cages(parent: Node3D, r: Rect2) -> void:
	RoomBuilder.box(parent, r.grow(-0.15), 0.0, 0.12, Color("4a4650"))
	RoomBuilder.box(parent, r.grow(-0.3), 0.12, 0.7, Color("17151b"))
	RoomBuilder.box(parent, r.grow(-0.15), 0.85, 0.08, Color("8a8894"))
	var bars: Array[Transform3D] = []
	for i in int((r.size.x - 0.3) / 0.24) + 1:
		for y: float in [0.18, r.size.y - 0.18]:
			bars.append(Transform3D(Basis.IDENTITY, Vector3(r.position.x + 0.16 + i * 0.24, 0.48, r.position.y + y)))
	for i in int((r.size.y - 0.3) / 0.24) + 1:
		for x: float in [0.18, r.size.x - 0.18]:
			bars.append(Transform3D(Basis.IDENTITY, Vector3(r.position.x + x, 0.48, r.position.y + 0.16 + i * 0.24)))
	Scenery._scatter(parent, bars, Vector3(0.04, 0.75, 0.04), Color("b0aebc"))
	# The lid: a hatch over every cage, a few sacks of feed, a bowl.
	var d := Detail.new()
	for y in int(r.size.y / Arena.CELL):
		for x in int(r.size.x / Arena.CELL):
			var at := r.position + Vector2(x + 0.5, y + 0.5) * Arena.CELL
			var pick := absi(hash(at))
			d.box(Vector3(at.x, 0.935, at.y), Vector3(1.5, 0.02, 1.5), Color("1c1a22"))
			for i in 7:
				d.box(Vector3(at.x - 0.66 + i * 0.22, 0.955, at.y), Vector3(0.05, 0.04, 1.5), Color("a4a2b0"))
			d.box(Vector3(at.x, 0.965, at.y), Vector3(1.5, 0.04, 0.06), Color("a4a2b0"))
			d.box(Vector3(at.x + 0.6, 1.0, at.y + 0.6), Vector3(0.16, 0.06, 0.1), Color("d8a828"))
			if pick % 3 == 0:
				for i in 2:
					d.box(Vector3(at.x - 0.2, 1.06 + i * 0.17, at.y - 0.1), Vector3(0.8, 0.17, 0.5), Color("c8a868") if i else Color("8a4a3a"), pick % 5 * 0.2 + i * 0.3)
			elif pick % 3 == 1:
				d.rod(Vector3(at.x + 0.2, 1.01, at.y - 0.3), 0.18, 0.08, Color("5fa8c8"))
	d.build(parent, true)


## Out on the street the walls are shop windows. Some are boarded up, a few still light up.
static func dress(parent: Node3D, arena: Arena) -> void:
	# Every store kept its own floor. Down in the parking level the bays are still painted.
	for s: Dictionary in Heist.rules().stores:
		var kind: String = {"garden": "planks", "hardware": "concrete", "pet": "concrete", "store": "planks"}.get(s.folk if s.folk else "store", "tiles")
		Surface.box(parent, room(arena, s), 0.0, 0.012, kind, Color(str(GameData.folk.places.bargainmile[s.folk if s.folk else "store"].color)).lerp(Color("85838f"), 0.62), 0.8, 0.45, 0.35)
	var lines: Array[Transform3D] = []
	for x in range(5, 60):
		for y: int in [49, 61]:
			var at := Vector2(x, y) * Arena.CELL - Vector2(arena.half, arena.half) + Vector2(0, 1.4 if y == 49 else 0.6)
			if x % 2 and arena.is_open(arena.cell(at)):
				lines.append(Transform3D(Basis.IDENTITY, Vector3(at.x, 0.014, at.y)))
	Scenery._scatter(parent, lines, Vector3(0.12, 0.012, 2.6), Color("c8b458"))
	Scenery._ferns(parent, arena)
	Scenery._shards(parent, arena)
	for s: Dictionary in arena.data.signs:
		Ward._neon(parent, arena, s)
	Scenery._wall_row(parent, arena, 2.6, func(node: Node3D, at: Vector2, along: bool, height: float) -> void:
		var tile := (at + Vector2(arena.half, arena.half)) / Arena.CELL
		if tile.y > 21.5 and tile.y < 28.5 and tile.x < 82.0:
			_window(node, at, along)
		elif tile.y >= 43.0 and tile.x < 83.0:
			Scenery._sheet(node, at, along, height))


static func _window(parent: Node3D, at: Vector2, along: bool) -> void:
	var pick := absi(hash(at))
	var pane := Rect2(at - Vector2(0.95, 0), Vector2(1.9, 0.05)) if along else Rect2(at - Vector2(0, 0.95), Vector2(0.05, 1.9))
	if pick % 5 == 0:  # boarded up
		for i in 3:
			RoomBuilder.box(parent, pane, 0.3 + i * 0.34, 0.24, Color("7a5c3e").darkened(i * 0.08))
		return
	var tint := [Color("ff5aa8"), Color("4fd8ff"), Color("ffb45a")][pick / 5 % 3] as Color
	var glass := RoomBuilder.box(parent, pane, 0.3, 0.95, Color("1a1e28"))
	if pick % 3 == 0:
		RoomBuilder._glow(glass, tint, 0.55)
	RoomBuilder.box(parent, pane.grow(0.03), 1.25, 0.06, Color("8a8694"))
