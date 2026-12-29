class_name Site
extends RefCounted
## What the Cold Sites have in common: three jobs in any order, then a boss you face alone.
## A job stays done, for you and for everyone who was there, until you beat the boss.

const JOBS := 3
const HOME_AFTER := 12.0  # seconds between the win and the way back, to pick things up


static func here(sim: Simulation) -> bool:
	return sim.arena != null and sim.arena.data.has("site")


static func rules(arena: Arena) -> Dictionary:
	return arena.data.site


static func begin(sim: Simulation) -> void:
	sim.place.merge({"duel": 0, "came": {}, "home": {}}, true)


# --- The three jobs ------------------------------------------------------------------

static func key(sim: Simulation, n: int) -> String:
	return "%s job %d" % [sim.arena.map_id, n]


static func has(sim: Simulation, p: SimActor, n: int) -> bool:
	return p.opened.has(key(sim, n))


static func count(sim: Simulation, p: SimActor) -> int:
	return range(JOBS).filter(func(n: int) -> bool: return has(sim, p, n)).size()


## A job is open while someone here still has to do it.
static func needed(sim: Simulation, n: int) -> bool:
	return Errands.players(sim).any(func(p: SimActor) -> bool: return not has(sim, p, n))


static func finish(sim: Simulation, n: int, text: String) -> void:
	for p in Errands.players(sim):
		if not has(sim, p, n):
			p.opened[key(sim, n)] = true
			var done := count(sim, p)
			sim._emit("quest", {"actor": p.id, "text": text, "detail": str(rules(sim.arena).ready) if done == JOBS else "%d of %d done" % [done, JOBS]})
	say(sim, "", Vector2.INF, "bell")


## Something to hear, read, or see over a spot.
static func say(sim: Simulation, text: String, at := Vector2.INF, sound := "", label := "") -> void:
	sim._emit("site", {"text": text, "pos": at, "sound": sound, "label": label})


# --- The boss's room -------------------------------------------------------------------

static func area(arena: Arena, r: Array) -> Rect2:
	return Rect2(Vector2(r[0], r[1]) * Arena.CELL - Vector2(arena.half, arena.half), Vector2(r[2], r[3]) * Arena.CELL)


## The room and the few steps between it and its door.
static func in_room(sim: Simulation, at: Vector2) -> bool:
	return past_door(sim, at) or area(sim.arena, rules(sim.arena).porch).has_point(at)


static func past_door(sim: Simulation, at: Vector2) -> bool:
	return area(sim.arena, rules(sim.arena).room).has_point(at)


static func doorstep(sim: Simulation) -> Vector2:
	return sim.arena._spot(rules(sim.arena).door)


static func fighter(sim: Simulation) -> SimActor:
	return sim.find(sim.place.duel) if sim.place.get("duel", 0) else null


static func is_boss(sim: Simulation, e: SimActor) -> bool:
	return e.tier == "boss" and here(sim)


## Nobody fights, helps or shoots through the door of that room.
static func barred(sim: Simulation, a: SimActor, t: SimActor) -> bool:
	if not here(sim):
		return false
	var now: int = sim.place.get("duel", 0)
	if a.team == 0 and is_boss(sim, t) and (now == 0 or not now in [a.id, a.owner_id]):
		return true  # not from the doorstep either
	return in_room(sim, a.pos) != in_room(sim, t.pos)


## A body in there would be out of reach, so it lies outside the door.
static func body_spot(sim: Simulation, at: Vector2) -> Vector2:
	return doorstep(sim) if here(sim) and in_room(sim, at) else at


static func step(sim: Simulation) -> void:
	var boss := Gates.guard(sim)
	var people := Errands.players(sim)
	_send_home(sim, people)
	var now := fighter(sim)
	if sim.place.duel != 0 and (now == null or not now.alive or not in_room(sim, now.pos)):
		sim.place.duel = 0
		now = null
		if boss:
			reset(sim, boss)
	if boss:
		boss.waits = now == null
		for p in people:
			if p != now and in_room(sim, p.pos):
				if now == null and count(sim, p) == JOBS:
					if not past_door(sim, p.pos) or boss.hp < 0.0:
						continue
					now = p
					sim.place.duel = p.id
					boss.waits = false
					Errands.duel(sim, p, boss)
					sim._notice(boss, p)
				else:
					_put_out(sim, p, "One at a time in there. It has to be you alone" if now else "Not without all three")
	for a in sim.actors:
		if a.owner_id != 0 and a.alive and in_room(sim, a.pos) and boss and (now == null or a.owner_id != now.id):
			var owner := sim.find(a.owner_id)
			a.pos = owner.pos if owner else doorstep(sim)
			a.prev_pos = a.pos
	# The door closes behind whoever goes in, so nobody dodges out of the fight by accident.
	var ready := people.any(func(p: SimActor) -> bool: return count(sim, p) == JOBS or in_room(sim, p.pos))
	for g in sim.arena.gates:
		if g.key == rules(sim.arena).gate:
			sim.arena.set_gate(g, ready and sim.place.duel == 0)
	if now and boss:
		for a in sim.actors:
			if a.owner_id == now.id and a.alive and not in_room(sim, a.pos):
				a.pos = now.pos
				a.prev_pos = a.pos
	# The boss is back soon, so whoever is next can have a turn.
	if sim.tick % 20 == 0 and boss == null:
		for n in sim.arena.spawns.size():
			var id := "%s %d" % [sim.arena.map_id, n]
			if sim.arena.spawns[n].tier == "boss" and int(sim.cleared.get(id, 0)) > sim.tick + 600:
				sim.cleared[id] = sim.tick + 600


