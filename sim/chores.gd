class_name Chores
extends RefCounted
## A place with a few things to do in order: find the reels, then start the projector. Each step is a set of spots to click.
## Some wake a guard or two. The last step brings out the boss. The steps are in data/errands.json, the spots are marks of the plan.


static func steps(sim: Simulation) -> Array:
	return Errands.rules("chores")[sim.arena.map_id].steps


static func boss_spawn(arena: Arena) -> int:
	for n in arena.spawns.size():
		if arena.spawns[n].tier == "boss":
			return n
	return -1


static func _due(sim: Simulation) -> bool:
	return int(sim.cleared.get("%s %d" % [sim.arena.map_id, boss_spawn(sim.arena)], 0)) <= sim.tick


static func begin(sim: Simulation) -> void:
	sim.place.merge({"step": 0, "did": [], "absent": [], "fell": 0}, true)
	Errands.keep_away(sim, [boss_spawn(sim.arena)])
	Tide.begin(sim)
	if _due(sim):
		Gates.relock(sim)
	else:  # beaten a short while ago
		sim.place.step = steps(sim).size()


static func is_done(sim: Simulation) -> bool:
	return int(sim.place.step) >= steps(sim).size()


## Long after the boss has fallen, the place is back as it was.
static func step(sim: Simulation) -> void:
	Tide.step(sim)
	if sim.tick % 20 == 0 and sim.tick > int(sim.place.fell) + 60 and is_done(sim) and boss_spawn(sim.arena) in sim.place.absent and _due(sim):
		sim.place.step = 0
		sim.place.did = []
		Gates.relock(sim)


static func near(sim: Simulation, a: SimActor) -> Dictionary:
	if is_done(sim):
		return {}
	var s: Dictionary = steps(sim)[sim.place.step]
	var m := sim.arena.near(sim.arena.marks[s.mark], a.pos)
	return {} if m.is_empty() or m.index in sim.place.did else {"n": m.index, "text": s.do}


static func use(sim: Simulation, a: SimActor, what: Dictionary) -> void:
	var s: Dictionary = steps(sim)[sim.place.step]
	var all: Array = sim.arena.marks[s.mark]
	sim.place.did.append(what.n)
	var count := (sim.place.did as Array).size()
	sim._emit("chore", {"actor": a.id, "mark": s.mark, "n": what.n, "text": "%s%s" % [s.got, ": %d of %d" % [count, all.size()] if all.size() > 1 else ""]})
	if s.has("guards"):
		Errands.ambush(sim, a, s.guards[0], int(s.guards[1]), int(s.guards[2]), all[what.n].pos)
	if count < all.size():
		return
	sim.place.step += 1
	sim.place.did = []
	if s.has("opens"):
		Gates.open_all(sim, s.opens)
	if is_done(sim):
		_wake(sim, a)


static func _wake(sim: Simulation, a: SimActor) -> void:
	sim.place.absent.erase(boss_spawn(sim.arena))
	sim._check_groups()
	var boss := Gates.guard(sim)
	var def: Dictionary = Errands.rules("chores")[sim.arena.map_id]
	if boss == null:
		return
	if not def.has("waits"):
		boss.mind = SimActor.Mind.CHASE
		boss.target_id = a.id
	sim._emit("wakes", {"actor": boss.id, "text": def.wakes})


static func fell(sim: Simulation, t: SimActor) -> void:
	if t.tier == "boss" and not boss_spawn(sim.arena) in sim.place.absent:
		sim.place.absent.append(boss_spawn(sim.arena))
		sim.place.fell = sim.tick


static func notes(sim: Simulation) -> Array[String]:
	if not is_done(sim):
		var s: Dictionary = steps(sim)[sim.place.step]
		var all: Array = sim.arena.marks[s.mark]
		return [s.note + (": %d of %d" % [sim.place.did.size(), all.size()] if all.size() > 1 else "")]
	var boss := Gates.guard(sim)
	return ["Beat %s" % boss.display_name] if boss else []


static func spots(sim: Simulation) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not is_done(sim):
		var s: Dictionary = steps(sim)[sim.place.step]
		for m: Dictionary in sim.arena.marks[s.mark]:
			if not m.index in sim.place.did:
				out.append({"pos": m.pos, "on": false, "color": "ffd27a"})
	return out