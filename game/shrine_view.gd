class_name ShrineView
extends Node3D
## The same small room behind every red door: a red floor, tall banners, candles, and a lantern that burns for a Paragon
## once they have found it. The door itself flares up the moment a Paragon sees it.

const RED := Color("ff2f3a")
const FLAME := Color("ffb45a")

var main: GameMain
var _door: Dictionary  # its own, as the next area may be there before this view is gone
var _room := Node3D.new()  # everything behind the door, unseen until it opens
var _walls := Node3D.new()
var _lid := Node3D.new()  # what lies there instead, on open land
var _flame: MeshInstance3D
var _lamp := OmniLight3D.new()
var _glow := OmniLight3D.new()  # over the door
var _beam: MeshInstance3D
var _candles: Array[MeshInstance3D] = []
var _flare := 0.0
var _was_open := false
var _lit := 0.0


static func make(for_main: GameMain, world: Node3D) -> ShrineView:
	var s := for_main.sim.arena.shrine
	if s.is_empty():
		return null
	var v := ShrineView.new()
	v.main = for_main
	v._door = Shrines.door(for_main.sim.arena)
	v.position = GameMain.to_world(s.door)
	v.rotation.y = atan2(s.to.x, s.to.y)  # from here on, the room lies ahead along z
	world.add_child(v)
	# These two lie along the world's own directions.
	world.add_child(v._walls)
	world.add_child(v._lid)
	var arena := for_main.sim.arena
	for r: Rect2 in s.walls:
		RoomBuilder.wall(v._walls, arena, r, 0.45 if RoomBuilder._hides_room(arena, r) else 1.5)
	if RoadView.look_of(arena) == "farm":
		for part in arena.pieces_without_walls(s.rect):
			Surface.box(v._lid, part, 0.0, 1.42, "grass", Color("3c4430"), 1.4, 0.0, 0.9)
	if arena.data.get("look", "") == "cornices":
		CorniceView.hut(v._lid, s.rect)
	elif arena.land:
		CoastView.rocks(v._lid, s.rect, {"grow": CaveView.ROCK, "sealedlot": Color("4a3a40"), "unbuilt": Color("40502e"), "starport": Color("4c5664")}.get(arena.data.get("look", ""), Color("585e5c")))
	v._show(false)
	return v


func _show(open: bool) -> void:
	_room.visible = open
	_walls.visible = open
	_lid.visible = not open
	for n in get_tree().get_nodes_in_group("shrine_cover"):
		n.visible = not open


## Two red leaves with gold on them. Nothing else in the city looks like it.
static func door(node: Node3D, r: Rect2, wide: bool) -> void:
	var d := Detail.new()
	var c := r.get_center()
	var at := func(along: float, up: float, across: float) -> Vector3: return Vector3(c.x + (along if wide else across), up, c.y + (across if wide else along))
	var size := func(along: float, up: float, across: float) -> Vector3: return Vector3(along if wide else across, up, across if wide else along)
	var gold := Color("d9a441")
	for side: float in [-1.0, 1.0]:
		d.box(at.call(side * 0.44, 0.98, 0.0), size.call(0.84, 1.96, 0.5), Color("b3121d"))
		d.box(at.call(side * 0.92, 1.05, 0.0), size.call(0.16, 2.1, 0.8), Color("5e0c13"))
		d.lit(at.call(side * 0.92, 2.14, 0.0), size.call(0.2, 0.08, 0.84), RED.srgb_to_linear(), 2.6)
		for face: float in [-1.0, 1.0]:
			for up: float in [0.5, 1.42]:
				d.box(at.call(side * 0.44, up, face * 0.26), size.call(0.6, 0.62, 0.05), Color("d81f2c"))
			for up: float in [0.12, 0.96, 1.84]:
				d.box(at.call(side * 0.44, up, face * 0.28), size.call(0.84, 0.07, 0.05), gold)
			d.box(at.call(side * 0.1, 0.98, face * 0.32), size.call(0.06, 0.4, 0.1), gold)
	d.box(at.call(0.0, 2.04, 0.0), size.call(1.9, 0.16, 0.72), Color("5e0c13"))
	for face: float in [-1.0, 1.0]:  # a small lantern over the middle
		d.lit(at.call(0.0, 1.62, face * 0.31), size.call(0.2, 0.3, 0.06), FLAME.srgb_to_linear(), 2.4)
	d.build(node, true)


