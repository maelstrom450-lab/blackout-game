class_name ActorFactory
extends RefCounted
## Builds characters and enemies from data.


static func _blank() -> SimActor:
	var a := SimActor.new()
	for key: String in GameData.attributes:
		a.attributes[key] = int(GameData.num("attribute_start"))
	a.base_health = int(GameData.num("pool_start"))
	a.base_charge = int(GameData.num("pool_start"))
	return a


static func _fill(a: SimActor) -> SimActor:
	a.touch()
	a.hp = a.health_max
	a.charge = a.charge_max
	a.endurance = a.endurance_max
	return a


static func player(origin: String) -> SimActor:
	var a := _blank()
	var def: Dictionary = GameData.origins[origin]
	a.origin = origin
	a.display_name = def.name
	a.is_player = true
	a.fight_back = not def.dedicated_caster
	for s: String in def.start:
		a.skills[s] = int(def.start[s])
	a.xp_free = int(GameData.num("starting_xp")) * 10
	a.speed = GameData.num("player_speed")
	for family: String in def.gear:
		_dress(a, family)
	return _fill(a)


## A character on its first day: the same, with a few supplies in the pack.
static func newcomer(origin: String) -> SimActor:
	var a := player(origin)
	var supplies: Dictionary = GameData.origins[origin].get("supplies", {})
	for family: String in supplies:
		for n in int(supplies[family]):
			Item.put(a.pack, Item.make(family))
	return a


## A plausible character of a rank: its origin's data decides how XP is spent and what it wears.
## "ready:headliner" is unpromoted, but has bought what that path asks for.
## Past the promotion rank it has taken a path, which lifts its caps. "none" keeps it unpromoted.
static func typical(origin: String, rank: int, path := "", style := "") -> SimActor:
	var a := player(origin)
	if rank > int(GameData.path_rules.from_rank) and path != "none" and not path.begins_with("ready:"):
		a.arch = path if path else str(GameData.origins[origin].get("path", ""))
	a.xp_total = GameData.rank_xp[rank] * 10
	a.xp_free += a.xp_total
	var budget := float(GameData.rank_xp[rank])
	if style == "" and a.arch:
		style = GameData.paths[a.arch].get("style", "")
	var build: Dictionary = GameData.origins[origin].styles[style] if style else GameData.origins[origin].build
	for id: String in GameData.quests:
		var taught: String = GameData.quests[id].reward.get("skill", "")
		for s: String in [taught] + Quests.also(GameData.quests[id].reward):
			if (build.has(s) or s in GameData.quest_rules.basics) and not a.knows(s) and rank > int(GameData.quests[id].rank):
				a.skills[s] = int(GameData.quest_rules.new_skill)
	# It had to earn the promotion first.
	var needs: Dictionary = GameData.paths.get(path.trim_prefix("ready:") if path.begins_with("ready:") else a.arch, {}).get("needs", {})
	var paid := {}
	for stat: String in needs:
		while a.stat_base(stat) < int(needs[stat]):
			paid[stat] = int(paid.get(stat, 0)) + a.raise_cost(stat)
			budget -= a.raise_cost(stat)
			a.xp_free -= a.raise_cost(stat) * 10
			a.add_base(stat, 1)
	var used := spend(a, build, budget * 0.92, paid)
	used += _reach_for_weapon(a, outfit(origin, style)[0], budget - used)
	used += spend(a, build, budget - used, paid)
	a.xp_free -= used * 10
	if rank > 0:
		for family: String in outfit(origin, style):
			_dress(a, family)
	return _fill(a)


## Someone who is a few points of an attribute short of a better weapon buys those first. Returns what it cost.
static func _reach_for_weapon(a: SimActor, family: String, budget: float) -> int:
	var all := 0
	for tier in GameData.gear.tiers.size():
		var needs := Item.make(family, tier).needs()
		var with := a.copy()
		var cost := 0
		for stat: String in needs:
			while with.stat_base(stat) < int(needs[stat]):
				if not stat in GameData.attributes or with.stat_base(stat) >= with.stat_cap(stat):
					return all
				cost += with.raise_cost(stat)
				if all + cost > budget:
					return all
				with.add_base(stat, 1)
		for stat: String in needs:
			if stat in GameData.attributes:
				a.add_base(stat, with.stat_base(stat) - a.stat_base(stat))
		all += cost
	return all


## What a class wears, in one of its styles.
static func outfit(origin: String, style := "") -> Array:
	return GameData.origins[origin].get("outfits", {}).get(style, GameData.origins[origin].outfit)


## What this character has use for: a Bruiser with a one-hander wants shields, not two-handers.
static func outfit_for(a: SimActor) -> Array:
	var out := outfit(a.origin, "shield" if a.weapon_skill() == "blades" else "").duplicate()
	if a.worn.has("main") and a.main_item().family == "staff":
		out[0] = "staff"
	return out


