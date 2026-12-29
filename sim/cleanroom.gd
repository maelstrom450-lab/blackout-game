class_name Cleanroom
extends RefCounted
## Cleanroom Nine: machines that can't leave a stain alone. Spill something and they drop what they are doing to scrub it.
## Foul all three lines, and the core has to come out and clean by itself.

const OFFICERS: Array[String] = ["f", "i", "l"]


static func def() -> Dictionary:
	return Errands.rules("cleanroom")


static func begin(sim: Simulation) -> void:
	Site.begin(sim)
	sim.place.merge({"spills": [], "valves": [0, 0, 0], "tanks": [false, false, false], "pipe": 0, "pulled": 0, "fan": 0, "fan_ready": 0,
		"officers": [false, false, false], "trail": [], "next_trail": 0, "hauler_back": 0, "first_at": -1}, true)


static func is_drone(e: SimActor) -> bool:
	return e.team == 1 and e.tier in ["grunt", "regular"] and e.look != "hauler"


# --- Spills ------------------------------------------------------------------------------

static func spill(sim: Simulation, at: Vector2, kind: String, seconds: float, calls: float) -> void:
	sim.place.spills.append({"pos": at, "kind": kind, "left": seconds})
	for e in sim.actors:
		if is_drone(e) and e.alive and e.pos.distance_to(at) <= calls:
			_go_scrub(sim, e, at)


## They break off a chase for it, unless they already have someone right in front of them.
static func _go_scrub(sim: Simulation, e: SimActor, at: Vector2) -> void:
	if e.mind == SimActor.Mind.ERRAND or e.stun_ticks > 0 or e.cooldowns.has("busy") or Site.in_room(sim, e.pos):
		return
	var t := sim.find(e.target_id)
	if e.mind == SimActor.Mind.CHASE and t and t.pos.distance_to(e.pos) < float(def().holds_on):
		return
	sim._stop_acting(e)
	e.mind = SimActor.Mind.ERRAND
	e.path = sim.arena.find_path(e.pos, at)


static func _nearest_spill(sim: Simulation, at: Vector2, reach: float) -> Dictionary:
	var best := {}
	for s: Dictionary in sim.place.spills:
		if s.pos.distance_to(at) <= reach:
			reach = s.pos.distance_to(at)
			best = s
	return best


static func think(sim: Simulation, e: SimActor) -> void:
	if e.id in sim.place.trail and _follow_steps(sim, e):
		return
	if (sim.tick + e.id) % 5 != 0:
		return
	var s := _nearest_spill(sim, e.pos, 45.0)
	if s.is_empty():
		e.mind = SimActor.Mind.WANDER
		e.path = sim.arena.find_path(e.pos, e.home)
	elif e.pos.distance_to(s.pos) > 1.7:
		e.path = sim.arena.find_path(e.pos, s.pos)
	else:
		e.path.clear()
		s.left -= float(def().scrubs) * 0.25


## Hit it, and it remembers that you are the bigger mess.
static func struck(e: SimActor, by: SimActor) -> void:
	e.mind = SimActor.Mind.CHASE
	e.target_id = by.id
	e.lost_ticks = 0
	e.path.clear()
	e.cooldowns.busy = GameData.ticks(def().busy)


static func fell(sim: Simulation, t: SimActor) -> void:
	for i in Site.JOBS:
		if t.tier == "elite" and sim.arena.spawns.any(func(s: Dictionary) -> bool: return s.key == OFFICERS[i] and s.pos.distance_to(t.home) < 3.0):
			sim.place.officers[i] = true
	if t.tier != "boss":
		spill(sim, t.pos, "oil", def().small, 0.0)
	if t.look == "hauler":
		sim.place.hauler_back = sim.tick + GameData.ticks(def().hauler_back)


# --- What you can do --------------------------------------------------------------------------

