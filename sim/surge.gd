class_name Surge
extends RefCounted
## All of the Dims, from the Dim Blocks up to the Overlook. Sleeping nodes have guards. Waking one brings fresh ones for those you beat, and then it is quiet.
## When enough are awake the whole Grid surges: everyone is paid for their own best five, whoever woke the last one gets a bonus, and it all starts over.
## There is one surge for all six areas. `place` holds the nodes and guards of the area you are in and starts over when you walk in;
## the simulation's `grid` holds what is awake anywhere, and goes where you go. With friends in several areas, World keeps them the same.


static func rules() -> Dictionary:
	return Errands.rules("surge")


## Every node here, always in the same order: {pos, rank, number, xp}. As in the original every one has a number, and the higher it is
## the more it pays. The numbers run around nine times the rank, and the further a node is from where you come in, the higher.
static func spots(arena: Arena) -> Array[Dictionary]:
	if arena.has_meta("nodes"):
		return arena.get_meta("nodes")
	var out: Array[Dictionary] = []
	for d in arena.districts:
		var part: Array[Dictionary] = []
		for m: Dictionary in arena.marks.get("R%d" % d.rank, []):
			part.append({"pos": m.pos, "rank": d.rank, "number": 0, "xp": 0})
		var order := part.duplicate()
		order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return arena.spawn.distance_squared_to(a.pos) < arena.spawn.distance_squared_to(b.pos))
		var sum := 0.0
		for i in order.size():
			@warning_ignore("integer_division")
			order[i].number = int(d.rank) * int(rules().numbers_per_rank) - order.size() / 2 + 1 + i
			sum += _pull(order[i].number)
		for spot: Dictionary in order:
			spot.xp = maxi(1, roundi(value(d.rank) * _pull(spot.number) * order.size() / sum))
		out.append_array(part)
	arena.set_meta("nodes", out)
	return out


## What the original pays for a pentagram of this number. Ours keep the differences, around the usual pay of the district.
static func _pull(number: int) -> float:
	return number * number / 7.0 + 9.0


static func begin(sim: Simulation) -> void:
	sim.place.nodes = []  # {by, ids, rest}: who holds it, its guards, and the tick it can wake again
	sim.place.last = -1  # the tick of the last surge
	sim.place.shaken = {}  # who was given up on, and until when no node wakes for them
	if int(sim.grid.needed) == 0:
		sim.grid.crowd = 1
		sim.grid.needed = _roll_needed(sim, 1)
	var all := spots(sim.arena)
	for i in all.size():
		sim.place.nodes.append({"by": 0, "ids": [], "rest": 0})
		for one: Dictionary in sim.grid.woken:
			if one.map == sim.arena.map_id and int(one.node) == i:
				sim.place.nodes[i].by = one.by
		if sim.place.nodes[i].by == 0:
			_guard(sim, i, all[i])


## What is awake in the areas you are not in.
static func elsewhere(sim: Simulation, by := 0) -> Array:
	return sim.grid.woken.filter(func(one: Dictionary) -> bool: return (one.map != sim.arena.map_id or not sim.place.has("nodes")) and (by == 0 or one.by == by))


static func _roll_needed(sim: Simulation, crowd: int) -> int:
	return roll(sim.rng, crowd)


static func roll(rng: RandomNumberGenerator, crowd: int) -> int:
	var each: Array = rules().needed_each
	return int(rules().needed_base) + crowd * rng.randi_range(int(each[0]), int(each[1]))


## Fills up a node's guards. The node's rank is the most any of them can have. Each one rolls for itself, with equal odds for that rank,
## one below and two below, the same before the node is woken and after.
static func _guard(sim: Simulation, i: int, spot: Dictionary, at_once := 9) -> Array[int]:
	var node: Dictionary = sim.place.nodes[i]
	node.ids = node.ids.filter(func(id: int) -> bool: return sim.by_id.has(id) and sim.find(id).alive)
	var fresh: Array[int] = []
	while node.ids.size() < int(rules().guards) and fresh.size() < at_once:
		var rank := maxi(0, int(spot.rank) - sim.rng.randi_range(0, int(rules().ranks_below)))
		var beside := Vector2.RIGHT.rotated(sim.rng.randf() * TAU) * 2.2
		var id: int = sim._place_group(rules().tier, rank, 1, "melee", spot.pos + beside)[0]
		sim.find(id).patrols = false
		node.ids.append(id)
		fresh.append(id)
	return fresh


