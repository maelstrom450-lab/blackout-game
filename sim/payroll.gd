class_name Payroll
extends RefCounted
## Payroll: one Dolores in Accounts, one Pike in Security, one Aldous in Management, and as many copies as the vats can make.
## Every copy you beat is replaced until you find the original. Take all three jobs, and you are called in for your review.

const TRAYS: Array[String] = ["acc", "sec", "man"]
const NAMES: Array[String] = ["Dolores", "Pike", "Aldous"]
const TIERS: Array[String] = ["grunt", "regular", "regular"]


static func def() -> Dictionary:
	return Errands.rules("payroll")


static func begin(sim: Simulation) -> void:
	Site.begin(sim)
	sim.place.merge({"wings": [_fresh(), _fresh(), _fresh()], "tanks": [false, false, false], "cut": false, "meeting": 0, "met": false, "called": -1, "boss": {}}, true)


static func _fresh() -> Dictionary:
	return {"first": 0, "ids": [], "next": 0, "talk": 0}


static func area(sim: Simulation, n: int) -> Rect2:
	return Site.area(sim.arena, def().rooms[n])


# --- Copies --------------------------------------------------------------------------------

## Everyone at their desk. One of them is the original, and it is never the same desk twice.
static func _staff(sim: Simulation, n: int) -> void:
	var w: Dictionary = sim.place.wings[n]
	var desks: Array = sim.arena.marks[TRAYS[n]]
	var real := sim.rng.randi_range(0, desks.size() - 1)
	for m: Dictionary in desks:
		var e := _copy(sim, n, m.pos, m.pos, m.index == real)
		e.refill = false
	w.next = sim.tick + _wait(sim)


static func _copy(sim: Simulation, n: int, at: Vector2, desk: Vector2, original := false) -> SimActor:
	var w: Dictionary = sim.place.wings[n]
	var look: String = NAMES[n].to_lower() + (" original" if original else "")
	var e := Site.spawn(sim, TIERS[n], int(def().ranks[n]), at, look, NAMES[n])
	e.home = Arena.center(sim.arena.nearest_open(desk))
	if original:
		w.first = e.id
		if n == 2:
			e.mind = SimActor.Mind.ERRAND
			e.habit = "aloof"
	else:
		w.ids.append(e.id)
	return e


static func is_original(sim: Simulation, e: SimActor) -> bool:
	return sim.place.wings.any(func(w: Dictionary) -> bool: return w.first == e.id)


static func wing_of(sim: Simulation, e: SimActor) -> int:
	for n in Site.JOBS:
		if e.id == int(sim.place.wings[n].first) or e.id in sim.place.wings[n].ids:
			return n
	return -1


## The vat hears that a desk is empty. Without a budget it takes its time about it.
static func _refill(sim: Simulation, n: int) -> void:
	var w: Dictionary = sim.place.wings[n]
	var desks: Array = sim.arena.marks[TRAYS[n]]
	var here := Site.living(sim, w.ids)
	w.ids = here.map(func(e: SimActor) -> int: return e.id)
	if here.size() >= desks.size() - 1:
		w.next = sim.tick + _wait(sim)
		return
	if sim.tick < int(w.next):
		return
	w.next = sim.tick + _wait(sim)
	var taken := here.map(func(e: SimActor) -> Vector2: return e.home)
	var free := desks.filter(func(m: Dictionary) -> bool: return not Arena.center(sim.arena.nearest_open(m.pos)) in taken)
	var e := _copy(sim, n, sim.arena.marks.vat[n].pos, free[sim.rng.randi_range(0, free.size() - 1)].pos)
	if sim.place.tanks[n]:
		e.base_health = roundi(e.base_health * float(def().thin))
		e.display_name = "Thin " + e.display_name
		ActorFactory._fill(e)
	e.path = sim.arena.find_path(e.pos, e.home)
	Site.say(sim, "", sim.arena.marks.vat[n].pos, "", "Next!")


static func _wait(sim: Simulation) -> int:
	return GameData.ticks(float(def().again) * (float(def().cut) if sim.place.cut else 1.0))


