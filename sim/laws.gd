class_name Laws
extends RefCounted
## The one law of each Cold Site from 4 to 12, and how its boss uses it.
## Hush: a running transmitter shields whoever is near it. Army: a sergeant's squad blocks better. Noon: light heats you up.
## Shift: the lamps decide which crew moves. Waterline: under water your air runs down. Tags: beat one color and the rest of it is open.
## Brakes: when the whistle blows, hold a rail. Plates: the heavies are armored in front. Review: three of the old laws, one in each wing.

const TAGS: Array[String] = ["red", "yellow", "blue"]
const TAG_COLORS: Array[String] = ["f01c14", "ffc800", "1f6cff"]
const BOARD: Array[String] = ["board chair", "board treasurer", "board founder"]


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
		"tags":
			sim.place.merge({"tag": 0, "open": [0, 0, 0], "help": [0, 0, 0], "help_at": [0, 0, 0]}, true)
		"brakes":
			sim.place.merge({"brake": 0, "next": sim.tick + _until_whistle(sim, false)}, true)
		"review":
			sim.place.merge({"shine": Site.rules(sim.arena).shine.duplicate(), "voice": -1}, true)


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
		"tags":
			_tags(sim)
		"brakes":
			_brakes(sim)
		"review":
			_crews(sim)
			_air(sim)
			_board(sim)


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
		"tags":
			_send_off(sim)
			_new_tag(sim, boss, 0)
		"brakes":
			sim.place.brake = 0
			sim.place.next = sim.tick + _until_whistle(sim, false)
		"review":
			_seat(sim, boss)


static func duel(sim: Simulation, boss: SimActor) -> void:
	sim.place.next = sim.tick + GameData.ticks(GameData.errands.coldsite[ColdSite.law(sim)].get("first", 8.0))
	match ColdSite.law(sim):
		"shift":
			_dress_manager(sim, boss)
		"army":
			boss.cooldowns.stance = GameData.ticks(num(sim, "first"))
		"tags":
			for i in 3:
				sim.place.help_at[i] = sim.tick + GameData.ticks(num(sim, "first"))
		"brakes":
			sim.place.brake = 0
		"review":
			_seat(sim, boss)


static func near(sim: Simulation, a: SimActor) -> Dictionary:
	match ColdSite.law(sim):
		"hush":
			if sim.place.voice >= 0 and a.pos.distance_to(sim.arena.marks.radio[sim.place.voice].pos) <= ColdSite.REACH:
				return {"do": "voice", "text": "Switch off the transmitter"}
		"shift", "review":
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
		"brakes":
			for r: Dictionary in sim.arena.marks.rail:
				out.append({"pos": r.pos, "on": sim.place.brake > 0, "color": "ffd23f"})
		"review":
			for s: Dictionary in sim.arena.marks.switch:
				out.append({"pos": s.pos, "on": false, "color": "fff0b0"})
			for b: Dictionary in sim.arena.marks.air:
				out.append({"pos": b.pos, "on": false, "color": "8fe0ff"})
		"waterline":
			for b: Dictionary in sim.arena.marks.air:
				out.append({"pos": b.pos, "on": false, "color": "8fe0ff"})
	return out


## The share of a blow that gets through.
static func shielded(sim: Simulation, t: SimActor, by: SimActor = null) -> float:
	if t.team != 1:
		return 1.0
	match ColdSite.law(sim):
		"hush":
			pass
		"review":
			return num(sim, "takes") if t.tier != "boss" and near_voice(sim, t.pos) else 1.0
		"tags":
			var open := is_open(sim, tag_of(sim, t))
			if t.tier == "boss":
				return num(sim, "boss_open") if open else num(sim, "boss_takes")
			return num(sim, "open") if open else 1.0
		"plates":
			if not plated(t) or by == null:
				return 1.0
			return num(sim, "back") if behind(t, by.pos) else num(sim, "boss_front" if t.tier == "boss" else "front")
		_:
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
		"brakes":
			if sim.place.brake > sim.tick:
				var held := at_rail(sim, p.pos)
				return {"name": "Holding on" if held else "Hold on to a rail!", "share": (sim.place.brake - sim.tick) / float(GameData.ticks(num(sim, "warns"))), "color": "5dff9a" if held else "ffd23f", "low": not held}
		"waterline", "review":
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
	return "" if ColdSite.law(sim) != "shift" else ["day", "night", ""][ColdSite.wanted(sim, e.id).x] if ColdSite.wanted(sim, e.id).x >= 0 else ""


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
	if ColdSite.law(sim) != "shift":
		return
	var boss := Gates.guard(sim)
	if Site.fighter(sim) and boss and sim.place.turns < 2 and boss.hp < boss.health_max * [0.66, 0.33][sim.place.turns]:
		sim.place.turns += 1
		flip(sim, sim.place.shine.size() - 1)


