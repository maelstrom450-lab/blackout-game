class_name Laws
extends RefCounted
## The one law of each Cold Site from 4 to 8, and how its boss uses it.
## Hush: a running transmitter shields whoever is near it. Army: a sergeant's squad blocks better. Noon: light heats you up.
## Shift: the lamps decide which crew moves. Waterline: under water your air runs down.


static func num(sim: Simulation, key: String) -> float:
	return float(GameData.errands.coldsite[ColdSite.law(sim)][key])


static func begin(sim: Simulation) -> void:
	sim.place.merge({"meter": {}, "hot": {}, "turns": 0, "next": 0}, true)
	match ColdSite.law(sim):
		"hush":
			sim.place.merge({"voice": -1}, true)
		"noon":
			sim.place.merge({"white": 0, "warned": 0}, true)
		"shift":
			sim.place.merge({"shine": Site.rules(sim.arena).shine.duplicate()}, true)
		"waterline":
			sim.place.merge({"flood": 0}, true)


static func step(sim: Simulation) -> void:
	match ColdSite.law(sim):
		"hush":
			_voice(sim)
		"army":
			if sim.tick % 10 == 0:
				_drill(sim)
		"noon":
			_white(sim)
			_heat(sim)
		"shift":
			_crews(sim)
		"waterline":
			_flood(sim)
			_air(sim)


## The boss forgets the fight: whatever it had going on stops.
static func calm(sim: Simulation, boss: SimActor) -> void:
	sim.place.turns = 0
	sim.place.next = 0
	match ColdSite.law(sim):
		"hush":
			sim.place.voice = -1
		"noon":
			sim.place.white = 0
			sim.place.warned = 0
		"shift":
			sim.place.shine[-1] = true
			_dress_manager(sim, boss)
		"waterline":
			sim.place.flood = 0


static func duel(sim: Simulation, boss: SimActor) -> void:
	sim.place.next = sim.tick + GameData.ticks(GameData.errands.coldsite[ColdSite.law(sim)].get("first", 8.0))
	match ColdSite.law(sim):
		"shift":
			_dress_manager(sim, boss)
		"army":
			boss.cooldowns.stance = GameData.ticks(num(sim, "first"))


static func near(sim: Simulation, a: SimActor) -> Dictionary:
	match ColdSite.law(sim):
		"hush":
			if sim.place.voice >= 0 and a.pos.distance_to(sim.arena.marks.radio[sim.place.voice].pos) <= ColdSite.REACH:
				return {"do": "voice", "text": "Switch off the transmitter"}
		"shift":
			var s := sim.arena.near(sim.arena.marks.switch, a.pos)
			if s:
				return {"do": "switch", "n": s.index, "text": "Lights off: the night crew moves" if sim.place.shine[s.index] else "Lights on: the day crew moves"}
	return {}


static func use(sim: Simulation, a: SimActor, what: Dictionary) -> void:
	match what.do:
		"voice":
			sim.place.voice = -1
			sim.place.next = sim.tick + GameData.ticks(num(sim, "every"))
			Site.say(sim, "The transmitter goes quiet", a.pos, "heavy", "Off!")
		"switch":
			flip(sim, what.n)


## A job's thing was used.
static func done(sim: Simulation, a: SimActor, n: int, i: int) -> void:
	match ColdSite.law(sim):
		"army":
			if n == 1:  # the suits beside this cell wake up
				for m: Dictionary in sim.arena.marks.asleep.slice(i * 2, i * 2 + 2):
					Site.wake(sim, Site.spawn(sim, sim.arena.data.plain.pairs, int(sim.arena.data.ranks[0]), m.pos), a)
		"noon":
			if n == 0:
				Site.say(sim, "", ColdSite.spot(sim.arena, 0, i).pos, "slam")


static func spots(sim: Simulation) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	match ColdSite.law(sim):
		"hush":
			if sim.place.voice >= 0:
				out.append({"pos": sim.arena.marks.radio[sim.place.voice].pos, "on": true, "color": "ff8a3c", "far": true})
		"shift":
			for s: Dictionary in sim.arena.marks.switch:
				out.append({"pos": s.pos, "on": false, "color": "fff0b0"})
		"waterline":
			for b: Dictionary in sim.arena.marks.air:
				out.append({"pos": b.pos, "on": false, "color": "8fe0ff"})
	return out


## The share of a blow that gets through.
static func shielded(sim: Simulation, t: SimActor) -> float:
	if ColdSite.law(sim) != "hush" or t.team != 1:
		return 1.0
	if t.tier == "boss":
		return num(sim, "boss_takes") if sim.place.voice >= 0 else 1.0
	return num(sim, "takes") if near_voice(sim, t.pos) else 1.0


