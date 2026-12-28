class_name Moves
extends RefCounted
## Learned moves that need more than a plain buff or strike.


## A weapon hit that lowers armor value for a while, so it helps everyone who fights the target.
static func sunder(sim: Simulation, a: SimActor, t: SimActor) -> void:
	var reason := "Sunder needs an enemy target" if t.team == a.team else sim.blocked_reason(a, t, a.reach())
	if reason != "":
		sim._reject(a, reason)
		return
	if not sim._pay_move(a, "sunder"):
		return
	sim._emit("swing", {"actor": a.id, "arc": 60.0, "radius": a.reach(), "finisher": true, "move": "sunder"})
	var before := t.hp
	sim._weapon_attack(a, t, a.skill_total("sunder"), GameData.routines.sunder.damage, "Sunder")
	if t.alive and t.hp < before:
		sim._weaken(a, t, "sunder")


## The order in which Dispel goes about it, worst first.
const AILMENTS: Array[String] = ["toxin", "rend", "flash", "sunder", "curse", "warcry", "slow"]


## Dispel, for yourself or a friend: up to three bad effects, each a roll of your power against its own, and each harder than the last.
## What it takes off can't come back for a while.
static func purge(sim: Simulation, a: SimActor, target: SimActor) -> void:
	var def: Dictionary = GameData.routines.purge
	var cost := a.charge_cost("purge")
	var t := target if target and target.alive and target.team == a.team else a
	var bad := t.buffs.filter(func(b: Buff) -> bool: return b.is_bad())
	bad.sort_custom(func(x: Buff, y: Buff) -> bool: return AILMENTS.find(x.routine) < AILMENTS.find(y.routine))
	if a.cooldowns.has("purge"):
		sim._reject(a, "Dispel is recharging")
	elif a.pos.distance_to(t.pos) > GameData.num("friendly_cast_range") or (sim.place and Site.barred(sim, a, t)):
		sim._reject(a, "Out of range")
	elif bad.is_empty():
		sim._reject(a, "Nothing to dispel")
	elif a.charge < cost:
		sim._reject(a, "Not enough Charge for Dispel")
	else:
		a.charge -= cost
		if Spells.fizzles(sim, a, "purge"):
			return
		a.cooldowns.purge = a.recharge(def.cooldown)
		var power := a.cast_power("purge")
		var gone: Array[String] = []
		for b: Buff in bad:
			if gone.size() >= int(def.most) or power < 1 or sim.rng.randf() * 100.0 >= dispel_chance(power, b.power):
				break
			gone.append(b.routine)
			t.buffs.erase(b)
			@warning_ignore("integer_division")
			power -= b.power / 2
		t.touch()
		if gone.is_empty():
			sim._emit("info", {"text": "%s's Dispel is too weak for it" % a.display_name})
			return
		var ward := Buff.make("purge", a.id, a.cast_power("purge"))
		ward.ticks_left = GameData.ticks(float(def.duration) + ward.power * float(def.seconds_per_power))
		ward.blocks.assign(gone)
		var old := t.find_buff("purge")
		if old:
			t.buffs.erase(old)
		t.buffs.append(ward)
		sim._emit("dispel", {"actor": a.id, "target": t.id, "text": "%s off %s, and it can't come back for %d s" % [", ".join(gone.map(func(id: String) -> String: return GameData.stat_name(id))), t.display_name, roundi(ward.ticks_left * Simulation.DT)]})


## A d20 against 9 x power / the effect's power, and never better than 19 in 20.
static func dispel_chance(power: int, against: int) -> float:
	return (mini(18, floori(9.0 * power / maxi(1, against))) + 1) * 5.0

## A few seconds later you are at the station, from the far end of town as well. Fighting doesn't stop it, dying does.
static func recall(sim: Simulation, a: SimActor) -> void:
	var def: Dictionary = GameData.routines.recall
	if sim.arena and sim.arena.no_magic.has_point(a.pos):
		sim._reject(a, "Nothing reaches you in here. " + ("Take the light, or leave through the door" if Locker.won(sim) else "You win, or you die"))
		return
	var cost := a.charge_cost("recall")
	if sim.arena == null:
		return
	if a.find_buff("recall"):
		sim._reject(a, "You are already on your way")
	elif a.cooldowns.has("recall"):
		sim._reject(a, "Recall is ready in %d s" % ceili(a.cooldowns.recall * Simulation.DT))
	elif a.charge < cost:
		sim._reject(a, "Not enough Charge for Recall")
	else:
		a.charge -= cost
		if Spells.fizzles(sim, a, "recall"):
			return
		a.cooldowns.recall = GameData.ticks(def.cooldown / (1.0 + a.skill_total("recall") / float(def.quicker_per)))
		a.buffs.append(Buff.make("recall", a.id, 1))
		sim._emit("recall", {"actor": a.id, "seconds": def.duration})


## Shows someone's whole sheet to whoever casts it. As in the original it always works on anyone and angers nobody.
## `person` is the number of a townsperson here, counted from 1. With nobody chosen you look at yourself.
static func identify(sim: Simulation, a: SimActor, t: SimActor, person: int) -> void:
	var def: Dictionary = GameData.routines.identify
	var npc: Dictionary = sim.arena.npcs[person - 1] if sim.arena and person > 0 and person <= sim.arena.npcs.size() else {}
	if npc.is_empty() and t == null:
		t = a
	var cost := a.charge_cost("identify")
	if not a.can_use("identify"):
		sim._reject(a, "Identify is not learned yet")
	elif a.stun_ticks > 0:
		sim._reject(a, "Stunned")
	elif a.cooldowns.has("identify"):
		return
	elif a.charge < cost:
		sim._reject(a, "Not enough Charge for Identify")
	elif a.pos.distance_to(npc.pos if npc else t.pos) > float(def.range) or (npc.is_empty() and t != a and not sim.can_see(a, t)):
		sim._reject(a, "Too far away to identify")
	else:
		a.charge -= cost
		a.cooldowns.identify = GameData.ticks(def.cooldown)
		sim._emit("identified", {"actor": a.id, "by": a.display_name, "target": 0 if npc else t.id, "person": npc.get("key", ""), "name": npc.name if npc else t.display_name})
