class_name Contracts
extends RefCounted
## Random zones with a goal, some help and some harm. Three are on offer at a time.

const MAP := "contract"


## The offers for a character: always the same until one is taken.
static func offers(a: SimActor) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var rules := GameData.contracts
	for n in int(rules.offers):
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%d %d %d" % [a.offer_seed, n, a.rank()])
		var level := clampi(n + rng.randi_range(0, 1), 0, rules.levels.size() - 1)
		var o := {"index": n, "level": level, "seed": rng.randi_range(1, 999999), "rank": clampi(a.rank(), 1, 24), "goal": rules.goals.keys()[rng.randi_range(0, 2)],
			"name": rules.names[rng.randi_range(0, rules.names.size() - 1)], "boss": rules.bosses[rng.randi_range(0, rules.bosses.size() - 1)],
			"size": rules.sizes[level], "help": _draw(rules.help.keys(), int(rules.levels[level].help), rng), "harm": _draw(rules.harm.keys(), int(rules.levels[level].harm), rng)}
		out.append(o)
	return out


static func _draw(from: Array, count: int, rng: RandomNumberGenerator) -> Array:
	var out := []
	for i in count:
		out.append(from.pop_at(rng.randi_range(0, from.size() - 1)))
	return out


## The original's pay for finishing one: a fixed part, more once you are promoted, and three times the root of what the
## contract's rank takes. A harder contract counts as that many ranks higher. There a Paragon gets the higher part at any
## rank. That was too much this early, so here it waits until the rank at which others are promoted.
static func xp(o: Dictionary, a: SimActor) -> int:
	var rules: Dictionary = GameData.contracts.xp
	var rank := mini(int(o.rank) + int(o.level) + 1, GameData.rank_xp.size() - 1)
	var base := float(rules.promoted if a.arch != "" or a.origin == "paragon" and a.rank() >= int(GameData.path_rules.from_rank) else rules.plain)
	return roundi((base + sqrt(GameData.rank_xp[rank]) * float(rules.root)) * float(rules.per_level[o.level]))


## The original pays no money at the end. This is what one chest full of gold holds there, on average.
static func credits(o: Dictionary) -> int:
	var rules: Dictionary = GameData.contracts.credits
	var luck := (floorf(int(o.rank) / 2.0) + int(o.level) * int(rules.per_level) + 1.0) / 2.0
	return roundi(pow(maxi(0, int(o.rank) - int(rules.rank_from)), 2) + luck * luck * float(rules.each))


static func start(sim: Simulation, a: SimActor, index: int) -> void:
	var who := sim.arena.near(sim.arena.npcs, a.pos) if sim.arena else {}
	if who.is_empty() or who.role != "contracts":
		sim._reject(a, "Nobody here has contracts")
		return
	if a.rank() < int(GameData.contracts.from_rank):
		sim._reject(a, "Contracts open at %s" % GameData.rank_names[int(GameData.contracts.from_rank)])
		return
	var o: Dictionary = offers(a)[clampi(index, 0, int(GameData.contracts.offers) - 1)]
	a.offer_seed += 1
	if sim.shared:
		sim.leaving.append({"id": a.id, "map": MAP, "to_start": false, "contract": o})
	else:
		open(sim, o)


## Builds the zone and takes everyone there.
static func open(sim: Simulation, o: Dictionary) -> void:
	prepare(o)
	forget(sim)
	sim.travel(MAP)
	begin(sim, o)


static func begin(sim: Simulation, o: Dictionary) -> void:
	sim.contract = o.duplicate()
	sim.contract.start = sim.living_enemies()


