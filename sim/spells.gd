class_name Spells
extends RefCounted
## A player's spells take a moment, one after another. Meanwhile you can walk, but you don't swing.
## What you ask for next waits its turn. Buffs from "renew all" wait behind that, and walking calls off the waiting ones.

const MOST := 8  # waiting at once


## Moves cost endurance and happen at once. So do orders to a drone that is out, and putting out your lamp.
static func takes_time(sim: Simulation, a: SimActor, routine: String, target: SimActor) -> bool:
	var def: Dictionary = GameData.routines.get(routine, {})
	if not GameData.routines.has(routine) or not a.is_player or a.stun_ticks > 0 or not a.can_use(routine) or float(def.get("charge", 0.0)) <= 0.0 or def.kind == "recall":
		return false
	if routine == "drone":
		return Drone.of(sim, a) == null
	return not (routine == "lamp" and target == a and a.find_buff("lamp"))


static func seconds(routine: String) -> float:
	return float(GameData.routines[routine].get("cast_time", GameData.num("cast_time")))


static func ask(sim: Simulation, a: SimActor, routine: String, target: SimActor, renewing := false) -> void:
	if a.spell == routine or a.spells.any(func(s: Array) -> bool: return s[0] == routine):
		return  # already on its way
	var id := target.id if target else 0
	if a.spell == "":
		_begin(sim, a, routine, id)
	elif a.spells.size() < MOST:
		var at := a.spells.size()
		if not renewing:
			while at > 0 and a.spells[at - 1][2]:
				at -= 1
		a.spells.insert(at, [routine, id, renewing])


static func _begin(sim: Simulation, a: SimActor, routine: String, target_id: int) -> void:
	var reason := why_not(sim, a, routine, sim.find(target_id))
	if reason != "":
		sim._reject(a, reason)
		return
	a.spell = routine
	a.spell_target = target_id
	a.spell_of = GameData.ticks(seconds(routine))
	a.spell_left = a.spell_of


## Says no before you spend the time on it. The spell itself checks everything again when it is done.
static func why_not(sim: Simulation, a: SimActor, routine: String, target: SimActor) -> String:
	var def: Dictionary = GameData.routines[routine]
	if a.cooldowns.has(routine):
		return "%s is recharging" % GameData.stat_name(routine)
	if a.charge < a.charge_cost(routine):
		return "Not enough Charge for " + GameData.stat_name(routine)
	match str(def.kind):
		"blast":
			return "No target" if target == null or not target.alive else "Pistol Shot needs an enemy target" if target.team == a.team else sim.blast_blocked(a, target)
		"debuff":
			return "No target" if target == null or not target.alive else sim.hex_blocked(a, target, routine)
	return ""


static func step(sim: Simulation, a: SimActor) -> void:
	if a.spells and a.move_dir != Vector2.ZERO:
		a.spells.clear()
		sim._emit("info", {"text": "You walk off, so the other spells wait"})
	if a.spell != "":
		a.spell_left -= 1
		if a.spell_left <= 0:
			land(sim, a)


## The spell happens, and the next one begins.
static func land(sim: Simulation, a: SimActor) -> void:
	var routine := a.spell
	a.spell = ""
	var waits := a.cooldowns.has(routine)
	sim.cast_now(a, routine, sim.find(a.spell_target))
	if a.cooldowns.has(routine) and not waits:  # the wait counts from when you began, so a cast never slows a spell down
		a.cooldowns[routine] = maxi(1, int(a.cooldowns[routine]) - a.spell_of)
	while a.spell == "" and a.spells:
		var next: Array = a.spells.pop_front()
		_begin(sim, a, next[0], next[1])


static func stop(a: SimActor) -> void:
	a.spell = ""
	a.spells.clear()
