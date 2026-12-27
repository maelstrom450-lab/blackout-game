class_name Surge
extends RefCounted
## The Dim, Canal, Burnt and Live Blocks. Sleeping nodes have guards. Waking one brings fresh ones for those you beat, and then it is quiet.
## When enough are awake the whole Grid surges: everyone is paid for their own best five, and it all starts over.


static func rules() -> Dictionary:
	return Errands.rules("surge")


## Every node here, always in the same order: {pos, rank}.
static func spots(arena: Arena) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d in arena.districts:
		for m: Dictionary in arena.marks.get("R%d" % d.rank, []):
			out.append({"pos": m.pos, "rank": d.rank})
	return out


static func begin(sim: Simulation) -> void:
	sim.place.nodes = []  # {by, ids, rest}: who holds it, its guards, and the tick it can wake again
	sim.place.kills = {}  # player to guards beaten since the last surge
	sim.place.last = -1  # the tick of the last surge
	sim.place.crowd = 1
	sim.place.needed = _roll_needed(sim, 1)
	var all := spots(sim.arena)
	for i in all.size():
		sim.place.nodes.append({"by": 0, "ids": [], "rest": 0})
		_guard(sim, i, all[i])


static func _roll_needed(sim: Simulation, crowd: int) -> int:
	var each: Array = rules().needed_each
	return int(rules().needed_base) + crowd * sim.rng.randi_range(int(each[0]), int(each[1]))


static func most_guards(top: int) -> int:
	return int(rules().guards[str(top)])


## Fills up a node's guards. One leads: an ordinary enemy of the node's own rank, or a weak one where `lead` in the rules says so. One is a helper: the weakest kind, some ranks below.
## The third is of the tough kind, except at the first nodes, and a little below the node's rank, `below` in the rules says how far, with equal odds. The original's one
## rank below to one above is far too much for one person against three.
static func _guard(sim: Simulation, i: int, spot: Dictionary, at_once := 9) -> Array[int]:
	var node: Dictionary = sim.place.nodes[i]
	node.ids = node.ids.filter(func(id: int) -> bool: return sim.by_id.has(id) and sim.find(id).alive)
	var fresh: Array[int] = []
	while node.ids.size() < most_guards(spot.rank) and fresh.size() < at_once:
		var helps: bool = not int(node.get("helper", 0)) in node.ids
		var leads: bool = not helps and not int(node.get("lead", 0)) in node.ids
		var tiers: Array = ["grunt"] if helps else [rules().lead.get(str(spot.rank), "regular")] if leads else rules().tiers[str(spot.rank)]
		var below := mini(int(rules().helper_below), int(spot.rank) - int(sim.arena.districts[0].rank) + 2) if helps else 0 if leads else sim.rng.randi_range(int(rules().below[str(spot.rank)][0]), int(rules().below[str(spot.rank)][1]))
		var beside := Vector2.RIGHT.rotated(sim.rng.randf() * TAU) * 2.2
		var id: int = sim._place_group(tiers[sim.rng.randi_range(0, tiers.size() - 1)], maxi(0, int(spot.rank) - below), 1, "melee", spot.pos + beside)[0]
		sim.find(id).patrols = false
		node.ids.append(id)
		if helps:
			node.helper = id
		elif leads:
			node.lead = id
		fresh.append(id)
	return fresh


static func awake(sim: Simulation, by := 0) -> int:
	return sim.place.nodes.filter(func(n: Dictionary) -> bool: return n.by != 0 and (by == 0 or n.by == by)).size()


## XP for a node, a share of the rank it is meant for.
static func value(top: int) -> int:
	var rank := mini(top, GameData.rank_xp.size() - 2)  # the last rank has no next one, so it counts like the one before it
	return roundi((GameData.rank_xp[rank + 1] - GameData.rank_xp[rank]) * float(rules().node_share[str(top)]))


## The ranks of someone's best five nodes, highest first.
static func best(sim: Simulation, a: SimActor) -> Array[int]:
	var out: Array[int] = []
	var all := spots(sim.arena)
	for i in all.size():
		if sim.place.nodes[i].by == a.id:
			out.append(all[i].rank)
	out.sort()
	out.reverse()
	return out.slice(0, int(rules().best))


static func worth(sim: Simulation, a: SimActor) -> int:
	var sum := 0
	for top in best(sim, a):
		sum += value(top)
	return sum


## Beaten guards pay extra, at most as much again as the nodes.
static func streak(sim: Simulation, a: SimActor, total: int) -> int:
	var mine := best(sim, a)
	return 0 if mine.is_empty() else mini(total, roundi(int(sim.place.kills.get(a.id, 0)) * float(rules().streak_share) * value(mine[0])))


static func step(sim: Simulation) -> void:
	if sim.tick % Simulation.TICKS_PER_SECOND != 0:
		return
	var here := Errands.players(sim)
	if here.size() != int(sim.place.crowd) and here:
		sim.place.crowd = here.size()
		sim.place.needed = maxi(_roll_needed(sim, here.size()), awake(sim) + 1)
	var all := spots(sim.arena)
	for i in all.size():
		var node: Dictionary = sim.place.nodes[i]
		if node.by != 0 or node.rest > sim.tick or sim.rng.randf() * float(rules().refill) >= 1.0:
			continue
		if not here.any(func(p: SimActor) -> bool: return p.pos.distance_to(all[i].pos) < GameData.num("spawn_min_distance")):
			_guard(sim, i, all[i], 1)


