class_name Errands
extends RefCounted
## Places with a job of their own instead of a boss: scrap to dig through, a thief to catch, a hunter to slip past,
## a line to serve at the counter, bouts to win, a butcher to find in the dark, a grid to wake.
## The simulation's `place` holds what is going on there. It starts over each time you walk in.


static func kind(sim: Simulation) -> String:
	return sim.place.get("errand", "")


static func rules(what: String) -> Dictionary:
	return GameData.errands[what]


static func begin(sim: Simulation) -> void:
	sim.place = {}
	if not sim.arena.data.has("errand"):
		return
	sim.place = {"errand": sim.arena.data.errand}
	match kind(sim):
		"surge":
			Surge.begin(sim)
		"dig":
			Digs.begin(sim)
		"thief":
			Thief.begin(sim)
		"hunter":
			Hunter.begin(sim)
		"bell":
			Bell.begin(sim)
		"bouts":
			Bouts.begin(sim)
		"butcher":
			Butcher.begin(sim)
		"cleanroom":
			Cleanroom.begin(sim)
		"showroom":
			Showroom.begin(sim)
		"payroll":
			Payroll.begin(sim)
		"coldsite":
			ColdSite.begin(sim)
		"heist":
			Heist.begin(sim)
		"den":
			Den.begin(sim)
		"academy":
			Academy.begin(sim)
		"road":
			Road.begin(sim)
		"chores":
			Chores.begin(sim)
		"minute":
			Minute.begin(sim)


## Someone joins a place where things are already going on.
static func arrive(sim: Simulation, a: SimActor) -> void:
	match kind(sim):
		"thief", "butcher":
			# Nobody here needed them before, or they are dealt with and this one still has the job.
			if sim.place.get(kind(sim), 0) == 0 and Quests.wants(a, sim.arena.map_id, kind(sim)):
				begin(sim)
		"bouts":
			Bouts.arrive(sim, a)
		"academy":
			Academy.arrive(sim, a)
		"road":
			Road.light(sim)


## Runs every tick, after everyone has moved.
static func step(sim: Simulation) -> void:
	match kind(sim):
		"surge":
			Surge.step(sim)
		"dig":
			Digs.step(sim)
		"thief":
			Thief.step(sim)
		"hunter":
			Hunter.step(sim)
		"bell":
			Bell.step(sim)
		"bouts":
			Bouts.step(sim)
		"butcher":
			Butcher.step(sim)
		"cleanroom":
			Cleanroom.step(sim)
		"showroom":
			Showroom.step(sim)
		"payroll":
			Payroll.step(sim)
		"coldsite":
			ColdSite.step(sim)
		"heist":
			Heist.step(sim)
		"den":
			Den.step(sim)
		"academy":
			Academy.step(sim)
		"chores":
			Chores.step(sim)


## Steers whoever follows the place's own rules.
static func think(sim: Simulation, e: SimActor) -> void:
	match kind(sim):
		"thief":
			Thief.think(sim, e)
		"hunter":
			Hunter.think(sim, e)
		"bouts":
			Bouts.think(sim, e)
		"butcher":
			Butcher.think(sim, e)
		"cleanroom":
			Cleanroom.think(sim, e)
		"showroom":
			Showroom.think(sim, e)
		"payroll":
			Payroll.think(sim, e)
		"den":
			Den.think(sim, e)
		"academy":
			Academy.think(sim, e)


## What the Use key would do here, as {text, ...}, or nothing.
static func near(sim: Simulation, a: SimActor) -> Dictionary:
	if Site.here(sim) and not Site.near(sim, a).is_empty():
		return Site.near(sim, a)
	var job := _near(sim, a)
	if job.is_empty():
		job = Notes.near(sim, a)
	return job if job else Stairs.near(sim, a)


