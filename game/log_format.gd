class_name LogFormat
extends RefCounted
## Turns simulation events into a log line plus the full calculation behind it.


## What the two log windows show. Right-clicking a window's title leaves some of it out.
const COMBAT := {
	"Fights": "hits, misses, parries",
	"Spells": "buffs, healing, curses",
	"XP": "kills, XP, promotions"}
const MESSAGES := {
	"Talk": "players and townspeople",
	"Quests": "new, progress, done",
	"Loot": "finds, and wear on your gear",
	"Other": "everything else"}


static func group(e: Dictionary) -> String:
	match e.type:
		"attack", "blast", "slam_hit", "pulse", "echo", "knife", "shock", "notice", "give_up", "call", "act", "rejected", "toxin":
			return "Fights"
		"buff", "buff_end", "mend", "barrier", "weaken", "resisted", "fizzle", "hexing", "dispel", "kept_off", "patch":
			return "Spells"
		"death", "xp", "promotion", "raise", "strike":
			return "XP"
		"say", "speak":
			return "Talk"
		"quest", "shrine", "red_door":
			return "Quests"
		"loot", "wear":
			return "Loot"
	return "Spells" if e.has("caster") else "Other"


## "You cast Curse at Tape Crawler, but they resisted the spell".
static func _resisted(e: Dictionary, player_id: int, how: String) -> String:
	return "%s %s at %s, but %s resisted %s" % ["You cast" if e.attacker == player_id else e.attacker_name + " casts", GameData.stat_name(e.routine),
		"you" if e.target == player_id else e.target_name, "you" if e.target == player_id else "they", how]


## "Your Curse landed on Tape Crawler, but Immunity cut it from 40 to 33". Empty when Immunity took nothing.
static func _cut(e: Dictionary, player_id: int) -> String:
	var left := Rules.blast_power(e.total, e.immunity)
	if left >= int(e.total):
		return ""
	return "%s %s landed on %s, but Immunity cut it from %d to %d: " % ["Your" if e.attacker == player_id else e.attacker_name + "'s", GameData.stat_name(e.routine),
		"you" if e.target == player_id else e.target_name, e.total, left]


