class_name Academy
extends RefCounted
## The Academy: an old police training base, now run by the Washouts, who never graduated. Enroll at the desk, pass any
## three of the four courses in any order, and the podium lets you graduate into the basement. Everyone who is there
## passes together, and a pass stays yours until you beat the best of the class.

const COURSES := 4
const CLUES_NEEDED := 2  # every pair of suspects differs in two of the three
const NAMES := ["Mock Street", "Riot Hall", "Crime Scene", "Pursuit"]


static func rules() -> Dictionary:
	return GameData.errands.academy


static func begin(sim: Simulation) -> void:
	var there := Gates.guard(sim) != null
	sim.place.merge({"tasks": {}, "fakes": {}, "soaked": 0, "cannon": 0, "radio_next": 0, "radio": [], "fights": {}, "cages": sim.arena.marks.cage.map(func(_m: Dictionary) -> bool: return true),
		"hounds": {}, "chargers": sim.arena.marks.charger.map(func(_m: Dictionary) -> bool: return there), "sip": 0, "case": {}, "runner": 0, "run": {}, "since": sim.tick, "graduated": false}, true)
	# Which of them are people is drawn anew each time, so nobody learns it by heart.
	var stands: Array = (sim.arena.marks.fake + sim.arena.marks.dummy).map(func(m: Dictionary) -> Vector2: return m.pos)
	for i in range(stands.size() - 1, 0, -1):
		var j := sim.rng.randi_range(0, i)
		var kept: Vector2 = stands[i]
		stands[i] = stands[j]
		stands[j] = kept
	sim.place.merge({"plywood": stands.slice(sim.arena.marks.fake.size())}, true)
	for m: Dictionary in sim.arena.marks.fake:
		if int(sim.cleared.get(m.key, 0)) <= sim.tick:
			var e := Site.spawn(sim, "grunt", int(rules().fake_rank), stands[m.index], "target dummy", "Target dummy")
			e.mind = SimActor.Mind.ERRAND
			e.facing = Vector2.DOWN
			sim.place.fakes[e.id] = m.index
	_open_case(sim)
	_bring_runner(sim)


## Someone who still needs a course finds it ready, even if the others are done with it.
static func arrive(sim: Simulation, a: SimActor) -> void:
	if not has(a, 2) and sim.place.case.closed:
		_open_case(sim)
	if not has(a, 3) and sim.place.run.caught:
		_bring_runner(sim)


# --- The courses ------------------------------------------------------------------------

static func key(n: int) -> String:
	return "academy course %d" % n


static func has(p: SimActor, n: int) -> bool:
	return p.opened.has(key(n))


static func count(p: SimActor) -> int:
	return range(COURSES).filter(func(n: int) -> bool: return has(p, n)).size()


static func needed(sim: Simulation, n: int) -> bool:
	return Errands.players(sim).any(func(p: SimActor) -> bool: return not has(p, n))


static func passed(sim: Simulation, n: int, text: String) -> void:
	for p in Errands.players(sim):
		if not has(p, n):
			p.opened[key(n)] = true
			var done := count(p)
			sim._emit("quest", {"actor": p.id, "text": "%s passed. %s" % [NAMES[n], text], "detail": "%d of 4 passed. The podium in the Atrium will let you graduate" % done if done >= int(rules().needed) else "%d of %d courses you need" % [done, rules().needed]})
	Site.say(sim, "", Vector2.INF, "bell")


static func enrolled(sim: Simulation) -> bool:
	return Gates.is_open(sim.arena, "1")


static func ground(sim: Simulation, which: String) -> Rect2:
	return Site.area(sim.arena, rules()[which])


## Those who belong in a part of the place and are still standing.
static func belong(sim: Simulation, which: String) -> Array[SimActor]:
	var here := ground(sim, which)
	return sim.actors.filter(func(e: SimActor) -> bool: return e.team == 1 and e.alive and here.has_point(e.home))


# --- Course 1, Mock Street: some of the target dummies are not dummies ----------------------

static func _reveal(sim: Simulation, e: SimActor, p: SimActor) -> void:
	e.look = ""
	e.display_name = str(Folk.def(e.folk).name)
	Site.say(sim, "", e.pos, "hurt", "Not a dummy!")
	Site.wake(sim, e, p)


# --- Course 2, the Riot Hall: a line of shields, and a water cannon above it ------------------

