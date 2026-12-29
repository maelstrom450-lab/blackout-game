class_name ColdSite
extends RefCounted
## Cold Sites 4 to 12. Every one has three jobs that say where, what and how many, and one law that its boss plays by too.
## What there is to do is in the map's "tasks": use some things, beat some people, or carry something back. The laws are in Laws.

const REACH := 2.2


static func here(sim: Simulation) -> bool:
	return Errands.kind(sim) == "coldsite"


static func law(sim: Simulation) -> String:
	return str(Site.rules(sim.arena).law)


static func tasks(sim: Simulation) -> Array:
	return Site.rules(sim.arena).tasks


static func begin(sim: Simulation) -> void:
	Site.begin(sim)
	var done := []
	var who := []
	for t: Dictionary in tasks(sim):
		var none := []
		none.resize(int(t.count))
		none.fill(false)
		done.append(none)
		var nobody := []
		nobody.resize(int(t.count))
		nobody.fill(0)
		who.append(nobody)
	sim.place.merge({"done": done, "who": who, "seen": [false, false, false], "then": [false, false, false], "box": {"by": 0, "deaths": 0, "at": Vector2.INF}}, true)
	Laws.begin(sim)
	_people(sim, true)


## The thing or the place of number i of a job.
static func spot(arena: Arena, n: int, i: int) -> Dictionary:
	var t: Dictionary = arena.data.site.tasks[n]
	return arena.marks[t.marks[i]][0] if t.has("marks") else arena.marks[t.mark][i]


static func is_done(sim: Simulation, n: int, i: int) -> bool:
	return not Site.needed(sim, n) or bool(sim.place.done[n][i])


## The letter of the plan someone stands on.
static func tile(arena: Arena, at: Vector2) -> String:
	var rows: Array = GameData.plans[arena.map_id].rows
	var c := Vector2i(((at + Vector2(arena.half, arena.half)) / Arena.CELL).floor())
	return rows[c.y][c.x] if c.y >= 0 and c.y < rows.size() and c.x >= 0 and c.x < str(rows[c.y]).length() else " "


# --- Whoever has to be beaten -----------------------------------------------------------

static func _people(sim: Simulation, first := false) -> void:
	for n in Site.JOBS:
		var t: Dictionary = tasks(sim)[n]
		if not t.has("beat") or sim.place.then[n] or not Site.needed(sim, n):
			continue
		for i in int(t.count):
			var e := sim.find(sim.place.who[n][i])
			if sim.place.done[n][i] or (e and e.alive):
				continue
			var at: Vector2 = spot(sim.arena, n, i).pos
			if not first and Site.nearest_player(sim, at, GameData.num("spawn_min_distance")):
				continue
			sim.place.who[n][i] = Site.spawn(sim, t.beat.tier, int(sim.arena.data.ranks[0]), at, t.beat.look, t.beat.name, false).id


## Which job this one belongs to, as (job, number), or (-1, -1).
static func wanted(sim: Simulation, id: int) -> Vector2i:
	for n in Site.JOBS:
		var i: int = sim.place.who[n].find(id)
		if i >= 0:
			return Vector2i(n, i)
	return Vector2i(-1, -1)


static func fell(sim: Simulation, t: SimActor) -> void:
	Laws.fell(sim, t)
	var w := wanted(sim, t.id)
	if w.x < 0 or not Site.needed(sim, w.x):
		return
	if tasks(sim)[w.x].has("then"):
		sim.place.then[w.x] = true
		Site.say(sim, tasks(sim)[w.x].then.now, t.pos, "bell")
	else:
		_tick_off(sim, w.x, w.y, t.pos)


static func _tick_off(sim: Simulation, n: int, i: int, at: Vector2) -> void:
	sim.place.done[n][i] = true
	var t: Dictionary = tasks(sim)[n]
	var many: int = sim.place.done[n].count(true)
	Site.say(sim, "%s%s" % [t.each[i] if t.has("each") else t.got, "" if int(t.count) == 1 else ". %d of %d" % [many, int(t.count)]], at, "heavy", "%d of %d" % [many, int(t.count)] if int(t.count) > 1 else "Done!")


# --- What you can do ----------------------------------------------------------------------

