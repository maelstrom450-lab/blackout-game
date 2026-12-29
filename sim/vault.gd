class_name Vault
extends RefCounted
## Each zone has one locked vault, and someone in that zone who carries its key.


## The group whose leader holds the key: the ordinary one farthest from the vault.
static func holder_spawn(arena: Arena) -> int:
	var best := -1
	var far := 0.0
	for i in arena.spawns.size():
		if arena.spawns[i].get("holds", "") == "vault":
			return i
	for i in arena.spawns.size():
		var gap: float = arena.spawns[i].pos.distance_to(arena.vault.pos) if arena.vault else 0.0
		if arena.spawns[i].tier != "boss" and gap > far:
			best = i
			far = gap
	return best


static func holder_name(arena: Arena) -> String:
	var names: Array = GameData.world.vaults.holders
	return names[GameData.maps.keys().find(arena.map_id) % names.size()]


## Marks someone as carrying the vault key, or the key to a locked door.
static func crown(sim: Simulation, e: SimActor, gate_key := "") -> void:
	e.gate_key = gate_key
	e.holds_key = gate_key == ""
	e.display_name = Gates.carrier(sim.arena, gate_key) if gate_key else holder_name(sim.arena)
	e.base_health = roundi(e.base_health * float(GameData.world.vaults.holder_health))
	e.rank_pool_share *= float(GameData.world.vaults.holder_health)
	ActorFactory._fill(e)


static func on_kill(sim: Simulation, p: SimActor, e: SimActor) -> void:
	if e.holds_key and sim.arena and not p.keys.has(sim.arena.map_id):
		p.keys[sim.arena.map_id] = true
		sim._emit("quest", {"actor": p.id, "text": "%s carried the vault key" % e.display_name, "detail": "It opens one vault in %s, whenever you find it" % sim.arena.data.name})


static func near_vault(sim: Simulation, a: SimActor) -> Dictionary:
	var v := sim.arena.vault
	if v.is_empty() or a.pos.distance_to(v.pos) > GameData.use_reach or int(sim.caches.get(v.key, 0)) > sim.tick:
		return {}
	return v


static func open(sim: Simulation, a: SimActor) -> void:
	var v := near_vault(sim, a) if sim.arena else {}
	if v.is_empty():
		return
	if a.combat_ticks > 0:
		sim._reject(a, "Not while fighting")
		return
	if not a.keys.has(sim.arena.map_id):
		sim._reject(a, "%s has the key" % holder_name(sim.arena))
		return
	a.keys.erase(sim.arena.map_id)
	var rules: Dictionary = GameData.world.vaults
	sim.caches[v.key] = sim.tick + GameData.ticks(rules.refill)
	@warning_ignore("integer_division")
	var tier := clampi(int(sim.arena.data.ranks[1]) / int(GameData.gear.loot.ranks_per_tier), 0, 5)
	var best := Gear.special_of(sim.rng, ActorFactory.outfit_for(a), tier)
	var skills: Array = GameData.gear.chips.skills
	@warning_ignore("integer_division")
	var items: Array[Item] = [best, Gear.roll_good(sim.rng, tier), Item.make_chip(skills[sim.rng.randi_range(0, skills.size() - 1)], 1 + tier / 2), Item.make("med_gel", tier)]
	if sim.rng.randf() < float(rules.ghost_chance):
		items.append(Gear.make_ghost(sim.rng, int(sim.arena.data.ranks[1])))
	Gear.place(sim, v.pos, "Vault", items)
	Explore._pay(sim, a, rules, "The vault of %s is open" % sim.arena.data.name)
