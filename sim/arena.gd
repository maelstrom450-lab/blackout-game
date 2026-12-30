class_name Arena
extends RefCounted
## One map's geometry: walls, cover, the safe zone, enemy pathfinding, and who and what is where.

const CELL := 2.0  # meters for each letter of a text map

static var _made: Dictionary = {}  # generated layouts, by map

var map_id: String
var data: Dictionary
var half: float
var safe_zone := Rect2()
var districts: Array[Dictionary] = []  # named parts of a big map: {name, rank, rect, floor}
var safe_too: Array[Rect2] = []  # more safe ground, like a second street
var light := Vector2.INF  # behind the last door: step into it after the win, and you are a Paragon
var calm := Rect2()  # that room once its keeper is dead
var no_magic := Rect2()  # walking in here takes your buffs and your drone
var low: Array[Rect2] = []
var tall: Array[Rect2] = []
var crates: Array[Rect2] = []  # also in low
var rubble: Array[Rect2] = []  # heaps of what came down, also in low
var wrecks: Array[Rect2] = []  # dead cars, also in low
var craters: Array[Dictionary] = []  # {pos, reach}: for looks only, you walk right through
var trains: Array[Rect2] = []  # also in tall
var water: Array[Rect2] = []  # for looks only
var pits: Array[Rect2] = []  # block walking, but not sight or shots
var solid_ground: Array[Rect2] = []  # behind the walls, never seen
var gates: Array[Dictionary] = []  # {rect, pos, key, id, inward, open}; closed ones are also in tall, or in pits if they are deep water
var switches: Array[Dictionary] = []  # {pos, key, name}: valves and breakers that open a gate, or "work"
var buildings: Array[Rect2] = []  # also in tall
var interiors: Array[Rect2] = []  # floors for looks only, like greens
var greens: Array[Rect2] = []  # in the Glasshouse these are ferns to hide in
var veils: Array[Rect2] = []  # hanging rows: they block sight, not the way
var glass: Array[Rect2] = []  # broken, and loud to walk on
var shutters: Array[Dictionary] = []  # {rect, pos, down, quiet}; the ones that are down are also in tall
var marks: Dictionary = {}  # kind to the places of its things: {pos, kind, index, key}
var routes: Array = []  # rounds that someone walks
var stairs: Array[Dictionary] = []  # {pos, to, name, key, far, shortcut}, one for each end you can leave from
var shut: Array[Dictionary] = []  # {pos, name}: doors to places that don't exist yet
var spawn := Vector2.ZERO
var spawns: Array[Dictionary] = []  # {pos, tier, rank, count, ...}
var npcs: Array[Dictionary] = []  # {pos, key, name, role, color}
var exits: Array[Dictionary] = []  # {pos, to}
var relays: Array[Dictionary] = []  # {pos, index}
var caches: Array[Dictionary] = []  # {pos, key}
var vault: Dictionary = {}  # {pos, key}
var landmarks: Array[Dictionary] = []  # {pos, key, name}
var shrine: Dictionary = {}  # {pos, to, door}: the room behind the red door
var carved: Array = []  # the text map with the shrine's room in it, for what draws from letters
var margin := 0  # cells added around a generated layout, so its red door has a room to lead to
var lit := false
var grid := AStarGrid2D.new()  # where enemies can walk
var land: Land = null  # ground with an outline of its own, instead of squares
var enemy_land: Land = null  # the same without the safe streets
var _doorstep: Array[Vector2i] = []  # the safe zone's open cells, which only players and drones may cross