static func near(sim: Simulation, a: SimActor) -> Dictionary:
	var marks := sim.arena.marks
	var v := sim.arena.near(marks.valve, a.pos)
	if v and int(sim.place.valves[v.index]) <= sim.tick:
		return {"do": "valve", "n": v.index, "text": "Burst the coolant valve. Every drone nearby will go and scrub it"}
	var tank := sim.arena.near(marks.acid, a.pos)
	if tank and Site.needed(sim, 0) and not sim.place.tanks[tank.index]:
		return {"do": "tank", "n": tank.index, "text": "Drain the acid tank"}
	if sim.arena.near(marks.intake, a.pos) and Site.needed(sim, 2) and int(sim.place.fan_ready) <= sim.tick:
		return {"do": "fan", "text": "Switch on the air intake. It pulls in whatever is close"}
	if sim.arena.near(marks.pipe, a.pos) and Site.needed(sim, 1):
		return {"do": "look", "text": "The main pipe. Stand here until the Hauler charges you, then step aside so it hits the pipe"}
	if sim.arena.near(marks.override, a.pos):
		return {"do": "look", "text": "%s. %s" % [Site.status(sim, a), Site.rules(sim.arena).warning]}
	return {}


static func use(sim: Simulation, _a: SimActor, what: Dictionary) -> void:
	var marks := sim.arena.marks
	match what.do:
		"valve":
			sim.place.valves[what.n] = sim.tick + GameData.ticks(def().valve_again)
			Site.say(sim, "Coolant bursts out, and every drone that heard it goes to clean it up", marks.spill[what.n].pos, "slam", "Spill!")
			spill(sim, marks.spill[what.n].pos, "coolant", def().coolant, def().valve_calls)
		"tank":
			sim.place.tanks[what.n] = true
			Site.say(sim, "Acid runs across the floor. Don't stand in it", marks.pool[what.n].pos, "slam", "Acid!")
			spill(sim, marks.pool[what.n].pos, "acid", def().acid, def().acid_calls)
		"fan":
			sim.place.fan = sim.tick + GameData.ticks(def().fan)
			sim.place.fan_ready = sim.tick + GameData.ticks(def().fan_again)
			Site.say(sim, "The intake roars up", marks.intake[0].pos, "heavy")


## A Hauler at full speed breaks what nobody else can.
static func smashed(sim: Simulation, e: SimActor) -> bool:
	var pipe: Vector2 = sim.arena.marks.pipe[0].pos
	if e.pos.distance_to(pipe) > float(def().pipe_reach) or not Site.needed(sim, 1) or sim.place.pipe >= int(def().pipe_hits):
		return false
	sim.place.pipe += 1
	Site.say(sim, "The Hauler goes straight into the main pipe. It is %s" % ("open" if sim.place.pipe >= int(def().pipe_hits) else "bent. Once more"), pipe, "slam", "Crack!" if sim.place.pipe < int(def().pipe_hits) else "Burst!")
	spill(sim, pipe + Vector2(-3, 0), "coolant", def().coolant, 14.0)
	return true


# --- Every tick -----------------------------------------------------------------------------

static func step(sim: Simulation) -> void:
	Site.step(sim)
	for i in range(sim.place.spills.size() - 1, -1, -1):
		var s: Dictionary = sim.place.spills[i]
		s.left -= Simulation.DT
		if s.left <= 0.0:
			sim.place.spills.remove_at(i)
		elif s.kind == "acid":
			_burn(sim, s.pos)
	if sim.tick % 10 == 0:
		for e in sim.actors:
			if is_drone(e) and e.alive and e.mind in [SimActor.Mind.WANDER, SimActor.Mind.CHASE]:
				var s := _nearest_spill(sim, e.pos, def().sees_spill)
				if s and sim.arena.sees(e.pos, s.pos):
					_go_scrub(sim, e, s.pos)
	_haulers(sim)
	_trail(sim)
	if sim.place.fan > sim.tick:
		_pull(sim)
	_check(sim)


## Acid eats at anyone who is not a machine, but it never finishes them.
static func _burn(sim: Simulation, at: Vector2) -> void:
	for a in sim.actors:
		if a.alive and a.owner_id == 0 and not is_drone(a) and a.look != "hauler" and a.pos.distance_to(at) < 2.3 and a.hp > 1.0:
			a.hp = maxf(1.0, a.hp - a.health_max * float(def().acid_burns) * Simulation.DT)
			if a.is_player and sim.tick % 30 == 0:
				Site.say(sim, "", a.pos, "", "Acid")