## The rest of the department finds that they never liked the job. They stay where they are, on your side of the desk.
static func _won_over(sim: Simulation, n: int) -> void:
	for e in Site.living(sim, sim.place.wings[n].ids):
		sim._stop_acting(e)
		e.mind = SimActor.Mind.ERRAND
		e.habit = "colleague"
		e.path.clear()
	sim.place.wings[n].first = 0


static func think(sim: Simulation, e: SimActor) -> void:
	match e.habit:
		"aloof":
			_hide(sim, e)
		"meeting":
			if e.pos.distance_to(_table(sim)) < 3.5:
				e.path.clear()
			elif e.path.is_empty():
				e.path = sim.arena.find_path(e.pos, _table(sim))
		"colleague":
			if e.pos.distance_to(e.home) < 0.8:
				e.path.clear()
			elif e.path.is_empty():
				e.path = sim.arena.find_path(e.pos, e.home)
		_:
			e.mind = SimActor.Mind.WANDER


## Aldous has people for that. He keeps his shield up and somebody else between you and him.
static func _hide(sim: Simulation, e: SimActor) -> void:
	if not e.cooldowns.has("shield"):
		e.cooldowns.shield = GameData.ticks(def().shield_every)
		e.barrier = maxf(e.barrier, float(def().shield))
	if (sim.tick + e.id) % 10 != 0:
		return
	var p := Site.nearest_player(sim, e.pos, float(def().keeps_off))
	if p == null or not sim.arena.sees(e.pos, p.pos):
		return
	if e.path.is_empty() and not e.cooldowns.has("moved"):
		e.cooldowns.moved = GameData.ticks(def().moves_every)
		var best := e.pos
		for m: Dictionary in sim.arena.marks.man:
			if m.pos.distance_to(p.pos) > best.distance_to(p.pos) + 3.0:
				best = m.pos
		if best != e.pos:
			e.path = sim.arena.find_path(e.pos, best)


static func struck(sim: Simulation, e: SimActor, by: SimActor) -> void:
	if e.habit == "meeting":
		e.habit = ""
		Site.wake(sim, e, by)
	elif e.habit == "aloof" and not e.cooldowns.has("calls"):
		e.cooldowns.calls = GameData.ticks(8.0)
		Site.say(sim, "", e.pos, "alarm", "Somebody deal with this!")
		for o in Site.living(sim, sim.place.wings[2].ids):
			if o.mind == SimActor.Mind.WANDER:
				Site.wake(sim, o, by)


static func fell(sim: Simulation, t: SimActor) -> void:
	if t.tier == "boss":
		sim.place.merge({"wings": [_fresh(), _fresh(), _fresh()], "tanks": [false, false, false], "cut": false, "meeting": 0, "met": false}, true)
		for e in sim.actors:
			if e.habit == "colleague":
				Site.dismiss(sim, e)
		return
	for n in Site.JOBS:
		if t.id == int(sim.place.wings[n].first):
			_won_over(sim, n)
			Site.finish(sim, n, Site.rules(sim.arena).lost[n])


# --- Telling them apart ----------------------------------------------------------------------

## What you notice when you take a good look at one.
static func clue(sim: Simulation, e: SimActor) -> String:
	var n := wing_of(sim, e)
	if n < 0 or e.habit == "colleague":
		return ""
	return def().clues[n][1 if is_original(sim, e) else 0]


## The Pikes all say the same thing. All but one.
static func _chatter(sim: Simulation, n: int) -> void:
	var w: Dictionary = sim.place.wings[n]
	if sim.tick < int(w.talk):
		return
	w.talk = sim.tick + GameData.ticks(def().talks)
	var who := Site.living(sim, w.ids + [w.first]).filter(func(e: SimActor) -> bool: return Site.nearest_player(sim, e.pos, 16.0) != null)
	if who:
		var e: SimActor = who[sim.rng.randi_range(0, who.size() - 1)]
		Site.say(sim, "", e.pos, "", def().lines[n][1 if is_original(sim, e) else 0])


