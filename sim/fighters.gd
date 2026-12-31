class_name Fighters
extends RefCounted
## Habits you can learn: a wide swing to step out of, a guard to wait out or walk around, a corner to keep someone from.
## The numbers for each are with their look in errands.json.

const MARKED: Array[String] = ["slam", "wide", "dive", "charge"]  # attacks you see on the floor before they land

const NOT_NOW := {"waits": "Say you're ready first", "done": "The bout is over", "exhibit": "You can't fight this one yet. Start the demonstration first", "colleague": "You have their job now, so the copies leave you alone", "suspect": "Accuse this one first, if you are sure", "runner": "Too fast to hit. Get in the way instead", "gave up": "The Runner gave up. Let it go", "display": "This one can't be broken. Just keep it in front of you", "still": "Off duty, and nothing can hurt them. Use this hall's light switch"}


static func habits(e: SimActor) -> Dictionary:
	return GameData.errands.looks.get(e.look, {})


## Back to how they came in.
static func rest_up(e: SimActor, habit := "") -> void:
	e.habit = habit
	e.cooldowns.clear()
	e.buffs.clear()
	e.echoes.clear()
	e.stun_ticks = 0
	e.touch()
	e.hp = e.health_max
	e.charge = e.charge_max


## What this fighter does before anything ordinary. True means nothing else this tick.
static func act(sim: Simulation, e: SimActor, t: SimActor) -> bool:
	var def := habits(e)
	if e.cooldowns.has("open"):
		e.attacking = false
		e.path.clear()
		return true
	if e.habit == "charge":
		_run(sim, e, def.charge)
		return true
	if def.has("guard"):
		_guard(sim, e, def.guard)
	if def.has("walls") and _wall_off(sim, e, t, def.walls):
		return true
	if def.has("corner") and _corner(sim, e, def.corner):
		return true
	if not def.get("plain", true):
		e.attack_progress = 0.0
	if def.has("wide") and not e.cooldowns.has("wide") and e.habit != "guard" and sim.arena.sees(e.pos, t.pos) \
			and e.pos.distance_to(t.pos) <= float(def.wide.radius) * float(def.wide.starts_at):
		e.cast_routine = "wide"
		e.cast_left = GameData.ticks(def.wide.wind_up)
		e.facing = (t.pos - e.pos).normalized() if t.pos != e.pos else e.facing
		e.path.clear()
		sim._emit("wind_up", {"actor": e.id, "radius": def.wide.radius, "seconds": def.wide.wind_up, "arc": def.wide.arc, "facing": e.facing})
		return true
	if def.has("dive") and not e.cooldowns.has("dive") and e.pos.distance_to(t.pos) <= float(def.dive.far) and sim.arena.sees(e.pos, t.pos):
		e.cast_routine = "dive"
		e.cast_left = GameData.ticks(def.dive.wind_up)
		e.dive_to = Arena.center(sim.arena.nearest_open(t.pos))
		e.path.clear()
		sim._emit("dive", {"actor": e.id, "pos": e.dive_to, "radius": def.dive.radius, "seconds": def.dive.wind_up, "text": "%s goes up. Get out of the circle" % e.display_name})
		return true
	if def.has("charge") and def.charge.has("room") and _make_room(sim, e, t, def.charge):
		return true
	if def.has("charge") and not e.cooldowns.has("charge") and sim.arena.sees(e.pos, t.pos) and (e.habit == "shove" or e.pos.distance_to(t.pos) >= float(def.charge.nearest)) and e.pos.distance_to(t.pos) <= float(def.charge.far):
		e.habit = ""
		e.cast_routine = "charge"
		e.cast_left = GameData.ticks(def.charge.wind_up)
		e.facing = (t.pos - e.pos).normalized()
		e.path.clear()
		sim._emit("wind_up", {"actor": e.id, "radius": def.charge.far, "seconds": def.charge.wind_up, "arc": 14.0, "facing": e.facing})
		return true
	return false


# --- The charge -------------------------------------------------------------------

