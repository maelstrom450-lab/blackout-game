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
	var before := gains(p)
	p.shrines[map] = true
	p.luck += int(GameData.shrines.luck)
	Paths.grow_blade(p)
	var after := gains(p)
	var news: Array[String] = ["+%d luck" % int(GameData.shrines.luck)]
	for what: String in after:
		if after[what] > before[what]:
			news.append("+%d%s %s" % [after[what] - before[what], "%" if what in ["critical chance", "critical damage", "spell power"] else "", what])
	sim._emit("shrine", {"actor": p.id, "name": sim.arena.data.name, "text": "Shrine found: %s, %d of %d" % [sim.arena.data.name, p.shrines.size(), GameData.shrines.places.size()], "detail": ", ".join(news)})


static func has_blade(p: SimActor) -> bool:
	return (p.worn.values() + p.spare.values() + p.pack + p.storage).any(func(i: Item) -> bool: return i.family == "lanternbrand")


## What so many shrines are worth, with the Lanternbrand in hand or without it.
static func gift(count: int, what: String, blade: bool) -> int:
	var rule: Dictionary = GameData.shrines.gives[what]["with_blade" if blade else "without"]
	return clampi(floori((count - int(rule.after)) * float(rule.each) + 0.001), 0, int(rule.most))


## Everything the shrines give someone who holds the Lanternbrand, by the names a player knows.
static func gains(p: SimActor) -> Dictionary:
	var n := p.shrines.size()
	return {"weapon value": n * int(GameData.shrines.weapon_each), "to hit": gift(n, "to_hit", true), "to parry": gift(n, "to_parry", true), "to all attributes": gift(n, "attributes", true),
		"spell power": gift(n, "cast", true), "critical chance": gift(n, "crit", true), "critical damage": gift(n, "crit_power", true)}