## Side by side they take less. Soaked, they can't keep the line.
static func shielded(sim: Simulation, t: SimActor) -> float:
	if t.team != 1 or sim.tick < int(sim.place.soaked) or not ground(sim, "hall").has_point(t.home):
		return 1.0
	for o in sim.actors:
		if o != t and o.alive and o.team == 1 and o.pos.distance_to(t.pos) <= float(rules().line_reach) and ground(sim, "hall").has_point(o.home):
			return float(rules().line)
	return 1.0


static func _cannon(sim: Simulation, a: SimActor) -> void:
	if sim.tick < int(sim.place.cannon):
		sim._reject(a, "The tank is filling up, %d s" % ceili((sim.place.cannon - sim.tick) * Simulation.DT))
		return
	sim.place.cannon = sim.tick + GameData.ticks(rules().cannon_again)
	sim.place.soaked = sim.tick + GameData.ticks(rules().soaked)
	for e in sim.actors:
		if e.team == 1 and e.alive and ground(sim, "hall").has_point(e.pos):
			sim._stun(e, float(rules().cannon_stun))
	sim._emit("cannon", {"actor": a.id})
	Site.say(sim, "The water cannon sweeps the Riot Hall. For %d seconds nobody down there can hold the line" % rules().soaked, Vector2.INF, "slam")


# --- Course 3, the Crime Scene: three clues, three lieutenants ----------------------------------

## Any two clues are enough: every pair of suspects differs in two of the three.
static func _open_case(sim: Simulation) -> void:
	for e in Site.living(sim, sim.place.case.get("ids", [])):
		if e.habit == "suspect":
			Site.dismiss(sim, e)
	var sheets := [[true, true, false], [true, false, true], [false, true, true]]
	for i in 2:
		var j := sim.rng.randi_range(i, 2)
		var kept: Array = sheets[i]
		sheets[i] = sheets[j]
		sheets[j] = kept
	var flip: Array = [sim.rng.randf() < 0.5, sim.rng.randf() < 0.5, sim.rng.randf() < 0.5]
	for s: Array in sheets:
		for k in 3:
			s[k] = s[k] != flip[k]
	var ids := []
	for m: Dictionary in sim.arena.marks.lieut:
		var e := Site.spawn(sim, "elite", int(rules().lieutenant_rank), m.pos, "lieutenant", rules().lieutenants[m.index])
		e.mind = SimActor.Mind.ERRAND
		e.habit = "suspect"
		ids.append(e.id)
	sim.place.case = {"ids": ids, "sheets": sheets, "culprit": sim.rng.randi_range(0, 2), "found": {}, "closed": false}


static func clue_text(sim: Simulation, n: int) -> String:
	var c: Dictionary = sim.place.case
	return rules().clues[n][0 if c.sheets[c.culprit][n] else 1]


## What a good look at a lieutenant tells you.
static func clue(sim: Simulation, t: SimActor) -> String:
	var i: int = sim.place.case.get("ids", []).find(t.id)
	if i < 0:
		return ""
	var seen := range(3).map(func(k: int) -> String: return rules().traits[k][0 if sim.place.case.sheets[i][k] else 1])
	return ", ".join(seen)


static func _accuse(sim: Simulation, a: SimActor, i: int) -> void:
	var c: Dictionary = sim.place.case
	var e := sim.find(c.ids[i])
	e.habit = ""
	Site.wake(sim, e, a)
	if i == c.culprit:
		sim._emit("info", {"actor": a.id, "text": "%s goes pale and reaches for a baton. You have the right one, and nobody comes to help" % e.display_name})
	else:
		for k in 2:
			Site.wake(sim, Site.spawn(sim, "grunt", int(rules().lieutenant_rank), e.pos + Vector2(1.5, 0).rotated(PI * k)), a)
		sim._emit("info", {"actor": a.id, "text": "%s laughs in your face and calls two friends. That was the wrong one" % e.display_name})
	Site.say(sim, "", e.pos, "alarm", "Caught!" if i == c.culprit else "Wrong!")


# --- Course 4, the Pursuit -----------------------------------------------------------------------

static func _bring_runner(sim: Simulation) -> void:
	var old := sim.find(sim.place.runner)
	if old and old.alive:
		Site.dismiss(sim, old)
	var e := Site.spawn(sim, "regular", int(rules().runner_rank), sim.arena.marks.thief[0].pos, "runner", "The Runner")
	e.mind = SimActor.Mind.ERRAND
	e.habit = "runner"
	e.speed = float(rules().run)
	sim.place.runner = e.id
	sim.place.run = {"at": 1, "way": 1, "on": false, "turned": 0, "caught": false}