## With someone right in front of it, it backs off to get a run-up. Whoever stays on it is shoved away, and the run comes anyway.
static func _make_room(sim: Simulation, e: SimActor, t: SimActor, def: Dictionary) -> bool:
	if e.cooldowns.has("charge") or e.pos.distance_to(t.pos) >= float(def.room) or not sim.arena.sees(e.pos, t.pos):
		e.cooldowns.erase("backing")
		return false
	var away := e.pos + (e.pos - t.pos).normalized() * 1.2
	if not e.cooldowns.has("backing"):
		if e.habit == "back" or not sim.arena.walkable(e.pos, away, true):
			e.habit = ""
			if e.pos.distance_to(t.pos) < float(def.nearest):
				_shove(sim, e, t, float(def.shoves))
				e.habit = "shove"  # it takes the run even if a wall kept you close
			return false
		e.habit = "back"
		e.cooldowns.backing = GameData.ticks(def.backs_for)
		sim._emit("habit", {"actor": e.id, "habit": "back", "text": "%s backs up for a run at you" % e.display_name})
	e.attacking = false
	if sim.arena.walkable(e.pos, away, true):
		e.path = [away]
	else:
		e.cooldowns.erase("backing")
	return true


static func _shove(sim: Simulation, e: SimActor, t: SimActor, far: float) -> void:
	var way := (t.pos - e.pos).normalized() if t.pos != e.pos else e.facing
	e.facing = way
	t.path.clear()
	for part in 8:  # in small steps, so nobody is pushed through a corner
		t.pos = sim.arena.resolve(t.pos + way * far / 8.0, GameData.num("actor_radius"), t.team == 1)
	sim._emit("habit", {"actor": e.id, "habit": "shove", "text": "%s shoves %s back and lines up a run. Step aside" % [e.display_name, t.display_name]})


## Straight ahead until something stops it. Step aside and see what is behind you.
static func start_charge(e: SimActor) -> void:
	var def: Dictionary = habits(e).charge
	e.habit = "charge"
	e.cooldowns.run = GameData.ticks(float(def.far) / float(def.speed))


static func _run(sim: Simulation, e: SimActor, def: Dictionary) -> void:
	e.attacking = false
	e.path.clear()
	for o in sim.actors.duplicate():
		if o.alive and o.team != e.team and not o.cooldowns.has("run over") and o.pos.distance_to(e.pos) <= float(def.wide):
			o.cooldowns["run over"] = GameData.ticks(2.0)
			_blow(sim, e, o, float(def.damage), true)
	if Errands.smashed(sim, e) or not e.cooldowns.has("run") or not sim.arena.walkable(e.pos, e.pos + e.facing * 0.7, false):
		e.habit = ""
		e.cooldowns.charge = GameData.ticks(def.every)
		e.cooldowns.open = GameData.ticks(def.open)
		sim._emit("habit", {"actor": e.id, "habit": "open", "text": "%s comes to a stop and has to turn around" % e.display_name})
	else:
		e.pos += e.facing * float(def.speed) * Simulation.DT


## A boss's marked attack takes a good part of your health if you stay in it (`marked`), whatever armor you wear.
static func _blow(sim: Simulation, e: SimActor, o: SimActor, share: float, marked := false) -> void:
	sim._mark_combat(e, o)
	var info := {"attacker": e.id, "target": o.id, "attacker_name": e.display_name, "target_name": o.display_name, "hit": true,
		"weapon": e.heavy_value(), "multiplier": share, "base": e.heavy_value() * share, "label": "Slam"}
	if marked and e.tier == "boss":
		info.at_least = GameData.num("marked_health")
	sim._roll_damage(o, info)
	Gear.wear_from_hit(sim, e, o, info, false)
	sim._emit("slam_hit", info)
	sim._check_death(o, e)


# --- The wide swing -------------------------------------------------------------

static func in_swing(e: SimActor, at: Vector2) -> bool:
	var def: Dictionary = habits(e).wide
	return at.distance_to(e.pos) <= float(def.radius) and (at == e.pos or absf(rad_to_deg(e.facing.angle_to(at - e.pos))) <= float(def.arc) / 2.0)