static func near(sim: Simulation, a: SimActor) -> Dictionary:
	var own := Laws.near(sim, a)
	if own:
		return own
	for n in Site.JOBS:
		var t: Dictionary = tasks(sim)[n]
		if not Site.needed(sim, n):
			continue
		if t.has("carry"):
			var box: Dictionary = sim.place.box
			if box.by == a.id and a.pos.distance_to(sim.arena.marks[t.carry.to][0].pos) <= REACH:
				return {"do": "put", "n": n, "text": t.carry.put}
			if box.by == 0 and a.pos.distance_to(box_at(sim, n)) <= REACH:
				return {"do": "take", "n": n, "text": t.do}
		elif t.has("then") and sim.place.then[n]:
			if a.pos.distance_to(sim.arena.marks[t.then.mark][0].pos) <= REACH:
				return {"do": "job", "n": n, "i": 0, "text": t.then.do}
		elif not t.has("beat"):
			for i in int(t.count):
				if not sim.place.done[n][i] and a.pos.distance_to(spot(sim.arena, n, i).pos) <= REACH:
					return {"do": "job", "n": n, "i": i, "text": t.do}
	if sim.arena.near(sim.arena.marks.get("override", []), a.pos):
		return {"do": "look", "text": "%s. %s" % [Site.status(sim, a), Site.rules(sim.arena).warning]}
	return {}


static func use(sim: Simulation, a: SimActor, what: Dictionary) -> void:
	match what.do:
		"job":
			_tick_off(sim, what.n, what.i, a.pos)
			Laws.done(sim, a, what.n, what.i)
		"take":
			sim.place.box = {"by": a.id, "deaths": a.deaths, "at": a.pos}
			Site.say(sim, tasks(sim)[what.n].taken, a.pos, "bell")
		"put":
			sim.place.box = {"by": 0, "deaths": 0, "at": Vector2.INF}
			_tick_off(sim, what.n, 0, a.pos)
		_:
			Laws.use(sim, a, what)


## Where what has to be carried is lying.
static func box_at(sim: Simulation, n: int) -> Vector2:
	return sim.place.box.at if sim.place.box.at != Vector2.INF else spot(sim.arena, n, 0).pos


## Whoever carries it drops it where they fall.
static func _carry(sim: Simulation) -> void:
	var box: Dictionary = sim.place.box
	if box.by == 0:
		return
	var p := sim.find(box.by)
	if p == null or not p.alive or p.deaths != box.deaths:
		box.by = 0
		Site.say(sim, "The box is lying where it was dropped", box.at, "slam")
	else:
		box.at = p.pos


# --- Every tick ----------------------------------------------------------------------------

static func step(sim: Simulation) -> void:
	Site.step(sim)
	_carry(sim)
	if sim.tick % 10 == 0:
		_people(sim)
		for n in Site.JOBS:
			if not sim.place.seen[n]:
				sim.place.seen[n] = Errands.players(sim).any(func(p: SimActor) -> bool: return tasks(sim)[n].halls.any(func(r: Array) -> bool: return Site.area(sim.arena, r).has_point(p.pos)))
	Laws.step(sim)
	for n in Site.JOBS:
		if Site.needed(sim, n) and not false in sim.place.done[n]:
			Site.finish(sim, n, Site.rules(sim.arena).lost[n])
			sim.place.done[n].fill(false)  # ready for the next time someone needs it
			sim.place.who[n].fill(0)
			sim.place.then[n] = false


# --- For the screen --------------------------------------------------------------------------

static func notes(sim: Simulation, p: SimActor) -> Array[String]:
	var out := Site.notes(sim, p)
	var line := 1
	for n in Site.JOBS:
		if Site.has(sim, p, n) or line >= out.size():
			continue
		var t: Dictionary = tasks(sim)[n]
		if t.has("then") and sim.place.then[n]:
			out[line] = t.then.line
		elif t.has("carry") and sim.place.box.by:
			out[line] = t.carry.line
		if int(t.count) > 1:
			out[line] += ", %d of %d" % [sim.place.done[n].count(true), int(t.count)]
		line += 1
	if not sim.place.home.has(p.id):
		out.append(Site.rules(sim.arena).rule)
	return out


## The three halls from the start, and every target of a job once somebody is there.
static func spots(sim: Simulation) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for n in Site.JOBS:
		var t: Dictionary = tasks(sim)[n]
		if not Site.needed(sim, n):
			continue
		if t.has("carry") and sim.place.box.by:
			out.append({"pos": sim.arena.marks[t.carry.to][0].pos, "on": true, "color": t.color, "far": true})
		elif t.has("then") and sim.place.then[n]:
			out.append({"pos": sim.arena.marks[t.then.mark][0].pos, "on": true, "color": t.color, "far": true})
		elif not sim.place.seen[n]:
			out.append({"pos": Site.area(sim.arena, t.halls[0]).get_center(), "on": true, "color": t.color, "far": true})
		elif t.has("carry"):
			out.append({"pos": box_at(sim, n), "on": true, "color": t.color, "far": true})
		else:
			for i in int(t.count):
				if not sim.place.done[n][i]:
					var e := sim.find(sim.place.who[n][i])
					out.append({"pos": e.pos if e and e.alive else spot(sim.arena, n, i).pos, "on": true, "color": t.color, "far": true})
	out.append_array(Laws.spots(sim))
	return out
