class_name Remains
extends RefCounted
## The body a player leaves behind. It holds the XP that dying cost, until they walk back to it or die again.


## Which place this is. Every contract is a place of its own, though they all use the same map.
static func place(sim: Simulation) -> String:
	if sim.arena == null:
		return ""
	return "%s %s" % [Contracts.MAP, sim.arena.data.contract.seed] if sim.arena.data.has("contract") else sim.arena.map_id


static func leave(sim: Simulation, a: SimActor, at: Vector2, total: int, free: int) -> void:
	if total > 0 and sim.arena:
		a.body = {"map": place(sim), "x": at.x, "y": at.y, "total": total, "free": free}


static func here(sim: Simulation, a: SimActor) -> bool:
	return not a.body.is_empty() and a.body.map == place(sim)


static func spot(a: SimActor) -> Vector2:
	return Vector2(a.body.x, a.body.y)


## Called every tick for a player who has a body somewhere.
static func check(sim: Simulation, a: SimActor) -> void:
	if not here(sim, a) or a.pos.distance_to(spot(a)) > GameData.use_reach:
		return
	var total := int(a.body.total)
	var free := int(a.body.free)
	a.body = {}
	sim._grant_xp(a, total)
	a.xp_free -= total - free  # points already spent when you died were never taken
	sim._emit("quest", {"actor": a.id, "text": "You reach your body: +%s XP" % LogFormat.xp(total), "detail": "Everything you lost when you died is yours again"})


## A line for the to-do list, or "".
static func note(sim: Simulation, a: SimActor) -> String:
	if a.body.is_empty():
		return ""
	var xp := LogFormat.xp(int(a.body.total))
	if here(sim, a):
		return "Your body, %s XP: %d m" % [xp, roundi(a.pos.distance_to(spot(a)))]
	if not GameData.maps.has(a.body.map):
		return ""  # that contract is over
	return "Your body, %s XP: %s" % [xp, GameData.maps[a.body.map].name]