## One marked attack at a time, for those with `marks_apart`: the seconds between any two of them. They take turns.
static func space_out(e: SimActor, just: String) -> void:
	var apart := float(habits(e).get("marks_apart", 0.0)) if e.look else 0.0
	if apart > 0.0:
		e.cooldowns[just] = GameData.ticks(apart * 2.0)
		var other := "slam" if just == "wide" else "wide"
		e.cooldowns[other] = maxi(int(e.cooldowns.get(other, 0)), GameData.ticks(apart))


## Hits everyone still in front. A miss leaves the fighter open for much longer than a hit.
static func land_wide(sim: Simulation, e: SimActor) -> void:
	var def: Dictionary = habits(e).wide
	var struck := false
	sim._emit("wide", {"actor": e.id, "radius": def.radius, "arc": def.arc})
	for o in sim.actors.duplicate():
		if o.alive and o.team != e.team and in_swing(e, o.pos) and sim.arena.sees(e.pos, o.pos):
			struck = true
			_blow(sim, e, o, float(def.damage), true)
	e.cooldowns.wide = GameData.ticks(def.every)
	e.cooldowns.open = GameData.ticks(def.open_hit if struck else def.open_miss)
	space_out(e, "wide")
	e.attack_progress = minf(e.attack_progress, 0.4)  # the next swing comes after it, never in the same breath
	e.acted_ticks = 0
	if not struck:
		sim._emit("habit", {"actor": e.id, "habit": "open", "text": "%s swings at nothing and is wide open" % e.display_name})


# --- The dive ------------------------------------------------------------------------

## Comes down in the marked circle, wherever its target has gone by then. If it hits nobody, it needs longer to get up.
static func land_dive(sim: Simulation, e: SimActor) -> void:
	var def: Dictionary = habits(e).dive
	var struck := false
	e.pos = e.dive_to
	e.prev_pos = e.pos
	e.path.clear()
	sim._emit("dove", {"actor": e.id, "pos": e.pos, "radius": def.radius})
	for o in sim.actors.duplicate():
		if o.alive and o.team != e.team and o.pos.distance_to(e.pos) <= float(def.radius):
			struck = true
			_blow(sim, e, o, float(def.damage), true)
	e.cooldowns.dive = GameData.ticks(def.every)
	e.cooldowns.open = GameData.ticks(def.open_hit if struck else def.open_miss)
	e.attack_progress = minf(e.attack_progress, 0.4)
	e.acted_ticks = 0
	if not struck:
		sim._emit("habit", {"actor": e.id, "habit": "open", "text": "%s hits bare roof and has to fold his wings" % e.display_name})


# --- The guard --------------------------------------------------------------------

static func _guard(sim: Simulation, e: SimActor, def: Dictionary) -> void:
	if not e.cooldowns.has("stance"):
		var up := e.habit != "guard"
		e.habit = "guard" if up else ""
		e.cooldowns.stance = GameData.ticks(def.holds if up else def.opens)
		sim._emit("habit", {"actor": e.id, "habit": "guard" if up else "opens", "text": "%s %s" % [e.display_name, def.get("says", ["raises her guard. Wait, or get behind her", "drops her guard and comes at you"])[0 if up else 1]]})
		if not up and def.has("then_wide"):
			e.cooldowns.erase("wide")
	if e.habit == "guard":
		e.attack_progress = 0.0


## A guard stops nearly everything except hits from behind. A Rush knocks it aside for a moment.
static func guards(t: SimActor, by: SimActor) -> bool:
	return t.habit == "guard" and t.stun_ticks == 0 and by != null and absf(rad_to_deg(t.facing.angle_to(by.pos - t.pos))) <= GameData.num("back_arc")


# --- The corner --------------------------------------------------------------------

## Where it goes to recover. Some have several such places and take them in turn.
static func corner_of(sim: Simulation, e: SimActor) -> Vector2:
	var def: Dictionary = habits(e).corner
	if def.has("mark"):
		var spots: Array = sim.arena.marks[def.mark]
		return spots[maxi(0, e.act - 1) % spots.size()].pos
	return sim.arena._spot(sim.arena.data.corner)


