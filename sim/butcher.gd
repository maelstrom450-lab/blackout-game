class_name Butcher
extends RefCounted
## Butcher's Hall: pitch dark, and the one you want is in one of three cold rooms. Follow the sound of the knife.
## Four rooms have a light switch. Lit, nothing in there can surprise you, but everything in there sees you too.

const COMPASS: Array[String] = ["south", "south-west", "west", "north-west", "north", "north-east", "east", "south-east"]


static func begin(sim: Simulation) -> void:
	sim.place.merge({"butcher": 0, "room": -1, "lit": {}, "next_sound": 0, "absent": []}, true)
	if not sim.actors.any(func(p: SimActor) -> bool: return p.is_player and Quests.wants(p, sim.arena.map_id, "butcher")):
		return
	var rules := Errands.rules("butcher")
	var rooms: Array = sim.arena.marks.butcher
	sim.place.room = sim.rng.randi_range(0, rooms.size() - 1)
	var at: Vector2 = rooms[sim.place.room].pos
	# He works alone: whoever is usually in that cold room is not there.
	var usual := 0
	for n in sim.arena.spawns.size():
		if sim.arena.spawns[n].key == sim.arena.data.crews[sim.place.room]:
			usual = n
	sim.place.absent = [usual]
	for g in sim.groups.filter(func(x: Dictionary) -> bool: return x.spawn == usual):
		for id: int in g.ids:
			sim.actors.erase(sim.find(id))
			sim.by_id.erase(id)
		sim.groups.erase(g)
	var e := ActorFactory.enemy(rules.tier, int(rules.rank))
	ActorFactory.give_look(e, "butcher")
	e.display_name = rules.name
	e.mind = SimActor.Mind.ERRAND
	sim.add(e, at)
	sim.place.butcher = e.id


# --- Lights -----------------------------------------------------------------------

## The room a switch belongs to. The plan's order of switches is the order of rooms in the map's data.
static func room(arena: Arena, n: int) -> Rect2:
	var r: Array = arena.data.lit_rooms[n]
	return Rect2(Vector2(r[0], r[1]) * Arena.CELL - Vector2(arena.half, arena.half), Vector2(r[2], r[3]) * Arena.CELL)


static func is_lit(sim: Simulation, at: Vector2) -> bool:
	if Errands.kind(sim) != "butcher":
		return false
	for n: int in sim.place.lit:
		if room(sim.arena, n).has_point(at):
			return true
	return false


static func near(sim: Simulation, a: SimActor) -> Dictionary:
	var light := sim.arena.near(sim.arena.marks.light, a.pos)
	if light.is_empty():
		return {}
	return {"light": light.index, "text": "Switch the light off" if sim.place.lit.has(light.index) else "Switch the light on"}


static func use(sim: Simulation, a: SimActor, what: Dictionary) -> void:
	if not sim.place.lit.erase(what.light):
		sim.place.lit[what.light] = true
	sim._emit("lights", {"actor": a.id, "text": "Light on. You see everyone in this room, and they see you" if sim.place.lit.has(what.light) else "Light off"})


# --- The Butcher ---------------------------------------------------------------------

static func step(sim: Simulation) -> void:
	var e := sim.find(sim.place.butcher)
	if e == null:
		return
	if not e.alive:
		sim.place.butcher = 0
		for p in Errands.players(sim):
			Quests.on_errand(sim, p, "butcher")
		return
	if e.mind == SimActor.Mind.WANDER:  # lost you, and back at work
		e.mind = SimActor.Mind.ERRAND
	if e.mind == SimActor.Mind.ERRAND:
		sim.place.next_sound -= 1
		if sim.place.next_sound <= 0:
			sim.place.next_sound = GameData.ticks(Errands.rules("butcher").sound_every)
			sim._emit("knife", {"actor": e.id, "pos": e.pos, "text": ""})


## He stands at his block until he notices someone.
static func think(sim: Simulation, e: SimActor) -> void:
	if e.pos.distance_to(e.home) < 0.8:
		e.path.clear()
	elif e.path.is_empty():
		e.path = sim.arena.find_path(e.pos, e.home)
	if (sim.tick + e.id) % 4 != 0:
		return
	for p in Errands.players(sim):
		if sim._notices(e, p):
			Entrances.start(sim, e, p)
			sim._emit("notice", {"actor": e.id, "name": e.display_name})
			e.mind = SimActor.Mind.CHASE
			e.target_id = p.id
			e.lost_ticks = 0
			return


## The same as your ears tell you, for playing without sound.
static func notes(sim: Simulation, a: SimActor) -> Array[String]:
	var e := sim.find(sim.place.butcher)
	if e == null or e.mind != SimActor.Mind.ERRAND:
		return []
	var gap := e.pos.distance_to(a.pos)
	var how := "very close" if gap < 16.0 else "near" if gap < 32.0 else "faint"
	return ["You hear his knife: %s, to the %s" % [how, COMPASS[posmod(roundi((e.pos - a.pos).angle() / (TAU / 8.0)), 8)]]]
