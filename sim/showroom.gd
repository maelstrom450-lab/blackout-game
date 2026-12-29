class_name Showroom
extends RefCounted
## The Showroom: bodyguards for sale. A Display Model never moves while somebody is looking at it, and always when nobody is.
## Sit through three demonstrations, or the full package at the front desk, and the elevator takes you up to the Closer.

const PITCH: Array[String] = ["dummy", "night", "crowd"]
const MODELS: Array[String] = ["seat", "dark", "guest", "stage"]
const HOSTS: Array[String] = ["e", "f", "g"]
const PACKAGE := 3  # the fourth demonstration: all three in a row, in the lobby


static func def() -> Dictionary:
	return Errands.rules("showroom")


static func begin(sim: Simulation) -> void:
	Site.begin(sim)
	sim.place.merge({"demos": [_fresh(0), _fresh(1), _fresh(2), _fresh(0)], "cameras": [0, 0, 0], "statues": [], "paid": [false, false, false], "greeted": [], "absent": []}, true)
	# The three Demonstrators belong to their suites, so they are not among those who walk around.
	for n in sim.arena.spawns.size():
		if sim.arena.spawns[n].key in HOSTS:
			sim.place.absent.append(n)
	for g in sim.groups.filter(func(x: Dictionary) -> bool: return x.spawn in sim.place.absent):
		for id: int in g.ids:
			sim.actors.erase(sim.find(id))
			sim.by_id.erase(id)
		sim.groups.erase(g)
	_put_on_show(sim)


static func _fresh(mode: int) -> Dictionary:
	return {"on": false, "mode": mode, "who": 0, "ids": [], "start": 0, "empty": 0}


## Every model that has nobody to chase goes back to being furniture.
static func _put_on_show(sim: Simulation) -> void:
	for e in sim.actors:
		if e.team == 1 and e.alive and e.tier == "grunt" and e.mind == SimActor.Mind.WANDER and e.habit == "" and not e.has_gun():
			_still(e, "model")


static func _still(e: SimActor, habit: String) -> void:
	e.mind = SimActor.Mind.ERRAND
	e.habit = habit
	e.path.clear()
	e.target_id = 0
	e.attacking = false


# --- Who is looking ----------------------------------------------------------------------

static func area(sim: Simulation, n: int) -> Rect2:
	return Site.area(sim.arena, def().rooms[n])


## Seconds since this demonstration, or this part of the package, began.
static func _age(sim: Simulation, d: Dictionary) -> float:
	return (sim.tick - int(d.start)) * Simulation.DT


## Three times the jingle plays, and then the lights go out.
static func is_dark(sim: Simulation, d: Dictionary) -> bool:
	if not d.on or int(d.mode) != 1:
		return false
	var t := _age(sim, d)
	return t < float(def().round) * 3.0 and fmod(t, float(def().round)) >= float(def().round) - float(def().dark)


static func dark_at(sim: Simulation, at: Vector2) -> bool:
	for n: int in [1, PACKAGE]:
		if is_dark(sim, sim.place.demos[n]) and area(sim, n).has_point(at):
			return true
	return false


static func camera_faces(sim: Simulation, n: int) -> Vector2:
	return Vector2.DOWN.rotated(int(sim.place.cameras[n]) * PI / 2.0)


static func is_watched(sim: Simulation, e: SimActor) -> bool:
	if dark_at(sim, e.pos):
		return false
	for p in Errands.players(sim):
		if _in_view(sim, p.pos, p.facing, e.pos, float(def().sees), float(def().view)):
			return true
	for c: Dictionary in sim.arena.marks.camera:
		if _in_view(sim, c.pos, camera_faces(sim, c.index), e.pos, float(def().camera_sees), float(def().camera_view)):
			return true
	return false


static func _in_view(sim: Simulation, from: Vector2, way: Vector2, at: Vector2, far: float, wide: float) -> bool:
	return at.distance_to(from) <= far and (at == from or absf(rad_to_deg(way.angle_to(at - from))) <= wide) and sim.arena.sees(from, at)


# --- The models --------------------------------------------------------------------------------

