class_name PlaceView
extends Node3D
## Draws what is special about the Ticket Hall, the Old Gym and Butcher's Hall.
## ErrandView does the same for the places with something to dig up, chase or hide from.

var main: GameMain
var _arena: Arena
var _bell: MeshInstance3D
var _panes: Array[MeshInstance3D] = []
var _open_for: Array[float] = []  # seconds each ticket window stays lit
var _bag: Node3D
var _name_tags: Array[Label3D] = []
var _hanging: Array[Node3D] = []
var _sway: Array[float] = []
var _switches: Array[MeshInstance3D] = []
var _room_lights: Array[OmniLight3D] = []


static func make(for_main: GameMain, world: Node3D) -> PlaceView:
	var v := PlaceView.new()
	v.main = for_main
	v._arena = for_main.sim.arena
	world.add_child(v)
	match Errands.kind(for_main.sim):
		"bell":
			v._build_hall()
		"bouts":
			v._build_gym()
		"butcher":
			v._build_cold()
	return v


func _box(at: Vector2, size: Vector2, bottom: float, height: float, color: Color, glow := 0.0, parent: Node3D = self) -> MeshInstance3D:
	var m := RoomBuilder.box(parent, Rect2(at - size / 2.0, size), bottom, height, color)
	if glow > 0.0:
		RoomBuilder._glow(m, color, glow)
	return m


# --- The Ticket Hall --------------------------------------------------------------

func _build_hall() -> void:
	var at: Vector2 = _arena.marks.bell[0].pos
	_box(at, Vector2(1.0, 0.7), 0.0, 0.95, Color("6b4a2e"))
	_box(at, Vector2(1.1, 0.8), 0.95, 0.07, Color("a5793f"))
	var dome := SphereMesh.new()
	dome.radius = 0.2
	dome.height = 0.2
	dome.is_hemisphere = true
	_bell = Scenery._mesh(self, dome, Vector3(at.x, 1.02, at.y), Color("ffcf5a"))
	RoomBuilder._glow(_bell, Color("ffcf5a"), 1.0)
	RoomBuilder._sign(self, at, "Ring for service", Color("ffe3a0"), 1.75)
	for w: Dictionary in _arena.marks.window:
		var wall: Vector2 = w.pos + Vector2(0, -0.96)
		_box(wall, Vector2(1.9, 0.14), 0.0, 0.85, Color("6b4a2e"))
		_box(wall + Vector2(0, 0.08), Vector2(1.9, 0.2), 0.85, 0.08, Color("a5793f"))
		_panes.append(_box(wall, Vector2(1.5, 0.08), 0.93, 0.6, Color("2a3530"), 0.1))
		_open_for.append(0.0)
	var bag: Vector2 = _arena.marks.bag[0].pos
	_bag = Node3D.new()
	add_child(_bag)
	_box(bag, Vector2(0.95, 0.5), 0.0, 0.42, Color("4f6a86"), 0.12, _bag)
	_box(bag, Vector2(0.5, 0.08), 0.42, 0.14, Color("2c3138"), 0.0, _bag)
	_box(bag + Vector2(0, 0.26), Vector2(0.3, 0.05), 0.12, 0.2, Color("ffe08a"), 1.6, _bag)


func _show_hall(delta: float) -> void:
	var left: int = Bell.lines().size() - int(main.sim.place.rung)
	var ready := left > 0 and not Bell._busy(main.sim)
	(_bell.material_override as StandardMaterial3D).emission_energy_multiplier = 1.4 + sin(Time.get_ticks_msec() / 220.0) if ready else 0.05
	for i in _panes.size():
		_open_for[i] = maxf(0.0, _open_for[i] - delta)
		var mat := _panes[i].material_override as StandardMaterial3D
		mat.emission = Color("ffd98a") if _open_for[i] > 0.0 else Color("5fe0a0")
		mat.emission_energy_multiplier = 2.6 if _open_for[i] > 0.0 else 0.35 if left > 0 else 0.0
	_bag.visible = not main.player().opened.has(Bell.bag_key(main.sim))


# --- The Old Gym --------------------------------------------------------------------

