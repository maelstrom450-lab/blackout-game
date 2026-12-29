class_name Explore
extends RefCounted
## Relays that restore a zone's power, beacons (landmarks in the code) that pay once, and the squares each player has seen.

const SQUARE := 4.0  # meters
const REACH := 3  # squares you see in every direction


static func square(arena: Arena, at: Vector2) -> int:
	var wide := ceili(arena.half * 2 / SQUARE)
	return int((at.y + arena.half) / SQUARE) * wide + int((at.x + arena.half) / SQUARE)


## Runs twice a second for each player.
static func look(sim: Simulation, p: SimActor) -> void:
	Shrines.look(sim, p)
	var arena := sim.arena
	var seen: Dictionary = p.explored.get_or_add(arena.map_id, {})
	var wide := ceili(arena.half * 2 / SQUARE)
	var own := Vector2i((p.pos + Vector2(arena.half, arena.half)) / SQUARE)
	var walls: Array[Rect2] = []  # only what stands close enough to be in the way
	var around := Rect2(p.pos, Vector2.ZERO).grow((REACH + 1) * SQUARE)
	for r: Rect2 in arena.tall + arena.veils:
		if around.intersects(r):
			walls.append(r)
	for x in range(maxi(0, own.x - REACH), mini(wide, own.x + REACH + 1)):
		for y in range(maxi(0, own.y - REACH), mini(wide, own.y + REACH + 1)):
			var id := y * wide + x
			if not seen.has(id) and Vector2(x - own.x, y - own.y).length() <= REACH and _shows(walls, p.pos, Vector2(x, y) * SQUARE - Vector2(arena.half, arena.half)):
				seen[id] = true
	for l in arena.landmarks:
		if not p.found.has(l.key) and p.pos.distance_to(l.pos) <= float(GameData.world.landmarks.reach):
			p.found[l.key] = true
			p.luck += int(GameData.num("luck_landmark"))
			var rules: Dictionary = GameData.world.landmarks.duplicate()
			rules.xp_share = l.get("share", rules.xp_share)
			if l.has("xp"):
				rules.xp = l.xp
			_pay(sim, p, rules, "Beacon lit: %s, +%d luck" % [l.name, int(GameData.num("luck_landmark"))])


## Every area with beacons, the easiest first: {map, beacons: [{key, name}]}.
static func beacons() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for map: String in GameData.maps:
		var data: Dictionary = GameData.maps[map]
		var here: Array[Dictionary] = []
		for i in data.get("landmarks", []).size():
			here.append({"key": Arena.numbered_beacon(map, data, i), "name": str(data.landmarks[i])})
		if here:
			var ranks: Array = data.get("ranks", [0, 0])
			out.append({"map": map, "beacons": here, "order": [ranks[0], ranks[-1], out.size()]})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.order < b.order)
	return out