static func flip(sim: Simulation, n: int) -> void:
	sim.place.shine[n] = not sim.place.shine[n]
	var lit: bool = sim.place.shine[n]
	Site.say(sim, "Lights on. The day crew is at work" if lit else "Lights off. The night crew is at work", sim.arena.marks.switch[n].pos, "heavy", "Lights on" if lit else "Lights off")
	var boss := Gates.guard(sim)
	if n == sim.place.shine.size() - 1 and boss and ColdSite.law(sim) == "shift":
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

## The halls no valve can drain.
static func deep(arena: Arena) -> Array:
	return Site.rules(arena).get("deep", []).map(func(r: Array) -> Rect2: return Site.area(arena, r))


static func wet(sim: Simulation, at: Vector2) -> bool:
	if ColdSite.law(sim) == "review":
		return ColdSite.tile(sim.arena, at) == "v"
	var i := "~:v".find(ColdSite.tile(sim.arena, at))
	if i >= 0 and not ColdSite.is_done(sim, 0, i) or deep(sim.arena).any(func(r: Rect2) -> bool: return r.has_point(at)):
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


# --- Lost and Found ------------------------------------------------------------------------------------

## The color of someone's tag, as a number in TAGS, or -1.
static func tag_of(sim: Simulation, e: SimActor) -> int:
	return int(sim.place.tag) if e.tier == "boss" else TAGS.find(e.folk.substr(e.folk.rfind(" ") + 1))


static func is_open(sim: Simulation, tag: int) -> bool:
	return tag >= 0 and int(sim.place.open[tag]) > sim.tick


## Someone with a tag is beaten: everybody else with that color can be hurt more for a while.
static func fell(sim: Simulation, t: SimActor) -> void:
	if ColdSite.law(sim) != "tags" or t.tier == "boss":
		return
	var tag := tag_of(sim, t)
	if tag < 0:
		return
	var helper: int = sim.place.help.find(t.id)
	if helper >= 0:
		sim.place.help_at[helper] = sim.tick + GameData.ticks(num(sim, "help_back"))
		if tag != int(sim.place.tag):
			Site.say(sim, "Wrong color. The Unclaimed wears %s" % TAGS[sim.place.tag], t.pos, "slam", "Wrong tag")
			return
	sim.place.open[tag] = sim.tick + GameData.ticks(num(sim, "boss_open_for" if helper >= 0 else "open_for"))
	if helper >= 0:
		Site.say(sim, "The tags match. The Unclaimed takes full damage, for a few seconds", t.pos, "bell", "Match!")
	else:
		Site.say(sim, "", t.pos, "", "%s tags open" % TAGS[tag].capitalize())


## The Unclaimed keeps a helper of every color around. When its tag has been matched it puts on another.
static func _tags(sim: Simulation) -> void:
	var p := Site.fighter(sim)
	var boss := Gates.guard(sim)
	if p == null or boss == null:
		_send_off(sim)
		return
	var tag: int = sim.place.tag
	if sim.place.open[tag] and not is_open(sim, tag):
		sim.place.open[tag] = 0
		_new_tag(sim, boss, (tag + sim.rng.randi_range(1, 2)) % 3)
		Site.say(sim, "The Unclaimed puts on a %s tag" % TAGS[sim.place.tag], boss.pos, "alarm", TAGS[sim.place.tag].capitalize())
	for i in 3:
		var e := sim.find(sim.place.help[i])
		if (e and e.alive) or sim.tick < int(sim.place.help_at[i]):
			continue
		var at := Site.area(sim.arena, Site.rules(sim.arena).room).get_center() + Vector2(num(sim, "apart"), 0).rotated(TAU * i / 3.0 - PI / 2.0)
		var one := Site.spawn(sim, "stray", int(sim.arena.data.ranks[0]) - int(num(sim, "help_below")), at, "", "", true, TAGS[i])
		sim.place.help[i] = one.id
		Site.wake(sim, one, p)


static func _new_tag(sim: Simulation, boss: SimActor, tag: int) -> void:
	sim.place.tag = tag
	boss.look = "unclaimed " + TAGS[tag]
	boss.touch()


static func _send_off(sim: Simulation) -> void:
	for i in 3:
		var e := sim.find(sim.place.help[i]) if sim.place.help[i] else null
		if e and e.alive:
			Site.dismiss(sim, e)
		sim.place.help[i] = 0
	if sim.place.duel == 0 and Gates.guard(sim):
		sim.place.open[sim.place.tag] = 0