# --- What you can do ----------------------------------------------------------------------------

static func _table(sim: Simulation) -> Vector2:
	return sim.arena._spot(def().table)


static func near(sim: Simulation, a: SimActor) -> Dictionary:
	var marks := sim.arena.marks
	var tank := sim.arena.near(marks.tank, a.pos)
	if tank and Site.needed(sim, tank.index) and not sim.place.tanks[tank.index]:
		return {"do": "tank", "n": tank.index, "text": "Break the nutrient tank. New copies of %s come out weaker" % NAMES[tank.index]}
	if sim.arena.near(marks.budget, a.pos) and not sim.place.cut:
		if Site.has(sim, a, 0):
			return {"do": "budget", "text": "Cut the vat budget. Every vat makes copies more slowly"}
		return {"do": "look", "text": "The vat budget. You need the Accounts job to cut it"}
	if sim.arena.near(marks.intercom, a.pos) and not sim.place.met:
		if Site.has(sim, a, 2):
			return {"do": "meeting", "text": "Call a meeting. All copies of the nearest department have to go"}
		return {"do": "look", "text": "An intercom. You need the Management job to use it"}
	if sim.arena.near(marks.lastvat, a.pos):
		return {"do": "look", "text": "The label on this vat has your name on it"}
	if sim.arena.near(marks.personnel, a.pos) or sim.arena.near(marks.override, a.pos):
		return {"do": "look", "text": "%s. %s" % [Site.status(sim, a), Site.rules(sim.arena).warning]}
	return {}


static func use(sim: Simulation, a: SimActor, what: Dictionary) -> void:
	match what.do:
		"tank":
			sim.place.tanks[what.n] = true
			Site.say(sim, "The tank breaks. New copies here will be weaker", sim.arena.marks.tank[what.n].pos, "slam", "Crash!")
		"budget":
			sim.place.cut = true
			Site.say(sim, "Budget cut. Every vat now takes much longer for each copy", a.pos, "bell", "Approved")
		"meeting":
			_call_meeting(sim, a)


static func _call_meeting(sim: Simulation, a: SimActor) -> void:
	var best := -1
	for n in Site.JOBS:
		if Site.needed(sim, n) and (best < 0 or area(sim, n).get_center().distance_to(a.pos) < area(sim, best).get_center().distance_to(a.pos)):
			best = n
	if best < 0:
		return
	sim.place.met = true
	sim.place.called = best
	sim.place.meeting = sim.tick + GameData.ticks(def().meeting)
	for e in Site.living(sim, sim.place.wings[best].ids):
		sim._stop_acting(e)
		e.mind = SimActor.Mind.ERRAND
		e.habit = "meeting"
		e.path = sim.arena.find_path(e.pos, _table(sim))
	Site.say(sim, "A meeting is called. Every copy of %s has to be there. The original has excused itself" % NAMES[best], a.pos, "jingle", "Meeting!")


# --- Your Replacement -------------------------------------------------------------------------------

static func duel(sim: Simulation, p: SimActor, boss: SimActor) -> void:
	sim.place.boss = {"speed": boss.speed, "tempo": boss.tempo}
	boss.act = 0
	boss.look = "replacement " + p.origin
	boss.display_name = "Your Replacement"
	Site.say(sim, "Your Replacement has read your file. It stands the way you stand", boss.pos, "heavy")


static func calm(sim: Simulation, boss: SimActor) -> void:
	boss.act = 0
	if sim.place.boss:
		boss.speed = sim.place.boss.speed
		boss.tempo = sim.place.boss.tempo
		boss.look = "replacement"
		sim.place.boss = {}


## It goes down three times and gets up again, each time missing something.
static func spared(sim: Simulation, t: SimActor) -> bool:
	if t.tier != "boss" or t.act >= 3 or sim.place.boss.is_empty():
		return false
	t.act += 1
	t.hp = t.health_max * float(def().returns)
	sim._stop_acting(t)
	t.buffs.clear()
	t.touch()
	t.habit = ""
	t.barrier = 0.0
	t.cooldowns.erase("wide")
	t.stun_ticks = GameData.ticks(def().down)
	if t.act == 1:
		t.speed = float(sim.place.boss.speed) * float(def().limp)
	elif t.act == 2:
		t.tempo = float(sim.place.boss.tempo) * float(def().slow_arm)
	Site.say(sim, def().comes_back[t.act - 1], t.pos, "slam", "Down!")
	return true