func _init(empty := false, id := "yard") -> void:
	map_id = id
	data = GameData.maps[id]
	lit = data.has("lit")
	if data.has("generate") or data.has("rows") or data.has("plan"):
		_read_rows(data if data.has("rows") else _layout(id))
	else:
		half = data.half_size
		safe_zone = _rect(data.safe_zone)
		spawn = point(data.spawn)
		exits.append({"pos": point(data.exit), "to": way_out(id)})
		for r: Array in ([] if empty else data.low):
			low.append(_rect(r))
		for r: Array in ([] if empty else data.tall):
			tall.append(_rect(r))
	var n := int(half)
	grid.region = Rect2i(-n, -n, n * 2, n * 2)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	if land:
		grid.fill_solid_region(grid.region)
		for c in (enemy_land if enemy_land else land).open:
			if grid.is_in_boundsv(c):
				grid.set_point_solid(c, false)
		if enemy_land:
			_doorstep = land.open.filter(func(c: Vector2i) -> bool: return grid.is_in_boundsv(c) and not is_open(c))
	for r in low + tall + pits + solid_ground:
		grid.fill_solid_region(Rect2i(r))
	if not data.has("safe"):
		for x in range(int(safe_zone.position.x), int(safe_zone.end.x)):
			for y in range(int(safe_zone.position.y), int(safe_zone.end.y)):
				if is_open(Vector2i(x, y)):
					_doorstep.append(Vector2i(x, y))
		for more in safe_too:
			for x in range(int(more.position.x), int(more.end.x)):
				for y in range(int(more.position.y), int(more.end.y)):
					if is_open(Vector2i(x, y)) and not safe_zone.has_point(Vector2(x, y)):
						_doorstep.append(Vector2i(x, y))
			grid.fill_solid_region(Rect2i(more))
		grid.fill_solid_region(Rect2i(safe_zone))


## Where the door you came in by leads. Most places are entered from the ward, some from the road outside.
static func way_out(id: String) -> String:
	return GameData.maps[id].get("way_out", GameData.home_map)


static func _layout(id: String) -> Dictionary:
	if GameData.plans.has(id):
		return GameData.plans[id]
	if not _made.has(id):
		_made[id] = MapMaker.make(GameData.maps[id].generate, GameData.maps[id].ranks)
	return _made[id]