## Around and around the loop, faster than you. Whoever stands in the way makes them turn back, and every turn costs them breath.
static func _run(sim: Simulation, e: SimActor) -> void:
	var run: Dictionary = sim.place.run
	if run.caught:
		e.path.clear()
		return
	var close := Site.nearest_player(sim, e.pos, float(rules().touch))
	if close and enrolled(sim) and sim.arena.sees(e.pos, close.pos):
		run.caught = true
		e.habit = "gave up"
		e.path.clear()
		Site.say(sim, "", e.pos, "", "I give up!")
		passed(sim, 3, "The Runner gives up")
		return
	var loop: Array = sim.arena.routes[0]
	var watcher := Site.nearest_player(sim, e.pos, float(rules().sees))
	var seen := watcher != null and enrolled(sim) and sim.arena.sees(e.pos, watcher.pos)
	if not run.on:
		run.on = seen
		if seen:
			Site.say(sim, "The Runner is off. Cut them off, and they turn around and lose speed", e.pos, "", "Catch me!")
		return
	if Site.nearest_player(sim, e.pos, 40.0) == null and e.path.is_empty():
		run.on = false
		return
	if e.pos.distance_to(loop[run.at]) < 1.0:
		run.at = posmod(run.at + run.way, loop.size())
		e.path.clear()
	if e.path.is_empty():
		e.path = sim.arena.find_path(e.pos, loop[run.at])
	if seen and sim.tick >= run.turned and e.path:
		var ahead := e.path[mini(2, e.path.size() - 1)] - e.pos
		if ahead.normalized().dot((watcher.pos - e.pos).normalized()) > 0.5:
			run.way = -run.way
			run.at = posmod(run.at + run.way, loop.size())
			run.turned = sim.tick + GameData.ticks(1.0)
			e.speed = maxf(float(rules().slowest), e.speed * float(rules().tires))
			e.path = sim.arena.find_path(e.pos, loop[run.at])
			Site.say(sim, "", e.pos, "", "Whoa!")


# --- The radio, the hounds and the chargers -----------------------------------------------------------

static func radio_on(sim: Simulation) -> bool:
	return int(sim.cleared.get("academy radio", 0)) <= sim.tick


## A long fight gets on the air, and one or two more join it.
static func _radio(sim: Simulation) -> void:
	for p in Errands.players(sim):
		sim.place.fights[p.id] = int(sim.place.fights.get(p.id, 0)) + 1 if p.combat_ticks > 0 else 0
		if not radio_on(sim) or sim.tick < int(sim.place.radio_next) or sim.place.fights[p.id] < int(rules().radio_after):
			continue
		sim.place.radio = Site.living(sim, sim.place.radio).map(func(e: SimActor) -> int: return e.id)
		if sim.place.radio.size() >= int(rules().radio_most):
			continue
		for s in sim.arena.spawns:
			var gap := p.pos.distance_to(s.pos)
			if s.tier == "boss" or gap < 9.0 or gap > 26.0 or not Stairs.reaches(sim.arena, s.pos, p.pos):
				continue
			for k in 1 if Errands.players(sim).size() < 3 else 2:
				var e := Site.spawn(sim, "grunt", int(rules().radio_rank), s.pos + Vector2(k * 1.5, 0))
				Site.wake(sim, e, p)
				sim.place.radio.append(e.id)
			sim.place.radio_next = sim.tick + GameData.ticks(rules().radio_every)
			Site.say(sim, "The radio crackles: \"Trouble. Send someone.\" It will keep doing that until you smash it, upstairs", p.pos, "alarm")
			break


static func _hounds(sim: Simulation) -> void:
	for id: int in sim.place.hounds.keys():
		var h := sim.find(id)
		if h == null or not h.alive:
			sim.place.hounds.erase(id)
			if h:
				sim.by_id.erase(id)
				sim.actors.erase(h)