static func think(sim: Simulation, e: SimActor) -> void:
	match e.habit:
		"model":
			_creep(sim, e)
		"display":
			_haunt(sim, e)
		"exhibit":
			e.path.clear()
		_:
			e.mind = SimActor.Mind.WANDER


static func _creep(sim: Simulation, e: SimActor) -> void:
	if is_watched(sim, e):
		e.path.clear()
		return
	var p := Site.nearest_player(sim, e.pos, float(def().creeps_from))
	if p and not sim.arena.sees(e.pos, p.pos) and not _in_demo(sim, e):
		p = null
	if p and e.pos.distance_to(p.pos) <= float(def().grabs):
		_come_alive(sim, e, p)
	elif (sim.tick + e.id) % 4 == 0:
		e.path = sim.arena.find_path(e.pos, p.pos if p else e.home) if p or e.pos.distance_to(e.home) > 0.8 else ([] as Array[Vector2])


static func _in_demo(sim: Simulation, e: SimActor) -> bool:
	return sim.place.demos.any(func(d: Dictionary) -> bool: return e.id in d.ids)


static func _come_alive(sim: Simulation, e: SimActor, p: SimActor) -> void:
	e.habit = ""
	Site.wake(sim, e, p)
	sim._emit("notice", {"actor": e.id, "name": e.display_name})


## Hit one, and it stops pretending.
static func struck(sim: Simulation, e: SimActor, by: SimActor) -> void:
	if e.habit == "model":
		_come_alive(sim, e, by)


# --- The demonstrations ---------------------------------------------------------------------------

static func _set_up(sim: Simulation, n: int) -> void:
	var d: Dictionary = sim.place.demos[n]
	for m: Dictionary in sim.arena.marks[MODELS[n]]:
		var e := Site.spawn(sim, "grunt", int(def().model_rank), m.pos)
		_still(e, "exhibit")
		d.ids.append(e.id)
	var at := _host_spot(sim, n)
	var mode := int(d.mode)
	var who := Site.spawn(sim, "elite", int(def().host_rank), at, "", "", sim.place.paid[mode])
	_still(who, "exhibit")
	d.who = who.id


static func _host_spot(sim: Simulation, n: int) -> Vector2:
	if n == PACKAGE:
		return sim.arena.marks.stage[4].pos + Vector2(0, 3)
	return sim.arena.spawns.filter(func(s: Dictionary) -> bool: return s.key == HOSTS[n])[0].pos


static func _start(sim: Simulation, n: int) -> void:
	var d: Dictionary = sim.place.demos[n]
	if d.ids.is_empty():
		_set_up(sim, n)
	d.on = true
	d.start = sim.tick
	d.empty = 0
	for e in Site.living(sim, d.ids):
		e.habit = "model"
	if int(d.mode) != 1:
		_send_host(sim, d)
	Site.say(sim, def().says[d.mode], sim.arena.marks.desk[0].pos if n == PACKAGE else sim.arena.marks[PITCH[n]][0].pos, "bell")


static func _send_host(sim: Simulation, d: Dictionary) -> void:
	var who := sim.find(d.who)
	if who and who.alive and who.habit == "exhibit":
		var p := Site.nearest_player(sim, who.pos, 60.0)
		if p:
			_come_alive(sim, who, p)


static func _clear(sim: Simulation, n: int) -> void:
	var d: Dictionary = sim.place.demos[n]
	for e in Site.living(sim, d.ids + [d.who]):
		Site.dismiss(sim, e)
	sim.place.demos[n] = _fresh(0 if n == PACKAGE else n)


static func _is_won(sim: Simulation, d: Dictionary) -> bool:
	var host_left := not Site.living(sim, [d.who]).is_empty()
	match int(d.mode):
		0:
			return not host_left and Site.living(sim, d.ids).is_empty()
		1:
			return not host_left and _age(sim, d) >= float(def().round) * 3.0
	return not host_left


