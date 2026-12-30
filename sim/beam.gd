class_name Beam
extends RefCounted
## The dematerializers of the Dims. The one in the Dim Blocks, by the way in from town, always runs. Every other one has to be
## switched on where it stands, and from then on you can go straight there.


## The areas that have one, in order of rank.
static func maps() -> Array[String]:
	var out: Array[String] = []
	for id: String in GameData.maps:
		if GameData.maps[id].get("errand", "") == "surge":
			out.append(id)
	return out


static func is_on(a: SimActor, map: String) -> bool:
	return map == maps()[0] or a.opened.has(map + " beam")


## Why the one at `from` can't send this person there, or "".
static func blocked(a: SimActor, from: String, map: String) -> String:
	if map == from or not maps().has(map):
		return "No way there from here"
	if not is_on(a, from):
		return "Switch it on first"
	if not is_on(a, map):
		return "The one there is still off"
	return ""


static func switch_on(sim: Simulation, a: SimActor) -> void:
	var who := sim.arena.near(sim.arena.npcs, a.pos)
	if who.is_empty() or who.role != "beam" or is_on(a, sim.arena.map_id):
		return
	a.opened[sim.arena.map_id + " beam"] = true
	sim._emit("info", {"actor": a.id, "text": "The dematerializer hums to life. You can come straight here from now on"})
