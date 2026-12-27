class_name Shaft
extends RefCounted
## One boss after another at your own rank, each deeper and harder. Only a new record pays.


static func here(sim: Simulation) -> bool:
	return sim.arena != null and sim.arena.data.has("shaft")


## The depth to begin at: a few above the record, so nobody climbs down from the top each time.
static func first(sim: Simulation) -> int:
	var best := 0
	for a in sim.actors:
		if a.is_player:
			best = maxi(best, a.depth_best)
	return maxi(1, best + 1 - int(GameData.descent.shaft.back))


static func strength(depth: int) -> Dictionary:
	var rules: Dictionary = GameData.descent.shaft
	return {"health": pow(rules.health, depth - 1), "tempo": minf(rules.tempo_most, pow(rules.tempo, depth - 1))}


## Once a second: sends the next boss when someone steps out, and heals one that is left alone.
static func check(sim: Simulation) -> void:
	var out := sim.actors.any(func(a: SimActor) -> bool: return a.is_player and a.alive and not sim.arena.is_safe(a.pos))
	for e in sim.actors:
		if e.team == 1 and e.alive:
			if not out:
				e.hp = e.health_max
			return
	if not out:
		return
	var rank := 1
	for a in sim.actors:
		if a.is_player:
			rank = maxi(rank, a.rank())
	var e := ActorFactory.enemy("boss", rank, false, sim.rng)
	var names: Array = GameData.contracts.bosses
	var power := strength(sim.depth)
	e.display_name = names[(sim.depth - 1) % names.size()]
	e.base_health = roundi(e.base_health * float(power.health))
	e.rank_pool_share *= float(power.health)
	e.tempo *= float(power.tempo)
	ActorFactory._fill(e)
	sim.add(e, Vector2(8, -8))
	sim._emit("info", {"text": "Depth %d: %s" % [sim.depth, e.display_name]})


static func won(sim: Simulation, e: SimActor) -> void:
	var rules: Dictionary = GameData.descent.shaft
	for p in sim.actors:
		if not p.is_player or p.depth_best >= sim.depth:
			continue
		p.depth_best = sim.depth
		var next := mini(p.rank(), GameData.rank_xp.size() - 2)
		var xp := roundi((GameData.rank_xp[next + 1] - GameData.rank_xp[next]) * float(rules.xp_share))
		var credits := int(rules.credits_per_rank) * (p.rank() + 1)
		@warning_ignore("integer_division")
		var tier := clampi(p.rank() / int(GameData.gear.loot.ranks_per_tier), 0, 5)
		var skills: Array = GameData.gear.chips.skills
		@warning_ignore("integer_division")
		var items: Array[Item] = [Item.make_chip(skills[sim.rng.randi_range(0, skills.size() - 1)], 1 + tier / 2)]
		if sim.depth % int(rules.special_every) == 0:
			var outfit: Array = ActorFactory.outfit_for(p)
			var item := Item.make(outfit[sim.rng.randi_range(0, outfit.size() - 1)], tier)
			Gear.make_special(item, sim.rng)
			items.append(item)
		sim._emit("quest", {"actor": p.id, "text": "New record: depth %d" % sim.depth, "detail": "+%d XP, +%d credits" % [xp, credits]})
		p.credits += credits
		sim._grant_xp(p, xp * 10)
		Gear.place(sim, e.pos, "Depth %d" % sim.depth, items)
	sim.depth += 1


## Someone fell: the boss leaves, and the climb down starts a few depths higher.
static func lost(sim: Simulation) -> void:
	for e in sim.actors:
		if e.team == 1:
			e.alive = false
	sim.depth = first(sim)