## Reads a text map: # wall, = low cover, x crates, r rubble, c wrecked cars, T train, ~ shallow water, @ entrance, letters for enemies, people and exits.
func _read_rows(layout: Dictionary) -> void:
	var rows: Array = layout.rows
	var red := Shrines.here(map_id)
	if red and data.has("generate"):
		margin = Shrines.DEEP + 2
		rows = _widened(rows)
	var plain := rows
	if red:
		rows = _carved(rows, red)
	half = rows.size() * CELL / 2.0
	var solid := {"#": tall, "=": low, "x": crates, "T": trains, "~": water}
	if data.has("plan"):
		solid.merge({"o": pits} if layout.has("land") else {"o": pits, " ": solid_ground})
		if layout.has("craters"):
			solid.merge({"r": rubble, "c": wrecks})
			for c: Array in layout.craters:
				craters.append({"pos": Vector2(c[0], c[1]) * CELL - Vector2(half, half), "reach": float(c[2]) * CELL})
		if layout.has("land"):
			land = Land.of(map_id, layout.land, half)
			enemy_land = Land.for_enemies(map_id, layout.land, half)
		spawn = _spot(layout.start)
		_merge(rows, "b", buildings)
		var service: Array[Rect2] = []
		_merge(rows, "+", service if data.has("closed") else interiors)
		_merge(rows, ":", veils if data.has("veils") or data.has("corn") else greens)
		_merge(rows, "v", glass)
		var gaps: Array[Rect2] = []
		_merge(rows, "d", gaps)
		for r in gaps:
			shutters.append({"rect": r, "pos": r.get_center(), "down": data.has("closed"), "quiet": false})
		for r in service:  # the back doors of a place where every store is shut
			shutters.append({"rect": r, "pos": r.get_center(), "down": true, "quiet": true})
		for s in shutters:
			if s.down:
				tall.append(s.rect)
	elif margin:
		solid[" "] = solid_ground
	for mark: String in solid:
		_merge(rows, mark, solid[mark])
	low.append_array(crates + rubble + wrecks)
	tall.append_array(trains)
	tall.append_array(buildings)
	for y in (0 if data.has("plan") else rows.size()):
		for x in str(rows[y]).length():
			var c: String = rows[y][x]
			var at := (Vector2(x, y) + Vector2(0.5, 0.5)) * CELL - Vector2(half, half)
			if c == "@":
				spawn = at
			for pair: Array in [["spawns", spawns, layout], ["npcs", npcs, data], ["exits", exits, data]]:
				var known: Dictionary = pair[2].get(pair[0], {})
				if known.has(c):
					var entry: Dictionary = known[c].duplicate()
					entry.pos = at
					entry.key = c
					(pair[1] as Array[Dictionary]).append(entry)
	if data.has("safe"):
		safe_zone = Rect2(-half, -half, half * 2, half * 2)
		if data.has("plan"):
			_read_plan(layout)
	else:
		var room := float(data.get("safe_room", CELL))
		safe_zone = Rect2(spawn - Vector2(room, room), Vector2(room, room) * 2)
		if enemy_land:
			safe_zone = Rect2(spawn, Vector2.ZERO)  # its streets are pieces of the land instead
		for d: Dictionary in data.get("districts", []):
			if enemy_land:
				districts.append(_shaped_district(d, layout))
				continue
			districts.append({"name": d.name, "rank": int(d.rank), "floor": d.floor, "wall": d.get("wall", ""), "lamps": d.get("lamps", []), "rect": Rect2(Vector2(d.at[0], d.at[1]) * CELL - Vector2(half, half), Vector2(d.at[2], d.at[3]) * CELL)})
		if data.has("safe_tiles"):
			for r: Array in data.safe_tiles:
				safe_too.append(Rect2(Vector2(r[0], r[1]) * CELL - Vector2(half, half), Vector2(r[2], r[3]) * CELL))
			safe_zone = safe_too.pop_front()
		if data.has("no_magic"):
			var r: Rect2i = layout.last_room
			no_magic = Rect2(Vector2(r.position) * CELL - Vector2(half, half), Vector2(r.size) * CELL)
			var around := r.grow(1)
			for x in range(around.position.x, around.end.x):
				for y in range(around.position.y, around.end.y):
					if not r.has_point(Vector2i(x, y)) and not str(layout.rows[y])[x] in ["#", " "]:
						var door := Rect2(Vector2(x, y) * CELL - Vector2(half, half), Vector2.ONE * CELL)
						var to := Vector2(1 if x < r.position.x else -1 if x >= r.end.x else 0, 1 if y < r.position.y else -1 if y >= r.end.y else 0)
						gates.append({"rect": door, "pos": door.get_center(), "key": Locker.KEY, "id": "%s keeper %d" % [map_id, gates.size()], "inward": to, "open": false, "wet": false})
						tall.append(door)
			light = no_magic.position + Vector2(no_magic.size.x * 0.28, 2.6)
			npcs.append({"pos": no_magic.position + Vector2(no_magic.size.x * 0.7, 1.4), "key": "light", "role": "light", "name": "Old terminal", "color": "9fe8ff"})
		if data.has("trader"):
			var trader: Dictionary = data.trader.duplicate()
			trader.merge({"pos": spawn + Vector2(room, -room) * 0.75, "key": "trader", "role": "shop"})
			npcs.push_front(trader)
		if data.has("plan"):
			_read_plan(layout)
		else:
			_hide_things(plain, hash(str(layout.rows)))
		if int(data.get("lift", 1)) == 1:  # deeper floors have only the lift
			exits.append({"pos": spawn, "to": way_out(map_id)})
	if shrine:
		tall.append_array(shrine.walls)
		var r := Rect2(shrine.door - Vector2.ONE * CELL / 2.0, Vector2.ONE * CELL)
		gates.append({"rect": r, "pos": shrine.door, "key": Shrines.KEY, "id": map_id + " shrine", "inward": shrine.to, "open": false, "wet": false})
		tall.append(r)


## A district that is no box. Its rect only goes around it; `at` is where its name stands on the map.
func _shaped_district(d: Dictionary, layout: Dictionary) -> Dictionary:
	var out := {"name": d.name, "rank": int(d.rank), "at": _spot(layout.labels[str(int(d.rank))]), "rect": Rect2()}
	for p in land.pieces:
		if int(p.get("rank", -1)) == out.rank:
			out.rect = out.rect.merge(p.box) if out.rect.has_area() else p.box
	return out


## The same layout with empty ground all around. The middle stays the middle, so everything keeps its place.
func _widened(rows: Array) -> Array:
	var wide: int = rows.size() + margin * 2
	var out: Array = []
	for y in wide:
		var row: String = rows[y - margin] if y >= margin and y < wide - margin else ""
		out.append((" ".repeat(margin) + row).rpad(wide) if row else " ".repeat(wide))
	return out


