class_name Thief
extends RefCounted
## Runs from you by the way that keeps the most distance. Quicker than you in bursts, slow while catching breath.
## Levers drop shutters for good, so the rooms run out of ways around.

const STEP := 8  # ticks between two looks at the map
const SIDES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


static func begin(sim: Simulation) -> void:
	sim.place.letters = []  # {pos, tick}: dropped while running, so you can follow
	sim.place.thief = 0
	if not sim.actors.any(func(p: SimActor) -> bool: return p.is_player and Quests.wants(p, sim.arena.map_id, "thief")):
		return
	for s in sim.arena.shutters:
		sim.arena.raise_shutter(s)
	var rules := Errands.rules("thief")
	var e := ActorFactory.enemy(rules.tier, int(rules.rank))
	ActorFactory.give_look(e, "thief")
	e.base_health = roundi(e.base_health * float(rules.health))
	e.touch()
	e.hp = e.health_max
	e.display_name = rules.name
	e.mind = SimActor.Mind.ERRAND
	sim.add(e, sim.arena.marks.thief[0].pos)
	sim.place.merge({"thief": e.id, "breath": float(rules.breath), "tired": false, "smoke": 0, "smoked": false, "running": false, "goal": -1}, true)


static func lever_shutter(arena: Arena, lever: Dictionary) -> Dictionary:
	var best: Dictionary = arena.shutters[0]
	for s in arena.shutters:
		if s.pos.distance_to(lever.pos) < best.pos.distance_to(lever.pos):
			best = s
	return best


static func near(sim: Simulation, a: SimActor) -> Dictionary:
	var lever := sim.arena.near(sim.arena.marks.lever, a.pos)
	if lever.is_empty() or lever_shutter(sim.arena, lever).down:
		return {}
	return {"lever": lever, "text": "Drop the shutter. It can't be raised again"}


static func use(sim: Simulation, _a: SimActor, what: Dictionary) -> void:
	sim.arena.drop_shutter(lever_shutter(sim.arena, what.lever))
	var left := sim.arena.shutters.filter(func(s: Dictionary) -> bool: return not s.down).size()
	sim._emit("relay", {"text": "A shutter slams down. %s" % ("%d ways around still open" % left if left else "No ways around are left")})


static func notes(sim: Simulation) -> Array[String]:
	if sim.find(sim.place.thief) == null:
		return []
	var left := sim.arena.shutters.filter(func(s: Dictionary) -> bool: return not s.down).size()
	return ["Ways around the thief can still use: %d" % left if left else "No ways around left: corner them"]


# --- Every tick ---------------------------------------------------------------

static func step(sim: Simulation) -> void:
	var rules := Errands.rules("thief")
	sim.place.letters = sim.place.letters.filter(func(l: Dictionary) -> bool: return sim.tick - l.tick < GameData.ticks(rules.letter_time))
	var e := sim.find(sim.place.thief)
	if e == null or not e.alive:
		return
	if e.hp <= e.health_max * float(rules.yields_below):
		_caught(sim, e)
		return
	if e.hp <= e.health_max * float(rules.smoke_below) and not sim.place.smoked:
		_smoke(sim, e, rules)
	# In a fight the usual enemy mind is in charge, until there is a way out again.
	if e.mind != SimActor.Mind.ERRAND:
		var t := sim.find(e.target_id)
		if e.mind != SimActor.Mind.CHASE or t == null or t.pos.distance_to(e.pos) > float(rules.lets_go_at):
			_run_again(sim, e)
	var letters: Array = sim.place.letters
	if sim.place.running and (letters.is_empty() or letters[-1].pos.distance_to(e.pos) >= float(rules.letter_every)):
		letters.append({"pos": e.pos, "tick": sim.tick})


static func _run_again(sim: Simulation, e: SimActor) -> void:
	sim._stop_acting(e)
	e.mind = SimActor.Mind.ERRAND
	e.path.clear()


static func _smoke(sim: Simulation, e: SimActor, rules: Dictionary) -> void:
	sim.place.smoked = true
	sim.place.smoke = GameData.ticks(rules.smoke_time)
	sim.place.breath = float(rules.breath)
	sim.place.tired = false
	e.stun_ticks = 0
	_run_again(sim, e)
	for p in Errands.players(sim):
		if p.pos.distance_to(e.pos) <= float(rules.smoke_radius):
			sim._stun(p, float(rules.smoke_stun))
			p.attacking = false
	sim._emit("smoke", {"actor": e.id, "radius": rules.smoke_radius, "text": "Smoke! The thief runs once more"})


static func _caught(sim: Simulation, e: SimActor) -> void:
	e.alive = false
	sim.place.thief = 0
	sim.place.running = false
	sim._emit("smoke", {"actor": e.id, "radius": 1.5, "text": "\"Fine! Take it!\" The thief drops the mailbag and is gone"})
	for p in Errands.players(sim):
		Quests.on_errand(sim, p, "thief")


# --- Running away ---------------------------------------------------------------