static func _corner(sim: Simulation, e: SimActor, def: Dictionary) -> bool:
	match e.habit:
		"":
			if e.hp < e.health_max * (float(def.below) - float(def.get("step", 0.0)) * e.act) and not e.cooldowns.has("tired"):
				e.habit = "limp"
				if def.has("step"):
					e.act += 1
				_tell(sim, e, def, "limp", "%s limps for his corner. Stand in his way")
			return e.habit == "limp"
		"limp":
			var corner := corner_of(sim, e)
			if in_the_way(sim, e, corner):
				_back_to_it(e, def)
				_tell(sim, e, def, "blocked", "You cut %s off, and he has to fight on")
				return false
			e.attacking = false
			if e.pos.distance_to(corner) < 0.8:
				e.habit = "rest"
				e.path.clear()
				e.cooldowns.breath = GameData.ticks(def.seconds)
				_tell(sim, e, def, "rest", "%s sits down and catches his breath")
			elif sim.tick % 4 == 0 or e.path.is_empty():
				e.path = sim.arena.find_path(e.pos, corner)
			return true
		"rest":
			e.attacking = false
			e.path.clear()
			if not e.cooldowns.has("breath"):
				_back_to_it(e, def)
				return false
			e.hp = minf(e.health_max, e.hp + e.health_max * float(def.heals) * Simulation.DT)
			return true
	return false


# --- Walls --------------------------------------------------------------------------

## Whenever he is losing, he steps back and there is a wall between you and him. Behind it he recovers until someone walks around.
static func _wall_off(sim: Simulation, e: SimActor, t: SimActor, def: Dictionary) -> bool:
	if e.habit == "walled":
		var found := Errands.players(sim).any(func(p: SimActor) -> bool: return p.pos.distance_to(e.pos) <= float(def.found) and sim.arena.sees(e.pos, p.pos))
		if found or not e.cooldowns.has("breath"):
			e.habit = ""
			_tell(sim, e, def, "found" if found else "paid", "%s has to fight on")
			return false
		e.attacking = false
		e.path.clear()
		e.hp = minf(e.health_max, e.hp + e.health_max * float(def.heals) * Simulation.DT)
		return true
	if e.act >= (def.at as Array).size() or e.hp >= e.health_max * float(def.at[e.act]) or e.cast_routine != "":
		return false
	var away := (e.pos - t.pos).normalized() if e.pos != t.pos else Vector2.RIGHT
	for turn: float in [0.0, 30.0, -30.0, 60.0, -60.0, 95.0, -95.0]:
		var to := t.pos + away.rotated(deg_to_rad(turn)) * float(def.away)
		var way := to - t.pos
		var size := Vector2(1, def.long) if absf(way.x) > absf(way.y) else Vector2(def.long, 1)
		var wall := Rect2(((t.pos + to) / 2.0 - size / 2.0).round(), size)
		if not sim.arena.is_open(sim.arena.cell(to)) or not sim.arena.walkable(t.pos, to, true) or sim.actors.any(func(o: SimActor) -> bool: return o != e and o.alive and wall.grow(0.7).has_point(o.pos)):
			continue
		e.act += 1
		e.pos = to
		e.habit = "walled"
		e.path.clear()
		e.attacking = false
		e.cooldowns.breath = GameData.ticks(def.seconds)
		Chores.raise_wall(sim, wall, GameData.ticks(def.stands))
		_tell(sim, e, def, "walled", "%s puts up a wall. Walk around it")
		return true
	return false


static func _tell(sim: Simulation, e: SimActor, def: Dictionary, habit: String, text: String) -> void:
	sim._emit("habit", {"actor": e.id, "habit": habit, "text": str(def.get("says", {}).get(habit, text)) % e.display_name})

static func _back_to_it(e: SimActor, def: Dictionary) -> void:
	e.habit = ""
	e.path.clear()
	e.cooldowns.tired = GameData.ticks(def.again)


## Someone stands between him and his stool, close to him or on the spot itself.
static func in_the_way(sim: Simulation, e: SimActor, corner: Vector2) -> bool:
	for p in Errands.players(sim):
		if p.pos.distance_to(corner) < 1.5:
			return true
		var along := Geometry2D.get_closest_point_to_segment(p.pos, e.pos, corner)
		if along != e.pos and p.pos.distance_to(e.pos) < 2.6 and p.pos.distance_to(along) < 1.2:
			return true
	return false