## Cuts a small room into the wall, with walls of its own and a door that only a Paragon can open.
func _carved(rows: Array, red: Dictionary) -> Array:
	var out: Array = rows.duplicate()
	var to := Vector2i(red.to[0], red.to[1])
	var side := Vector2i(to.y, to.x).abs()
	var gap := Vector2i(red.at[0] + margin, red.at[1] + margin) + to
	for deep in Shrines.DEEP + 2:
		for across in range(-2, 3):
			var c := gap + to * deep + side * across
			var room := deep == 0 and across == 0 or deep in range(1, Shrines.DEEP + 1) and absi(across) < 2
			var row: String = out[c.y]
			if room or row[c.x] == " ":
				out[c.y] = row.left(c.x) + ("." if room else "R") + row.substr(c.x + 1)
	var middle := (Vector2(gap) + Vector2(0.5, 0.5)) * CELL - Vector2.ONE * (rows.size() * CELL / 2.0)
	# The room alone, without the wall its door is in. Its own walls are kept apart, so all of it can stay unseen.
	var wide := Vector2(side) * CELL * 2.5
	var near := middle + Vector2(to) * CELL * 0.5
	var far := middle + Vector2(to) * CELL * (Shrines.DEEP + 1.5)
	var walls: Array[Rect2] = []
	half = rows.size() * CELL / 2.0
	_merge(out, "R", walls)
	shrine = {"pos": middle + Vector2(to) * CELL * (Shrines.DEEP + 1) / 2.0, "to": Vector2(to), "door": middle, "walls": walls,
		"rect": Rect2(near - wide, Vector2.ZERO).expand(near + wide).expand(far - wide).expand(far + wide)}
	carved = out.map(func(row: String) -> String: return row.replace("R", "#"))
	return out.map(func(row: String) -> String: return row.replace("R", " "))


## While an area is drawn, the room behind the red door does not exist. ShrineView shows it once the door is open.
func without_shrine(work: Callable) -> void:
	if shrine.is_empty():
		work.call()
		return
	var all := tall.duplicate()
	var inner: Array[Vector2i] = []
	for r: Rect2 in shrine.walls:
		tall.erase(r)
	for x in range(int(shrine.rect.position.x), int(shrine.rect.end.x)):
		for y in range(int(shrine.rect.position.y), int(shrine.rect.end.y)):
			if is_open(Vector2i(x, y)):
				inner.append(Vector2i(x, y))
				grid.set_point_solid(Vector2i(x, y), true)
	solid_ground.append(shrine.rect)
	work.call()
	solid_ground.pop_back()
	for c in inner:
		grid.set_point_solid(c, false)
	tall.assign(all)


func _spot(tile: Array) -> Vector2:
	return (Vector2(tile[0], tile[1]) + Vector2(0.5, 0.5)) * CELL - Vector2(half, half)


