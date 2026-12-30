class_name Gates
extends RefCounted
## Locked doors, the enemies who carry their keys, and shortcuts that open from the far side.

const REACH := 1.6  # meters from the face of the gate


static func near(sim: Simulation, a: SimActor) -> Dictionary:
	for g in sim.arena.gates:
		var r: Rect2 = g.rect
		if not g.open and a.pos.distance_to(a.pos.clamp(r.position, r.end)) <= REACH:
			return g
	return {}


static func key_name(arena: Arena, key: String) -> String:
	return "%s %s" % [arena.map_id, key]


static func carrier(arena: Arena, key: String) -> String:
	for s in arena.spawns:
		if s.get("holds", "") == key:
			return s.name
	return "Someone"


## Why this gate won't open for you here, or nothing if it will.
static func blocked(arena: Arena, a: SimActor, g: Dictionary) -> String:
	if g.key == Locker.KEY:
		return "" if (a.pos - (g.pos as Vector2)).dot(g.inward) < 0.0 else "Shut until one of you is dead"
	if (a.pos - (g.pos as Vector2)).dot(g.inward) > 0.0:
		return ""
	if g.key == Shrines.KEY:
		return "" if a.origin == "paragon" else "The red door doesn't know you"
	if g.key == "":
		return "Opens from the other side"
	if arena.lock(g.key).has("shut"):
		return arena.lock(g.key).shut
	return "" if a.keys.has(key_name(arena, g.key)) else "Locked: %s has the key" % carrier(arena, g.key)


static func use(sim: Simulation, a: SimActor) -> void:
	var g := near(sim, a) if sim.arena else {}
	if g.is_empty():
		return
	var why := blocked(sim.arena, a, g)
	if g.key == Locker.KEY and why == "":
		why = Locker.busy(sim, a)
	if why != "":
		sim._reject(a, why)
		return
	sim.arena.set_gate(g, true)
	if g.key == Locker.KEY:
		sim._emit("info", {"sound": "door", "text": "The last door is open. Nobody is forcing you"})
	elif g.key == Shrines.KEY:  # it shuts again when everyone leaves the area
		sim._emit("info", {"sound": "door", "text": "The red door knows you"})
	elif g.key == "":
		a.opened[g.id] = true
		sim._emit("info", {"sound": "door", "text": "Shortcut open, for good"})
	else:
		a.keys.erase(key_name(sim.arena, g.key))
		sim.unlocked[g.id] = true
		sim._emit("info", {"sound": "door", "text": sim.arena.lock(g.key).get("opened", "The door is open")})


## Shortcuts stay open for good. Locked doors stay open until the boss behind them has died and come back.
static func restore(sim: Simulation) -> void:
	for g in sim.arena.gates:
		if sim.unlocked.has(g.id) or sim.actors.any(func(p: SimActor) -> bool: return p.opened.has(g.id)):
			sim.arena.set_gate(g, true)


## Whoever holds them shut comes back with the boss.
static func relock(sim: Simulation) -> void:
	for g in sim.arena.gates:
		if g.key != "" and g.key != Locker.KEY:
			sim.unlocked.erase(g.id)
			sim.arena.set_gate(g, false)
	for n in sim.arena.spawns.size():
		var id := "%s %d" % [sim.arena.map_id, n]
		if sim.cleared.has(id) and (sim.arena.spawns[n].has("seals") or sim.arena.spawns[n].get("holds", "vault") != "vault"):
			sim.cleared[id] = sim.tick


static func is_open(arena: Arena, key: String) -> bool:
	return arena.gates.any(func(g: Dictionary) -> bool: return g.key == key and g.open)


## Opens every gate of a key at once: a choir fell silent, or someone turned a valve.
static func open_all(sim: Simulation, key: String) -> void:
	for g in sim.arena.gates:
		if g.key == key and not g.open:
			sim.arena.set_gate(g, true)
			sim.unlocked[g.id] = true
	var how := sim.arena.lock(key)
	if how.has("power"):
		sim.power_until[sim.arena.map_id] = sim.tick + GameData.ticks(how.power)
	sim._emit("relay", {"text": how.opened})


# --- Valves and breakers ------------------------------------------------------

## The last switch of a place only matters while someone here has a quest for it.
static func near_switch(sim: Simulation, a: SimActor) -> Dictionary:
	var s := sim.arena.near(sim.arena.switches, a.pos)
	if s.is_empty():
		return {}
	if s.key == "work":
		return s if Quests.wants_switch(a, sim.arena.map_id) else {}
	return {} if is_open(sim.arena, s.key) else s


static func guard(sim: Simulation) -> SimActor:
	for e in sim.actors:
		if e.team == 1 and e.alive and e.tier == "boss":
			return e
	return null


static func pull(sim: Simulation, a: SimActor) -> void:
	var s := near_switch(sim, a) if sim.arena else {}
	if s.is_empty():
		return
	if s.key != "work":
		open_all(sim, s.key)
	elif guard(sim):
		sim._reject(a, "Not while %s is watching" % guard(sim).display_name)
	else:
		for p in sim.actors:
			if p.is_player and p.alive:
				Quests.on_switch(sim, p)


static func on_kill(sim: Simulation, p: SimActor, e: SimActor) -> void:
	if e.gate_key == "" or sim.arena == null:
		return
	var key := key_name(sim.arena, e.gate_key)
	if not p.keys.has(key):
		p.keys[key] = true
		sim._emit("quest", {"actor": p.id, "text": "%s carried a key" % e.display_name, "detail": "It opens a locked door in %s" % sim.arena.data.name})


## What the tracker says about the keys you carry here.
static func notes(sim: Simulation, p: SimActor) -> Array[String]:
	var out: Array[String] = []
	for g in sim.arena.gates:
		if g.key != "" and not g.open and p.keys.has(key_name(sim.arena, g.key)):
			out.append("Door key: find the locked door here")
	return out