## Returns [line, detail, color name], or an empty array for events the log skips.
static func describe(e: Dictionary, player_id: int) -> Array:
	# In a shared world some things are only news to one of you.
	if e.type in ["info", "xp", "raise", "travel"] and e.get("actor", player_id) != player_id:
		return []
	match e.type:
		"say":
			return ["%s: %s" % [e.name, e.text], "", "you" if e.actor == player_id else "friend"]
		"speak":
			return ["%s: %s" % [e.name, e.text], "", "npc"]
		"attack":
			var how: String = " with %s" % e.label if e.label in ["Rush", "Sweep", "Finisher", "Cleave", "Rend", "Sunder", "Ambush", "Breach"] else ""
			var color := "you" if e.attacker == player_id or e.attacker_name == "Drone" else "enemy"
			var odds := "Hit chance: 60%% + 1.25%% x (attack %d - parry %d%s) = %.1f%%, between 5%% and 95%%\nRolled %.1f, so it %s" % [
				e.attack, e.parry, _situation(e), e.chance, e.roll, "hits" if e.hit else "is parried" if e.has("parried") else "misses"]
			if e.has("parried"):
				return ["%s parries %s%s (%.0f%%)%s" % [e.target_name, e.attacker_name, how, 100.0 - e.chance, ", half a second off the next %s" % ("Spike" if e.target == player_id else "shot") if e.has("loaded") else ""], odds, "good" if e.target == player_id else "miss"]
			if not e.hit:
				return ["%s misses %s%s (%.0f%%)" % [e.attacker_name, e.target_name, how, e.chance], odds, "miss"]
			var base := "\n(Weapon value %d + %d luck, 0-%d, + %d from Muscle, 0-%d)%s%s = %.1f" % [e.weapon, e.luck, int(GameData.num("weapon_roll")), e.muscle, e.muscle_most, " x %.2f" % e.multiplier if e.multiplier != 1.0 else "", (" %+.1f for the skill gap" % e.advantage if e.advantage else "") + (" x %.2f critical" % e.crit_by if e.crit else ""), e.base]
			return ["%s %s %s%s for %s" % [e.attacker_name, "critically hits" if e.crit else "hits", e.target_name, how, "%.1f" % e.damage if e.damage >= 0.05 else "no damage"], odds + base + _damage(e) + ("\nAftershock: %.1f more in a second" % e.echo if e.has("echo") else ""), color]
		"blast":
			var def: Dictionary = GameData.routines.blast
			var parts := (" x %.2f in the burst" % def.splash_share if e.splash else "") + (" x %.2f cover" % def.cover_share if e.cover else "") + (" x %.2f while your drone is out" % GameData.routines.drone.pistol_share if e.drone_out else "")
			var text := "Power: %d - half of Immunity %d = %d (can't be parried)\nBase: %.1f x %d%s = %.1f" % [
				e.total, e.immunity, e.power, def.damage_per_power, e.power, parts, e.base]
			return ["%s%s for %.1f" % [e.attacker_name, ("'s Spike also catches " if e.splash else " spikes ") + e.target_name if e.spike else ("'s shot also catches " if e.splash else " shoots ") + e.target_name, e.damage] + (" (Immunity took %d%%)" % roundi(100.0 - 100.0 * e.power / e.total) if e.power < e.total else ""),
				text + _damage(e) + "\nCharge paid: %.1f" % e.cost, "you" if e.attacker == player_id else "enemy"]
		"slam_hit":
			return ["%s slams %s for %.1f" % [e.attacker_name, e.target_name, e.damage], "Weapon value %d x %.1f = %.1f" % [e.weapon, e.multiplier, e.base] + _damage(e) + ("\nA marked attack takes at least %d%% of your health" % roundi(e.at_least * 100) if e.has("at_least") else ""), "you" if e.attacker == player_id else "enemy"]
		"shock":
			return ["%s's Arc Field shocks %s for %.1f" % [e.attacker_name, e.target_name, e.damage],
				"Power: %d - half of Immunity %d = %d\nBase: %.2f x %d = %.1f" % [e.total, e.immunity, e.power, GameData.routines.arc_field.per_power, e.power, e.base] + _damage(e), "you" if e.attacker == player_id else "enemy"]
		"toxin":
			var hurts := "%.1f a second%s" % [e.per_second, ", x%d" % e.stacks if e.stacks > 1 else ""]
			var named := e.merged({"routine": "toxin"})
			var line := _resisted(named, player_id, "most of it: ") if e.get("weak", false) else _cut(named, player_id)
			return [line + hurts if line else "%s's Toxin eats at %s: %s" % [e.attacker_name, e.target_name, hurts],
				"Power: %d - half of Immunity %d = %d\n%.2f x %d x %d stacks = %.1f a second for %d s, past armor" % [e.total, e.immunity, e.power, GameData.routines.toxin.per_power, e.power, e.stacks, e.per_second, e.seconds], "you" if e.attacker == player_id else "enemy"]
		"patch":
			return ["Your drone patches %s up: %.1f health" % ["itself" if e.own else "you", e.amount], "Patchwork %d x %.2f" % [e.power, GameData.num("patchwork_per_power")], "good"] if e.actor == player_id else []
		"travel":
			return ["You arrive at %s%s" % [e.name, ". " + Threat.advice(e.map) if Threat.advice(e.map) else ""], str(GameData.maps[e.map].text), "info"]
		"note":
			return ["You read a note: %s" % e.title, "It stays in your journal (J)", "info"] if e.actor == player_id and e.first else []
		"identified":
			if e.actor == player_id:
				return ["You identify %s" % ("yourself" if e.target == player_id else e.name), "", "info"]
			return ["%s looks you over" % e.by, "", "info"] if e.target == player_id else []
		"recall":
			return ["Going home in %d seconds" % e.seconds, "Keep fighting or walking; only dying stops it", "info"] if e.actor == player_id else []
		"loot":
			return ["Took %s" % e.text if not e.text.begins_with("+") else e.text, "", "good"] if e.actor == player_id else []
		"wear":
			return [e.text, "", "enemy" if e.bad else "info"] if e.actor == player_id else []
		"buff":
			var parts: Array[String] = []
			for key: String in e.mods:
				parts.append(mod_text(key, e.mods[key]))
			var limited := ", limited from %d" % e.asked if e.asked > e.power else ""
			return ["%s on %s: %s" % [GameData.stat_name(e.routine), e.target_name, ", ".join(parts)],
				"Power %d%s\nLimit: target's base attributes add up to %d" % [e.power, limited, e.limit], "info"]
		"weaken":
			var parts: Array[String] = []
			for key: String in e.mods:
				parts.append(mod_text(key, e.mods[key]))
			var line := "%s's %s on %s: %s" % [e.attacker_name, GameData.stat_name(e.routine), e.target_name, ", ".join(parts)]
			if e.get("weak", false):
				line = _resisted(e, player_id, "most of it: ") + ", ".join(parts)
			elif _cut(e, player_id):
				line = _cut(e, player_id) + ", ".join(parts)
			return [line,
				"Power: %d - half of Immunity %d%s = %d, for %s" % [e.total, e.immunity, ", then less than half because of Resistance" if e.get("weak", false) else "", e.power, SkillText.span(e.seconds)], "you" if e.attacker == player_id else "enemy"]
		"resisted":
			var never: bool = e.chance <= 0.0
			return [_resisted(e, player_id, "the spell" if GameData.routines[e.routine].has("charge") else "it"),
				"Resistance %d is at least 1.5 x power %d, so it never lands" % [e.resistance, e.total] if never else "Chance to land: (%d x power %d / (%d x Resistance %d), at most 18, + %d) of 20 = %.0f%%" % [e.ease, e.total, e.against, e.resistance, 2 if e.attacker == player_id else 1, e.chance], "good" if e.target == player_id else "miss"]
		"fizzle":
			var own: bool = e.actor == player_id
			return ["You lose your focus, and %s fails!" % GameData.stat_name(e.routine) if own else "%s loses focus, and %s fails" % [e.name, GameData.stat_name(e.routine)],
				"%d%% of the time a spell just fails. The Charge is gone, but it can be cast again at once" % roundi(e.chance) if own else "", "enemy" if own else "good"]
		"hexing":
			return ["%s prepares %s" % [e.name, GameData.stat_name(e.routine)], "Stun it to stop this: Rush, or the third hit of a combo", "enemy"]
		"call":
			return ["%s calls for help, and %d come%s" % [e.name, e.count, "s" if e.count == 1 else ""], "", "enemy"]
		"mend":
			var math := "%.3f x power %d%s = %.1f" % [e.per_power, e.power, " x %.2f from healing sickness" % e.share if e.share < 1.0 else "", e.amount]
			return ["Mend on %s: %.1f health%s" % [e.target_name, e.amount, " over %d s" % e.duration if e.over_time else ""], math, "good"]
		"barrier":
			return ["Barrier up: +%d armor value, %d min" % [e.armor, ceili(e.seconds / 60.0)], "A quarter of its power. It fades over time, and faster the harder you are hit", "info"]
		"buff_end":
			return ["%s fades from %s" % [GameData.stat_name(e.routine), e.target], "", "info"]
		"death":
			if e.is_player and e.actor != player_id:
				return ["%s goes down and wakes up in the safe zone" % e.name, "Killed by " + e.killer, "enemy"]
			if e.is_player:
				return ["You go down and wake up in the safe zone. " + ("You left %s XP where you died: go back for it" % xp(e.lost * 10) if e.lost else "Nothing lost"), "Killed by %s%s" % [e.killer, "\nThe XP in your last body is gone" if e.get("gone", false) else ""], "enemy"]
			return ["%s is down" % e.name, "Killed by " + e.killer, "good"]
		"xp":
			var dealt := int(e.get("dealt", 0))
			var line := "+%s XP" % xp(e.tenths + dealt)
			if e.first:
				line = "First kill: %s! %s" % [e.name, line]
			elif e.tenths + dealt == 0:
				line = "No XP: %s is too far below you" % e.name
			return [line, "%s XP for the kill, %s for damage dealt on the way\nFrom %s, rank gap multiplier x%s%s%s%s" % [xp(e.tenths), xp(dealt), e.name, e.multiplier, ", your part of a shared kill x%.2f" % e.share if e.share < 1.0 and not e.first else "", ", x%d for the first of its kind" % int(GameData.num("first_kill_multiplier")) if e.first else "", ", x%s for a node guard" % Surge.rules().guard_xp if e.get("guard", false) else ""], "first" if e.first else "good"]
		"strike":
			if e.actor != player_id:
				return []
			if e.left:
				return ["Strike: %d more in %s" % [e.left, e.name], "Beat everyone who belongs here for bonus XP. Whoever you have beaten still counts if they come back", "first"]
			return ["Strike! %s is cleared: +%s XP" % [e.name, xp(e.tenths)], "Half of what everyone here is worth together. The count starts over", "first"]
		"promotion":
			return ["%s to %s" % ["Promoted" if e.actor == player_id else e.name + " is promoted", GameData.rank_names[e.rank]], "", "good"]
		"raise":
			return ["%s raised to %d for %d XP" % [GameData.stat_name(e.stat), e.base, e.cost], "", "good"]
		"notice":
			return ["%s notices you" % e.name, "", "enemy"]
		"give_up":
			return ["%s gives up the chase" % e.name, "", "info"]
		"quest", "shrine":
			return [e.text, e.detail, "good"] if e.actor == player_id else []
		"red_door":
			return ["You see a red door", "Only a Paragon can open it. Behind it is a shrine", "good"] if e.actor == player_id and not e.known else []
		"relay", "lamps":
			return [e.text, "", "good"]
		"wakes":
			return [e.text, "", "enemy"]
		"act":
			return [e.text, e.detail, "enemy"]
		"smoke", "dispel", "kept_off", "site", "corner", "spotted", "caught", "habit", "bell", "climb", "bout_won", "bout_lost", "lights", "node", "surge", "crash", "chore":
			return [e.text, "", "info"] if e.text else []
		"info":
			return [e.text, "", "info"]
		"rejected":
			return [e.reason, "", "miss"] if e.actor == player_id else []
	return []