## Everything a hand-made zone puts in a fixed place.
func _read_plan(plan: Dictionary) -> void:
	for g: Dictionary in plan.groups:
		var s := g.duplicate()
		var how := lock(g.get("holds", ""))
		s.pos = _spot(g.at)
		s.style = "mixed"
		if how.get("kind", "") == "switch":
			switches.append({"pos": s.pos, "key": g.holds, "name": how.name})
			continue
		if how.has("mark"):  # something with rules of its own stands here instead of a guard
			marks[how.mark] = [{"pos": s.pos, "kind": how.mark, "index": 0, "key": "%s %s" % [map_id, how.mark]}] as Array[Dictionary]
			continue
		if how.get("kind", "") in ["seal", "bout"]:
			s.erase("holds")
		if how.get("kind", "") == "seal":
			s.seals = g.holds
		if how.has("name"):
			s.name = how.name
		if data.has("plain") and g.tier != "boss":  # everyone in a Cold Site is a rank below its boss
			s.rank = int(g.rank) + int(data.plain.rank)
			if int(g.count) > 1:
				s.tier = data.plain.pairs
		s.merge(how.get("group", {}), true)
		s.merge(data.get("by_letter", {}).get(str(g.key).left(1), {}), true)
		s.merge(data.get("named", {}).get(g.key, {}), true)
		if s.tier == "boss":
			s.name = data.boss
			s.merge(data.get("boss_group", {}), true)
		spawns.append(s)
	if plan.has("work"):
		switches.append({"pos": _spot(plan.work), "key": "work", "name": data.work})
	for id: String in data.get("npcs", {}):
		var n: Dictionary = data.npcs[id].duplicate()
		n.pos = _spot(plan.spots[n.at])
		n.key = id
		npcs.append(n)
	for e: Dictionary in data.get("exits", []):
		var way := e.duplicate()
		way.pos = _spot(plan.spots[e.at])
		if way.has("to"):
			exits.append(way)
		else:
			shut.append(way)
	for i in plan.relays.size():
		relays.append({"pos": _spot(plan.relays[i]), "index": i})
	for i in plan.caches.size():
		if plan.get("marks", {}).get("bag", []).has(plan.caches[i]):
			continue
		caches.append({"pos": _spot(plan.caches[i]), "key": "%s %d" % [map_id, i]})
	for i in plan.landmarks.size():
		landmarks.append({"pos": _spot(plan.landmarks[i]), "key": beacon_key(i), "name": data.landmarks[i], "share": data.beacon_shares[i] if data.has("beacon_shares") else GameData.world.landmarks.xp_share})
		if data.has("beacon_xp"):
			landmarks[-1].xp = int(data.beacon_xp[i])
	for kind: String in plan.get("marks", {}):
		var list: Array[Dictionary] = []
		for i in plan.marks[kind].size():
			list.append({"pos": _spot(plan.marks[kind][i]), "kind": kind, "index": i, "key": "%s %s %d" % [map_id, kind, i]})
		if list or not marks.has(kind):
			marks[kind] = list
	for r: Array in plan.get("paths", []):
		routes.append(r.map(func(tile: Array) -> Vector2: return _spot(tile)))
	for s: Dictionary in plan.get("stairs", []):
		var later: bool = s.key in data.get("stairs_from_below", [])
		stairs.append({"pos": _spot(s.at), "to": _spot(s.to), "name": s.name, "key": s.key, "far": false, "shortcut": later, "hidden": s.key in data.get("stairs_hidden", [])})
		if not s.one_way:
			stairs.append({"pos": _spot(s.to), "to": _spot(s.at), "name": s.name, "key": s.key, "far": later, "shortcut": later, "hidden": false})
	if plan.vault:
		vault = {"pos": _spot(plan.vault[0]), "key": map_id + " vault"}
	var boss := spawn
	for s in spawns:
		if s.tier == "boss":
			boss = s.pos
	for i in plan.gates.size():
		var g: Dictionary = plan.gates[i]
		var r := Rect2(Vector2(g.rect[0], g.rect[1]) * CELL - Vector2(half, half), Vector2(g.rect[2], g.rect[3]) * CELL)
		var to := (_spot(g.from) if g.has("from") else boss) - r.get_center()
		# A gate opens freely from its inner side: the boss's side, or the far side of a shortcut.
		var sideways := absf(to.x) > absf(to.y) if g.has("from") else r.size.x < r.size.y
		gates.append({"rect": r, "pos": r.get_center(), "key": g.key, "id": "%s gate %d" % [map_id, i], "inward": Vector2(signf(to.x), 0) if sideways else Vector2(0, signf(to.y)), "open": false, "wet": lock(g.key).has("wet")})
		(pits if gates[-1].wet else tall).append(r)


## How a locked door here is opened, other than with a key someone carries.
func lock(key: String) -> Dictionary:
	return data.get("locks", {}).get(key, {})


func set_gate(g: Dictionary, open: bool) -> void:
	if g.open == open:
		return
	g.open = open
	var solid := pits if g.wet else tall
	if open:
		solid.erase(g.rect)
	else:
		solid.append(g.rect)
	grid.fill_solid_region(Rect2i(g.rect), not open)


func drop_shutter(s: Dictionary) -> void:
	if not s.down:
		s.down = true
		tall.append(s.rect)
		grid.fill_solid_region(Rect2i(s.rect))


