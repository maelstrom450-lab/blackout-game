class_name Minute
extends RefCounted
## Cold Site 13: the minute before the Blackout. Nobody fights here. Six shrines, one for each arch class: touch one of the two
## that are meant for you, and you become it. The clock in the middle takes you out, and that completes the site.


static func here(sim: Simulation) -> bool:
	return Errands.kind(sim) == "minute"


static func begin(sim: Simulation) -> void:
	sim.place.merge({"asked": {}}, true)


## The two shrines someone could still choose from.
static func own(a: SimActor) -> Array[String]:
	var out: Array[String] = []
	if Paths.unpromoted(a):
		for id: String in GameData.paths:
			if GameData.paths[id].origin == a.origin:
				out.append(id)
	return out


static func near(sim: Simulation, a: SimActor) -> Dictionary:
	for id: String in GameData.paths:
		if sim.arena.near(sim.arena.marks[id], a.pos):
			return {"do": "shrine", "id": id, "text": _offer(sim, a, id)}
	if sim.arena.near(sim.arena.marks.empty, a.pos):
		return {"do": "empty", "text": "Look at the empty shrine"}
	if sim.arena.near(sim.arena.marks.clock, a.pos):
		return {"do": "clock", "text": "Look at the stopped clock" if Paths.unpromoted(a) else "Start the clock and leave"}
	return {}


static func _offer(sim: Simulation, a: SimActor, id: String) -> String:
	var name: String = GameData.paths[id].name
	if not id in own(a):
		return "Look at the shrine of the %s" % name
	if Paths.lacking(a, id):
		return "Shrine of the %s. Needs %s" % [name, Paths.lacking(a, id)]
	return "Yes, become a %s for good" % name if sim.place.asked.get(a.id, "") == id else "Touch the shrine of the %s" % name


static func use(sim: Simulation, a: SimActor, what: Dictionary) -> void:
	match what.do:
		"shrine":
			_touch(sim, a, what.id)
		"empty":
			Site.say(sim, "Nobody ever stood here. A Paragon learns the skills of every class, but starts over as a Private, and the way there is past the Gatekeeper: ask Captain Varn. Only those who haven't chosen a class can go", a.pos, "bell")
		"clock":
			if Paths.unpromoted(a):
				Site.say(sim, "The clock has stopped a minute before the Blackout. It starts when you know what you are: touch one of your two shrines", a.pos, "bell")
			else:
				_leave(sim, a)


static func _touch(sim: Simulation, a: SimActor, id: String) -> void:
	var def: Dictionary = GameData.paths[id]
	if not id in own(a):
		Site.say(sim, "The %s. %s" % [def.name, "You have chosen already" if a.arch else "This one is for a %s" % GameData.origins[def.origin].name], a.pos, "bell")
	elif Paths.lacking(a, id):
		sim._reject(a, "There is still room for improvement. A %s needs %s" % [def.name, Paths.lacking(a, id)])
	elif sim.place.asked.get(a.id, "") != id:
		sim.place.asked[a.id] = id
		Site.say(sim, "%s Touch the shrine again to become a %s. This is for good" % [def.text, def.name], a.pos, "bell")
	else:
		sim.place.asked.erase(a.id)
		Paths.become(sim, a, id)
		Site.say(sim, "Somewhere behind you, a clock starts to tick", a.pos, "strike", def.name)


## Out through the clock. The site counts as complete, and it pays nothing: what you came for is what you are now.
static func _leave(sim: Simulation, a: SimActor) -> void:
	if not a.wings.has(sim.arena.map_id):
		a.wings[sim.arena.map_id] = true
		sim._emit("quest", {"actor": a.id, "text": "%s is complete" % sim.arena.data.name, "detail": "The clock strikes, and the lights go out all over the city"})
	sim.send_home(a)


# --- For the screen ------------------------------------------------------------------

static func notes(_sim: Simulation, a: SimActor) -> Array[String]:
	var out: Array[String] = []
	for id in own(a):
		var short := Paths.lacking(a, id)
		out.append("Shrine of the %s: %s" % [GameData.paths[id].name, "needs " + short if short else "touch it to become one"])
	if out:
		out.append("Choose one. It is for good")
	else:
		out.append("Start the clock in the middle, and leave through it")
	return out


static func spots(sim: Simulation) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in GameData.paths:
		out.append({"pos": sim.arena.marks[id][0].pos, "on": true, "color": GameData.paths[id].color, "far": true})
	out.append({"pos": sim.arena.marks.clock[0].pos, "on": true, "color": "ffe2a8", "far": true})
	return out
