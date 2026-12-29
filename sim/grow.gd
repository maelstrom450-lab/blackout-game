class_name Grow
extends RefCounted
## The Grow: eight halls, eight crops, and the Head Grower's own seed. Whoever works a hall drops what grows there.
## Fill Auntie Fizz's green cooler with one of each. How that cooler works is in sim/heist.gd.


static func halls() -> Array:
	return GameData.errands.grow.stores


static func is_head(e: SimActor) -> bool:
	return e.look == "head grower"


## Every grower carries a piece of their own crop, as every Greenling had its own eyes.
static func spoils(e: SimActor) -> Array[Item]:
	var out: Array[Item] = []
	for h: Dictionary in halls():
		if e.folk == "thegrow " + h.folk or (h.folk == "" and is_head(e)):
			out.append(Item.make(h.part))
	return out


static func head(sim: Simulation) -> SimActor:
	for e in sim.actors:
		if e.team == 1 and e.alive and is_head(e):
			return e
	return null


static func notes(sim: Simulation, a: SimActor) -> Array[String]:
	var out := Heist.box_notes(a, "green_cooler")
	var back := int(sim.cleared.get("%s %d" % [sim.arena.map_id, Chores.boss_spawn(sim.arena)], 0)) - sim.tick
	if back > 0 and head(sim) == null:
		out.append("The Head Grower is back in %d min" % ceili(back * Simulation.DT / 60.0))
	return out


## On the map: every hall in the color of its crop, bright while your cooler still needs it.
static func spots(sim: Simulation) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in sim.arena.marks.hall.size():
		out.append({"pos": sim.arena.marks.hall[i].pos, "on": true, "color": GameData.gear.families[halls()[i].part].hue})
	return out
