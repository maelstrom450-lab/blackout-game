class_name Item
extends RefCounted
## One piece of gear or one supply. Its numbers come from its family and tier in data.

static var _next_id := 1

var id := 0
var family := ""
var tier := 0
var count := 1  # supplies share a slot, as in the original
var stage := 0  # 0 is pristine; past the last stage the item breaks
var wear := 0.0
var mods: Dictionary = {}
var wants: Dictionary = {}  # base values this one piece asks for, on top of those of its kind
var holds: Array[String] = []  # what is in a cooler
var gem := ""  # the attribute in a ghost gem or the ring it is set in, or "union" for all five
var on := false  # a ring from the Dead Exchange, switched on for its bigger bonus
var charge := 0  # ticks it can still stay on
var affixes: Array[String] = []  # special gear: a prefix stat, then one suffix stat, or two if legendary


static func make(family_name: String, item_tier := 0) -> Item:
	var i := Item.new()
	i.id = _next_id
	_next_id += 1
	i.family = family_name
	i.tier = clampi(item_tier, lowest(family_name), GameData.gear.tiers.size() - 1)
	for mod: String in i.def().get("mods", {}):
		i.mods[mod] = int(i.def().mods[mod])
	return i


## The first tier a kind of gear comes in. Staves start late.
static func lowest(family_name: String) -> int:
	return int(GameData.gear.families[family_name].get("from_tier", 0))


func def() -> Dictionary:
	return GameData.gear.families[family]


func tier_data() -> Dictionary:
	return GameData.gear.tiers[tier]


## How this tier of the weapon looks and what it is called. The rules are the same for every one.
func look() -> Dictionary:
	return def().looks[tier] if def().has("looks") else {}


func title() -> String:
	if is_chip():
		return "Echo Chip %d: %s" % [chip_level(), GameData.bonus_name(chip_skill())]
	if def().has("sizes"):
		return "%s: %s %s" % [def().name, gem_size(int(def().sizes[tier])), gem_name()]
	if family == "ghost_gem":
		return "%s %s Gem" % [gem_size(tier), gem_name()]
	if def().has("names"):
		return def().names[tier]
	var plain := str(look().name) if look() else str(def().name) if def().has("single") else "%s %s" % [tier_data().name, def().name]
	if affixes.is_empty():
		return plain
	var table: Dictionary = GameData.gear.special
	var endings := affixes.slice(1).map(func(s: String) -> String: return table.suffixes[s])
	return "%s%s of %s" % [table.prefixes[affixes[0]] + " " if affixes[0] else "", plain, " and ".join(endings)]


static func gem_size(size: int) -> String:
	return GameData.gear.families.ghost_gem.names[size]


func gem_name() -> String:
	return gem.capitalize()


## The color it is drawn in when its kind or its gem has one, or "".
func hue() -> String:
	if def().has("hues"):
		return def().hues[tier]
	return str(GameData.gear.exchange.gems[gem]) if family == "ghost_gem" and gem else str(def().get("hue", ""))


## The stone on a ring, or "".
func stone() -> String:
	return str(GameData.gear.exchange.gems[gem]) if gem and family != "ghost_gem" else str(def().get("gem", ""))


## The title, and how many when there are more than one.
func label() -> String:
	return title() + (" x%d" % count if count > 1 else "")


## Supplies and what makes them. Gear and chips are all different, so they never stack.
func stacks() -> bool:
	return is_supply() or family == "vial" or def().has("part") or def().has("stacks")


func stacks_with(other: Item) -> bool:
	return other != self and stacks() and family == other.family and tier == other.tier and gem == other.gem


static func stack_size() -> int:
	return int(GameData.gear.stack_size)


## Whether all of it fits into a list of so many slots.
static func fits(list: Array[Item], item: Item, slots: int) -> bool:
	if list.size() < slots:
		return true
	var free := 0
	for i in list:
		if item.stacks_with(i):
			free += maxi(0, stack_size() - i.count)
	return free >= item.count


## Fills up stacks of the same thing first, then takes a free slot. False if some of it is left over, still in `item`.
static func put(list: Array[Item], item: Item, slots := 1000000) -> bool:
	for i in list:
		if item.stacks_with(i) and i.count < stack_size():
			var moved := mini(item.count, stack_size() - i.count)
			i.count += moved
			item.count -= moved
			if item.count <= 0:
				return true
	if list.size() >= slots:
		return false
	list.append(item)
	return true


## Uses up one of a stack.
static func take(list: Array[Item], item: Item) -> void:
	if item.count > 1:
		item.count -= 1
	else:
		list.erase(item)


## How many of a kind there are, over all stacks.
static func total(list: Array[Item], which: Callable) -> int:
	var sum := 0
	for i in list:
		if which.call(i):
			sum += i.count
	return sum


## A Lanternbrand takes no chip, no honing and nothing from the Loom.
func is_fixed() -> bool:
	return def().has("fixed")