## A bar for the screen: {name, share, color, low}, or nothing.
static func meter(sim: Simulation, p: SimActor) -> Dictionary:
	if not ColdSite.here(sim) or not sim.place.has("meter"):
		return {}
	match ColdSite.law(sim):
		"noon":
			var heat: float = sim.place.meter.get(p.id, 0.0)
			return {"name": "Heat: you are slowed" if sim.place.hot.has(p.id) else "Heat", "share": heat, "color": "ff7a3c" if heat > 0.6 else "ffc45a", "low": heat > 0.75}
		"waterline":
			var air: float = 1.0 - float(sim.place.meter.get(p.id, 0.0))
			return {"name": "No air! Find an air bell" if air <= 0.0 else "Air", "share": air, "color": "8fe0ff" if air > 0.35 else "ff5a4a", "low": air < 0.35} if air < 1.0 or wet(sim, p.pos) else {}
	return {}


# --- The Hush ---------------------------------------------------------------------------

static func running(sim: Simulation, i: int) -> bool:
	return i == int(sim.place.voice) if i >= 3 else not ColdSite.is_done(sim, 0, i)


static func near_voice(sim: Simulation, at: Vector2) -> bool:
	for m: Dictionary in sim.arena.marks.radio:
		if running(sim, m.index) and at.distance_to(m.pos) <= num(sim, "reach"):
			return true
	return false


## The Listener switches on a transmitter you are not standing at, but never the farthest: that one is usually behind his back.
## He does it by the clock, and whenever his health drops past a mark, so nobody is too strong to see it. A mark he
## passes while one is running is spent on that one.
static func _voice(sim: Simulation) -> void:
	var p := Site.fighter(sim)
	var boss := Gates.guard(sim)
	if p == null or boss == null:
		return
	var marks: Array = GameData.errands.coldsite.hush.at_health
	var hurt := false
	while sim.place.turns < marks.size() and boss.hp <= boss.health_max * float(marks[sim.place.turns]):
		sim.place.turns += 1
		hurt = true
	if sim.place.voice >= 0 or (sim.tick < int(sim.place.next) and not hurt):
		return
	var three := [3, 4, 5]
	three.sort_custom(func(a: int, b: int) -> bool: return sim.arena.marks.radio[a].pos.distance_squared_to(p.pos) < sim.arena.marks.radio[b].pos.distance_squared_to(p.pos))
	var best: int = three[1]
	sim.place.voice = best
	Site.say(sim, "The Listener switches on a transmitter, and your blows barely reach it. Switch it off", sim.arena.marks.radio[best].pos, "alarm", "On!")


# --- Standing Army ------------------------------------------------------------------------

## While a sergeant stands, everyone around him blocks better.
static func _drill(sim: Simulation) -> void:
	for n: int in [0, 2]:
		for boss in Site.living(sim, sim.place.who[n]):
			for e in sim.actors:
				if e.team == 1 and e.alive and e != boss and e.tier != "boss" and e.pos.distance_to(boss.pos) <= num(sim, "reach"):
					e.cooldowns.drilled = 15


# --- High Noon -----------------------------------------------------------------------------

## Which of the three shaded parts of the Glass Field a spot is in, or -1.
static func shutter_of(arena: Arena, at: Vector2) -> int:
	var parts: Array = arena.data.site.shade
	for i in parts.size():
		if Site.area(arena, parts[i]).has_point(at):
			return i
	return -1


static func shady(sim: Simulation, at: Vector2) -> bool:
	match ColdSite.tile(sim.arena, at):
		":", "x":
			return true
		"v":
			return ColdSite.is_done(sim, 0, maxi(0, shutter_of(sim.arena, at)))
		"~":
			return not Site.needed(sim, 1)
	return sim.arena.is_safe(at)


static func is_white(sim: Simulation) -> bool:
	return sim.place.get("white", 0) > sim.tick


## Every so often the light in the Noon Room goes white. It says so first.
static func _white(sim: Simulation) -> void:
	if Site.fighter(sim) == null:
		return
	if sim.place.warned == 0 and sim.tick >= int(sim.place.next):
		sim.place.warned = sim.tick + GameData.ticks(num(sim, "warns"))
		Site.say(sim, "The light is turning white. Get into the shade behind a pillar", Site.fighter(sim).pos, "alarm", "Shade!")
	elif sim.place.warned and sim.tick >= int(sim.place.warned):
		sim.place.warned = 0
		sim.place.white = sim.tick + GameData.ticks(num(sim, "white"))
		sim.place.next = sim.place.white + GameData.ticks(num(sim, "every"))
		Site.say(sim, "", Vector2.INF, "slam")


static func _heat(sim: Simulation) -> void:
	for p in Errands.players(sim):
		var heat: float = sim.place.meter.get(p.id, 0.0)
		var hall := Site.past_door(sim, p.pos)
		var white := hall and is_white(sim)
		if shady(sim, p.pos) or (hall and not white):
			heat -= Simulation.DT / num(sim, "cools_in")
		else:
			var helps := clampf(1.0 - p.skill_total("resistance") / num(sim, "resistance"), 0.4, 1.0)
			heat += Simulation.DT * helps / num(sim, "white_heats_in" if white else "heats_in")
			if white and p.hp > 1.0:
				p.hp = maxf(1.0, p.hp - p.health_max * num(sim, "burns") * helps * Simulation.DT)
				p.combat_ticks = maxi(p.combat_ticks, 20)
		heat = clampf(heat, 0.0, 1.0)
		sim.place.meter[p.id] = heat
		if heat >= 1.0 and not sim.place.hot.has(p.id):
			sim.place.hot[p.id] = true
			sim._emit("info", {"actor": p.id, "text": "The heat slows you down. Cool off in the shade"})
		elif heat <= 0.3:
			sim.place.hot.erase(p.id)
		if sim.place.hot.has(p.id):
			p.cooldowns.hot = 3