static func _near(sim: Simulation, a: SimActor) -> Dictionary:
	match kind(sim):
		"surge":
			return Surge.near(sim, a)
		"dig":
			return Digs.near(sim, a)
		"thief":
			return Thief.near(sim, a)
		"hunter":
			return Hunter.near(sim, a)
		"bell":
			return Bell.near(sim, a)
		"bouts":
			return Bouts.near(sim, a)
		"butcher":
			return Butcher.near(sim, a)
		"cleanroom":
			return Cleanroom.near(sim, a)
		"showroom":
			return Showroom.near(sim, a)
		"payroll":
			return Payroll.near(sim, a)
		"coldsite":
			return ColdSite.near(sim, a)
		"heist":
			return Heist.near(sim, a)
		"den":
			return Den.near(sim, a)
		"academy":
			return Academy.near(sim, a)
		"exchange":
			return Exchange.near(sim, a)
		"road":
			return Road.near(sim, a)
		"chores":
			return Chores.near(sim, a)
		"minute":
			return Minute.near(sim, a)
	return {}


static func use(sim: Simulation, a: SimActor) -> void:
	var what := near(sim, a) if sim.arena else {}
	if what.is_empty():
		return
	if what.get("do", "") == "leave":
		Site.leave(sim, a)
		return
	if what.get("do", "") == "note":
		Notes.read(sim, a, what.n)
		return
	if what.get("do", "") == "stairs":
		Stairs.take(sim, a, what.n)
		return
	if a.combat_ticks > 0 and kind(sim) in ["chores", "dig", "thief"]:
		sim._reject(a, "Not while fighting")
		return
	match kind(sim):
		"surge":
			Surge.use(sim, a, what)
		"dig":
			Digs.use(sim, a, what)
		"thief":
			Thief.use(sim, a, what)
		"hunter":
			Hunter.use(sim, a)
		"bell":
			Bell.use(sim, a, what)
		"bouts":
			Bouts.use(sim, a, what)
		"butcher":
			Butcher.use(sim, a, what)
		"cleanroom":
			Cleanroom.use(sim, a, what)
		"showroom":
			Showroom.use(sim, a, what)
		"payroll":
			Payroll.use(sim, a, what)
		"coldsite":
			ColdSite.use(sim, a, what)
		"heist":
			Heist.use(sim, a, what)
		"den":
			Den.use(sim, a, what)
		"academy":
			Academy.use(sim, a, what)
		"exchange":
			Exchange.use(sim, a, what)
		"road":
			Road.use(sim, a, what)
		"chores":
			Chores.use(sim, a, what)
		"minute":
			Minute.use(sim, a, what)


## Lines for the tracker.
static func notes(sim: Simulation, a: SimActor) -> Array[String]:
	match kind(sim):
		"surge":
			return Surge.notes(sim, a)
		"thief":
			return Thief.notes(sim)
		"hunter":
			return Hunter.notes(sim, a)
		"bell":
			return Bell.notes(sim)
		"bouts":
			return Bouts.notes(sim, a)
		"butcher":
			return Butcher.notes(sim, a)
		"cleanroom":
			return Cleanroom.notes(sim, a)
		"showroom":
			return Showroom.notes(sim, a)
		"payroll":
			return Payroll.notes(sim, a)
		"coldsite":
			return ColdSite.notes(sim, a)
		"heist":
			return Heist.notes(sim, a)
		"grow":
			return Grow.notes(sim, a)
		"den":
			return Den.notes(sim, a)
		"academy":
			return Academy.notes(sim, a)
		"exchange":
			return Exchange.notes(sim, a)
		"road":
			return Road.notes(sim, a)
		"chores":
			return Chores.notes(sim, a)
		"minute":
			return Minute.notes(sim, a)
	return []


## True when a killing blow doesn't kill here.
static func spared(sim: Simulation, t: SimActor, by: SimActor) -> bool:
	return kind(sim) == "bouts" and Bouts.spared(sim, t, by) or kind(sim) == "payroll" and Payroll.spared(sim, t) or kind(sim) == "den" and Den.spared(sim, t)


