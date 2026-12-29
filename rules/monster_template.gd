class_name MonsterTemplate
extends RefCounted
## Builds an enemy the way a player is built: it gets the XP of its rank and spends it by shares, at a player's prices.
## tests/template_write.gd writes data/sheets.json and data/breeds.json with it, tests/template_study.gd compares.

static var _def: Dictionary


static func def() -> Dictionary:
	if _def.is_empty():
		_def = JSON.parse_string(FileAccess.get_file_as_string("res://data/monster_roles.json"))
	return _def


## Who casts Slow or Curse is a caster if fighting is the lesser half of it, else a mix of both.
static func role_of(sheet: Dictionary, tier: String) -> String:
	if tier == "boss":
		return "boss"
	if not sheet.has("hexes"):
		return "fighter"
	var trained := 0
	for hex: String in sheet.hexes:
		trained = maxi(trained, int(sheet.hexes[hex]))
	return "caster" if trained >= (int(sheet.hit) - _share(sheet.stats, [0, 3, 4])) else "mixed"


## The same enemy with its rank's XP spent by its role. It keeps its armor, its weapon, what it can cast and what it pays.
static func sheet(old: Dictionary, rank: int, role: String, strength := 1.0) -> Dictionary:
	var rules := def()
	var shares: Dictionary = rules["early" if rank <= int(rules.early_until) else "roles"][role]
	var out := old.duplicate(true)
	var a := ActorFactory._blank()
	a.tier = "regular"  # a monster may go past a player's caps, as in the original
	a.skills = {"blades": 1, "resistance": 1, "immunity": 0}
	var build := {"blades": shares.blades, "resistance": shares.resistance, "health": shares.health, "charge": shares.charge}
	# Attributes keep the leaning they had: a strong and quick one stays strong and quick.
	var weight := 0.0
	for v: float in old.stats:
		weight += pow(v, 4)
	for n in GameData.sheets.stats.size():
		build[GameData.sheets.stats[n]] = shares.attributes * pow(float(old.stats[n]), 4) / weight
	var rest := {"hexes": old.get("hexes", {}).keys(), "buffs": old.get("casts", {}).keys(), "shot": ["blast"] if old.has("shot") else []}
	if role == "boss" and old.has("hexes"):
		shares = shares.duplicate()
		shares.hexes = 0.10
	for part: String in rest:
		for skill: String in rest[part]:
			a.skills[skill] = 1
			build[skill] = float(shares.get(part, 0.0)) * _leaning(old, part, skill)
	for skill: String in old.get("knows", {}):
		a.skills[skill] = int(old.knows[skill])
	var budget := maxf(float(rules.least_xp), GameData.rank_xp[rank] * float(rules.extra_xp)) * strength * float(rules.strength.get(role, {}).get(str(rank), 1.0))
	# "other" went into skills we do not have. A share it has no use for, such as buffs for somebody who casts none, goes to the rest in proportion.
	ActorFactory.spend(a, build, budget * (1.0 - float(shares.get("other", 0.0))))
	out.stats = GameData.sheets.stats.map(func(s: String) -> int: return a.attributes[s])
	out.health = a.base_health
	out.charge = a.base_charge
	for skill: String in ["resistance"]:  # Immunity stays what the original creature has
		out[skill] = a.skills[skill]
	for skill: String in out.get("hexes", {}):
		out.hexes[skill] = a.skills[skill]
	for skill: String in out.get("casts", {}):
		out.casts[skill] = a.skills[skill]
	if out.has("shot"):
		out.shot = a.skills.blast
	out.hit = a.skills.blades + _share(out.stats, [0, 3, 4])
	return out


## How much of its share for Slow and Curse goes to each: whoever leaned on Curse still does. Everything else is split evenly.
static func _leaning(old: Dictionary, part: String, skill: String) -> float:
	if part != "hexes":
		return 1.0 / maxi(1, old.get("casts", {}).size() if part == "buffs" else 1)
	var sum := 0.0
	for hex: String in old.hexes:
		sum += pow(float(old.hexes[hex]), 4)
	return pow(float(old.hexes[skill]), 4) / sum


static func _share(stats: Array, which: Array) -> int:
	var sum := 0
	for n: int in which:
		sum += int(stats[n])
	@warning_ignore("integer_division")
	return sum / 5