## They go for the closest Washout. With nobody left to bite, they remember who opened the cage.
static func _hunt(sim: Simulation, h: SimActor) -> void:
	var foe := sim.find(h.target_id)
	if foe == null or not foe.alive or foe.team == h.team or sim.tick % 40 == 0:
		foe = null
		for e in sim.actors:
			if e.team == 1 and e.alive and not Fighters.NOT_NOW.has(e.habit) and e.mind != SimActor.Mind.ERRAND and e.pos.distance_to(h.pos) <= float(rules().hound_reach) \
					and (foe == null or e.pos.distance_squared_to(h.pos) < foe.pos.distance_squared_to(h.pos)) and Stairs.reaches(sim.arena, h.pos, e.pos):
				foe = e
	if foe:
		sim.place.hounds[h.id] = sim.tick
		h.target_id = foe.id
		h.attacking = true
		if h.pos.distance_to(foe.pos) <= h.reach() * 0.85:
			h.path.clear()
		elif sim.tick % 5 == 0 or h.path.is_empty():
			h.path = sim.arena.find_path(h.pos, foe.pos)
		return
	h.attacking = false
	h.path.clear()
	if sim.tick - int(sim.place.hounds[h.id]) > GameData.ticks(rules().hound_waits):
		var p := Site.nearest_player(sim, h.pos, 30.0)
		if p:
			h.team = 1
			sim.place.hounds.erase(h.id)
			Site.wake(sim, h, p)
			Site.say(sim, "Nobody left to bite but you. The hound turns around", h.pos, "alarm", "Grrr")


static func _boss(sim: Simulation) -> void:
	var boss := Gates.guard(sim)
	if boss and sim.place.graduated:
		sim.place.graduated = false
		sim.place.chargers.fill(true)
	if boss == null or boss.mind != SimActor.Mind.CHASE:
		return
	sim.place.sip += 1
	if sim.place.sip < GameData.ticks(rules().sip_every):
		return
	sim.place.sip = 0
	var on: int = sim.place.chargers.count(true)
	if on and boss.hp < boss.health_max:
		boss.hp = minf(boss.health_max, boss.hp + boss.health_max * float(rules().sip) * on)
		sim._emit("sip", {"actor": boss.id, "from": []})
		Site.say(sim, "%d chargers heal %s. Shut them off" % [on, boss.display_name] if on > 1 else "One charger still heals %s. Shut it off" % boss.display_name, boss.pos, "", "Charged!")


# --- Every tick ---------------------------------------------------------------------------------------

static func step(sim: Simulation) -> void:
	Timed.step(sim, _finish)
	_hounds(sim)
	_boss(sim)
	if sim.tick % 20 == 0:
		_radio(sim)
		# Whoever stands in the hall when the last of the line has fallen has passed.
		if sim.tick > int(sim.place.since) + 40 and belong(sim, "hall").is_empty():
			var here := ground(sim, "hall")
			if Errands.players(sim).any(func(p: SimActor) -> bool: return here.has_point(p.pos) and not has(p, 1)):
				passed(sim, 1, "The line is broken")


static func think(sim: Simulation, e: SimActor) -> void:
	if e.id == sim.place.runner:
		_run(sim, e)
	elif sim.place.hounds.has(e.id):
		_hunt(sim, e)
	elif sim.place.fakes.has(e.id) and e.look != "" and sim.tick % 4 == 0:
		var p := Site.nearest_player(sim, e.pos, float(rules().fake_wakes))
		if p and sim.arena.sees(e.pos, p.pos):
			_reveal(sim, e, p)


static func struck(sim: Simulation, t: SimActor, by: SimActor) -> void:
	if sim.place.fakes.has(t.id):
		_reveal(sim, t, by)


static func fell(sim: Simulation, t: SimActor) -> void:
	if sim.place.fakes.has(t.id):
		sim.cleared[sim.arena.marks.fake[sim.place.fakes[t.id]].key] = sim.tick + GameData.ticks(rules().fake_back)
		sim.place.fakes.erase(t.id)
	var c: Dictionary = sim.place.case
	var i: int = c.ids.find(t.id)
	if i >= 0 and i == c.culprit:
		c.closed = true
		passed(sim, 2, "The missing stamp was in %s's pocket" % t.display_name)
	elif i >= 0:
		sim._emit("info", {"text": "No stamp in %s's pocket. It was one of the others" % t.display_name})
	if t.tier == "boss":
		sim.place.chargers.fill(false)
		for p in Errands.players(sim):
			for n in COURSES:
				p.opened.erase(key(n))
		sim._emit("info", {"text": "Class dismissed. The prototype is on the table behind the beds"})


# --- What you can do -----------------------------------------------------------------------------------