static func awake(sim: Simulation, by := 0) -> int:
	return sim.place.get("nodes", []).filter(func(n: Dictionary) -> bool: return n.by != 0 and (by == 0 or n.by == by)).size() + elsewhere(sim, by).size()


## XP for the usual node of a district, a share of the rank it is meant for.
static func value(top: int) -> int:
	var rank := mini(top, GameData.rank_xp.size() - 2)  # the last rank has no next one, so it counts like the one before it
	return roundi((GameData.rank_xp[rank + 1] - GameData.rank_xp[rank]) * float(rules().node_share[str(top)]))


## Someone's best five nodes in all of the Dims, highest first.
static func best(sim: Simulation, a: SimActor) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.assign(elsewhere(sim, a.id))
	var all := spots(sim.arena) if sim.place.has("nodes") else ([] as Array[Dictionary])
	for i in all.size():
		if sim.place.nodes[i].by == a.id:
			out.append(all[i])
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.xp > y.xp)
	return out.slice(0, int(rules().best))


static func worth(sim: Simulation, a: SimActor) -> int:
	var sum := 0
	for spot in best(sim, a):
		sum += int(spot.xp)
	return sum


## What waking the last one adds, by that very node.
static func solving(spot: Dictionary) -> int:
	return int(spot.xp) * int(rules().last_node)


static func step(sim: Simulation) -> void:
	if sim.tick % Simulation.TICKS_PER_SECOND != 0:
		return
	var here := Errands.players(sim)
	if not sim.shared and here.size() != int(sim.grid.crowd) and here:  # with friends, World counts everyone in the Dims
		sim.grid.crowd = here.size()
		sim.grid.needed = maxi(_roll_needed(sim, here.size()), awake(sim) + 1)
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
		var foes := after(sim, a)
		if foes:
			return {"text": "Not while you are fighting: %s still after you" % ("someone is" if foes == 1 else "%d are" % foes)}
		var wait := int(sim.place.shaken.get(a.id, 0)) - sim.tick
		if wait > 0:
			return {"text": "They only just gave up on you. Wait %d s" % ceili(wait / float(Simulation.TICKS_PER_SECOND))}
		var last := awake(sim) + 1 >= int(sim.grid.needed)
		return {"node": i, "text": "Wake node %d: %s XP at the surge%s" % [all[i].number, LogFormat.xp(int(all[i].xp) * 10), ", and %s for setting it off" % LogFormat.xp(solving(all[i]) * 10) if last else ""]}
	return {}


## How things stand, as an awake node tells it: how many are awake, what this one pays, and what is coming to you.
static func state_text(sim: Simulation, a: SimActor, i: int) -> String:
	var spot := spots(sim.arena)[i]
	var by: int = sim.place.nodes[i].by
	var owner := sim.find(by)
	var out := "Awake: %d of %d nodes, %d to go. " % [awake(sim), sim.grid.needed, maxi(0, int(sim.grid.needed) - awake(sim))]
	if by == a.id:
		var counts := awake(sim, a.id) <= int(rules().best) or int(spot.xp) > int(best(sim, a)[-1].xp)
		out += "This one is yours, node %d: %s XP%s" % [spot.number, LogFormat.xp(int(spot.xp) * 10), "" if counts else ", but only your best %d count" % int(rules().best)]
	else:
		out += "%s woke this one" % (owner.display_name if owner else "Someone")
	var total := worth(sim, a)
	if total:
		out += ". At the surge you get %s XP" % LogFormat.xp(total * 10)
	return out


