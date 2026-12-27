class_name Notes
extends RefCounted
## Things to read in the Cold Sites. Each one says in its own way how the place works.
## The words are in data/notes.json, the spots are the "note" marks of the plan. What you have read stays in your journal.


static func of(map: String) -> Array:
	return GameData.notes.get(map, {}).get("notes", [])


static func key(map: String, n: int) -> String:
	return "%s note %d" % [map, n]


static func has(p: SimActor, map: String, n: int) -> bool:
	return p.opened.has(key(map, n))


static func count(p: SimActor, map: String) -> int:
	return range(of(map).size()).filter(func(n: int) -> bool: return has(p, map, n)).size()


static func near(sim: Simulation, a: SimActor) -> Dictionary:
	var m := sim.arena.near(sim.arena.marks.note, a.pos) if sim.arena.marks.has("note") else {}
	if m.is_empty():
		return {}
	return {"do": "note", "n": m.index, "text": "Read: " + str(of(sim.arena.map_id)[m.index].title)}


static func read(sim: Simulation, a: SimActor, n: int) -> void:
	var map := sim.arena.map_id
	var first := not has(a, map, n)
	a.opened[key(map, n)] = true
	sim._emit("note", {"actor": a.id, "map": map, "n": n, "first": first, "title": of(map)[n].title})


## Until you have read the one at the entrance, the tracker points it out.
static func hint(sim: Simulation, p: SimActor) -> String:
	return "There is something to read by the entrance" if of(sim.arena.map_id) and not has(p, sim.arena.map_id, 0) else ""


static func spots(sim: Simulation) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for m: Dictionary in sim.arena.marks.get("note", []):
		out.append({"pos": m.pos, "on": true, "color": "f4f0dc", "note": m.index})
	return out
