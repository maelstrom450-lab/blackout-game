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


## As in the original, a spell sometimes just fails. The Charge is gone, but you can cast it again at once.
## Slow, Curse and Toxin roll against Resistance instead, and what costs endurance never fails.
static func fizzles(sim: Simulation, a: SimActor, routine: String) -> bool:
	var chance := Rules.fizzle_percent(routine, a.luck if a.is_player else 0)
	if chance <= 0.0 or sim.rng.randf() * 100.0 >= chance:
		return false
	if not a.is_player:
		a.cooldowns[routine] = GameData.ticks(GameData.tuning.resist.enemy_retry)
	sim._emit("fizzle", {"actor": a.id, "name": a.display_name, "routine": routine, "chance": chance})
	return true


## Says no before you spend the time on it. The spell itself checks everything again when it is done.
static func why_not(sim: Simulation, a: SimActor, routine: String, target: SimActor) -> String:
	var def: Dictionary = GameData.routines[routine]
	if a.cooldowns.has(routine):
		return "%s is recharging" % GameData.stat_name(routine)
	if a.charge < a.charge_cost(routine):
		return "Not enough Charge for " + GameData.stat_name(routine)
	match str(def.kind):
		"blast":
			return "No target" if target == null or not target.alive else "Spike needs an enemy target" if target.team == a.team else sim.blast_blocked(a, target)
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


## Moves happen at once, so a short pause follows each of them. The last thing you ask for meanwhile comes right after it.
static func holds(sim: Simulation, a: SimActor, routine: String, target: SimActor) -> bool:
	if not a.is_player or a.move_wait <= 0 or a.stun_ticks > 0 or not paused(a, routine) or not a.can_use(routine) or int(a.cooldowns.get(routine, 0)) > a.move_wait:
		return false
	if not GameData.routines[routine].has("endurance") and (a.spell != "" or not takes_time(sim, a, routine, target)):
		return false  # it waits behind the spell under way, or takes no time at all
	a.next_move = [routine, target.id if target else 0]
	return true


## What the pause covers: moves and spells, not the lamp, Recall or a look at someone.
static func paused(a: SimActor, routine: String) -> bool:
	var def: Dictionary = GameData.routines.get(routine, {})
	return a.move_wait > 0 and (def.has("endurance") or float(def.get("charge", 0.0)) > 0.0) and not routine in ["lamp", "recall", "identify"]


static func pause(sim: Simulation, a: SimActor) -> void:
	if a.move_wait <= 0:
		return
	a.move_wait -= 1
	if a.move_wait == 0 and a.next_move:
		var next := a.next_move
		a.next_move = []
		sim._request_cast(a, next[0], sim.find(next[1]))


static func stop(a: SimActor) -> void:
	a.next_move = []
	a.spell = ""
	a.spells.clear()