func _ready() -> void:
	_room.position.y = 0.02
	add_child(_room)
	Surface.box(_room, Rect2(-3, 1, 6, 4), 0.0, 0.03, "paving", Color("7c1a22"), 1.0, 0.35, 0.3)
	RoomBuilder.box(_room, Rect2(-0.8, 0.9, 1.6, 2.4), 0.03, 0.02, Color("b3121d"))
	for side: float in [-1.0, 1.0]:
		RoomBuilder.box(_room, Rect2(side * 0.84 - 0.05, 0.9, 0.1, 2.4), 0.03, 0.03, Color("d9a441"))
	var d := Detail.new()
	var stone := Color("2c2226")
	# The altar in the middle, so it can be seen from any side.
	d.box(Vector3(0, 0.14, 3.5), Vector3(1.7, 0.28, 1.3), stone)
	d.box(Vector3(0, 0.42, 3.5), Vector3(1.2, 0.3, 0.9), stone.lightened(0.08))
	d.box(Vector3(0, 0.6, 3.5), Vector3(1.34, 0.08, 1.04), Color("d9a441"))
	# The lantern on it: a gold frame around the flame.
	for x: float in [-0.24, 0.24]:
		for z: float in [-0.24, 0.24]:
			d.box(Vector3(x, 1.12, 3.5 + z), Vector3(0.06, 0.92, 0.06), Color("d9a441"))
	d.box(Vector3(0, 0.68, 3.5), Vector3(0.62, 0.08, 0.62), Color("d9a441"))
	d.box(Vector3(0, 1.6, 3.5), Vector3(0.66, 0.1, 0.66), Color("d9a441"))
	d.box(Vector3(0, 1.74, 3.5), Vector3(0.3, 0.2, 0.3), Color("d9a441"))
	# Banners on both sides, from poles in the corners.
	for side: float in [-1.0, 1.0]:
		for z: float in [1.7, 4.5]:
			d.rod(Vector3(side * 2.55, 1.35, z), 0.05, 2.7, Color("3a2a20"))
			d.box(Vector3(side * 2.55, 1.75, z + 0.02), Vector3(0.75, 1.7, 0.05), Color("a3101b"))
			d.box(Vector3(side * 2.55, 1.85, z + 0.02), Vector3(0.24, 0.42, 0.09), Color("d9a441"))
			d.box(Vector3(side * 2.55, 2.64, z), Vector3(0.95, 0.07, 0.09), Color("d9a441"))
	d.build(_room, true)
	for spot: Vector3 in [Vector3(-1.25, 0.32, 2.7), Vector3(1.25, 0.24, 2.7), Vector3(-1.45, 0.2, 3.3), Vector3(1.45, 0.36, 3.4), Vector3(-1.2, 0.4, 4.3), Vector3(1.2, 0.3, 4.4)]:
		RoomBuilder.box(_room, Rect2(spot.x - 0.07, spot.z - 0.07, 0.14, 0.14), 0.03, spot.y, Color("e8dcc4"))
		var flame := RoomBuilder.box(_room, Rect2(spot.x - 0.035, spot.z - 0.035, 0.07, 0.07), spot.y + 0.05, 0.13, FLAME)
		RoomBuilder._glow(flame, FLAME, 2.0)
		_candles.append(flame)
	_flame = RoomBuilder.box(_room, Rect2(-0.13, 3.37, 0.26, 0.26), 0.8, 0.6, FLAME)
	RoomBuilder._glow(_flame, FLAME, 1.0)
	_beam = MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = 0.7
	tube.bottom_radius = 0.18
	tube.height = 9.0
	tube.cap_top = false
	tube.cap_bottom = false
	_beam.mesh = tube
	_beam.position = Vector3(0, 6.0, 3.5)
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.material_override = BeaconView._air(Color(FLAME, 0.0))
	_room.add_child(_beam)
	_lamp.position = Vector3(0, 2.6, 3.2)
	_lamp.light_color = Color("ff8a5a")
	_lamp.omni_range = 7.0
	_lamp.light_specular = 0.2
	_room.add_child(_lamp)
	_glow.position = Vector3(0, 2.4, -1.3)
	_glow.light_color = RED
	_glow.omni_range = 7.0
	_glow.light_specular = 0.0
	add_child(_glow)


## You saw the door, or found the shrine.
func flare(strong := 1.0) -> void:
	_flare = strong


func _process(delta: float) -> void:
	var p := main.player()
	if p == null:
		return
	var now := Time.get_ticks_msec() / 1000.0
	var open: bool = _door.open
	if open != _was_open:
		_was_open = open
		_show(open)
		if open:
			_flare = maxf(_flare, 0.6)
	_flare = move_toward(_flare, 0.0, delta / 1.8)
	_lit = move_toward(_lit, 1.0 if p.shrines.has(main.sim.arena.map_id) else 0.0, delta / 1.2)
	var beat := 0.5 + 0.5 * sin(now * 2.4)
	var calls := p.origin == "paragon"
	_glow.light_energy = (1.6 + 1.2 * beat if calls else 0.5) + 8.0 * _flare
	_lamp.light_energy = 1.4 + 2.4 * _lit + 0.25 * sin(now * 9.0) + 5.0 * _flare
	(_flame.material_override as StandardMaterial3D).emission_energy_multiplier = 0.5 + 3.5 * _lit + 4.0 * _flare
	_flame.scale = Vector3.ONE * (0.55 + 0.45 * _lit + 0.05 * sin(now * 11.0))
	(_beam.material_override as StandardMaterial3D).albedo_color.a = 0.16 * _lit + 0.5 * _flare * _lit
	for i in _candles.size():
		_candles[i].scale.y = 1.0 + 0.2 * sin(now * 10.0 + i * 1.7)