static func _lose_its_way(sim: Simulation) -> void:
	var boss := Gates.guard(sim)
	if boss == null or boss.act < 3 or sim.place.duel == 0 or boss.stun_ticks > 0 or boss.cast_routine != "" or boss.cooldowns.has("lost"):
		return
	boss.cooldowns.lost = GameData.ticks(def().lost_every)
	boss.cooldowns.open = GameData.ticks(def().lost_for)
	boss.facing = -boss.facing
	sim._emit("habit", {"actor": boss.id, "habit": "open", "text": "Your Replacement forgets which way it was going"})


# --- Every tick ----------------------------------------------------------------------------------------

static func step(sim: Simulation) -> void:
	Site.step(sim)
	for g in sim.arena.gates:
		if g.key == "1":
			sim.arena.set_gate(g, Errands.players(sim).any(func(p: SimActor) -> bool: return Site.has(sim, p, 1)))
	for n in Site.JOBS:
		if not Site.needed(sim, n):
			continue
		if int(sim.place.wings[n].first) == 0:
			for e in Site.living(sim, sim.place.wings[n].ids):
				Site.dismiss(sim, e)
			sim.place.wings[n] = _fresh()
			_staff(sim, n)
		elif Site.nearest_player(sim, area(sim, n).get_center(), 45.0):
			_refill(sim, n)
			_chatter(sim, n)
	if int(sim.place.meeting) > 0 and sim.tick >= int(sim.place.meeting):
		sim.place.meeting = 0
		for e in sim.actors:
			if e.habit == "meeting":
				e.habit = ""
				e.mind = SimActor.Mind.WANDER
				e.path = sim.arena.find_path(e.pos, e.home)
		Site.say(sim, "The meeting is over. Nothing was decided", Vector2.INF, "bell")
	_lose_its_way(sim)


static func notes(sim: Simulation, p: SimActor) -> Array[String]:
	var out := Site.notes(sim, p)
	if sim.place.home.has(p.id):
		return out
	if Site.count(sim, p) < Site.JOBS:
		if Site.has(sim, p, 0) and not sim.place.cut:
			out.append("Optional: cut the vat budget in the northwest. Copies return more slowly")
		if Site.has(sim, p, 2) and not sim.place.met:
			out.append("Optional: call a meeting at an intercom. Copies nearby have to leave")
		if int(sim.place.meeting) > sim.tick:
			out.append("%s: in a meeting for %d s" % [NAMES[sim.place.called], ceili((int(sim.place.meeting) - sim.tick) / 20.0)])
	out.append(Site.rules(sim.arena).rule)
	return out


## The departments until you are in one. Who the original is, the map does not say.
static func spots(sim: Simulation) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var here := Errands.players(sim)
	for n in Site.JOBS:
		if not Site.needed(sim, n):
			continue
		if not here.any(func(p: SimActor) -> bool: return area(sim, n).has_point(p.pos)):
			out.append({"pos": area(sim, n).get_center(), "on": true, "color": "8dff6a", "far": true})
		if not sim.place.tanks[n]:
			out.append({"pos": sim.arena.marks.tank[n].pos, "on": true, "color": "58e0c8"})
	if not sim.place.cut:
		out.append({"pos": sim.arena.marks.budget[0].pos, "on": here.any(func(p: SimActor) -> bool: return Site.has(sim, p, 0)), "color": "e0c22e"})
	if not sim.place.met:
		for m: Dictionary in sim.arena.marks.intercom:
			out.append({"pos": m.pos, "on": here.any(func(p: SimActor) -> bool: return Site.has(sim, p, 2)), "color": "e04fc0"})
	return out