## How many are fighting someone or their drone, or running after them. Until they are beaten or have given up, no node wakes:
## our own rule, so nobody runs from node to node with a crowd behind them.
static func after(sim: Simulation, a: SimActor) -> int:
	return sim.actors.filter(func(e: SimActor) -> bool:
		if not e.alive or e.team == a.team or not (e.attacking or e.mind == SimActor.Mind.CHASE):
			return false
		var prey := sim.find(e.target_id)
		return prey != null and (prey == a or prey.owner_id == a.id)).size()


## A guard turned back, from someone or their drone. Otherwise a step into the safe street and out again would free every node close by.
static func let_go(sim: Simulation, prey: SimActor) -> void:
	sim.place.shaken[prey.owner_id if prey.owner_id else prey.id] = sim.tick + GameData.ticks(rules().shaken_for)


## Whether someone is in the hall of another rank than this guard's. The gaps in between belong to both.
static func is_away(sim: Simulation, e: SimActor, prey: SimActor) -> bool:
	var hall := sim.arena.hall_at(prey.pos)
	return hall != 0 and hall != sim.arena.hall_at(e.home)


## Where a guard goes after giving up: to some other corner of its hall, well away from whoever it lost, so they never pile up at a gap.
## From there it wanders back to its own node.
static func stroll(sim: Simulation, e: SimActor, from: Vector2) -> Vector2:
	var all: Array = sim.arena.marks.get("R%d" % sim.arena.hall_at(e.home), []).map(func(m: Dictionary) -> Vector2: return m.pos)
	var far := all.filter(func(at: Vector2) -> bool: return at.distance_to(from) > float(rules().stroll_from) and at.distance_to(e.pos) > 6.0 and at.distance_to(e.pos) < float(rules().stroll_to))
	if far.is_empty():
		return e.home
	var spread := GameData.num("wander_radius")
	return far[sim.rng.randi_range(0, far.size() - 1)] + Vector2(sim.rng.randf_range(-spread, spread), sim.rng.randf_range(-spread, spread))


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
	var one := {"map": sim.arena.map_id, "node": what.node, "by": a.id, "rank": spot.rank, "number": spot.number, "xp": spot.xp}
	sim.grid.woken.append(one)
	if sim.shared:
		sim.news.append(["woke", one])
	var fresh := _guard(sim, what.node, spot)
	for id: int in sim.place.nodes[what.node].ids:
		sim._notice(sim.find(id), a)
	sim._emit("node", {"actor": a.id, "node": what.node, "text": "%s node %d, worth %s XP: %d of %d" % ["You wake" if sim.grid.crowd < 2 else a.display_name + " wakes", spot.number, LogFormat.xp(int(spot.xp) * 10), awake(sim), sim.grid.needed]})
	if awake(sim) >= int(sim.grid.needed):
		for id in fresh:
			sim.find(id).alive = false
		_surge(sim, a, spot)


## Whoever is in the group of the one who set it off gets a small part of that bonus, unless the ranks are too far apart to share.
static func mate_bonus(p: SimActor, last: SimActor, spot: Dictionary) -> int:
	return _share(p, last.rank(), int(spot.xp))


static func _share(p: SimActor, last_rank: int, last_xp: int) -> int:
	return 0 if absi(p.rank() - last_rank) > int(GameData.num("group_ranks_apart")) else roundi(last_xp * int(rules().last_node) * float(rules().mate_share))


static func _surge(sim: Simulation, last: SimActor, spot: Dictionary) -> void:
	var needed := _roll_needed(sim, sim.grid.crowd)
	if sim.shared:
		sim.news.append(["surged", last.id, last.rank(), last.group, spot.xp, needed])
	surged(sim, last.id, last.rank(), last.group, int(spot.xp), needed)


