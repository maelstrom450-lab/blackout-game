class_name Bell
extends RefCounted
## The Ticket Hall: ring the counter bell and the next in line climbs out of a window. You choose when.
## Once everyone in line has been served, the way to the back opens.


static func begin(sim: Simulation) -> void:
	var served: int = lines().size() if Gates.is_open(sim.arena, "1") else 0
	sim.place.merge({"rung": served, "foes": [], "due": 0, "by": 0}, true)


static func lines() -> Array:
	return Errands.rules("bell").lines


static func _busy(sim: Simulation) -> bool:
	return sim.place.due > 0 or not sim.place.foes.is_empty()


static func bag_key(sim: Simulation) -> String:
	return sim.arena.map_id + " bag"


static func near(sim: Simulation, a: SimActor) -> Dictionary:
	if not a.opened.has(bag_key(sim)) and not sim.arena.near(sim.arena.marks.bag, a.pos).is_empty():
		return {"what": "bag", "text": "Take your helmet out of the bag"}
	if sim.place.rung >= lines().size() or sim.arena.near(sim.arena.marks.bell, a.pos).is_empty():
		return {}
	if _busy(sim):
		return {"what": "busy", "text": "One at a time, please"}
	return {"what": "bell", "text": "Ring the bell, %d in line" % (lines().size() - int(sim.place.rung))}


static func use(sim: Simulation, a: SimActor, what: Dictionary) -> void:
	match str(what.what):
		"busy":
			sim._reject(a, "Someone is still being served")
		"bell":
			sim.place.due = GameData.ticks(Errands.rules("bell").wait)
			sim.place.by = a.id
			sim._emit("bell", {"actor": a.id, "text": "Next, please!"})
		"bag":
			if Gear.room(a) < 1:
				sim._reject(a, "Make room in your pack first")
				return
			a.opened[bag_key(sim)] = true
			a.pack.append(Item.make("helmet", 0))
			sim._emit("quest", {"actor": a.id, "text": "Found: %s" % a.pack[-1].title(), "detail": "Open your pack (%s) to put it on" % GameData.controls.keys.toggle_pack})


static func notes(sim: Simulation) -> Array[String]:
	var left: int = lines().size() - int(sim.place.rung)
	if left > 0:
		return ["Ring the counter bell when you're ready: %d in line" % left]
	return []


static func step(sim: Simulation) -> void:
	if sim.place.due > 0:
		sim.place.due -= 1
		if sim.place.due == 0:
			_next_in_line(sim)
		return
	if sim.place.foes.is_empty():
		if sim.place.rung >= lines().size() and not Gates.is_open(sim.arena, "1"):  # the Inspector is back, and so is the line
			sim.place.rung = 0
		return
	sim.place.foes = sim.place.foes.filter(func(id: int) -> bool: return sim.find(id) != null and sim.find(id).alive)
	if sim.place.foes.is_empty() and sim.place.rung >= lines().size():
		Gates.open_all(sim, "1")


## Everyone in this part of the line climbs out, each from a window of their own, and comes for whoever rang.
static func _next_in_line(sim: Simulation) -> void:
	var windows: Array = sim.arena.marks.window
	var line: Array = lines()[sim.place.rung]
	var by := sim.find(sim.place.by)
	for i in line.size():
		var window: Dictionary = windows[(int(sim.place.rung) + i * 2) % windows.size()]
		var ids := sim._place_group(line[i].tier, int(line[i].rank), 1, "melee", window.pos, line[i].name)
		var e := sim.find(ids[0])
		if by and by.alive:
			e.facing = (by.pos - e.pos).normalized()
			e.mind = SimActor.Mind.CHASE
			e.target_id = by.id
		sim.place.foes.append(e.id)
		sim._emit("climb", {"actor": e.id, "text": "%s climbs out of the window" % e.display_name})
	sim.place.rung += 1