func _build_gym() -> void:
	for b: Dictionary in _arena.marks.bench:
		_box(b.pos, Vector2(1.7, 0.55), 0.38, 0.1, Color("9a7040"))
		for side: float in [-0.65, 0.65]:
			_box(b.pos + Vector2(side, 0), Vector2(0.1, 0.45), 0.0, 0.38, Color("2c3138"))
		_box(b.pos + Vector2(0.4, 0), Vector2(0.5, 0.35), 0.48, 0.06, Color("e8ecec"))
	# Canvas under each fighter, and ropes between posts where there are any.
	var ropes: Array[Color] = [Color("d8483c"), Color("eef0f0"), Color("3f78c8")]
	for i in main.sim.place.ids.size():
		var e := Bouts.fighter(main.sim, i)
		var r := Rect2(e.home - Vector2(5, 3.4), Vector2(10, 6.8))
		if i == 0:  # between the four posts
			r = Rect2(_arena._spot([14, 8]), _arena._spot([21, 12]) - _arena._spot([14, 8]))
		elif i == 2:
			r = Rect2(_arena._spot([33, 24]) - Vector2(8.4, 5.0), Vector2(16.8, 10.0))
		RoomBuilder.box(self, r, 0.0, 0.03, Color("8d8a78") if i != 1 else Color("a87a48"))
		for edge: Rect2 in [Rect2(r.position, Vector2(r.size.x, 0.12)), Rect2(r.position.x, r.end.y - 0.12, r.size.x, 0.12), Rect2(r.position, Vector2(0.12, r.size.y)), Rect2(r.end.x - 0.12, r.position.y, 0.12, r.size.y)]:
			RoomBuilder._glow(RoomBuilder.box(self, edge, 0.03, 0.015, ropes[i]), ropes[i], 0.5)
		RoomBuilder._lamp(self, r.get_center(), Color("fff2d8"), 13.0, 3.4, false)
		_name_tags.append(RoomBuilder._sign(self, e.home, "", Color("ffd23f"), 2.9))
	var corner := _arena._spot(_arena.data.corner)
	_box(corner, Vector2(0.6, 0.6), 0.0, 0.5, Color("a83232"))
	_box(corner, Vector2(0.7, 0.7), 0.5, 0.07, Color("2c3138"))
	_box(corner + Vector2(0.55, 0.3), Vector2(0.35, 0.35), 0.0, 0.4, Color("6d7f8c"))
	RoomBuilder._glow(RoomBuilder.box(self, Rect2(corner - Vector2(1.0, 1.0), Vector2(2, 2)), 0.02, 0.02, Color("7a2c2c")), Color("ff5a4a"), 0.35)


func _show_gym() -> void:
	for i in _name_tags.size():
		var e := Bouts.fighter(main.sim, i)
		var view: ActorView = main.views.get(e.id)
		if view:
			_name_tags[i].position = view.position + Vector3.UP * (4.5 if e.tier == "boss" else 2.9)
		_name_tags[i].visible = view != null and view.visible and main.sim.place.bout != i
		_name_tags[i].text = "Bout %d: %s" % [i + 1, e.display_name] if e.habit == "waits" else "%s, beaten" % e.display_name
		_name_tags[i].modulate = Color("ffd23f") if e.habit == "waits" else Color("9aa3ad")


# --- Butcher's Hall --------------------------------------------------------------------

func _build_cold() -> void:
	for r in _arena.veils:
		var along := r.size.x > r.size.y
		var length := maxf(r.size.x, r.size.y)
		var rail := Rect2(r.position.x, r.get_center().y - 0.05, r.size.x, 0.1) if along else Rect2(r.get_center().x - 0.05, r.position.y, 0.1, r.size.y)
		RoomBuilder.box(self, rail, 2.05, 0.08, Color("7f8c90"))
		for i in int(length / 0.8):
			var shift := (i + 0.5) * 0.8
			_hang(Vector2(r.position.x + shift, r.get_center().y) if along else Vector2(r.get_center().x, r.position.y + shift))
	for b: Dictionary in _arena.marks.butcher:
		var block: Vector2 = b.pos + Vector2(0, -0.8)
		_box(block, Vector2(1.0, 0.6), 0.0, 0.85, Color("7d5c3a"))
		_box(block, Vector2(1.1, 0.7), 0.85, 0.12, Color("b08a58"))
		_box(block + Vector2(0.2, 0), Vector2(0.4, 0.06), 0.97, 0.03, Color("dfe8ec"), 0.3)
	for l: Dictionary in _arena.marks.light:
		_box(l.pos, Vector2(0.28, 0.28), 0.0, 1.1, Color("39424c"))
		_switches.append(_box(l.pos, Vector2(0.36, 0.36), 1.1, 0.16, Color("ffd98a"), 1.4))
		var room := Butcher.room(_arena, l.index)
		# Two hanging lamps light a whole cold room.
		for share: float in [0.27, 0.73]:
			var lamp := OmniLight3D.new()
			lamp.position = Vector3(room.position.x + room.size.x * share, 5.5, room.get_center().y)
			lamp.omni_range = maxf(room.size.x, room.size.y) * 0.62
			lamp.light_color = Color("e6f4ff")
			lamp.light_energy = 0.0
			add_child(lamp)
			_room_lights.append(lamp)