## The same piece in the kind of armor this class wears: a Breaker gets weave instead of plate.
static func suited(a: SimActor, family: String) -> String:
	for own: String in outfit_for(a):
		if GameData.gear.families[own].slot == GameData.gear.families[family].slot and GameData.gear.families[family].has("armor") and GameData.gear.families[own].has("armor"):
			return own
	return family


## Puts on the best tier the character can use, or a tier above it.
static func _dress(a: SimActor, family: String) -> Item:
	var item := Item.make(family, GameData.gear.tiers.size() - 1)
	if item.def().has("single"):
		item.tier = 0
	while item.tier > Item.lowest(family) and a.cannot_use(item) != "":
		item.tier -= 1
	a.worn[item.slots()[0]] = item
	return item


## An enemy with the stats of its kind and rank. Without a generator it always carries a one-hander, which keeps tests comparable.
## An area can be built from families of its own, see data/breeds.json. Whoever carries a gun there casts nothing.
static func enemy(tier: String, rank: int, gunner := false, rng: RandomNumberGenerator = null, breed := "") -> SimActor:
	var def: Dictionary = GameData.enemies.tiers[tier]
	var a := _blank()
	a.team = 1
	a.tier = tier
	a.enemy_rank = rank
	a.display_name = def.name + (" Gunner" if gunner else "")
	a.speed = def.speed
	var sheet: Dictionary = GameData.sheets["gunner" if gunner else tier][rank]
	if breed and gunner and sheet.has("hexes"):
		sheet = sheet.duplicate()
		sheet.erase("hexes")
	elif breed and not gunner:
		sheet = GameData.breeds.families.get(breed, {}).get(str(rank), sheet)
	read_sheet(a, sheet)
	if a.knows("mend") and not tier in GameData.enemies.healers:
		_trade_mend(a, gunner)
	if tier == "boss" and rank <= int(GameData.enemies.boss_health.until_rank):
		a.base_health = roundi(a.base_health * float(GameData.enemies.boss_health.times))
	var weaver := player("breaker") if gunner else null  # gangers with a gun wear weave
	for family: String in def.wears:
		if family == "weapon":
			family = "blade"
			if rng and not gunner:
				family = pick(GameData.enemies.weapons, rng)
				if family == "greatblade" and tier != "boss" and MonsterTemplate.role_of(sheet, tier) == "caster":
					family = "knife"  # who lives by Slow and Curse never learned to swing a big sword
		if family == "shield" and (gunner or a.weapon_data().has("two_handed")):
			continue
		_dress(a, suited(weaver, family) if gunner else family)
	if gunner:
		_dress(a, "gun")
	if not a.sheet.has("as_is") and (a._held_worth() > int(a.sheet.weapon) or a._worn_worth() > int(a.sheet.armor)):  # better armed than in the original: deadlier, but easier to bring down
		a.base_health = roundi(a.base_health * float(GameData.enemies.armed_health))
	set_hit(a)
	a.mind = SimActor.Mind.WANDER
	ward_up(a)
	return _fill(a)


## Most of the original's monsters heal themselves, for one to two times their health in a fight. Here only bosses do. The others
## get some health and a stronger weapon for it, so fights are shorter and hit harder instead of starting over.
static func _trade_mend(a: SimActor, gunner: bool) -> void:
	var rules: Dictionary = GameData.enemies.no_mend
	var health := a.base_health + roundi(mini(a.skill_total("mend"), a.attribute_sum()) * float(rules.health_per_point))
	var sheet := a.sheet.duplicate(true)
	sheet.casts.erase("mend")
	if not gunner:  # its weapon is the pistol, and with a better blade it would stop shooting
		sheet.weapon = roundi(int(sheet.weapon) * float(rules.weapon))
	read_sheet(a, sheet)
	a.base_health = health


## Attributes, health and what it resists, from a sheet.
static func read_sheet(a: SimActor, sheet: Dictionary) -> void:
	a.sheet = sheet
	for n in GameData.sheets.stats.size():
		a.attributes[GameData.sheets.stats[n]] = int(sheet.stats[n])
	a.base_health = int(sheet.health)
	a.base_charge = int(sheet.charge)
	a.skills = {"blades": 1, "resistance": int(sheet.resistance), "immunity": int(sheet.immunity)}
	for skill: String in sheet.get("knows", {}):
		a.skills[skill] = int(sheet.knows[skill])
	if sheet.has("shot"):
		a.skills.blast = int(sheet.shot)
	for hex: String in sheet.get("hexes", {}):
		a.skills[hex] = int(sheet.hexes[hex])
	a.buffs.clear()
	a.wards.clear()
	for routine: String in sheet.get("casts", {}):
		a.skills[routine] = int(sheet.casts[routine])
		if routine != "mend":
			a.wards.append(routine)
	a.heals_below = float(GameData.enemies.heals_below) if a.knows("mend") else 0.0
	a.touch()