## At the boss's door: the way out for whoever is in there, and a reason to wait for everyone else.
static func near(sim: Simulation, a: SimActor) -> Dictionary:
	if sim.place.duel == 0:
		return {}
	for g in sim.arena.gates:
		if g.key == rules(sim.arena).gate and a.pos.distance_to(a.pos.clamp(g.rect.position, g.rect.end)) <= Gates.REACH + 1.0:
			if sim.place.duel == a.id:
				return {"do": "leave", "text": "Leave. The fight starts over"}
			return {"do": "look", "text": "%s is in there. One at a time" % fighter(sim).display_name}
	return {}


static func leave(sim: Simulation, a: SimActor) -> void:
	sim._stop_acting(a)
	a.pos = doorstep(sim)
	a.prev_pos = a.pos


static func _put_out(sim: Simulation, p: SimActor, why: String) -> void:
	sim._stop_acting(p)
	p.pos = doorstep(sim)
	p.prev_pos = p.pos
	sim._reject(p, why)


## Whoever was in there is gone, so the boss is as good as new.
static func reset(sim: Simulation, e: SimActor) -> void:
	sim._stop_acting(e)
	Fighters.rest_up(e)
	Errands.calm(sim, e)
	ActorFactory.ward_up(e)
	e.act = 0
	e.barrier = 0.0
	e.combat_ticks = 0
	e.mind = SimActor.Mind.WANDER
	e.path.clear()
	e.move_dir = Vector2.ZERO
	e.pos = e.home
	e.prev_pos = e.home


## Whoever beat the boss is done here: big letters with what the visit paid, and a little later the station.
static func _send_home(sim: Simulation, people: Array[SimActor]) -> void:
	for p in people:
		if not sim.place.came.has(p.id):
			sim.place.came[p.id] = p.xp_total
	for id: int in sim.place.home.keys():
		var p := sim.find(id)
		if p == null:
			sim.place.home.erase(id)
			continue
		var left: int = sim.place.home[id] - sim.tick
		if left == GameData.ticks(HOME_AFTER) - 2:
			sim._emit("site_done", {"actor": id, "name": sim.arena.data.name, "tenths": p.xp_total - int(sim.place.came.get(id, p.xp_total)), "seconds": roundi(HOME_AFTER)})
		if left <= 0:
			sim.place.home.erase(id)
			sim.place.came.erase(id)
			if p.alive:
				sim.send_home(p)


## The first win pays for the whole site, every one after it a tenth of that. Every win starts it over for you.
static func won(sim: Simulation, p: SimActor) -> void:
	for n in JOBS:
		p.opened.erase(key(sim, n))
	sim.place.home[p.id] = sim.tick + GameData.ticks(HOME_AFTER)
	var again: bool = p.wings.has(sim.arena.map_id)
	var tenths := Rules.whole_xp(int(rules(sim.arena).first_win) * 10 * (GameData.num("again_share") if again else 1.0))
	sim._emit("info", {"actor": p.id, "text": "%s %s: +%s XP" % ["Once more through" if again else "First time through", sim.arena.data.name, LogFormat.xp(tenths)]})
	sim._grant_xp(p, tenths)


# --- Fresh faces -------------------------------------------------------------------------

## Someone who was not on the map a moment ago: one of the locals, or somebody with a name and a look.
## A refill pays half and drops nothing, so nobody can live off a machine that makes more of them.
static func spawn(sim: Simulation, tier: String, rank: int, at: Vector2, look := "", name := "", refill := true, crew := "") -> SimActor:
	var e := sim.add(ActorFactory.enemy(tier, rank, false, null, Folk.breed(sim.arena, tier)), Arena.center(sim.arena.nearest_open(at)))
	Folk.settle(e, Folk.place_of(sim.arena), name != "", crew)
	if look:
		ActorFactory.give_look(e, look)
	if name:
		e.display_name = name
	e.refill = refill
	return e


static func living(sim: Simulation, ids: Array) -> Array[SimActor]:
	var out: Array[SimActor] = []
	for id: int in ids:
		var e := sim.find(id)
		if e and e.alive:
			out.append(e)
	return out


static func dismiss(sim: Simulation, e: SimActor) -> void:
	e.alive = false
	sim._stop_acting(e)


static func nearest_player(sim: Simulation, at: Vector2, reach: float) -> SimActor:
	var best: SimActor = null
	for p in Errands.players(sim):
		if p.pos.distance_to(at) <= reach and not sim.arena.is_safe(p.pos) and (best == null or p.pos.distance_squared_to(at) < best.pos.distance_squared_to(at)):
			best = p
	return best


static func wake(sim: Simulation, e: SimActor, p: SimActor) -> void:
	e.mind = SimActor.Mind.CHASE
	e.target_id = p.id
	e.lost_ticks = 0
	e.path.clear()


static func status(sim: Simulation, p: SimActor) -> String:
	return "%s: %d of %d" % [rules(sim.arena).score, count(sim, p), JOBS]


static func notes(sim: Simulation, p: SimActor) -> Array[String]:
	if sim.place.home.has(p.id):
		return ["Site complete. Back to the station in %d s" % ceili((sim.place.home[p.id] - sim.tick) * Simulation.DT)]
	var out: Array[String] = [status(sim, p)]
	if count(sim, p) == JOBS:
		out.append(rules(sim.arena).ready)
		return out
	for n in JOBS:
		if not has(sim, p, n):
			out.append(rules(sim.arena).jobs[n])
	return out