static func _situation(e: Dictionary) -> String:
	var text := ""
	if e.position:
		text += " + %s %d" % ["behind" if e.position >= int(GameData.num("back_penalty")) else "side", e.position]
	if e.idle:
		text += " + not fighting back %d" % e.idle
	return text


static func _damage(e: Dictionary) -> String:
	var text := "" if e.finesse <= 1.0 else "\nFinesse: x %.2f = %.1f" % [e.finesse, e.raw]
	text += "\nArmor value: - %d, then %s of what is left lands%s = %.1f" % [
		e.armor, {"hit": "a quarter", "shot": "five eighths", "pulse": "a tenth"}[e.kind], ", then x %.2f from %s" % [e.taken, "a raised guard" if e.has("guarded") else "Taunt and Bracing"] if e.taken < 1.0 else "", e.damage]
	if e.get("barrier", 0):
		text += "\nBarrier: %d of that armor" % e.barrier
	return text + "\nHealth left: %.1f" % e.hp_left


static func mod_text(key: String, amount: int) -> String:
	match key:
		"haste":
			return "+%d speed" % amount
		"guard":
			return "%d%% less damage taken" % amount
		"aftershock_power":
			return "up to %.1f damage again a second after each hit" % (amount * 2.0 * float(GameData.routines.aftershock.per_power))
		"arc_power":
			return "up to %.1f damage around you every %d s of fighting" % [amount * float(GameData.routines.arc_field.per_power) * float(GameData.tuning.lands.pulse), GameData.routines.arc_field.every]
	return "-%d speed" % amount if key == "slowed" else "%+d %s" % [amount, mod_name(key)]


## The same in a few letters, for the effects window.
static func mod_short(key: String, amount: int) -> String:
	match key:
		"haste":
			return "+%d speed" % amount
		"slowed":
			return "-%d speed" % amount
		"guard":
			return "-%d%% hurt" % amount
		"aftershock_power", "arc_power":
			return ""
	return "%+d %s" % [amount, {"attributes": "all", "armor_value": "armor", "weapon_value": "weapon", "light_radius": "m"}.get(key, mod_name(key))]


static func mod_name(key: String) -> String:
	return {"attributes": "to all attributes", "armor_value": "armor value", "weapon_value": "weapon value", "to_hit": "to hit", "to_parry": "parry",
		"light_radius": "m of light"}.get(key, GameData.bonus_name(key))


static func xp(tenths: int) -> String:
	var whole := str(tenths / 10)
	var out := ""
	while whole.length() > 3:
		out = "," + whole.right(3) + out
		whole = whole.left(-3)
	return whole + out
