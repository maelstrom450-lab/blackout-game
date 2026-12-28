class_name SkillText
extends RefCounted
## What a skill does for you as you are now, with real numbers. Under the keys and in the Skills window.


## What the skill is for, in a sentence or two.
static func about(p: SimActor, skill: String) -> String:
	var text := str(GameData.skills.get(skill, GameData.routines.get(skill, {})).get("text", ""))
	return GameData.origins[p.origin].get("skill_text", {}).get(skill, text) if p.origin else text


## "Now: heals 102 health over 20 s". Empty when there is nothing to count.
static func now(p: SimActor, skill: String) -> String:
	var def: Dictionary = GameData.routines.get(skill, {})
	var lasts := span(float(def.get("duration", 0.0)))
	match str(def.get("kind", "")):
		"mend":
			var used := mini(p.cast_power("mend"), p.attribute_sum())
			var slow := mini(floori(p.cast_power("mend") * p.cast_share() + 0.0001), p.attribute_sum())
			var extra := p.path_mod("mend_power", 1.0)
			return "On yourself: %d at once, or %d over %d s" % [roundi(used * float(def.heal_per_power) * extra), roundi(slow * float(def.regen_per_power) * extra), def.duration]
		"buff", "debuff", "shout", "rally", "strike", "taunt":
			var power := p.cast_power(skill) if def.kind == "debuff" or def.kind != "buff" else mini(p.cast_power(skill), p.attribute_sum())
			var b := Buff.make(skill, p.id, power, p.origin == "paragon", p.origin)
			lasts = span(b.ticks_left * Simulation.DT)
			var parts: Array[String] = []
			if def.has("stun"):
				parts.append("stuns for %.1f s" % (float(def.stun) + power * float(def.stun_per)))
			for key: String in b.mods:
				parts.append(LogFormat.mod_text(key, b.mods[key]))
			return ", ".join(parts) + " for " + lasts if parts else ""
		"barrier":
			var share := p.barrier_full() / float(def.seconds_per_armor)
			return "+%d armor value at first, gone after %s if nothing hits you" % [floori(share / float(GameData.origins[p.origin].get("barrier_thin", 1.0))) + 1, span(p.barrier_full())]
		"blast":
			var full: float = p.blast_total() * float(def.damage_per_power) * p.blast_share() * p.dealt_share()
			return "Power %d: %d damage before their Immunity and armor, half of that to those beside them" % [p.blast_total(), roundi(full)] if p.has_gun() else "Needs a two-hander, or a jack in your off hand slot" if p.origin == "paragon" else "Needs a jack in your off hand slot"
		"rend":
			return "Bleeds for %d%% of the hit over %s" % [roundi(float(def.bleed_share) * 100.0), lasts]
		"recall":
			return "Ready again after %d s" % ceili(float(def.cooldown) / (1.0 + p.skill_total("recall") / float(def.quicker_per)))
	match skill:
		"blades", "two_hand":
			return "You hit with %d and parry with %d" % [p.attack_total(), p.parry_total()] if p.weapon_skill() == skill else ""
		"shielding":
			return "+%d parry" % p.shield_bonus() if p.shield_bonus() else "No shield in your hand"
		"tactics":
			return "+%d to hit, +%d parry" % [p.tactics_bonus(), p.tactics_bonus()]
		"finesse":
			var more := p.dealt_share() - 1.0
			return "+%.1f to +%.1f damage a hit" % [p.weapon_value() * more, p.swing_most() * more] + (", +%.1f to Spike" % (p.blast_total() * float(GameData.routines.blast.damage_per_power) * p.blast_share() * more) if p.has_gun() else "")
		"mastery":
			var bare := p.copy()
			bare.skills.erase("mastery")
			bare.touch()
			return "+%d weapon value, +%d armor value" % [p.weapon_value() - bare.weapon_value(), p.armor_value() - bare.armor_value()]
		"bracing":
			return "%.1f%% less damage" % (p.skill_total("bracing") / GameData.num("bracing_per"))
		"precision":
			return "%.1f%% of your swings are critical" % p.crit_chance()
		"immunity":
			return "-%d to their power" % floori(p.skill_total("immunity") / 2.0)
		"recovery":
			return "%.2f health a second at rest" % p.natural_regen(SimActor.Stance.STANDING)
		"focus":
			var calm := p.copy()
			calm.combat_ticks = 0
			return "%.2f Charge a second at rest" % calm.charge_regen(SimActor.Stance.STANDING)
		"rest":
			return "%.2f endurance a second" % p.endurance_regen()
		"perception":
			return "You see %.0f m without a lamp" % (GameData.num("sight_base") + GameData.num("sight_per_perception") * p.skill_total("perception"))
	return ""


## What it costs, how long it takes and how soon you can do it again.
static func price(p: SimActor, skill: String) -> String:
	var def: Dictionary = GameData.routines.get(skill, {})
	var parts: Array[String] = []
	var cost := p.charge_cost(skill) if def.has("charge") else 0.0
	if def.has("endurance"):
		parts.append("%d endurance" % p.endurance_cost(skill))
	elif cost > 0.0:
		parts.append("%.0f Charge" % cost)
	if cost > 0.0 and skill != "recall":
		parts.append("%.1f s to cast" % Spells.seconds(skill))
	if def.has("cooldown") and skill != "recall":
		parts.append("ready again after %.0f s" % p.cooldown_of(skill))
	return ", ".join(parts)


static func span(seconds: float) -> String:
	return "%d min" % roundi(seconds / 60.0) if seconds >= 120.0 else "%d s" % roundi(seconds)