static func _haulers(sim: Simulation) -> void:
	if sim.tick % 20 != 0 or not Site.needed(sim, 1) or sim.place.pipe >= int(def().pipe_hits) or sim.place.hauler_back > sim.tick:
		return
	if sim.place.hauler_back > 0 and not sim.actors.any(func(e: SimActor) -> bool: return e.alive and e.look == "hauler"):
		for s in sim.arena.spawns:
			if s.key == "h":
				Site.spawn(sim, s.tier, int(s.rank), s.pos, "hauler", "Hauler")


## In the dead server hall your footprints are the only dirt there is, so that is where they come from the hatches to clean.
static func _trail(sim: Simulation) -> void:
	sim.place.trail = sim.place.trail.filter(func(id: int) -> bool: return sim.find(id) != null and sim.find(id).alive)
	if sim.tick < int(sim.place.next_trail) or not Site.needed(sim, 2) or sim.place.pulled >= int(def().pulls) or sim.place.trail.size() >= int(def().trail_most):
		return
	if not Errands.players(sim).any(func(p: SimActor) -> bool: return in_hall(sim, p.pos)):
		return
	var vents: Array = sim.arena.marks.vent
	var e := Site.spawn(sim, "grunt", int(sim.arena.data.ranks[0]), vents[sim.rng.randi_range(0, vents.size() - 1)].pos)
	e.mind = SimActor.Mind.ERRAND
	sim.place.trail.append(e.id)
	sim.place.next_trail = sim.tick + GameData.ticks(def().trail_every)


static func in_hall(sim: Simulation, at: Vector2) -> bool:
	return Site.area(sim.arena, Site.rules(sim.arena).hall).has_point(at)


## Right behind you, step for step. Let one catch up and it starts on you.
static func _follow_steps(sim: Simulation, e: SimActor) -> bool:
	var p := Site.nearest_player(sim, e.pos, 30.0)
	if p == null or not in_hall(sim, p.pos):
		return false
	if e.pos.distance_to(p.pos) < 1.5:
		if not e.cooldowns.has("patient"):
			Site.wake(sim, e, p)
			e.cooldowns.busy = GameData.ticks(4.0)
		return true
	if (sim.tick + e.id) % 6 == 0:
		e.path = sim.arena.find_path(e.pos, p.pos)
	e.cooldowns.patient = GameData.ticks(1.2)
	return true


static func _pull(sim: Simulation) -> void:
	var at: Vector2 = sim.arena.marks.intake[0].pos
	for e in sim.actors:
		if not is_drone(e) or not e.alive or e.pos.distance_to(at) > float(def().fan_reach) or not sim.arena.sees(e.pos, at):
			continue
		e.stun_ticks = maxi(e.stun_ticks, 3)
		e.pos = e.pos.move_toward(at, 9.0 * Simulation.DT)
		if e.pos.distance_to(at) < 0.9:
			Site.dismiss(sim, e)
			if Site.needed(sim, 2):
				sim.place.pulled += 1
			Site.say(sim, "The intake swallows a %s: %d of %d" % [e.display_name, mini(sim.place.pulled, int(def().pulls)), int(def().pulls)], at, "heavy", "Clunk")


static func _check(sim: Simulation) -> void:
	var worked: Array[bool] = [not false in sim.place.tanks, sim.place.pipe >= int(def().pipe_hits), sim.place.pulled >= int(def().pulls)]
	for n in Site.JOBS:
		if not (worked[n] and sim.place.officers[n] and Site.needed(sim, n)):
			continue
		_lost(sim, n)
		var left := range(Site.JOBS).filter(func(i: int) -> bool: return Site.needed(sim, i))
		if left.size() == 1 and sim.place.first_at >= 0 and sim.tick - int(sim.place.first_at) <= GameData.ticks(def().spreads_in):
			Site.say(sim, "It spreads faster than they can clean. The last line is lost too, and the whole plant is coming for you", Vector2.INF, "alarm")
			_lost(sim, left[0])
			for e in sim.actors:
				var p := Site.nearest_player(sim, e.pos, 60.0)
				if e.team == 1 and e.alive and e.tier != "boss" and p and e.mind != SimActor.Mind.CHASE:
					Site.wake(sim, e, p)
					e.cooldowns.busy = GameData.ticks(15.0)
		sim.place.first_at = sim.tick