## One side of something on a hook. It turns around the rail above it.
func _hang(at: Vector2) -> void:
	var pick := absi(hash(at))
	var node := Node3D.new()
	node.position = Vector3(at.x, 2.05, at.y)
	add_child(node)
	var side := CapsuleMesh.new()
	side.radius = 0.2 + pick % 3 * 0.03
	side.height = 1.15 + pick % 4 * 0.1
	var body := Scenery._mesh(node, side, Vector3(0, -0.95, 0), Color("9c4a4e").lightened(pick % 4 * 0.07))
	body.scale = Vector3(1.0, 1.0, 0.7)
	body.rotation.y = pick % 7 * 0.45
	RoomBuilder.box(node, Rect2(-0.025, -0.025, 0.05, 0.05), -0.42, 0.42, Color("c8d2d6"))
	_hanging.append(node)
	_sway.append(0.0)


## Rows move when someone passes through, even someone you can't see yet.
func _show_cold(delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var walkers: Array[Vector2] = []
	for a in main.sim.actors:
		if a.alive and (a.moving or a.dash_target != 0):
			walkers.append(a.pos)
	for i in _hanging.size():
		var at := Vector2(_hanging[i].position.x, _hanging[i].position.z)
		for w in walkers:
			if at.distance_squared_to(w) < 1.7:
				_sway[i] = 1.0
		_sway[i] = maxf(0.0, _sway[i] - delta * 0.35)
		_hanging[i].rotation = Vector3(sin(now * 4.3 + i * 0.7), 0, cos(now * 3.9 + i * 1.1)) * 0.38 * _sway[i] * _sway[i]
	for i in _switches.size():
		var on: bool = main.sim.place.lit.has(i)
		(_switches[i].material_override as StandardMaterial3D).emission = Color("5dff9a") if on else Color("ffb13c")
		for j in 2:
			_room_lights[i * 2 + j].light_energy = lerpf(_room_lights[i * 2 + j].light_energy, 8.0 if on else 0.0, 1.0 - exp(-14.0 * delta))


# --- Every frame, and events -----------------------------------------------------------

func _process(delta: float) -> void:
	if main.sim.arena != _arena:
		return
	match Errands.kind(main.sim):
		"bell":
			_show_hall(delta)
		"bouts":
			_show_gym()
		"butcher":
			_show_cold(delta)


func show_event(e: Dictionary) -> void:
	var view: ActorView = main.views.get(e.actor)
	match str(e.type):
		"bell":
			main.sounds.play("bell")
		"climb":
			var who := main.sim.find(e.actor)
			for i in _panes.size():
				if who and _arena.marks.window[i].pos.distance_to(who.pos) < 2.0:
					_open_for[i] = 1.6
			main.sounds.play("slam")
		"bout_won":
			main.sounds.play("bell")
			if view:
				Effects.number(self, view.position + Vector3.UP * 2.6, "Beaten!", Color("8dffb0"))
		"bout_lost":
			main.sounds.play("heavy")
			main._shake = maxf(main._shake, 0.6)
		"lights":
			main.sounds.play("click")
		"knife":
			# Louder when closer, and from his side of the screen.
			var to: Vector2 = e.pos - main.player().pos
			var gap := to.length()
			main.sounds.play_from("knife", clampf(to.dot(Vector2(1, -1).normalized()) / maxf(gap, 6.0), -1.0, 1.0), -3.0 - gap * 0.36)