## The surge, for everyone in this area. Whoever set it off may be in another one.
static func surged(sim: Simulation, last_id: int, last_rank: int, last_group: int, last_xp: int, needed: int) -> void:
	var here := Errands.players(sim)
	if here:
		sim._emit("surge", {"actor": last_id if sim.by_id.has(last_id) else here[0].id, "text": "The Grid surges"})
	for p in here:
		var mine := best(sim, p)
		var with_last: bool = p.id != last_id and p.group != 0 and p.group == last_group
		if mine.is_empty() and not with_last:
			continue
		p.opened[AmpShop.OPEN] = true
		Quests.on_errand(sim, p, "surge", sim.grid.woken.filter(func(one: Dictionary) -> bool: return one.by == p.id).map(func(one: Dictionary) -> String: return one.map))
		var bonus := solving({"xp": last_xp}) if p.id == last_id else _share(p, last_rank, last_xp) if with_last else 0
		if mine.is_empty() and bonus == 0:
			continue
		var total := worth(sim, p)
		var amps := 0
		for one in mine:
			amps += int(one.rank) * int(rules().amps_node)
		p.amps += amps
		var xp := roundi((total + bonus) * p.perk("xp"))
		sim._emit("quest", {"actor": p.id, "text": "Surge: +%s XP, +%d Amps" % [LogFormat.xp(xp * 10), amps],
			"detail": "\n".join(["Your best %d nodes: %d XP" % [mine.size(), total] if mine else "", ("For setting it off: %d XP" if p.id == last_id else "Your group set it off: %d XP") % bonus if bonus else ""].filter(func(s: String) -> bool: return s != ""))})
		sim._grant_xp(p, xp * 10)
	# Everything goes dark. Guards who strayed from their node are gone.
	sim.grid.woken.clear()
	sim.grid.needed = needed
	if not sim.place.has("nodes"):
		return
	var all := spots(sim.arena)
	for i in all.size():
		var node: Dictionary = sim.place.nodes[i]
		node.by = 0
		node.rest = sim.tick + GameData.ticks(sim.rng.randf_range(rules().rest[0], rules().rest[1]))
		for id: int in node.ids:
			var e := sim.find(id)
			if e and e.pos.distance_to(all[i].pos) > float(rules().strays):
				e.alive = false
	sim.place.last = sim.tick


## News from another area, or from World: a node woke, it surged, someone started over, or more or fewer are in the Dims.
static func hear(sim: Simulation, news: Array) -> void:
	match news[0]:
		"woke":
			sim.grid.woken.append(news[1])
		"surged":
			surged(sim, news[1], news[2], news[3], news[4], news[5])
		"forget":
			_forget(sim, news[1])
		"crowd":
			sim.grid.crowd = news[1]
			sim.grid.needed = news[2]


## Someone starts over as a Paragon: what they woke goes back to sleep, so nobody is paid for a life they left behind.
static func forget(sim: Simulation, a: SimActor) -> void:
	_forget(sim, a.id)
	if sim.shared:
		sim.news.append(["forget", a.id])


static func _forget(sim: Simulation, id: int) -> void:
	sim.grid.woken = sim.grid.woken.filter(func(one: Dictionary) -> bool: return one.by != id)
	for node: Dictionary in sim.place.get("nodes", []):
		if node.by == id:
			node.by = 0


## Amps for a guard, split with the group nearby.
static func on_kill(sim: Simulation, mates: Array[SimActor], t: SimActor) -> void:
	if not is_guard(sim, t):
		return
	for p in mates:
		p.amps += maxi(1, roundi(t.enemy_rank * float(rules().amps_kill) / mates.size()))


static func is_guard(sim: Simulation, t: SimActor) -> bool:
	return sim.place.has("nodes") and sim.place.nodes.any(func(n: Dictionary) -> bool: return n.ids.has(t.id))


static func notes(sim: Simulation, a: SimActor) -> Array[String]:
	var total := worth(sim, a)
	var out: Array[String] = ["Nodes awake: %d of %d" % [awake(sim), sim.grid.needed]]
	if total:
		var mine := best(sim, a).size()
		out.append("Your best %d: %s XP" % [mine, LogFormat.xp(total * 10)] if mine > 1 else "Your node: %s XP" % LogFormat.xp(total * 10))
	out.append("Amps: %d" % a.amps)
	return out