static func _run(sim: Simulation, n: int) -> void:
	var d: Dictionary = sim.place.demos[n]
	if not d.on:
		if n != PACKAGE and d.ids.is_empty() and Site.needed(sim, n):
			_set_up(sim, n)
		return
	if not Errands.players(sim).any(func(p: SimActor) -> bool: return area(sim, n).grow(1.0).has_point(p.pos)):
		d.empty += 1
		if int(d.empty) > GameData.ticks(def().walks_out):
			Site.say(sim, "Nobody is watching, so the demonstration starts over", Vector2.INF, "bell")
			_clear(sim, n)
		return
	d.empty = 0
	if int(d.mode) == 1:
		var t := _age(sim, d)
		var into := roundi(fmod(t, float(def().round)) * 20.0)
		if t < float(def().round) * 3.0 and into == GameData.ticks(float(def().round) - float(def().dark) - 1.6):
			Site.say(sim, "A little tune plays. The lights are about to go out", area(sim, n).get_center(), "jingle", "La-la-la")
		elif t < float(def().round) * 3.0 and into == GameData.ticks(float(def().round) - float(def().dark)):
			Site.say(sim, "", area(sim, n).get_center(), "heavy")
		elif t >= float(def().round) * 3.0:
			_send_host(sim, d)
	if not _is_won(sim, d):
		return
	var mode := int(d.mode)
	if n != PACKAGE:
		_clear(sim, n)
		Site.finish(sim, n, Site.rules(sim.arena).lost[n])
		return
	_clear(sim, n)
	if mode < 2:
		sim.place.demos[n].mode = mode + 1
		_start(sim, n)
		return
	for job in Site.JOBS:
		Site.finish(sim, job, Site.rules(sim.arena).lost[job])


static func near(sim: Simulation, a: SimActor) -> Dictionary:
	var marks := sim.arena.marks
	for n in Site.JOBS:
		if sim.arena.near(marks[PITCH[n]], a.pos) and Site.needed(sim, n) and not sim.place.demos[n].on:
			return {"do": "demo", "n": n, "text": def().asks[n]}
	if sim.arena.near(marks.desk, a.pos) and not sim.place.demos[PACKAGE].on and range(Site.JOBS).any(func(n: int) -> bool: return Site.needed(sim, n)):
		return {"do": "demo", "n": PACKAGE, "text": "Book the full package: all three demonstrations, here, without a break"}
	var camera := sim.arena.near(marks.camera, a.pos)
	if camera:
		return {"do": "camera", "n": camera.index, "text": "Turn the camera. Models keep still for it, too"}
	if sim.arena.near(marks.override, a.pos):
		return {"do": "look", "text": "%s. %s" % [Site.status(sim, a), Site.rules(sim.arena).warning]}
	return {}


static func use(sim: Simulation, _a: SimActor, what: Dictionary) -> void:
	match what.do:
		"demo":
			_start(sim, what.n)
		"camera":
			sim.place.cameras[what.n] = (int(sim.place.cameras[what.n]) + 1) % 4
			Site.say(sim, "", sim.arena.marks.camera[what.n].pos, "tick")


static func fell(sim: Simulation, t: SimActor) -> void:
	for d: Dictionary in sim.place.demos:
		if t.id == int(d.who):
			sim.place.paid[d.mode] = true
	if t.tier == "boss":
		sim.place.paid = [false, false, false]
		for e in Site.living(sim, sim.place.statues):
			Site.dismiss(sim, e)
		sim.place.statues = []


# --- The Closer and his collection -------------------------------------------------------------------

static func _collection(sim: Simulation) -> void:
	if not sim.place.statues.is_empty() or Gates.guard(sim) == null:
		return
	for m: Dictionary in sim.arena.marks.plinth:
		var e := Site.spawn(sim, "regular", int(def().statue_rank), m.pos)
		e.pos = m.pos
		e.prev_pos = m.pos
		e.home = m.pos
		e.display_name = "Collector's Model"
		e.folk = Folk.place_of(sim.arena) + " weak"
		e.facing = (sim.arena._spot([21, 7]) - m.pos).normalized()
		_still(e, "display")
		sim.place.statues.append(e.id)


static func calm(sim: Simulation) -> void:
	for e in Site.living(sim, sim.place.get("statues", [])):
		e.pos = e.home
		e.prev_pos = e.home
		e.act = 0
		e.path.clear()


