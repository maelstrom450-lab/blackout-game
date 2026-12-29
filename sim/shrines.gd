class_name Shrines
extends RefCounted
## Small rooms behind red doors, hidden in areas all over. Only a Paragon can open one. Each makes their Lanternbrand
## stronger for good, by the rules of the original's shrines, and brings some luck.

const KEY := "shrine"  # of their doors among an arena's gates
const DEEP := 2  # cells from the door to the back of the room


static func here(map: String) -> Dictionary:
	return GameData.shrines.places.get(map, {})


static func door(arena: Arena) -> Dictionary:
	for g in arena.gates:
		if g.key == KEY:
			return g
	return {}


## How many count: never more than the original has. Doors that were taken out later still count for who found them.
static func count(p: SimActor) -> int:
	return mini(p.shrines.size(), int(GameData.shrines.most))


## All that someone can have: the doors there are, and the ones they found before those were taken out.
static func total(p: SimActor) -> int:
	return mini(GameData.shrines.places.size() + old(p).size(), int(GameData.shrines.most))


static func old(p: SimActor) -> Array:
	return GameData.shrines.retired.filter(func(map: String) -> bool: return p.shrines.has(map))


## Runs twice a second for each player.
static func look(sim: Simulation, p: SimActor) -> void:
	var arena := sim.arena
	if p.red_door != arena.map_id:
		p.red_door = ""
	if arena.shrine.is_empty() or p.origin != "paragon":
		return
	var g := door(arena)
	var front: Vector2 = g.pos - g.inward * (Arena.CELL * 0.5 + 0.3)
	if p.red_door == "" and p.pos.distance_to(front) <= float(GameData.shrines.seen_from) and arena.sees(p.pos, front):
		p.red_door = arena.map_id
		sim._emit("red_door", {"actor": p.id, "pos": g.pos, "known": p.shrines.has(arena.map_id)})
	var inside := p.pos.distance_to(arena.shrine.pos) <= 2.2
	if inside and not p.at_shrine:
		_visit(sim, p)
	p.at_shrine = inside


static func _visit(sim: Simulation, p: SimActor) -> void:
	var map := sim.arena.map_id
	if not has_blade(p):
		p.pack.append(Item.make("lanternbrand"))
		p.luck -= int(GameData.shrines.new_blade_luck)
		Paths.grow_blade(p)
		sim._emit("info", {"actor": p.id, "text": "The shrine gives you a new Lanternbrand, for %d luck" % int(GameData.shrines.new_blade_luck)})
	if p.shrines.has(map):
		return
	var before := count(p)
	p.shrines[map] = true
	p.luck += int(GameData.shrines.luck)
	Paths.grow_blade(p)
	var news: Array[String] = ["+%d luck" % int(GameData.shrines.luck)]
	news.append_array(gains(p, before))
	sim._emit("shrine", {"actor": p.id, "name": sim.arena.data.name, "text": "Shrine found: %s, %d of %d" % [sim.arena.data.name, count(p), total(p)], "detail": ", ".join(news)})


static func has_blade(p: SimActor) -> bool:
	return (p.worn.values() + p.spare.values() + p.pack + p.storage).any(func(i: Item) -> bool: return i.family == "lanternbrand")


## What so many shrines are worth, with the Lanternbrand in hand or without it.
static func gift(count: int, what: String, blade: bool) -> int:
	var rule: Dictionary = GameData.shrines.gives[what]["with_blade" if blade else "without"]
	return clampi(floori((count - int(rule.after)) * float(rule.each) + 0.001), 0, int(rule.most))


## What the shrines after the first `from` give someone who holds the Lanternbrand, in words a player knows.
## Critical hits are told in the points this character really gets, not as a share of the chance they have.
static func gains(p: SimActor, from := 0) -> Array[String]:
	var n := count(p)
	var out: Array[String] = []
	if n > from:
		out.append("+%d weapon value" % ((n - from) * int(GameData.shrines.weapon_each)))
	for what: Array in [["to_hit", "+%d to hit"], ["to_parry", "+%d to parry"], ["attributes", "+%d to all attributes"], ["cast", "+%d%% spell power"]]:
		var more := gift(n, what[0], true) - gift(from, what[0], true)
		if more > 0:
			out.append(what[1] % more)
	var old := gift(from, "crit", true)
	var now := gift(n, "crit", true)
	var points := float(p.weapon_data().crit) * (now - old) / 100.0
	if points >= 0.05:
		out.append("+%.1f%% crit" % points)
	var harder := gift(n, "crit_power", true) - gift(from, "crit_power", true)
	if harder > 0:
		out.append("+%d%% crit damage" % harder)
	return out