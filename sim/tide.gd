class_name Tide
extends RefCounted
## Big waves by the sea. The water pulls back and marks a lane from the shore inland, and a moment later the wave runs along it.
## It hits everyone in that lane alike, so where you stand decides who gets wet. The numbers are in data/errands.json.


static func here(sim: Simulation) -> bool:
	return Errands.rules("tide").has(sim.arena.map_id)


static func num(sim: Simulation, key: String) -> float:
	return float(Errands.rules("tide")[sim.arena.map_id][key])


## Whether the wave takes whoever stands here. `more` widens the lane, for those who want to be sure.
static func hits(sim: Simulation, wave: Dictionary, at: Vector2, more := 0.0) -> bool:
	var off: Vector2 = at - wave.pos
	var along := off.dot(wave.to)
	return along > -num(sim, "behind") - more and along < num(sim, "ahead") + more and absf(off.cross(wave.to)) < num(sim, "half_wide") + more


static func begin(sim: Simulation) -> void:
	if here(sim):
		sim.place.merge({"wave": {}, "next_wave": sim.tick + GameData.ticks(num(sim, "every"))}, true)


static func step(sim: Simulation) -> void:
	if not here(sim):
		return
	if sim.place.wave:
		if sim.tick >= int(sim.place.wave.lands):
			_land(sim)
		return
	if sim.tick < int(sim.place.next_wave):
		return
	var boss := Gates.guard(sim)
	var fighting := boss != null and boss.mind == SimActor.Mind.CHASE
	sim.place.next_wave = sim.tick + GameData.ticks(num(sim, "boss_every") if fighting else num(sim, "every") * sim.rng.randf_range(0.8, 1.25))
	var out := Errands.players(sim).filter(func(p: SimActor) -> bool: return not sim.arena.is_safe(p.pos) and not p.at_shrine and (p.moving or _in_fight(sim, p)))  # never on somebody who rests
	if out.is_empty():
		return
	var p: SimActor = out[sim.rng.randi_range(0, out.size() - 1)]
	var shore := sim.arena.land.shore(p.pos)
	var to := (p.pos - shore).normalized() if p.pos.distance_to(shore) > 0.05 else Vector2.DOWN
	sim.place.wave = {"pos": p.pos, "to": to, "lands": sim.tick + GameData.ticks(num(sim, "warns"))}
	sim._emit("tide", {"pos": p.pos, "to": to, "landed": false})


static func _in_fight(sim: Simulation, p: SimActor) -> bool:
	return sim.actors.any(func(e: SimActor) -> bool: return e.team == 1 and e.alive and e.mind == SimActor.Mind.CHASE and e.pos.distance_to(p.pos) < 9.0)


static func _land(sim: Simulation) -> void:
	var wave: Dictionary = sim.place.wave
	sim.place.wave = {}
	sim._emit("tide", {"pos": wave.pos, "to": wave.to, "landed": true})
	for a: SimActor in sim.actors.duplicate():
		if not a.alive or not hits(sim, wave, a.pos) or sim.arena.is_safe(a.pos):
			continue
		if a.tier == "boss":
			sim._stop_acting(a)
			a.cooldowns.open = GameData.ticks(num(sim, "boss_down"))
			sim._emit("habit", {"actor": a.id, "habit": "open", "text": "The wave knocks %s flat. Hit him while he is down" % a.display_name})
			continue
		var hurt := roundi(a.health_max * num(sim, "hurts" if a.team == 0 else "hurts_enemies"))
		a.hp = maxf(1.0, a.hp - hurt)  # the sea never gets the last blow, so nobody loses a kill to it
		sim._stop_acting(a)
		a.stun_ticks = maxi(a.stun_ticks, GameData.ticks(num(sim, "down" if a.team == 0 else "enemies_down")))
		var from := a.pos
		for part in 6:  # in small steps, so nobody is washed through a corner
			a.pos = sim.arena.resolve(a.pos + wave.to * num(sim, "washes") / 6.0, GameData.num("actor_radius"), a.team == 1)
		if not sim.arena.is_open(sim.arena.cell(a.pos)) and not sim.arena.walkable(from, a.pos, false):
			a.pos = from
		if a.is_player:
			sim._emit("info", {"actor": a.id, "text": "The wave takes you off your feet for %d damage. Step aside when the arrows show" % hurt})