## Nobody can sell it or drop it.
func is_bound() -> bool:
	return def().has("bound")


func is_legendary() -> bool:
	return affixes.size() > 2


func is_chip() -> bool:
	return def().has("chip")


func chip_skill() -> String:
	return mods.keys()[0] if mods else ""


func chip_level() -> int:
	return int(mods.values()[0]) if mods else 0


static func make_chip(skill: String, level: int) -> Item:
	var i := make("chip", floori((level - 1) / 2.0))
	i.mods = {skill: level}
	return i


## The strongest chip this gear can hold.
func chip_limit() -> int:
	return int(GameData.gear.chips.gear_level_base) + tier + (1 if is_legendary() else 0)


func is_supply() -> bool:
	return def().has("use")


## A chip with a dead caster's routine on it.
func is_ghost() -> bool:
	return def().has("casts")


## What using it does, in one line.
func does() -> String:
	if is_ghost():
		return "Casts %s at strength %d: %s" % [def().name, amount(), effect_text(def().casts, amount())]
	return "+%d %s" % [amount(), def().use] if def().has("amount") else ""


## What a helpful routine does at a strength.
static func effect_text(routine: String, power: int) -> String:
	var rule: Dictionary = GameData.routines[routine]
	if routine == "barrier":
		return "+%d armor value that fades as it is hit" % (floori(power * float(rule.seconds_per_power) / float(rule.seconds_per_armor)) + 1)
	var out: Array[String] = []
	var mods := Buff.make(routine, 0, power).mods
	for key: String in mods:
		out.append("+%d %s" % [mods[key], "to all attributes" if key == "attributes" else GameData.bonus_name(key).to_lower()])
	return "%s for %d minutes" % [", ".join(out), roundi(float(rule.duration) / 60.0)]


func is_weapon() -> bool:
	return def().has("weapon")


func _value(key: String) -> int:
	if not def().has(key):
		return 0
	var table: Array = def()[key]
	var honed := int(mods.get("value", 0)) if key in ["weapon", "armor"] else 0
	return maxi(1, roundi(float(table[mini(tier, table.size() - 1)]) * float(condition().share)) + honed)


func weapon_value() -> int:
	return _value("weapon")


func armor_value() -> int:
	return _value("armor")


## How much harder a critical hit with this lands, on top of the usual.
func crit_power() -> float:
	return float(def().crit_power[tier]) if def().has("crit_power") else 0.0


func blast_value() -> int:
	return _value("blast")


func amount() -> int:
	return _value("amount")


func condition() -> Dictionary:
	return GameData.gear.conditions[stage]


## The skill behind a weapon, or "" for everything else.
func need_skill() -> String:
	if def().has("weapon"):
		return def().get("skill", "blades")
	if def().has("blast"):
		return "blast"
	return ""


func need() -> int:
	return int(def().skill_need[tier]) if need_skill() != "" else 0


## Everything a player needs to put it on, as base values: attributes, and for weapons their skill.
func needs() -> Dictionary:
	var out := {}
	var table: Dictionary = GameData.gear.needs.get(def().get("needs", ""), {})
	for stat: String in table:
		out[stat] = int(table[stat][tier])
	if need_skill() != "":
		out[need_skill()] = need()
	for stat: String in wants:
		out[stat] = maxi(int(out.get(stat, 0)), int(wants[stat]))
	return out


## A plain ring asks for the rank of the original's ring with a bonus like its biggest. So do pendants, and belts from before they asked for attributes.
func need_rank() -> int:
	if def().has("ranks"):
		return int(def().ranks[tier])
	if family == Implant.FAMILY:
		return int(Implant.steps()[maxi(Implant.level(self), 1) - 1].rank)
	var most := 0
	if family in ["ring", "pendant"] or family == "belt" and wants.is_empty():
		for mod: String in mods:
			most = maxi(most, int(mods[mod]) if not mod in ["health", "charge", "endurance", "honed", "value", "chip", "imprinted", "overloaded"] else 0)
	if most == 0:
		return 0
	var table: Dictionary = GameData.gear.families.muscle_ring
	for i in table.ranks.size():
		if most <= int(table.gives.muscle[i]):
			return int(table.ranks[i])
	return int(table.ranks[-1])


## How far the shrines have woken a Lanternbrand, from 0 to 4. It only changes how it looks.
func kindled() -> int:
	var found := int(mods.get("value", 0)) / float(GameData.shrines.weapon_each)
	return GameData.shrines.looks.filter(func(n: float) -> bool: return found >= n).size()


## What every piece of its kind adds to a skill, on top of the bonuses of this one.
func given(mod: String) -> int:
	if def().has("sizes"):
		return _from_gem(on) if mod == gem or (gem == "union" and mod in GameData.attributes) else 0
	return int(def().gives[mod][tier]) if def().get("gives", {}).has(mod) else 0


