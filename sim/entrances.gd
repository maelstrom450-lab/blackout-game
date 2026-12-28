class_name Entrances
extends RefCounted
## A big boss gets a moment of its own when it first sees you: everyone near it stands still while its card is on the screen.
## Long the first time you meet it, a glimpse after that. Any player watching can cut it short.

const AGAIN_AFTER := 120.0  # seconds until the same one may do it again, so running in and out is no way to stop time


static func of(e: SimActor) -> Dictionary:
	return GameData.entrances.bosses.get(e.look if GameData.entrances.bosses.has(e.look) else e.display_name, {})


static func on(sim: Simulation) -> bool:
	return not sim.entrance.is_empty() and sim.tick < int(sim.entrance.until)


static func start(sim: Simulation, e: SimActor, p: SimActor) -> void:
	if not sim.entrances or on(sim) or e.cooldowns.has("met") or of(e).is_empty():
		return
	e.cooldowns.met = GameData.ticks(AGAIN_AFTER)
	var who := []
	var fresh := false
	for a in sim.actors:
		if a.is_player and a.alive and (a == p or a.pos.distance_to(e.pos) <= float(GameData.entrances.reach)) and not Site.barred(sim, e, a):
			who.append(a.id)
			fresh = fresh or not a.opened.has("met " + str(of(e).title))
			a.opened["met " + str(of(e).title)] = true
	var seconds := float(GameData.entrances.long if fresh else GameData.entrances.short)
	sim.entrance = {"boss": e.id, "until": sim.tick + GameData.ticks(seconds), "who": who, "at": e.pos}
	sim._emit("entrance", {"boss": e.id, "who": who, "long": fresh, "seconds": seconds})


## Whether this one stands still for it.
static func holds(sim: Simulation, a: SimActor) -> bool:
	if not on(sim):
		return false
	var who: Array = sim.entrance.who
	return a.id == int(sim.entrance.boss) or a.id in who or a.owner_id in who or (a.team == 1 and a.pos.distance_to(sim.entrance.at) <= float(GameData.entrances.reach))


static func skip(sim: Simulation, a: SimActor) -> void:
	if on(sim) and a.id in sim.entrance.who:
		sim.entrance.until = sim.tick
		sim._emit("entrance_over", {"who": sim.entrance.who})