func raise_shutter(s: Dictionary) -> void:
	if s.down:
		s.down = false
		tall.erase(s.rect)
		grid.fill_solid_region(Rect2i(s.rect), false)


## Doors are drawn on their own, not as walls.
## True when a doorway has its walls to the west and east, so you walk through it from north to south.
func runs_wide(r: Rect2) -> bool:
	var side := Vector2(r.size.x / 2.0 + 0.5, 0)
	return [side, -side].all(func(to: Vector2) -> bool: return tall.any(func(w: Rect2) -> bool: return w != r and w.has_point(r.get_center() + to)))


func is_door(r: Rect2) -> bool:
	return gates.any(func(g: Dictionary) -> bool: return g.rect == r) or shutters.any(func(s: Dictionary) -> bool: return s.rect == r)


## The part of a stretch of ground that no other wall of the map stands on, in strips.
func pieces_without_walls(ground: Rect2) -> Array[Rect2]:
	var rows: Array = []
	for y in int(ground.size.y / CELL):
		var row := ""
		for x in int(ground.size.x / CELL):
			var at := ground.position + (Vector2(x, y) + Vector2(0.5, 0.5)) * CELL
			row += " " if tall.any(func(r: Rect2) -> bool: return r.has_point(at) and not r in shrine.walls) else "x"
		rows.append(row)
	var out: Array[Rect2] = []
	_merge(rows, "x", out)
	var shift := ground.position + Vector2(half, half)
	for i in out.size():
		out[i].position += shift
	return out


static func inside(list: Array[Rect2], at: Vector2) -> bool:
	return list.any(func(r: Rect2) -> bool: return r.has_point(at))