## Someone hit a person or thing that was busy with the place's own rules.
static func struck(sim: Simulation, t: SimActor, by: SimActor) -> void:
	match kind(sim):
		"cleanroom":
			Cleanroom.struck(t, by)
		"showroom":
			Showroom.struck(sim, t, by)
		"payroll":
			Payroll.struck(sim, t, by)
		"den":
			Den.struck(sim, t, by)
		"academy":
			Academy.struck(sim, t, by)


## An enemy has died here.
static func fell(sim: Simulation, t: SimActor) -> void:
	match kind(sim):
		"cleanroom":
			Cleanroom.fell(sim, t)
		"showroom":
			Showroom.fell(sim, t)
		"payroll":
			Payroll.fell(sim, t)
		"coldsite":
			ColdSite.fell(sim, t)
		"heist":
			Heist.fell(sim, t)
		"den":
			Den.fell(sim, t)
		"academy":
			Academy.fell(sim, t)
		"chores":
			Chores.fell(sim, t)


## Something running at full tilt hit something that breaks.
static func smashed(sim: Simulation, e: SimActor) -> bool:
	return kind(sim) == "cleanroom" and Cleanroom.smashed(sim, e)


## A Cold Site's boss gets someone to fight.
static func duel(sim: Simulation, p: SimActor, boss: SimActor) -> void:
	if kind(sim) == "payroll":
		Payroll.duel(sim, p, boss)
	elif kind(sim) == "coldsite":
		Laws.duel(sim, boss)


## The same boss forgets that fight.
static func calm(sim: Simulation, boss: SimActor) -> void:
	match kind(sim):
		"showroom":
			Showroom.calm(sim)
		"payroll":
			Payroll.calm(sim, boss)
		"coldsite":
			Laws.calm(sim, boss)


## What a good look at someone tells you, or "".
static func clue(sim: Simulation, t: SimActor) -> String:
	return Payroll.clue(sim, t) if kind(sim) == "payroll" else Academy.clue(sim, t) if kind(sim) == "academy" else ""


## The share of a blow that gets through to someone this place protects.
static func shielded(sim: Simulation, t: SimActor, by: SimActor = null) -> float:
	return Academy.shielded(sim, t) if kind(sim) == "academy" else Laws.shielded(sim, t, by) if kind(sim) == "coldsite" else 1.0


## Things to mark on the map: {pos, on, color}.
static func spots(sim: Simulation) -> Array[Dictionary]:
	match kind(sim):
		"cleanroom":
			return Cleanroom.spots(sim)
		"showroom":
			return Showroom.spots(sim)
		"payroll":
			return Payroll.spots(sim)
		"coldsite":
			return ColdSite.spots(sim)
		"heist":
			return Heist.spots(sim)
		"grow":
			return Grow.spots(sim)
		"den":
			return Den.spots(sim)
		"academy":
			return Academy.spots(sim)
		"chores":
			return Chores.spots(sim)
		"minute":
			return Minute.spots(sim)
	return []


## Enemies of these spawns stay away until someone lets them in.
static func keep_away(sim: Simulation, which: Array) -> void:
	for n: int in which:
		if not n in sim.place.absent:
			sim.place.absent.append(n)
	for g in sim.groups.filter(func(x: Dictionary) -> bool: return x.spawn in which):
		for id: int in g.ids:
			sim.actors.erase(sim.find(id))
			sim.by_id.erase(id)
		sim.groups.erase(g)


## A few enemies turn up at a spot and come for whoever disturbed them.
static func ambush(sim: Simulation, a: SimActor, tier: String, rank: int, count: int, at: Vector2) -> void:
	for id in sim._place_group(tier, rank, count, "melee", at + Vector2(0, 2)):
		var e := sim.find(id)
		e.facing = (a.pos - e.pos).normalized()
		e.mind = SimActor.Mind.CHASE
		e.target_id = a.id


static func players(sim: Simulation) -> Array[SimActor]:
	return sim.actors.filter(func(a: SimActor) -> bool: return a.is_player and a.alive)