static func has_tag(a: SimActor) -> bool:
	return (a.worn.values() + a.pack + a.storage).any(func(i: Item) -> bool: return i.family == "deadman_tag")


## Whoever has the quest can finish it here, even with a tag from an earlier visit in the bank.
static func needs_tag(sim: Simulation, a: SimActor) -> bool:
	return not has_tag(a) or Quests.wants(a, sim.arena.map_id, "tag")


static func near(sim: Simulation, a: SimActor) -> Dictionary:
	var busy := Timed.text(sim, a)
	if busy:
		return busy
	var marks := sim.arena.marks
	var at := func(kind: String) -> Dictionary: return sim.arena.near(marks[kind], a.pos)
	if not enrolled(sim) and at.call("desk"):
		return {"do": "desk", "text": "Enroll"}
	if not Gates.is_open(sim.arena, "2") and at.call("podium"):
		return {"do": "podium", "text": "Graduate" if count(a) >= int(rules().needed) else "Podium: %d of %d courses passed" % [count(a), rules().needed]}
	if at.call("street"):
		return {"do": "street", "text": "Ring the bell: the street is clear"}
	if at.call("valve"):
		return {"do": "valve", "text": "Fire the water cannon into the Riot Hall" if sim.tick >= int(sim.place.cannon) else "The tank is filling up, %d s" % ceili((sim.place.cannon - sim.tick) * Simulation.DT)}
	var c: Dictionary = at.call("clue")
	if c and not c.index in sim.place.case.found:
		return {"do": "clue", "n": c.index, "text": "Look at the evidence"}
	for i in 3:
		var e := sim.find(sim.place.case.ids[i])
		if e and e.alive and e.habit == "suspect" and a.pos.distance_to(e.pos) <= GameData.use_reach:
			return {"do": "accuse", "n": i, "text": "Accuse %s: %s" % [e.display_name, clue(sim, e).to_lower()] if sim.place.case.found.size() >= CLUES_NEEDED else "%s: %s. Find two clues at the crime scene before you accuse anyone" % [e.display_name, clue(sim, e).to_lower()]}
	if radio_on(sim) and at.call("radio"):
		return {"do": "radio", "text": "Smash the radio"}
	for m: Dictionary in marks.cage:
		if sim.place.cages[m.index] and a.pos.distance_to(m.pos) <= GameData.use_reach + 0.6:
			return {"do": "cage", "n": m.index, "text": "Open the cage: the hound bites whoever is nearest, Washouts first"}
	for m: Dictionary in marks.charger:
		if sim.place.chargers[m.index] and a.pos.distance_to(m.pos) <= GameData.use_reach:
			return {"do": "charger", "n": m.index, "text": "Shut off the charger"}
	if Gates.guard(sim) == null:
		if needs_tag(sim, a) and at.call("tag"):
			return {"do": "tag", "text": "Take a Deadman Tag"}
		if at.call("lift"):
			return {"do": "lift", "text": "Take the lift up to the Atrium"}
	return {}


static func use(sim: Simulation, a: SimActor, what: Dictionary) -> void:
	match str(what.get("do", "")):
		"desk":
			Gates.open_all(sim, "1")
		"podium":
			if count(a) >= int(rules().needed):
				Gates.open_all(sim, "2")
			else:
				sim._reject(a, "Pass %d of the 4 courses first" % rules().needed)
		"street":
			var left := belong(sim, "street").size()
			if left:
				sim._reject(a, "Not clear yet: %d still out there. Some of the dummies aren't dummies" % left if left > 1 else "Not clear yet: one is still out there")
			elif needed(sim, 0):
				passed(sim, 0, "The street is clear")
		"valve":
			_cannon(sim, a)
		"clue":
			sim.place.case.found[what.n] = true
			sim._emit("info", {"text": "Clue %d of 3: %s" % [sim.place.case.found.size(), clue_text(sim, what.n)]})
		"accuse":
			var short: int = CLUES_NEEDED - sim.place.case.found.size()
			if short > 0:
				sim._reject(a, "No proof yet. Look at %s at the crime scene first" % ("two clues" if short > 1 else "one more clue"))
			else:
				_accuse(sim, a, what.n)
		"radio":
			sim.cleared["academy radio"] = sim.tick + GameData.ticks(rules().radio_back)
			Site.say(sim, "The radio is in pieces. Nobody will call for help for a good while", sim.arena.marks.radio[0].pos, "slam", "Smash")
		"cage":
			sim.place.cages[what.n] = false
			var h := Site.spawn(sim, "regular", int(rules().hound_rank), a.pos + Vector2(0, 1.2), "hound", "Riot Hound")
			h.team = 0
			h.mind = SimActor.Mind.ERRAND
			sim.place.hounds[h.id] = sim.tick
			Site.say(sim, "", h.pos, "alarm", "Woof!")
		"charger":
			Timed.start(sim, a, "charger", what.n, float(rules().unplug), "Shutting it off")
		"tag":
			_take_tags(sim)
		"lift":
			Stairs.move(sim, a, sim.arena._spot(rules().lift_to))
			Site.say(sim, "", Vector2.INF, "door")