## Turn your back on one and it steps down. It strikes once, and goes back to its stand as if nothing happened.
static func _haunt(sim: Simulation, e: SimActor) -> void:
	var p := Site.fighter(sim)
	if e.act == 1 or p == null:
		if e.pos.distance_to(e.home) < 0.6:
			if e.act == 1:
				e.act = 0
				e.cooldowns.poised = GameData.ticks(def().statue_waits)
			e.path.clear()
		elif (sim.tick + e.id) % 4 == 0:
			e.path = sim.arena.find_path(e.pos, e.home)
		return
	if e.cooldowns.has("poised") or is_watched(sim, e):
		e.path.clear()
		return
	if e.pos.distance_to(p.pos) <= float(def().grabs):
		e.act = 1
		Fighters._blow(sim, e, p, float(def().statue_hits))
		return
	if (sim.tick + e.id) % 4 == 0:
		e.path = sim.arena.find_path(e.pos, p.pos)


# --- Every tick -----------------------------------------------------------------------------------------

static func step(sim: Simulation) -> void:
	Site.step(sim)
	for p in Errands.players(sim):
		if not p.id in sim.place.greeted:
			sim.place.greeted.append(p.id)
			Site.say(sim, "Welcome back, %s. Your client rating is %d of 3" % [p.display_name, Site.count(sim, p)], sim.arena.spawn, "bell")
	if sim.tick % 10 == 0:
		_put_on_show(sim)
		_collection(sim)
	for n in PACKAGE + 1:
		_run(sim, n)


static func notes(sim: Simulation, p: SimActor) -> Array[String]:
	var out := Site.notes(sim, p)
	if sim.place.home.has(p.id):
		return out
	var line := 1
	for n in Site.JOBS:
		if Site.has(sim, p, n) or line >= out.size():
			continue
		if sim.place.demos[n].on:
			out[line] = "%s: %s" % [out[line].get_slice(":", 0), _now(sim, sim.place.demos[n])]
		line += 1
	var package: Dictionary = sim.place.demos[PACKAGE]
	if package.on:
		out.append("The full package, part %d of 3: %s" % [int(package.mode) + 1, _now(sim, package)])
	elif Site.count(sim, p) == 0 and not sim.place.demos.any(func(d: Dictionary) -> bool: return d.on):
		out.append("Or book all three in a row at the lobby desk. Much harder")
	out.append(Site.rules(sim.arena).rule)
	return out


## What to do right now in a demonstration that is running.
static func _now(sim: Simulation, d: Dictionary) -> String:
	match int(d.mode):
		0:
			var all: Array = d.ids + [d.who]
			return "beat the bodyguards and the Demonstrator, %d of %d" % [all.size() - Site.living(sim, all).size(), all.size()]
		1:
			var t := _age(sim, d)
			if t >= float(def().round) * 3.0:
				return "beat the Demonstrator"
			return "%s, %d of 3" % ["lights out, keep moving" if is_dark(sim, d) else "get ready for the blackout", int(t / float(def().round)) + 1]
	return "beat the Demonstrator. It moves even while you watch"


## Where each demonstration starts. While one runs, whoever is left to beat. In the crowd you have to find them yourself.
static func spots(sim: Simulation) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for n in PACKAGE + 1:
		var d: Dictionary = sim.place.demos[n]
		var color := "e0c22e" if n == PACKAGE else "ff7ad0"
		if d.on:
			var left: Array = d.ids + [d.who] if int(d.mode) == 0 else [d.who] if int(d.mode) == 1 and _age(sim, d) >= float(def().round) * 3.0 else []
			for e in Site.living(sim, left):
				out.append({"pos": e.pos, "on": true, "color": color, "far": true})
		elif n < PACKAGE and Site.needed(sim, n):
			out.append({"pos": sim.arena.marks[PITCH[n]][0].pos, "on": true, "color": color, "far": true})
		elif n == PACKAGE and range(Site.JOBS).any(func(i: int) -> bool: return Site.needed(sim, i)):
			out.append({"pos": sim.arena.marks.desk[0].pos, "on": true, "color": color})
	return out