static func think(sim: Simulation, e: SimActor) -> void:
	var rules := Errands.rules("thief")
	var place := sim.place
	place.smoke = maxi(0, int(place.smoke) - 1)
	if e.moving and not place.tired:
		place.breath = maxf(0.0, place.breath - Simulation.DT)
		place.tired = place.breath <= 0.0
	else:
		place.breath = minf(float(rules.breath), place.breath + Simulation.DT * float(rules.breath) / float(rules.rest))
		place.tired = place.tired and place.breath < float(rules.breath)
	e.speed = float(rules.tired if place.tired else rules.run)
	if sim.tick % STEP != 0:
		return
	var arena := sim.arena
	var tiles := roundi(arena.half * 2.0 / Arena.CELL)
	var from_player := PackedInt32Array()
	var closest: SimActor = null
	for p in Errands.players(sim):
		if closest == null or p.pos.distance_to(e.pos) < closest.pos.distance_to(e.pos):
			closest = p
	if closest == null:
		return
	from_player = _flood(arena, tiles, closest.pos, PackedInt32Array(), 1.0, 0)[0]
	var at := _tile(arena, e.pos)
	var gap := from_player[at.y * tiles + at.x] * Arena.CELL
	# Someone just across a conveyor is close too, even if the way around is long.
	var near_by := arena.sees(e.pos, closest.pos) and closest.pos.distance_to(e.pos) < float(rules.sees_at)
	if from_player[at.y * tiles + at.x] < 0 or (gap > float(rules.starts_at) and place.smoke == 0 and not near_by):
		e.path.clear()
		place.running = false
		return
	# Every tile the thief can reach before the player could, and of those the one farthest from the player.
	# With no such way that keeps clear of the player, a narrow escape will do.
	var here := at.y * tiles + at.x
	var best := -1
	var back := PackedInt32Array()
	for margin: int in [int(rules.keeps_clear), 0]:
		var limits := PackedInt32Array() if place.smoke > 0 else from_player
		var reach := _flood(arena, tiles, e.pos, limits, float(rules.run) * 0.8 / closest.speed, margin)
		var mine: PackedInt32Array = reach[0]
		back = reach[1]
		best = -1
		for i in mine.size():
			if mine[i] >= 0 and (best < 0 or from_player[i] * 10 - mine[i] > from_player[best] * 10 - mine[best]):
				best = i
		# Once under way they stick to it, as long as it stays open and far enough.
		var chosen := int(place.goal)
		if chosen >= 0 and chosen != here and mine[chosen] >= 0 and from_player[chosen] * Arena.CELL >= float(rules.starts_at):
			best = chosen
		if from_player[best] > from_player[here]:
			break
	place.goal = best
	if gap <= float(rules.cornered_at) and place.smoke == 0 and (best < 0 or from_player[best] <= from_player[here]) and arena.sees(e.pos, closest.pos):
		_turn_and_fight(sim, e, closest)
		return
	place.running = best != here
	var path: Array[Vector2] = []
	var i := best
	while i >= 0 and i != here:
		@warning_ignore("integer_division")
		path.push_front(_middle(arena, Vector2i(i % tiles, i / tiles)))
		i = back[i]
	# Cut the corners.
	while path.size() > 1 and arena.walkable(e.pos, path[1], true):
		path.pop_front()
	e.path = path


static func _turn_and_fight(sim: Simulation, e: SimActor, p: SimActor) -> void:
	sim.place.running = false
	e.home = e.pos
	e.path.clear()
	e.mind = SimActor.Mind.CHASE
	e.target_id = p.id
	e.lost_ticks = 0
	sim._emit("corner", {"actor": e.id, "text": "Cornered, the thief turns on you"})


static func _tile(arena: Arena, at: Vector2) -> Vector2i:
	return Vector2i(((at + Vector2(arena.half, arena.half)) / Arena.CELL).floor())


static func _middle(arena: Arena, tile: Vector2i) -> Vector2:
	return (Vector2(tile) + Vector2(0.5, 0.5)) * Arena.CELL - Vector2(arena.half, arena.half)


## Steps to every tile, and the tile each was reached from. With limits, only tiles reached well before the other one.
static func _flood(arena: Arena, tiles: int, from: Vector2, limits: PackedInt32Array, quicker: float, margin: int) -> Array[PackedInt32Array]:
	var steps := PackedInt32Array()
	steps.resize(tiles * tiles)
	steps.fill(-1)
	var back := steps.duplicate()
	var start := _tile(arena, from)
	var queue: Array[Vector2i] = [start]
	steps[start.y * tiles + start.x] = 0
	var n := 0
	while n < queue.size():
		var t := queue[n]
		n += 1
		var so_far := steps[t.y * tiles + t.x]
		for side in SIDES:
			var o := t + side
			var i := o.y * tiles + o.x
			if o.x < 0 or o.y < 0 or o.x >= tiles or o.y >= tiles or steps[i] >= 0 or not arena.is_open(arena.cell(_middle(arena, o))):
				continue
			if limits and limits[i] >= 0 and (so_far + 1) / quicker + margin >= limits[i]:
				continue
			steps[i] = so_far + 1
			back[i] = t.y * tiles + t.x
			queue.append(o)
	return [steps, back]
