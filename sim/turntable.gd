class_name Turntable
extends RefCounted
## A floor that turns once the boss on it is angry, and slowly carries everyone round. You can always walk against it.
## The numbers are in data/errands.json.


static func rules(sim: Simulation) -> Dictionary:
	return Errands.rules("turntable").get(sim.arena.map_id, {})


## Whether it turns right now. Read from the boss alone, so a guest sees the same.
static func turning(sim: Simulation) -> bool:
	var how := rules(sim)
	var boss := Gates.guard(sim) if how else null
	return boss != null and boss.hp < boss.health_max * float(how.below)


static func step(sim: Simulation) -> void:
	var on := turning(sim)
	if on != sim.place.get("turning", false):
		sim.place.turning = on
		if on:
			sim._emit("info", {"text": rules(sim).says})
	if not on:
		return
	var how := rules(sim)
	var middle := Vector2(how.at[0], how.at[1]) * Arena.CELL - Vector2(sim.arena.half, sim.arena.half)
	for a in sim.actors:
		if a.alive and a.dash_target == 0 and a.pos.distance_to(middle) < float(how.reach) * Arena.CELL:
			a.pos = sim.arena.resolve(middle + (a.pos - middle).rotated(float(how.turns) * Simulation.DT), GameData.num("actor_radius"), a.team == 1)