static func near(sim: Simulation, a: SimActor) -> Dictionary:
	var all := spots(sim.arena)
	for i in all.size():
		var node: Dictionary = sim.place.nodes[i]
		if a.pos.distance_to(all[i].pos) > GameData.use_reach:
			continue
		if node.by != 0:
			return {"awake": i, "text": state_text(sim, a, i)}
		if node.rest > sim.tick:
			return {"text": "This node is spent. It is ready again in %d s" % ceili((node.rest - sim.tick) / float(Simulation.TICKS_PER_SECOND))}
		if too_low(a, all[i].rank):
			return {"text": "This node is for %s and below" % GameData.rank_names[int(all[i].rank) + int(rules().ranks_above)]}
		return {"node": i, "text": "Wake the node: %s XP at the surge" % LogFormat.xp(value(all[i].rank) * 10)}
	return {}


## How things stand, as an awake node tells it: how many are awake, what this one pays, and what is coming to you.
static func state_text(sim: Simulation, a: SimActor, i: int) -> String:
	var top := int(spots(sim.arena)[i].rank)
	var by: int = sim.place.nodes[i].by
	var owner := sim.find(by)
	var out := "Awake: %d of %d nodes, %d to go. " % [awake(sim), sim.place.needed, maxi(0, int(sim.place.needed) - awake(sim))]
	if by == a.id:
		var counts := awake(sim, a.id) <= int(rules().best) or top > best(sim, a)[-1]
		out += "This one is yours: %s XP%s" % [LogFormat.xp(value(top) * 10), "" if counts else ", but only your best %d count" % int(rules().best)]
	else:
		out += "%s woke this one" % (owner.display_name if owner else "Someone")
	var total := worth(sim, a)
	if total:
		out += ". At the surge you get %s XP" % LogFormat.xp((total + streak(sim, a, total)) * 10)
	return out


static func too_low(a: SimActor, top: int) -> bool:
	return a.rank() > top + int(rules().ranks_above)


static func use(sim: Simulation, a: SimActor, what: Dictionary) -> void:
	if what.has("awake"):  # a woken node only tells how things stand
		sim._emit("info", {"actor": a.id, "text": what.text})
		return
	if not what.has("node"):
		sim._reject(a, what.text)
		return
	var spot := spots(sim.arena)[what.node]
	sim.place.nodes[what.node].by = a.id
	var fresh := _guard(sim, what.node, spot)
	for id: int in sim.place.nodes[what.node].ids:
		sim._notice(sim.find(id), a)
	sim._emit("node", {"actor": a.id, "node": what.node, "text": "%s a node, %d of %d" % ["You wake" if sim.place.crowd == 1 else a.display_name + " wakes", awake(sim), sim.place.needed]})
	if awake(sim) >= int(sim.place.needed):
		for id in fresh:
			sim.find(id).alive = false
		_surge(sim, a, spot.rank)


static func _surge(sim: Simulation, last: SimActor, top: int) -> void:
	var bonus := value(top) * int(rules().last_node)
	sim._emit("surge", {"actor": last.id, "text": "The Grid surges"})
	for p in Errands.players(sim):
		var mine := best(sim, p)
		var with_last: bool = p != last and p.group != 0 and p.group == last.group
		if mine.is_empty() and not with_last:
			continue
		p.opened[AmpShop.OPEN] = true
		Quests.on_errand(sim, p, "surge")
		if mine.is_empty():
			continue
		var total := worth(sim, p)
		if p == last:
			total += bonus
		elif with_last:
			total += mini(roundi(bonus * float(rules().group_share)), roundi(total / 3.0))
		var extra := streak(sim, p, total)
		var amps := 0
		for rank in mine:
			amps += rank * int(rules().amps_node)
		p.amps += amps
		var xp := roundi((total + extra) * p.perk("xp"))
		sim._emit("quest", {"actor": p.id, "text": "Surge: +%s XP, +%d Amps" % [LogFormat.xp(xp * 10), amps],
			"detail": "Your best %d nodes%s: %d XP\n%d guards beaten: %d XP" % [mine.size(), " and the last one" if p == last else "", total, sim.place.kills.get(p.id, 0), extra]})
		sim._grant_xp(p, xp * 10)
	# Everything goes dark. Guards who strayed from their node are gone.
	var all := spots(sim.arena)
	for i in all.size():
		var node: Dictionary = sim.place.nodes[i]
		node.by = 0
		node.rest = sim.tick + GameData.ticks(sim.rng.randf_range(rules().rest[0], rules().rest[1]))
		for id: int in node.ids:
			var e := sim.find(id)
			if e and e.pos.distance_to(all[i].pos) > float(rules().strays):
				e.alive = false
	sim.place.kills = {}
	sim.place.last = sim.tick
	sim.place.needed = _roll_needed(sim, sim.place.crowd)


## Whoever lands the kill gets it on their streak. Amps are split with the group nearby.
static func on_kill(sim: Simulation, by: SimActor, mates: Array[SimActor], t: SimActor) -> void:
	if not is_guard(sim, t):
		return
	sim.place.kills[by.id] = int(sim.place.kills.get(by.id, 0)) + 1
	for p in mates:
		p.amps += maxi(1, roundi(t.enemy_rank * float(rules().amps_kill) / mates.size()))


static func is_guard(sim: Simulation, t: SimActor) -> bool:
	return sim.place.has("nodes") and sim.place.nodes.any(func(n: Dictionary) -> bool: return n.ids.has(t.id))


static func notes(sim: Simulation, a: SimActor) -> Array[String]:
	var total := worth(sim, a)
	var out: Array[String] = ["Nodes awake: %d of %d" % [awake(sim), sim.place.needed]]
	if total:
		var beaten := int(sim.place.kills.get(a.id, 0))
		out.append("Your nodes: %s XP%s" % [LogFormat.xp(total * 10), ", and %s for %d guards beaten" % [LogFormat.xp(streak(sim, a, total) * 10), beaten] if beaten else ""])
	out.append("Amps: %d" % a.amps)
	return out
