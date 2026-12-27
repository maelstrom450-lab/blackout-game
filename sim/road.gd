class_name Road
extends RefCounted
## The Long Road out of town. Camps and lit stretches are safe ground. The rest of the road is dark until someone here
## has finished the quest that lights it. Mailboxes, scarecrows and coffee urns are side jobs, counted for each person.


static func stretches(arena: Arena) -> Array:
	return arena.data.get("stretches", [])


static func begin(sim: Simulation) -> void:
	sim.place.merge({"lamps_on": [], "absent": []}, true)
	light(sim, false)


## Turns on every stretch that someone here has earned. What stood on that part of the road is gone.
static func light(sim: Simulation, tell := true) -> void:
	var all := stretches(sim.arena)
	for i in all.size():
		if i in sim.place.lamps_on or not sim.actors.any(func(p: SimActor) -> bool: return p.is_player and p.quests_done.has(all[i].after)):
			continue
		sim.place.lamps_on.append(i)
		sim.arena.light_road(i)
		var gone: Array[int] = []
		for n in sim.arena.spawns.size():
			if int(sim.arena.spawns[n].get("stretch", -1)) == i:
				gone.append(n)
		Errands.keep_away(sim, gone)
		for e in sim.actors:
			if e.team == 1 and e.alive and sim.arena.is_safe(e.pos):
				e.pos = Arena.center(sim.arena.nearest_open(e.pos))
				e.prev_pos = e.pos
				e.path.clear()
				e.attacking = false
		if tell:
			sim._emit("lamps", {"stretch": i, "text": all[i].text})


## The camp closest to someone, out of those the lamps reach.
static func camp(sim: Simulation, a: SimActor) -> Vector2:
	var best := sim.arena.spawn
	for c: Dictionary in sim.arena.data.camps:
		var at := sim.arena._spot(c.at)
		if (int(c.stretch) < 0 or int(c.stretch) in sim.place.lamps_on) and at.distance_to(a.pos) < best.distance_to(a.pos):
			best = at
	return best


# --- Side jobs ------------------------------------------------------------------

static func near(sim: Simulation, a: SimActor) -> Dictionary:
	var finds: Dictionary = Errands.rules("road").finds
	for kind: String in finds:
		if Quests.wants(a, sim.arena.map_id, kind):
			var m := sim.arena.near(sim.arena.marks[kind], a.pos)
			if m and not a.opened.has(m.key):
				return {"kind": kind, "n": m.index, "text": finds[kind].do}
	return {}


static func use(sim: Simulation, a: SimActor, what: Dictionary) -> void:
	var def: Dictionary = Errands.rules("road").finds[what.kind]
	var m: Dictionary = sim.arena.marks[what.kind][what.n]
	a.opened[m.key] = true
	sim._emit("find", {"actor": a.id, "kind": what.kind, "n": what.n})
	Quests.on_errand(sim, a, what.kind)
	for trap: Array in def.get("traps", []):
		if int(trap[0]) == int(what.n):
			Errands.ambush(sim, a, trap[1], int(trap[2]), int(trap[3]), m.pos)
			sim._emit("climb", {"actor": a.id, "text": def.trap_text})


static func spots(sim: Simulation, a: SimActor) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for kind: String in Errands.rules("road").finds:
		if Quests.wants(a, sim.arena.map_id, kind):
			for m: Dictionary in sim.arena.marks[kind]:
				if not a.opened.has(m.key):
					out.append({"pos": m.pos, "on": false, "color": "ffd27a"})
	return out


static func notes(sim: Simulation, a: SimActor) -> Array[String]:
	if sim.place.lamps_on.size() >= stretches(sim.arena).size():
		return []
	return ["Lit road: nothing can follow you here" if sim.arena.is_safe(a.pos) else "The lamps are out here. Watch your back"]