# --- The Quiet Car ------------------------------------------------------------------------------------------

static func at_rail(sim: Simulation, at: Vector2) -> bool:
	return sim.arena.marks.rail.any(func(r: Dictionary) -> bool: return r.pos.distance_to(at) <= num(sim, "reach"))


## How long until the next whistle. Nobody can count along, because it is never the same.
static func _until_whistle(sim: Simulation, duel_on: bool) -> int:
	var range_of: Array = GameData.errands.coldsite.brakes["boss_every" if duel_on else "every"]
	return GameData.ticks(sim.rng.randf_range(range_of[0], range_of[1]) - num(sim, "warns"))


## First the whistle, then the brakes. Whoever holds a rail stays on their feet, everyone else goes down, enemies too.
static func _brakes(sim: Simulation) -> void:
	var p := Site.fighter(sim)
	if sim.place.brake == 0:
		if sim.tick >= int(sim.place.next):
			sim.place.brake = sim.tick + GameData.ticks(num(sim, "warns"))
			Site.say(sim, "The whistle. Hold on to a rail", p.pos if p else Vector2.INF, "alarm", "Hold on!")
		return
	if sim.tick < int(sim.place.brake):
		return
	sim.place.brake = 0
	sim.place.next = sim.tick + _until_whistle(sim, p != null)
	Site.say(sim, "", Vector2.INF, "slam")
	for a in sim.actors.duplicate():
		if not a.alive or sim.arena.is_safe(a.pos):
			continue
		if a.is_player:
			if at_rail(sim, a.pos):
				sim._emit("info", {"actor": a.id, "text": "You hold on"})
				continue
			var helps := clampf(1.0 - a.skill_total("resistance") / num(sim, "resistance"), 0.4, 1.0)
			a.hp = maxf(1.0, a.hp - a.health_max * num(sim, "falls") * helps)
			sim._stop_acting(a)
			a.stun_ticks = maxi(a.stun_ticks, GameData.ticks(num(sim, "down") * helps))
			sim._emit("info", {"actor": a.id, "text": "The train brakes, and you fall for %d damage. Hold a rail next time" % roundi(a.health_max * num(sim, "falls") * helps)})
		elif a.team == 1 and a.tier != "boss":
			sim._stop_acting(a)
			a.stun_ticks = maxi(a.stun_ticks, GameData.ticks(num(sim, "enemy_down")))
	var boss := Gates.guard(sim)
	if p and p.alive and boss and at_rail(sim, p.pos):
		sim._stop_acting(boss)
		boss.cooldowns.open = GameData.ticks(num(sim, "boss_down"))
		sim._emit("habit", {"actor": boss.id, "habit": "open", "text": "You hold on, and %s doesn't. Hit him while he is down" % boss.display_name})


# --- Pressure Test --------------------------------------------------------------------------------------------

static func plated(e: SimActor) -> bool:
	return e.tier == "boss" or e.folk.ends_with(" heavy")


## Not in front and not at the side: where the cracked plate is.
static func behind(t: SimActor, at: Vector2) -> bool:
	return t.pos != at and absf(rad_to_deg(t.facing.angle_to(at - t.pos))) > float(GameData.errands.coldsite.plates.behind)


# --- The Review -------------------------------------------------------------------------------------------------

## The Board has one chair and three people for it. At two thirds of its health the next one sits down, and at one third the last.
static func _board(sim: Simulation) -> void:
	var boss := Gates.guard(sim)
	if Site.fighter(sim) and boss and sim.place.turns < 2 and boss.hp < boss.health_max * [0.667, 0.333][sim.place.turns]:
		sim.place.turns += 1
		_seat(sim, boss)
		Site.say(sim, ["", "The Treasurer takes the chair. She fights with spells", "The Founder takes the chair. He does both"][sim.place.turns], boss.pos, "bell", ["", "The Treasurer", "The Founder"][sim.place.turns])


static func _seat(sim: Simulation, boss: SimActor) -> void:
	var who: int = sim.place.turns
	if boss.look == BOARD[who]:
		return
	var health := boss.hp / boss.health_max
	sim._stop_acting(boss)
	boss.worn.erase("off")
	if who == 1:
		ActorFactory._dress(boss, "gun")
		boss.skills.blast = roundi(int(GameData.sheets.gunner[boss.enemy_rank].shot) * num(sim, "shot"))
	else:
		ActorFactory._dress(boss, "shield")
	boss.skills.erase("slow")
	if who == 2:
		ActorFactory.teach_hex(boss, "slow")
	boss.look = BOARD[who]
	boss.tempo = [1.0, 0.9, 1.05][who]
	boss.touch()
	boss.hp = boss.health_max * health