## An enemy keeps Plating, Sharpen and Overclock on itself at all times, not only in a fight.
static func ward_up(e: SimActor) -> void:
	for routine: String in e.wards:
		if routine != "barrier" and e.find_buff(routine) == null:
			e.buffs.append(Buff.make(routine, e.id, mini(e.cast_power(routine), e.attribute_sum())))
	e.touch()


## Whatever weapon it ended up holding, it fights as well as its sheet says.
static func set_hit(a: SimActor) -> void:
	a.skills.blades = maxi(1, int(a.sheet.hit) - a.linked_share("blades"))
	a.touch()


## A key from a table of weights.
static func pick(weights: Dictionary, rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for key: String in weights:
		total += float(weights[key])
	var roll := rng.randf() * total
	for key: String in weights:
		roll -= float(weights[key])
		if roll < 0.0:
			return key
	return weights.keys()[0]


## XP an enemy counts as having earned, which decides what it pays.
static func worth(e: SimActor) -> float:
	return float(e.sheet.get("xp", GameData.rank_xp[e.enemy_rank]))


## Weak enemies do not start a fight with someone who has earned far more than they have. Bosses always do.
static func leaves_alone(e: SimActor, p: SimActor) -> bool:
	var rule: Dictionary = GameData.enemies.leaves_alone
	return e.tier != "boss" and e.rank() < int(rule.below_rank) and p.xp_total / 10.0 > float(rule.times) * (worth(e) + float(rule.plus))


static func pay(e: SimActor) -> float:
	return float(GameData.enemies.variants.pay) if e.variant else 1.0


## Teaches an enemy Slow or Curse, in step with its fighting skill.
static func teach_hex(e: SimActor, hex: String) -> void:
	e.skills[hex] = maxi(1, roundi(e.skill_total("blades") * float(GameData.enemies.hexers.skill_share)) - e.linked_share(hex))
	e.touch()


## The Gatekeeper: waits for your first move, then wards himself, Curses, and mends what you do to him.
static func make_keeper(e: SimActor, def: Dictionary) -> void:
	e.waits = true
	e.machine_share = float(def.machines)
	read_sheet(e, GameData.sheets[def.sheet])
	for item: Item in e.worn.values():
		_dress(e, item.family)
	set_hit(e)
	e.wards = def.wards
	e.heals_below = float(GameData.enemies.heals_below)
	for skill: String in def.knows + def.wards:
		e.skills[skill] = int(def.skill)
	_fill(e)


## A body and habits of its own, such as a hound's.
static func give_look(e: SimActor, look: String) -> void:
	var def: Dictionary = GameData.errands.looks[look]
	e.look = look
	e.speed *= float(def.get("speed", 1.0))
	e.tempo *= float(def.get("tempo", 1.0))
	e.rank_pool_share *= float(def.get("health", 1.0))
	e.base_health = roundi(e.base_health * float(def.get("health", 1.0)))
	if not def.get("mends", true):  # a plain fighter has no business healing
		e.skills.erase("mend")
		e.heals_below = 0.0
	_fill(e)


static func make_variant(e: SimActor, kind: String) -> void:
	var v: Dictionary = GameData.enemies.variants.kinds[kind]
	e.variant = kind
	e.display_name = "%s %s" % [v.name, e.display_name]
	e.base_health = roundi(e.base_health * float(v.health))
	e.rank_pool_share *= float(v.health)
	e.tempo *= float(v.get("tempo", 1.0))
	e.speed *= float(v.get("speed", 1.0))
	e.parry_bonus = float(v.get("parry", 0.0))
	if v.has("armor"):
		e.sheet = e.sheet.duplicate()
		e.sheet.armor = roundi(int(e.sheet.armor) * float(v.armor))
	for s: String in v.get("skills", {}):
		e.skills[s] = roundi(int(e.skills[s]) * float(v.skills[s]))
	for hex: String in v.get("hexes", []):
		teach_hex(e, hex)
	_fill(e)


## The next point a build buys: the one that keeps spending closest to its shares. Skips what is capped or not learned.
static func next_raise(a: SimActor, build: Dictionary, spent: Dictionary) -> String:
	var next := ""
	var least := INF
	for stat: String in build:
		if (GameData.skills.has(stat) and not a.knows(stat)) or a.stat_base(stat) >= a.stat_cap(stat):
			continue
		var after := (float(spent.get(stat, 0)) + a.raise_cost(stat)) / float(build[stat])
		if after < least:
			least = after
			next = stat
	return next


## Spends a budget by a build's shares and returns what it cost.
static func spend(a: SimActor, build: Dictionary, budget: float, spent := {}) -> int:
	var total := 0
	while true:
		var next := next_raise(a, build, spent)
		if next == "":
			break
		var cost := a.raise_cost(next)
		if total + cost > budget:
			break
		spent[next] = int(spent.get(next, 0)) + cost
		total += cost
		a.add_base(next, 1)
	return total