## Adds the zone to the maps.
static func prepare(o: Dictionary) -> void:
	var tint := Color.from_hsv(fmod(int(o.seed) * 0.137, 1.0), 0.18, 0.3)
	var map := {"name": o.name, "text": GameData.contracts.goals[o.goal].text, "ranks": [maxi(0, int(o.rank) - 1), int(o.rank)], "contract": o, "landmarks": [],
		"generate": {"seed": o.seed, "size": o.size, "boss": o.boss}, "floor": tint.to_html(false), "wall": tint.lightened(0.12).to_html(false), "light": tint.lightened(0.6).to_html(false)}
	if "lit" in o.help:
		map.lit = true
	GameData.maps[MAP] = map
	Arena._made.erase(MAP)


static func forget(sim: Simulation) -> void:
	for key: String in sim.cleared.keys():
		if key.begins_with(MAP + " "):
			sim.cleared.erase(key)
	sim.relays.erase(MAP)
	sim.power_until.erase(MAP)
	for a in sim.actors:
		a.explored.erase(MAP)


## A modifier of the running contract or the zone, or the neutral value.
static func mod(sim: Simulation, key: String, neutral: float) -> float:
	if sim.contract.is_empty():
		return float(sim.arena.data.get("mods", {}).get(key, neutral)) if sim.arena else neutral
	for side: String in ["help", "harm"]:
		for id: String in sim.contract[side]:
			if GameData.contracts[side][id].has(key):
				return float(GameData.contracts[side][id][key])
	return neutral


## [done, needed] for the goal.
static func progress(sim: Simulation) -> Array[int]:
	match sim.contract.goal:
		"clear":
			var needed := ceili(int(sim.contract.start) * float(GameData.contracts.goals.clear.share))
			return [mini(needed, int(sim.contract.start) - sim.living_enemies()), needed]
		"boss":
			var alive := sim.actors.any(func(e: SimActor) -> bool: return e.team == 1 and e.tier == "boss" and e.alive)
			return [0 if alive else 1, 1]
	return [5 if Explore.has_power(sim) else Explore.lit_count(sim), 5]


static func check(sim: Simulation) -> void:
	if sim.contract.is_empty() or sim.contract.has("done"):
		return
	var p := progress(sim)
	if p[0] < p[1]:
		return
	sim.contract.done = true
	var o := sim.contract
	var level: Dictionary = GameData.contracts.levels[o.level]
	@warning_ignore("integer_division")
	var tier := clampi(int(o.rank) / int(GameData.gear.loot.ranks_per_tier), 0, 5)
	for a in sim.actors:
		if not a.is_player:
			continue
		a.contracts_done += 1
		a.credits += credits(o)
		sim._emit("quest", {"actor": a.id, "text": "Contract fulfilled: %s" % o.name, "detail": "+%d XP, +%d credits" % [xp(o, a), credits(o)]})
		sim._grant_xp(a, xp(o, a) * 10)
		var items: Array[Item] = []
		var skills: Array = GameData.gear.chips.skills
		for n in int(level.chips):
			items.append(Item.make_chip(skills[sim.rng.randi_range(0, skills.size() - 1)], 1 + sim.rng.randi_range(0, 1 + floori(tier / 2.0))))
		if sim.rng.randf() < float(level.special):
			items.append(Gear.special_of(sim.rng, ActorFactory.outfit_for(a), tier))
		# Straight into the pack, so nobody has to look for it. What does not fit lies at your feet.
		var left: Array[Item] = []
		for item in items:
			if not Item.put(a.pack, item, int(GameData.gear.pack_size)):
				left.append(item)
			else:
				sim._emit("loot", {"actor": a.id, "text": "Contract payment: %s" % item.label()})
		if left:
			Gear.place(sim, a.pos, "Contract payment", left)


## Contract or zone modifiers applied to one enemy as it appears.
static func shape(sim: Simulation, e: SimActor) -> void:
	var health := mod(sim, "health", 1.0)
	e.base_health = roundi(e.base_health * health)
	e.rank_pool_share *= health
	e.tempo *= mod(sim, "tempo", 1.0)
	e.speed *= mod(sim, "speed", 1.0)
	ActorFactory._fill(e)