static func _lost(sim: Simulation, n: int) -> void:
	Site.finish(sim, n, Site.rules(sim.arena).lost[n])
	sim.place.officers[n] = false
	match n:
		0:
			sim.place.tanks = [false, false, false]
		1:
			sim.place.pipe = 0
			sim.place.hauler_back = 0
		2:
			sim.place.pulled = 0


# --- For the screen ------------------------------------------------------------------------------

static func notes(sim: Simulation, p: SimActor) -> Array[String]:
	var out := Site.notes(sim, p)
	if sim.place.home.has(p.id):
		return out
	var tanks: int = sim.place.tanks.count(true)
	var left: Array[String] = [
		"" if tanks == 3 else "drain the acid tanks, %d of 3" % tanks,
		"" if sim.place.pipe >= int(def().pipe_hits) else "get the Hauler to hit the pipe, %d of %d" % [sim.place.pipe, int(def().pipe_hits)],
		"" if sim.place.pulled >= int(def().pulls) else "pull drones into the air intake, %d of %d" % [sim.place.pulled, int(def().pulls)]]
	var line := 1
	for n in Site.JOBS:
		if Site.has(sim, p, n) or line >= out.size():
			continue
		var parts: Array[String] = []
		if not sim.place.officers[n]:
			parts.append("beat the officer")
		if left[n]:
			parts.append(left[n])
		out[line] = "%s: %s" % [out[line].get_slice(":", 0), ", ".join(parts)]
		line += 1
	var hurry := GameData.ticks(def().spreads_in) - (sim.tick - int(sim.place.first_at))
	if sim.place.first_at >= 0 and hurry > 0 and range(Site.JOBS).filter(func(n: int) -> bool: return Site.needed(sim, n)).size() == 2:
		out.append("Finish a second line within %d s, and the third goes with it" % ceili(hurry * Simulation.DT))
	out.append(Site.rules(sim.arena).rule)
	return out


## What the map marks: {pos, on}. Things you have dealt with are left out.
static func spots(sim: Simulation) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for v: Dictionary in sim.arena.marks.valve:
		out.append({"pos": v.pos, "on": int(sim.place.valves[v.index]) <= sim.tick, "color": "4fd0ff"})
	var colors: Array[String] = ["a6e03c", "ff8a3c", "e0e8f0"]
	if Site.needed(sim, 0):
		for t: Dictionary in sim.arena.marks.acid:
			if not sim.place.tanks[t.index]:
				out.append({"pos": t.pos, "on": true, "color": colors[0], "far": true})
	if Site.needed(sim, 1) and sim.place.pipe < int(def().pipe_hits):
		out.append({"pos": sim.arena.marks.pipe[0].pos, "on": true, "color": colors[1], "far": true})
	if Site.needed(sim, 2) and sim.place.pulled < int(def().pulls):
		out.append({"pos": sim.arena.marks.intake[0].pos, "on": true, "color": colors[2], "far": true})
	for n in Site.JOBS:
		var e := officer(sim, n)
		if e and Site.needed(sim, n) and not sim.place.officers[n]:
			out.append({"pos": e.pos, "on": true, "color": colors[n], "far": true})
	return out


## The Hazard Officer who belongs to a line.
static func officer(sim: Simulation, n: int) -> SimActor:
	for s: Dictionary in sim.arena.spawns:
		if s.key == OFFICERS[n]:
			for e in sim.actors:
				if e.alive and e.tier == "elite" and e.home.distance_to(s.pos) < 3.0:
					return e
	return null
