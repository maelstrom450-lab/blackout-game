class_name Legit
## Whether a character could have come about by playing. Generous on purpose: turning away someone honest is worse than missing a cheat.

const SLACK := 1.02  # rounding, and what older versions paid back
const MOST_STAT := 45  # on one piece of gear, everything added up; the best honest finds stay near 25
const MOST_POOL := 160  # the same for health, charge and endurance
const MOST_KINDS := 9  # different bonuses on one piece


## What does not add up, or "".
static func odd(a: SimActor) -> String:
	if a.xp_total < 0 or a.xp_free < 0 or a.credits < 0 or a.amps < 0:
		return "numbers below zero"
	for stat: String in a.attributes.keys() + a.skills.keys() + ["health", "charge"]:
		if a.stat_base(stat) < 0 or a.stat_base(stat) > maxi(_cap(a, stat), _begins(a, stat)):
			return "%s above its cap" % GameData.stat_name(stat)
	if _spent(a) * 10 + a.xp_free > (a.xp_total + _lost(a) + int(GameData.num("starting_xp")) * 10) * SLACK + 10:
		return "more points than XP"
	var gear: Array = a.worn.values() + a.spare.values() + a.pack + a.storage
	if not a.left.is_empty():
		gear += a.left.worn.values() + a.left.spare.values() + a.left.pack
	for item: Item in gear:
		if not _fits(item):
			return "a piece of gear that does not exist"
	return ""


## Points from before a promotion stay, even where the new class stops earlier.
static func _cap(a: SimActor, stat: String) -> int:
	var most := a.stat_cap(stat)
	var arch := a.arch
	a.arch = ""
	most = maxi(most, a.stat_cap(stat))
	a.arch = arch
	return most


static func _begins(a: SimActor, stat: String) -> int:
	if stat in ["health", "charge"]:
		return int(GameData.num("pool_start"))
	if a.attributes.has(stat):
		return int(GameData.num("attribute_start"))
	return int(GameData.origins[a.origin].start.get(stat, GameData.quest_rules.new_skill))


## The XP in all points, at the cheaper price where an arch class changed it.
static func _spent(a: SimActor) -> int:
	var bare := SimActor.new()
	bare.origin = a.origin
	var sum := 0
	for stat: String in a.attributes.keys() + a.skills.keys() + ["health", "charge"]:
		var d := mini(int(a.aptitude(stat).d), int(bare.aptitude(stat).d))
		for n in range(_begins(a, stat), a.stat_base(stat)):
			sum += Rules.pool_cost(n, d) if stat in ["health", "charge"] else Rules.attribute_cost(n, d) if a.attributes.has(stat) else Rules.skill_cost(n, d)
	return sum


## Dying takes XP but never points, so whoever has died may have more points than XP. At most this much more, in tenths.
static func _lost(a: SimActor) -> int:
	var most := 0
	for rank in [a.rank(), mini(a.rank() + 1, 23)]:
		most = maxi(most, Rules.death_loss(GameData.rank_xp[rank + 1] if rank < 24 else 0, rank))
	return a.deaths * most * 10


static func _fits(item: Item) -> bool:
	if item.is_fixed():
		return true  # the shrines decide what it gives, again at every load
	if item.mods.size() > MOST_KINDS + 5 or item.stage < 0:
		return false
	var kinds := 0
	for mod: String in item.mods:
		if mod in ["honed", "value", "chip", "imprinted", "overloaded"]:
			if int(item.mods[mod]) > 10:
				return false
			continue
		kinds += 1
		if int(item.mods[mod]) > (MOST_POOL if mod in ["health", "charge", "endurance"] else MOST_STAT):
			return false
	return kinds <= MOST_KINDS