## Whether any quarter of a square is in sight. Its nearest point counts, so a wall you stand in front of does too.
static func _shows(walls: Array[Rect2], from: Vector2, corner: Vector2) -> bool:
	for quarter: Vector2 in [Vector2.ZERO, Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var at := corner + quarter * Arena.CELL
		var near := from.clamp(at, at + Vector2(Arena.CELL, Arena.CELL)).move_toward(from, 0.05)
		if not walls.any(func(r: Rect2) -> bool: return Arena.crossing(from, near, r).x >= 0.0):
			return true
	return false


static func _pay(sim: Simulation, p: SimActor, rules: Dictionary, text: String) -> void:
	var rank := int(sim.arena.data.get("pay_rank", sim.arena.data.get("ranks", [0])[0]))
	var xp := roundi((GameData.rank_xp[rank + 1] - GameData.rank_xp[rank]) * float(rules.xp_share)) if not rules.has("xp") else int(rules.xp)
	if rules.has("most"):  # as in the original, a beacon never pays more than a tenth of all you have earned
		@warning_ignore("integer_division")
		xp = mini(xp, clampi(p.xp_total / 100, int(rules.least), int(rules.most)))
	var credits := int(rules.credits_per_rank) * (rank + 1)
	p.credits += credits
	sim._emit("quest", {"actor": p.id, "text": text, "detail": "+%d XP, +%d credits" % [xp, credits]})
	sim._grant_xp(p, xp * 10)


# --- Relays -----------------------------------------------------------------

## Relay index to its state on this map: {lit, ids}.
static func states(sim: Simulation) -> Dictionary:
	return sim.relays.get_or_add(sim.arena.map_id, {})


static func lit_count(sim: Simulation) -> int:
	return states(sim).values().filter(func(s: Dictionary) -> bool: return s.lit).size()


static func has_power(sim: Simulation) -> bool:
	return int(sim.power_until.get(sim.arena.map_id, 0)) > sim.tick


static func near_relay(sim: Simulation, a: SimActor) -> Dictionary:
	var r := sim.arena.near(sim.arena.relays, a.pos)
	return {} if r.is_empty() or states(sim).has(r.index) or has_power(sim) else r


## A spot three meters or less from here with a clear way to it, for a group of this size.
static func open_spot(sim: Simulation, from: Vector2, size := 1) -> Vector2:
	var turn := sim.rng.randf() * TAU
	for far: float in [3.0, 2.0]:
		for k in 12:
			var at := from + Vector2.RIGHT.rotated(turn + TAU * k / 12.0) * far
			if range(size).all(func(i: int) -> bool:
					var to := at + (Vector2.ZERO if i == 0 else Vector2(1.5, 0).rotated(TAU * i / size))
					return sim.arena.is_open(sim.arena.cell(to)) and sim.arena.walkable(from, to, true)):
				return at
	return from


## Throwing a switch wakes guards. The relay lights once they are dead.
static func use(sim: Simulation, a: SimActor) -> void:
	var r := near_relay(sim, a) if sim.arena else {}
	if r.is_empty():
		sim._reject(a, "Nothing to switch on here")
		return
	var ranks: Array = sim.arena.data.ranks
	var rank := roundi(lerpf(ranks[0], ranks[1], r.index / float(sim.arena.relays.size())))
	var kinds: Array = [["regular", 1], ["grunt", 2]] if r.index < 2 else [["regular", 1], ["grunt", 2], ["grunt", 3]]
	var kind: Array = kinds[sim.rng.randi_range(0, kinds.size() - 1)]
	var ids := sim._place_group(kind[0], rank, kind[1], "melee", open_spot(sim, r.pos, kind[1]))
	for id: int in ids:  # nobody starts behind a wall
		var e := sim.find(id)
		if not sim.arena.walkable(r.pos, e.pos, true):
			e.pos = Arena.center(sim.arena.nearest_open(r.pos))
			e.prev_pos = e.pos
	states(sim)[r.index] = {"lit": false, "ids": ids}
	sim._emit("relay", {"text": "The relay hums, and enemies heard it", "index": r.index})
	sim._notice(sim.find(ids[0]), a)


## Runs once a second.
static func check(sim: Simulation) -> void:
	var map := sim.arena.map_id
	if sim.power_until.has(map) and not has_power(sim):
		sim.power_until.erase(map)
		sim._emit("info", {"text": "The power fails again"})
	for index: int in states(sim):
		var s: Dictionary = states(sim)[index]
		if not s.lit and not s.ids.any(func(id: int) -> bool: return sim.by_id.has(id)):
			s.lit = true
			sim._emit("relay", {"text": "Relay lit, %d of %d" % [lit_count(sim), sim.arena.relays.size()], "index": index})
	if sim.arena.relays and lit_count(sim) >= sim.arena.relays.size():
		_restore_power(sim)


static func _restore_power(sim: Simulation) -> void:
	sim.relays.erase(sim.arena.map_id)
	sim.power_until[sim.arena.map_id] = sim.tick + GameData.ticks(GameData.world.relays.stays_lit)
	if sim.arena.map_id == Contracts.MAP:
		return  # the contract pays for them, and nobody is paid twice
	@warning_ignore("integer_division")
	var tier := clampi(int(sim.arena.data.ranks[1]) / int(GameData.gear.loot.ranks_per_tier), 0, 5)
	for p in sim.actors:
		if not p.is_player:
			continue
		_pay(sim, p, GameData.world.relays, "Power restored in %s" % sim.arena.data.name)
		var skills: Array = GameData.gear.chips.skills
		var items: Array[Item] = [Item.make_chip(skills[sim.rng.randi_range(0, skills.size() - 1)], 1 + floori(tier / 2.0) + (1 if sim.rng.randf() < 0.35 else 0))]
		Gear.place(sim, p.pos, "Relay cache", items)


# --- Locked caches ----------------------------------------------------------

static func near_cache(sim: Simulation, a: SimActor) -> Dictionary:
	var c := sim.arena.near(sim.arena.caches, a.pos)
	return {} if c.is_empty() or int(sim.caches.get(c.key, 0)) > sim.tick else c


static func cache_need(arena: Arena) -> int:
	return int(GameData.world.caches.need_base) + roundi(int(arena.data.ranks[1]) * float(GameData.world.caches.need_per_rank))


static func open_chance(a: SimActor, arena: Arena) -> float:
	if not a.knows("lockwork"):
		return 0.0
	var rules: Dictionary = GameData.world.caches
	return clampf(float(rules.chance_even) + (a.skill_total("lockwork") - cache_need(arena)) * float(rules.chance_per_point), 0.0, 1.0)


## Costs endurance for each try. What is inside suits the zone.
static func open_cache(sim: Simulation, a: SimActor) -> void:
	var c := near_cache(sim, a) if sim.arena else {}
	if c.is_empty():
		return
	var rules: Dictionary = GameData.world.caches
	var chance := open_chance(a, sim.arena)
	if a.combat_ticks > 0:
		sim._reject(a, "Not while fighting")
	elif chance <= 0.0:
		sim._reject(a, "Needs Lockwork above %d" % (cache_need(sim.arena) - int(float(rules.chance_even) / float(rules.chance_per_point))))
	elif a.endurance < float(rules.endurance):
		sim._reject(a, "Not enough endurance")
	else:
		a.endurance -= float(rules.endurance)
		if sim.rng.randf() >= chance:
			sim._reject(a, "The lock stays shut (you had %.0f%%)" % (chance * 100))
			return
		sim.caches[c.key] = sim.tick + GameData.ticks(rules.refill)
		@warning_ignore("integer_division")
		var tier := clampi(int(sim.arena.data.ranks[1]) / int(GameData.gear.loot.ranks_per_tier), 0, 5)
		var items: Array[Item] = [Item.make("med_gel" if sim.rng.randf() < 0.5 else "charge_cell", tier)]
		if sim.rng.randf() < 0.35:
			items.append(Gear.roll_good(sim.rng, tier))
		Gear.place(sim, c.pos, "Cache", items)
		Gear.hand_out(sim, a, sim.group_of(a, GameData.num("group_reach")), 2 * sim.rng.randi_range(int(GameData.gear.loot.credits_low[tier]), int(GameData.gear.loot.credits_high[tier])))
		sim._emit("info", {"sound": "door", "text": "The lock opens"})