## Places relays and landmarks in open spots, always the same ones for a layout.
func _hide_things(rows: Array, dice: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = dice
	var open: Array[Vector2] = []
	for y in range(1, rows.size() - 1):
		for x in range(1, str(rows[y]).length() - 1):
			var at := (Vector2(x, y) + Vector2(0.5, 0.5)) * CELL - Vector2(half, half)
			if at.distance_to(spawn) > 10.0 and rows[y][x] == "." and rows[y - 1][x] == "." and rows[y + 1][x] == "." and rows[y][x - 1] == "." and rows[y][x + 1] == ".":
				open.append(at)
	var names: Array = data.get("landmarks", [])
	for i in int(GameData.world.relays.count):
		relays.append({"pos": _take_spot(open, relays, float(GameData.world.relays.apart), rng), "index": i})
	for i in int(GameData.world.caches.count):
		caches.append({"pos": _take_spot(open, caches, float(GameData.world.caches.apart), rng), "key": "%s %d" % [map_id, i]})
	var spots: Array[Dictionary] = []
	for i in 3 if names else 0:  # always three draws, so the vault stays where it was
		spots.append({"pos": _take_spot(open, spots, float(GameData.world.landmarks.apart), rng)})
	if names.size() == 1:
		spots[0].pos = _far_end(rows, open)
	for i in names.size():
		landmarks.append({"pos": spots[i].pos, "key": beacon_key(i), "name": names[i]})
	if names:
		vault = {"pos": _take_spot(open, caches + relays, 7.0, rng), "key": map_id + " vault"}


## Saves remember beacons by number. Where only a later one of several is left, it keeps its own.
func beacon_key(i: int) -> String:
	return numbered_beacon(map_id, data, i)


static func numbered_beacon(map: String, about: Dictionary, i: int) -> String:
	return "%s %d" % [map, i + int(about.get("beacon_first", 0))]


## The open spot with the longest walk from the way in, but not in the lap of an enemy or on top of something else.
func _far_end(rows: Array, open: Array[Vector2]) -> Vector2:
	var at := func(c: Vector2i) -> Vector2: return (Vector2(c) + Vector2(0.5, 0.5)) * CELL - Vector2(half, half)
	var start := Vector2i(((spawn + Vector2(half, half)) / CELL).floor())
	var steps := {start: 0}
	var line: Array[Vector2i] = [start]
	var best := open[0]
	while line:
		var c: Vector2i = line.pop_front()
		var here: Vector2 = at.call(c)
		if here in open and not spawns.any(func(s: Dictionary) -> bool: return s.pos.distance_to(here) < 6.0) and not (caches + relays).any(func(o: Dictionary) -> bool: return o.pos.distance_to(here) < 3.0):
			best = here
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n := c + d
			if n.y >= 0 and n.y < rows.size() and n.x >= 0 and n.x < str(rows[n.y]).length() and not rows[n.y][n.x] in ["#", "=", "x", "o", "T", " "] and not steps.has(n):
				steps[n] = int(steps[c]) + 1
				line.append(n)
	return best


## A random open spot away from others of its kind, or the farthest one found.
func _take_spot(open: Array[Vector2], others: Array[Dictionary], apart: float, rng: RandomNumberGenerator) -> Vector2:
	var best := open[0]
	var best_gap := -1.0
	for attempt in 30:
		var at := open[rng.randi_range(0, open.size() - 1)]
		var gap := 1000.0
		for o in others:
			gap = minf(gap, at.distance_to(o.pos))
		if gap > best_gap:
			best = at
			best_gap = gap
		if gap >= apart:
			break
	open.erase(best)
	return best


## Joins neighboring wall letters into as few boxes as possible.
func _merge(rows: Array, mark: String, into: Array[Rect2]) -> void:
	var open := {}  # run (x, length) to its row and height so far
	for y in rows.size() + 1:
		var runs := {}
		if y < rows.size():
			var x := 0
			while x < str(rows[y]).length():
				var from := x
				while x < str(rows[y]).length() and rows[y][x] == mark:
					x += 1
				if x > from:
					runs[Vector2i(from, x - from)] = true
				x += 1
		for run: Vector2i in open.keys():
			if runs.has(run):
				open[run].y += 1
				runs.erase(run)
			else:
				into.append(Rect2(Vector2(run.x, open[run].x) * CELL - Vector2(half, half), Vector2(run.y, open[run].y) * CELL))
				open.erase(run)
		for run: Vector2i in runs:
			open[run] = Vector2i(y, 1)


## The nearest thing of a kind within reach, or an empty dictionary.
func near(list: Array[Dictionary], at: Vector2) -> Dictionary:
	var best := {}
	var reach := GameData.use_reach
	for entry in list:
		if at.distance_to(entry.pos) <= reach:
			reach = at.distance_to(entry.pos)
			best = entry
	return best

static func _rect(a: Array) -> Rect2:
	return Rect2(a[0], a[1], a[2], a[3])


static func point(a: Array) -> Vector2:
	return Vector2(a[0], a[1])


## Entry and exit of a segment through a box as fractions of its length, or (-1, -1).
static func crossing(a: Vector2, b: Vector2, r: Rect2) -> Vector2:
	var d := b - a
	var t0 := 0.0
	var t1 := 1.0
	for axis in 2:
		if absf(d[axis]) < 0.00001:
			if a[axis] <= r.position[axis] or a[axis] >= r.end[axis]:
				return Vector2(-1, -1)
			continue
		var near := (r.position[axis] - a[axis]) / d[axis]
		var far := (r.end[axis] - a[axis]) / d[axis]
		t0 = maxf(t0, minf(near, far))
		t1 = minf(t1, maxf(near, far))
	return Vector2(t0, t1) if t0 < t1 else Vector2(-1, -1)


## The box around a line. What it does not touch, the line does not cross: the engine tells that much faster than crossing().
static func _around(a: Vector2, b: Vector2) -> Rect2:
	return Rect2(a, Vector2.ZERO).expand(b).grow(0.01)


func sees(a: Vector2, b: Vector2) -> bool:
	if land and land.blocks(a, b):
		return false
	var around := _around(a, b)
	for r in tall:
		if r.intersects(around) and crossing(a, b, r).x >= 0.0:
			return false
	for r in veils:
		var t := crossing(a, b, r)
		if t.x > 0.0 and t.y < 1.0:
			return false
	return true


## True when a body can walk straight from one point to another.
func walkable(a: Vector2, b: Vector2, is_enemy: bool) -> bool:
	var pad := GameData.num("actor_radius")
	if land and not (enemy_land if is_enemy and enemy_land else land).clear(a, b, pad):
		return false
	var around := _around(a, b).grow(pad)
	for list: Array[Rect2] in [low, tall, pits]:
		for r in list:
			if r.intersects(around) and crossing(a, b, r.grow(pad)).x >= 0.0:
				return false
	return not is_enemy or (crossing(a, b, safe_zone.grow(pad)).x < 0.0 and not safe_too.any(func(r: Rect2) -> bool: return crossing(a, b, r.grow(pad)).x >= 0.0))


## Low cover only helps the target when it is close to the target.
func has_cover(attacker: Vector2, target: Vector2) -> bool:
	var reach := GameData.num("cover_distance")
	for r in low:
		var t := crossing(attacker, target, r)
		if t.x >= 0.0 and (1.0 - t.y) * attacker.distance_to(target) <= reach:
			return true
	return false


func is_safe(p: Vector2) -> bool:
	return safe_zone.has_point(p) or inside(safe_too, p) or calm.has_point(p) or (enemy_land != null and land.is_safe(p))


## The rank of the hall of the Dims this is in, or 0 in the gaps between them.
func hall_at(p: Vector2) -> int:
	if enemy_land:
		for piece in land.pieces:
			if piece.has("rank") and not piece.has("gap") and (piece.box as Rect2).has_point(p) and Geometry2D.is_point_in_polygon(p, piece.shape):
				return int(piece.rank)
		return 0
	for d in districts:
		if d.rect.has_point(p):
			return d.rank
	return 0


func cell(p: Vector2) -> Vector2i:
	return Vector2i(p.floor()).clamp(grid.region.position, grid.region.end - Vector2i.ONE)


static func center(c: Vector2i) -> Vector2:
	return Vector2(c) + Vector2(0.5, 0.5)


func is_open(c: Vector2i) -> bool:
	return grid.is_in_boundsv(c) and not grid.is_point_solid(c)


func nearest_open(p: Vector2) -> Vector2i:
	var c := cell(p)
	if is_open(c):
		return c
	var best := c
	var best_distance := INF
	for x in range(-9, 10):
		for y in range(-9, 10):
			var o := c + Vector2i(x, y)
			var dist := center(o).distance_squared_to(p)
			if dist < best_distance and is_open(o):
				best = o
				best_distance = dist
	return best


func find_path(from: Vector2, to: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var cells := grid.get_id_path(nearest_open(from), nearest_open(to))
	for i in range(1, cells.size()):
		out.append(center(cells[i]))
	return out


## The same for players and their drones, who can also cross the safe zone.
func find_way(from: Vector2, to: Vector2) -> Array[Vector2]:
	for c in _doorstep:
		grid.set_point_solid(c, false)
	var out := find_path(from, to)
	for c in _doorstep:
		grid.set_point_solid(c)
	return out


## Pushes a circle out of walls. Enemies also cannot enter the safe zone.
func resolve(p: Vector2, radius: float, is_enemy: bool) -> Vector2:
	if land:
		p = (enemy_land if is_enemy and enemy_land else land).hold(p, radius)
	for list: Array[Rect2] in [low, tall, pits]:
		for r in list:
			if r.grow(radius).has_point(p):
				p = _push_out(p, radius, r)
	if is_enemy:
		p = _push_out(p, radius, safe_zone)
		for r in safe_too:
			p = _push_out(p, radius, r)
	var limit := half - radius
	return p.clamp(Vector2(-limit, -limit), Vector2(limit, limit))


static func _push_out(p: Vector2, radius: float, r: Rect2) -> Vector2:
	var closest := p.clamp(r.position, r.end)
	var d := p - closest
	if d == Vector2.ZERO:
		var left := p.x - r.position.x
		var right := r.end.x - p.x
		var up := p.y - r.position.y
		var down := r.end.y - p.y
		var least := minf(minf(left, right), minf(up, down))
		if least == left:
			return Vector2(r.position.x - radius, p.y)
		if least == right:
			return Vector2(r.end.x + radius, p.y)
		if least == up:
			return Vector2(p.x, r.position.y - radius)
		return Vector2(p.x, r.end.y + radius)
	if d.length_squared() < radius * radius:
		return closest + d.normalized() * radius
	return p