## What the gem in a ring gives, switched on or not.
func _from_gem(lit: bool) -> int:
	return int(def()[("all" if gem == "union" else "one") + ("_on" if lit else "")][tier])


func slots() -> Array[String]:
	var out: Array[String] = []
	match str(def().slot):
		"none":
			pass
		"ring":
			out.assign(["ring_left", "ring_right"])
		_:
			out.append(def().slot)
	return out


## Bonuses worth telling the player about, as text.
func bonus_text() -> Array[String]:
	var out: Array[String] = []
	if def().has("sizes"):
		var what := "all attributes" if gem == "union" else GameData.bonus_name(gem)
		out.append("+%d to %s, +%d while switched on" % [_from_gem(false), what, _from_gem(true)])
		out.append("%s, %d:%02d of power left" % ["Switched on" if on else "Switched off", charge / 1200, charge / 20 % 60])
	var gives: Dictionary = def().get("gives", {})
	var all: bool = not gives.is_empty() and GameData.attributes.all(func(a: String) -> bool: return gives.has(a))
	if all:
		out.append("+%d to all attributes" % given(gives.keys()[0]))
	for mod: String in gives:
		if given(mod) > 0 and not all:
			out.append("+%d %s" % [given(mod), GameData.bonus_name(mod)])
	for mod: String in mods:
		if not mod in ["honed", "value", "chip", "imprinted", "overloaded"]:
			out.append("+%d %s" % [mods[mod], GameData.bonus_name(mod)])
	if mods.has("honed"):
		out.append("Honed")
	if mods.has("imprinted"):
		out.append("Imprinted")
	if mods.has("overloaded"):
		out.append("Overloaded")
	if mods.has("chip"):
		out.append("Holds a chip")
	return out


## What it is worth. Weapons and armor have the original's values, where every tier costs about five times the one before.
func price() -> int:
	if is_chip():
		return int(GameData.gear.chips.price) * chip_level() * chip_level()
	if is_ghost():
		return int(def().cost[tier])
	var kind := "weapon" if need_skill() != "" else "armor" if def().has("armor") else "supply" if family in GameData.gear.shop.supplies else ""
	var base: float = GameData.gear.worth[kind][tier] if kind else tier_data().price
	return maxi(1, roundi(base * float(def().get("price", 1.0)) * pow(0.5, stage) * _rarity()))


func _rarity() -> float:
	if affixes.is_empty():
		return 1.0
	return float(GameData.gear.special.legendary_price if is_legendary() else GameData.gear.special.price)


## Damage this item can still absorb at its current stage.
func wear_limit() -> float:
	return float(GameData.gear.weapon_wear_limit if is_weapon() else GameData.gear.armor_wear_limit) * float(tier_data().wear)


func can_wear_out() -> bool:
	return (is_weapon() or def().has("armor")) and not def().has("unbreakable")


func repairable() -> bool:
	return can_wear_out() and stage > 0 and int(tier_data().power) > 0


func copy() -> Item:
	return Item.from_dict(to_dict())


func to_dict() -> Dictionary:
	var d := {"family": family, "tier": tier, "stage": stage, "wear": wear, "mods": mods.duplicate(), "affixes": affixes.duplicate(), "count": count, "wants": wants.duplicate(), "holds": holds.duplicate()}
	if gem:
		d.merge({"gem": gem, "on": on, "charge": charge})
	return d


## Families that became part of another since a save was made.
const MERGED := {"maul": "blade"}


## Whether saved gear still exists in some form.
static func known(d: Dictionary) -> bool:
	return GameData.gear.families.has(MERGED.get(d.family, d.family))


static func from_dict(d: Dictionary) -> Item:
	var i := make(MERGED.get(d.family, d.family), int(d.tier))
	i.stage = clampi(int(d.stage), 0, GameData.gear.conditions.size() - 1)
	i.wear = float(d.wear)
	if i.def().has("unbreakable"):  # one that was worn down before it became so is as new again
		i.stage = 0
		i.wear = 0.0
	if GameData.gear.exchange.gems.has(d.get("gem", "")):
		i.gem = d.gem
		i.on = bool(d.get("on", false))
		i.charge = int(d.get("charge", 0))
	i.count = clampi(int(d.get("count", 1)), 1, stack_size()) if i.stacks() else 1
	for stat: String in d.get("affixes", []):
		i.affixes.append({"evasion": "parry", "armor": "mastery"}.get(stat, stat))
	for part: String in d.get("holds", []):
		if GameData.gear.families.has(part):
			i.holds.append(part)
	for stat: String in d.get("wants", {}):
		i.wants[stat] = int(d.wants[stat])
	i.mods = {}
	for mod: String in d.mods:
		# Evasion was a skill once. On gear it became Parry, on a chip Blades.
		var now := mod if mod != "evasion" else "blades" if i.is_chip() else "parry"
		if mod == "armor":
			now = "mastery"
		i.mods[now] = int(i.mods.get(now, 0)) + int(d.mods[mod])
	return i