# --- Double Shift ------------------------------------------------------------------------------

static func hall_of(arena: Arena, at: Vector2) -> int:
	var halls: Array = arena.data.site.halls
	for i in halls.size():
		if Site.area(arena, halls[i]).has_point(at):
			return i
	return -1


## "day", "night", or "" for someone who works all the time.
static func crew(sim: Simulation, e: SimActor) -> String:
	if e.folk.ends_with(" day"):
		return "day"
	if e.folk.ends_with(" night"):
		return "night"
	return ["day", "night", ""][ColdSite.wanted(sim, e.id).x] if ColdSite.wanted(sim, e.id).x >= 0 else ""


static func off_duty(sim: Simulation, e: SimActor) -> bool:
	var kind := crew(sim, e)
	var hall := hall_of(sim.arena, e.pos)
	return kind != "" and hall >= 0 and bool(sim.place.shine[hall]) != (kind == "day")


static func _crews(sim: Simulation) -> void:
	for e in sim.actors:
		if e.team != 1 or not e.alive or e.tier == "boss":
			continue
		if off_duty(sim, e):
			if e.habit != "still":
				sim._stop_acting(e)
				e.mind = SimActor.Mind.WANDER
			e.habit = "still"
			e.stun_ticks = maxi(e.stun_ticks, 3)
		elif e.habit == "still":
			e.habit = ""
			e.stun_ticks = 0
	var boss := Gates.guard(sim)
	if Site.fighter(sim) and boss and sim.place.turns < 2 and boss.hp < boss.health_max * [0.66, 0.33][sim.place.turns]:
		sim.place.turns += 1
		flip(sim, sim.place.shine.size() - 1)


static func flip(sim: Simulation, n: int) -> void:
	sim.place.shine[n] = not sim.place.shine[n]
	var lit: bool = sim.place.shine[n]
	Site.say(sim, "Lights on. The day crew is at work" if lit else "Lights off. The night crew is at work", sim.arena.marks.switch[n].pos, "heavy", "Lights on" if lit else "Lights off")
	var boss := Gates.guard(sim)
	if n == sim.place.shine.size() - 1 and boss:
		_dress_manager(sim, boss)


## In the light he swings hard and fast. In the dark he puts the shield away and casts.
static func _dress_manager(sim: Simulation, boss: SimActor) -> void:
	var lit: bool = sim.place.shine[-1]
	var health := boss.hp / boss.health_max
	sim._stop_acting(boss)  # a swing from the other coat ends here
	boss.worn.erase("off")
	if not lit:
		ActorFactory._dress(boss, "gun")
		boss.skills.blast = roundi(int(GameData.sheets.gunner[boss.enemy_rank].shot) * num(sim, "shot"))
	elif not boss.main_item().def().has("two_handed"):
		ActorFactory._dress(boss, "shield")
	boss.look = "shift lit" if lit else "shift dark"
	boss.tempo = num(sim, "lit_tempo") if lit else num(sim, "dark_tempo")
	boss.touch()
	boss.hp = boss.health_max * health


# --- The Waterline ---------------------------------------------------------------------------------

static func wet(sim: Simulation, at: Vector2) -> bool:
	var i := "~:v".find(ColdSite.tile(sim.arena, at))
	if i >= 0 and not ColdSite.is_done(sim, 0, i):
		return true
	return int(sim.place.get("flood", 0)) > sim.tick and Site.past_door(sim, at)


static func _flood(sim: Simulation) -> void:
	var boss := Gates.guard(sim)
	if Site.fighter(sim) and boss and sim.place.turns < 2 and boss.hp < boss.health_max * [0.7, 0.35][sim.place.turns]:
		sim.place.turns += 1
		sim.place.flood = sim.tick + GameData.ticks(num(sim, "flood"))
		Site.say(sim, "The water rises. Fight beside an air bell", Site.fighter(sim).pos, "alarm", "Water!")


static func _air(sim: Simulation) -> void:
	for p in Errands.players(sim):
		var gone: float = sim.place.meter.get(p.id, 0.0)
		var under := wet(sim, p.pos)
		if not under or sim.arena.marks.air.any(func(b: Dictionary) -> bool: return b.pos.distance_to(p.pos) <= num(sim, "bell")):
			gone -= Simulation.DT / num(sim, "fills_in")
		else:
			gone += Simulation.DT / num(sim, "flood_air" if Site.past_door(sim, p.pos) else "air")
			if gone >= 1.0 and p.hp > 1.0:
				p.hp = maxf(1.0, p.hp - p.health_max * num(sim, "drowns") * Simulation.DT)
				p.combat_ticks = maxi(p.combat_ticks, 20)
		sim.place.meter[p.id] = clampf(gone, 0.0, 1.0)
