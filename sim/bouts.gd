class_name Bouts
extends RefCounted
## The Old Gym: three fighters in three rooms, one at a time. Winning opens the next room, and stays won for good.
## Losing costs nothing: you wake up on the bench and can try again.


static func fighters() -> Array:
	return Errands.rules("bouts").fighters


static func won_key(sim: Simulation, n: int) -> String:
	return "%s bout %d" % [sim.arena.map_id, n + 1]


static func begin(sim: Simulation) -> void:
	sim.place.merge({"bout": -1, "ids": [], "lost": 0, "again": [0, 0, 0]}, true)
	for n in fighters().size():
		var won := sim.actors.any(func(p: SimActor) -> bool: return p.is_player and p.opened.has(won_key(sim, n)))
		for e in sim.actors:
			if e.look == fighters()[n].look:
				e.mind = SimActor.Mind.ERRAND
				e.path.clear()
				e.base_health = roundi(e.base_health * float(fighters()[n].health))
				e.rank_pool_share *= float(fighters()[n].health)
				Fighters.rest_up(e, "done" if won else "waits")
				sim.place.ids.append(e.id)
		if won:
			_open_next(sim, n)
	for p in Errands.players(sim):
		arrive(sim, p)


## Someone who took the quest again keeps the bouts they won.
static func arrive(sim: Simulation, p: SimActor) -> void:
	for id: String in p.quests:
		if GameData.quests[id].goal.kind == "bout":
			p.quests[id] = range(fighters().size()).filter(func(n: int) -> bool: return p.opened.has(won_key(sim, n))).size()


## The next fighter this one has yet to beat, in order, or -1.
static func next_for(sim: Simulation, a: SimActor) -> int:
	if Quests.wants(a, sim.arena.map_id, "bout"):
		for n in fighters().size():
			if not a.opened.has(won_key(sim, n)):
				return n
	return -1


static func _open_next(sim: Simulation, n: int) -> void:
	for g in sim.arena.gates:
		if g.key == str(n + 1):
			sim.arena.set_gate(g, true)


static func fighter(sim: Simulation, n: int) -> SimActor:
	return sim.find(sim.place.ids[n]) if n >= 0 else null


static func near(sim: Simulation, a: SimActor) -> Dictionary:
	if sim.place.bout >= 0:
		return {}
	for n in sim.place.ids.size():
		var e := fighter(sim, n)
		if e.habit == "waits" and a.pos.distance_to(e.pos) <= GameData.use_reach + 1.0:
			if Quests.wants(a, sim.arena.map_id, "bout") and next_for(sim, a) != n:
				return {}
			return {"bout": n, "text": "Fight %s" % e.display_name if Quests.wants(a, sim.arena.map_id, "bout") else "%s only fights people Orrin sends" % e.display_name}
	return {}


static func use(sim: Simulation, a: SimActor, what: Dictionary) -> void:
	if not Quests.wants(a, sim.arena.map_id, "bout"):
		sim._reject(a, "Ask Sergeant Orrin about the bouts")
		return
	var e := fighter(sim, what.bout)
	Fighters.rest_up(e)
	sim.place.bout = what.bout
	e.mind = SimActor.Mind.CHASE
	e.target_id = a.id
	e.lost_ticks = 0
	e.cooldowns.wide = GameData.ticks(1.0)
	Entrances.start(sim, e, a)
	sim._emit("bell", {"actor": e.id, "text": "Bout %d: %s. %s" % [what.bout + 1, e.display_name, fighters()[what.bout].hint]})


static func notes(sim: Simulation, a: SimActor) -> Array[String]:
	var n := int(sim.place.bout)
	if n >= 0:
		return [fighters()[n].hint]
	var i := next_for(sim, a)
	if i < 0:
		return []
	return ["Next bout: %s, in %s" % [fighter(sim, i).display_name, fighters()[i].room]] if fighter(sim, i).habit == "waits" else ["%s is catching their breath. They fight you soon" % fighter(sim, i).display_name]


# --- Every tick --------------------------------------------------------------------

static func step(sim: Simulation) -> void:
	var e := fighter(sim, sim.place.bout)
	if e and e.mind != SimActor.Mind.CHASE:
		_stop(sim, e, "waits")
		sim._emit("info", {"text": "%s waits for you to come back" % e.display_name})
	if sim.tick % 20 == 0:
		for i in sim.place.ids.size():
			var f := fighter(sim, i)
			if f.habit == "done" and sim.tick >= int(sim.place.again[i]) and Errands.players(sim).any(func(p: SimActor) -> bool: return next_for(sim, p) == i):
				Fighters.rest_up(f, "waits")


static func think(sim: Simulation, e: SimActor) -> void:
	if e.pos.distance_to(e.home) < 0.7:
		e.path.clear()
	elif e.path.is_empty():
		e.path = sim.arena.find_path(e.pos, e.home)


static func _stop(sim: Simulation, e: SimActor, habit: String) -> void:
	sim.place.bout = -1
	sim._stop_acting(e)
	Fighters.rest_up(e, habit)
	e.mind = SimActor.Mind.ERRAND
	e.combat_ticks = 0
	e.path.clear()


## Nobody dies in the gym while a bout is on. True means the blow has been dealt with.
static func spared(sim: Simulation, t: SimActor, by: SimActor) -> bool:
	var n := int(sim.place.bout)
	var e := fighter(sim, n)
	if t.is_player and e:
		sim.place.lost += 1
		_stop(sim, e, "waits")
		sim._send_back(t)
		t.pos = sim.arena.marks.bench[n].pos
		t.prev_pos = t.pos
		t.hp = t.health_max
		sim._emit("bout_lost", {"actor": t.id, "text": "You wake up on the bench. No harm done: %s is ready when you are" % e.display_name})
		return true
	if not t.id in sim.place.ids:
		return false
	if t != e:
		t.hp = t.health_max
		return true
	_stop(sim, e, "done")
	sim.place.again[n] = sim.tick + GameData.ticks(Quests.back_after(sim.arena.map_id))
	for p in Errands.players(sim):
		sim._reward(p, e)
		if not p.opened.has(won_key(sim, n)):
			p.opened[won_key(sim, n)] = true
			Quests.on_errand(sim, p, "bout")
	by.kills += 1
	Gear.drop_from(sim, e)
	_open_next(sim, n)
	sim._emit("bout_won", {"actor": e.id, "text": "%s taps out. %s" % [e.display_name, fighters()[n].beaten]})
	return true