static func _finish(sim: Simulation, a: SimActor, t: Dictionary) -> void:
	sim.place.chargers[t.n] = false
	var left: int = sim.place.chargers.count(true)
	Site.say(sim, "The charger goes dark. %s" % ("%d still running" % left if left else "That was the last one"), a.pos, "power", "Off")


## One each, for everyone who is there and has none. The one you already own counts for the quest.
static func _take_tags(sim: Simulation) -> void:
	sim.place.graduated = true
	for p in Errands.players(sim):
		if has_tag(p):
			if Quests.wants(p, sim.arena.map_id, "tag"):
				sim._emit("info", {"actor": p.id, "text": "You already own a Deadman Tag, so that one counts"})
				Quests.on_errand(sim, p, "tag")
			continue
		var item := Item.make("deadman_tag")
		if not Gear.fits(p, item):
			sim._reject(p, "Your pack is full")
			continue
		Item.put(p.pack, item)
		sim._emit("info", {"actor": p.id, "sound": "loot", "text": "You take: %s. Wear it around your neck, and you keep recovering while you fight" % item.title()})
		Quests.on_errand(sim, p, "tag")


# --- On screen ------------------------------------------------------------------------------------------------

static func notes(sim: Simulation, a: SimActor) -> Array[String]:
	var out: Array[String] = []
	var boss := Gates.guard(sim)
	if boss == null:
		out.append("Take a Deadman Tag from the table in the Recovery Ward" if needs_tag(sim, a) else "The lift in the Recovery Ward goes back up to the Atrium")
		return out
	if not enrolled(sim):
		return ["Enroll at the desk machine in the Atrium"]
	if Gates.is_open(sim.arena, "2"):
		var on: int = sim.place.chargers.count(true)
		out.append("Basement: %s" % ("shut off the chargers that heal the boss, %d still running" % on if on else "beat %s in the Recovery Ward" % boss.display_name))
		return out
	var names := range(COURSES).filter(func(n: int) -> bool: return has(a, n)).map(func(n: int) -> String: return NAMES[n])  # some may be from an earlier visit
	out.append("Courses passed: %d of %d%s" % [count(a), rules().needed, " (%s)" % ", ".join(names) if names else ""])
	if count(a) >= int(rules().needed):
		out.append("Graduate at the podium in the Atrium")
		return out
	for n in COURSES:
		if not has(a, n):
			out.append(rules().hints[n])
	if not has(a, 2):
		for n: int in sim.place.case.found:
			out.append("Clue: " + clue_text(sim, n))
	return out


static func spots(sim: Simulation) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var p := sim.arena.marks
	out.append({"pos": p.desk[0].pos, "on": not enrolled(sim), "color": "e0c22e"})
	out.append({"pos": p.podium[0].pos, "on": not Gates.is_open(sim.arena, "2"), "color": "4fa3ff"})
	out.append({"pos": p.street[0].pos, "on": needed(sim, 0), "color": "2fa8a0"})
	out.append({"pos": p.valve[0].pos, "on": sim.tick >= int(sim.place.cannon), "color": "4fd0ff"})
	out.append({"pos": p.radio[0].pos, "on": radio_on(sim), "color": "ff5a3c"})
	for m: Dictionary in p.clue:
		out.append({"pos": m.pos, "on": not m.index in sim.place.case.found, "color": "8fd8f0"})
	for m: Dictionary in p.charger:
		out.append({"pos": m.pos, "on": sim.place.chargers[m.index], "color": "59d185"})
	for m: Dictionary in p.tag + p.lift:
		out.append({"pos": m.pos, "on": Gates.guard(sim) == null, "color": "ffffff"})
	return out