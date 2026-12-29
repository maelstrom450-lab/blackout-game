class_name Gear
extends RefCounted
## Everything that moves, wears or repairs items. Called only by the simulation.

const POOLS := ["health", "charge", "endurance"]


## Handles item commands. Returns false for other commands.
static func handle(sim: Simulation, a: SimActor, c: SimCommand) -> bool:
	match c.type:
		SimCommand.Type.EQUIP:
			equip(sim, a, c.amount, c.key)
		SimCommand.Type.UNEQUIP:
			unequip(sim, a, c.key)
		SimCommand.Type.SWAP_SET:
			swap_set(sim, a)
		SimCommand.Type.USE_ITEM:
			use_item(sim, a, c.amount, c.key, sim.find(c.target_id) if c.target_id else null)
		SimCommand.Type.DROP:
			drop(sim, a, c.amount)
		SimCommand.Type.SORT:
			sort(a)
		SimCommand.Type.TAKE_LOOT:
			take_loot(sim, a)
		SimCommand.Type.REPAIR:
			repair(sim, a, c.amount)
		SimCommand.Type.MAKE_GEM:
			Exchange.make_gem(sim, a, c.key, c.amount)
		SimCommand.Type.SET_GEM:
			Exchange.set_gem(sim, a, a.find_item(c.amount), a.find_item(c.target_id))
		SimCommand.Type.FLIP_RING:
			Exchange.flip(sim, a, Trade.owned(a, c.amount))
		_:
			return false
	Quests.recount(a)
	return true


static func room(a: SimActor) -> int:
	return int(GameData.gear.pack_size) - a.pack.size()


static func fits(a: SimActor, item: Item) -> bool:
	return Item.fits(a.pack, item, int(GameData.gear.pack_size))


static func equip(sim: Simulation, a: SimActor, item_id: int, slot := "") -> void:
	var item := a.find_item(item_id)
	if item == null:
		return
	var slots := a.slots_for(item)
	if slots.is_empty():
		sim._reject(a, "%s can't be worn" % item.title())
		return
	var reason := a.cannot_use(item)
	if reason != "":
		sim._reject(a, reason)
		return
	if not slot in slots:
		slot = slots[0]
		for s in slots:
			if not a.worn.has(s):
				slot = s
				break
	var index := a.pack.find(item)
	var off: Array[String] = [slot]
	if item.def().has("two_handed"):
		off.append("off")
	elif slot == "off" and a.worn.has("main") and a.main_item().def().has("two_handed"):
		off.append("main")
	var removed: Array[Item] = []
	for s in off:
		if a.worn.has(s) and not _shared(a, s):
			removed.append(a.worn[s])
	if room(a) + 1 < removed.size():
		sim._reject(a, "Your pack is full")
		return
	a.pack.remove_at(index)
	for s in off:
		if a.worn.has(s):
			a.worn[s].on = false
			if _shared(a, s):
				a.spare[s] = a.worn[s]
			a.worn.erase(s)
	for i in removed.size():
		a.pack.insert(mini(index + i, a.pack.size()), removed[i])
	a.worn[slot] = item
	a.touch()
	sim._emit("info", {"sound": "loot", "text": "You put on: %s" % item.title()})


static func unequip(sim: Simulation, a: SimActor, slot: String) -> void:
	if not a.worn.has(slot):
		return
	if _shared(a, slot):
		a.worn[slot].on = false
		a.spare[slot] = a.worn[slot]
		a.worn.erase(slot)
		a.touch()
		sim._emit("info", {"text": "%s stays in set 1" % a.spare[slot].title()})
		return
	if room(a) < 1:
		sim._reject(a, "Your pack is full")
		return
	a.worn[slot].on = false
	a.pack.append(a.worn[slot])
	a.worn.erase(slot)
	a.touch()


## In the second set, a piece the first set wears too. Whatever replaces it is for the second set only.
static func _shared(a: SimActor, slot: String) -> bool:
	return a.second and not a.spare.has(slot)


## Changes every piece the other set has something else for. The rest stays on, so nobody ends up without armor.
static func swap_set(sim: Simulation, a: SimActor) -> void:
	var other := a.spare
	a.spare = {}
	for slot: String in other:
		if a.worn.has(slot):
			a.spare[slot] = a.worn[slot]
		a.worn[slot] = other[slot]
	if a.worn.has("off") and a.worn.has("main") and a.main_item().def().has("two_handed"):
		a.spare.off = a.worn.off
		a.worn.erase("off")
	for item: Item in a.spare.values():
		item.on = false
	a.second = not a.second
	a.touch()
	var text := "Set %d on: %s" % [2 if a.second else 1, a.weapon_name()]
	if other.is_empty():
		text = "Set %d on, the same as the other so far. In set 2, whatever you put on is for that set only" % [2 if a.second else 1]
	sim._emit("info", {"sound": "loot", "text": text})


## Uses one supply by id, or the best kind for a pool when only the kind is given.
static func use_item(sim: Simulation, a: SimActor, item_id: int, kind := "", target: SimActor = null) -> void:
	var item := a.find_item(item_id)
	if item == null:
		for i in a.pack:
			if i.is_supply() and i.def().use == kind and (item == null or i.amount() > item.amount()):
				item = i
	if item and (item.def().has("part") or Heist.BOXES.has(item.family)):
		Heist.pack(sim, a, item)
		return
	if item == null or not item.is_supply():
		sim._reject(a, "You have nothing that would help")
		return
	if item.is_ghost():
		_use_ghost(sim, a, item, target if target and target.team == a.team else a)
		return
	if a.cooldowns.has("supply"):
		sim._reject(a, "You used one a moment ago. Wait a little")
		return
	if item.def().use == "scab":
		var old := a.find_buff("scab")
		var strength := int(item.def().get("strength", 0))
		if old and (old.power > strength or old.power == strength and old.ticks_left > GameData.ticks(GameData.routines.scab.duration) / 2):
			sim._reject(a, "The last one is stronger, and still working" if old.power > strength else "The last one is still working")
			return
		if sim.arena and sim.arena.no_magic.has_point(a.pos):
			sim._reject(a, "That doesn't work in this room")
			return
		Item.take(a.pack, item)
		a.cooldowns.supply = GameData.ticks(GameData.gear.use_cooldown)
		a.buffs.assign(a.buffs.filter(func(b: Buff) -> bool: return not b.routine in ["taste", "founders_taste"]))
		sim.apply_buff(a, a, "scab", strength)
		return
	var health: bool = item.def().use == "health"
	if (a.hp >= a.health_max) if health else (a.charge >= a.charge_max):
		sim._reject(a, "You don't need that now")
		return
	if health:
		a.hp = minf(a.health_max, a.hp + item.amount())
	else:
		a.charge = minf(a.charge_max, a.charge + item.amount())
	Item.take(a.pack, item)
	a.cooldowns.supply = GameData.ticks(GameData.gear.use_cooldown)
	sim._emit("info", {"text": "%s: +%d %s" % [item.title(), item.amount(), item.def().use]})


## The dead caster casts once through you, at their own strength. Like any spell it takes over from a weaker one and
## gives way to a stronger one, and then it isn't used up.
static func _use_ghost(sim: Simulation, a: SimActor, item: Item, target: SimActor) -> void:
	var routine: String = item.def().casts
	if a.cooldowns.has("ghost"):
		return
	if sim.arena and (sim.arena.no_magic.has_point(a.pos) or sim.arena.no_magic.has_point(target.pos)):
		sim._reject(a, "That doesn't work in this room")
	elif not target.alive or a.pos.distance_to(target.pos) > GameData.num("friendly_cast_range") or (sim.place and Site.barred(sim, a, target)):
		sim._reject(a, "Out of range")
	elif not (sim.raise_barrier(a, target, item.amount()) if routine == "barrier" else sim.apply_buff(a, target, routine, item.amount(), true)):
		sim._reject(a, "A stronger %s is already active" % GameData.stat_name(routine))
	else:
		Item.take(a.pack, item)
		a.cooldowns.ghost = GameData.ticks(GameData.gear.ghost_cooldown)


## One chip, with all its uses.
static func make_ghost(rng: RandomNumberGenerator, rank: int) -> Item:
	var kinds: Array = GameData.gear.shop.ghosts
	var item := Item.make(kinds[rng.randi_range(0, kinds.size() - 1)], 0 if rank < 6 else 1 if rank < 11 else 2)
	item.count = int(item.def().uses)
	return item


static func drop(sim: Simulation, a: SimActor, item_id: int) -> void:
	var item := a.find_item(item_id)
	if item and item.is_bound():
		sim._reject(a, "%s is yours alone" % item.title())
	elif item:
		a.pack.erase(item)
		var items: Array[Item] = [item]
		place(sim, a.pos, "Dropped by you", items)


## Best gear first, then supplies, with half-full stacks put together.
static func sort(a: SimActor) -> void:
	var full: Array[Item] = []
	for item in a.pack:
		Item.put(full, item)
	a.pack.assign(full)
	var order: Array = GameData.gear.families.keys()
	a.pack.sort_custom(func(x: Item, y: Item) -> bool:
		if x.is_supply() != y.is_supply():
			return y.is_supply()
		if x.is_chip() or y.is_chip():
			return y.is_chip() and not x.is_chip() if x.is_chip() != y.is_chip() else x.chip_level() > y.chip_level() or (x.chip_level() == y.chip_level() and x.id < y.id)
		if x.tier != y.tier:
			return x.tier > y.tier
		if x.family != y.family:
			return order.find(x.family) < order.find(y.family)
		return x.stage < y.stage if x.stage != y.stage else x.id < y.id)


# --- Loot -------------------------------------------------------------------

static func place(sim: Simulation, at: Vector2, label: String, items: Array[Item]) -> void:
	if items.is_empty():
		return
	sim.loot.append({"id": sim.next_loot, "pos": at, "name": label, "items": items,
		"ticks": GameData.ticks(GameData.gear.loot.lasts)})
	sim.next_loot += 1


## What a fallen enemy leaves: now and then one thing it wore, a supply. Often nothing.
static func drop_from(sim: Simulation, e: SimActor) -> void:
	var rules: Dictionary = GameData.gear.loot
	var items: Array[Item] = []
	var tough := e.tier in ["elite", "boss"] or e.variant != ""
	if not e.worn.is_empty() and sim.rng.randf() < float(rules.worn_drop.get("elite" if e.variant and e.tier != "boss" else e.tier, 0.0)):
		var item: Item = (e.worn.values()[sim.rng.randi_range(0, e.worn.size() - 1)] as Item).copy()
		if sim.rng.randf() < float(rules.worn_damaged):
			item.stage = sim.rng.randi_range(1, int(rules.worn_stage_max))
		if sim.rng.randf() < float(GameData.gear.special.elite_chance if tough else GameData.gear.special.chance) * Contracts.mod(sim, "special", 1.0):
			make_special(item, sim.rng)
		items.append(item)
	@warning_ignore("integer_division")
	var tier := clampi(e.enemy_rank / int(rules.ranks_per_tier), 0, GameData.gear.tiers.size() - 1)
	var good := float(GameData.enemies.tiers.get(e.tier, {}).get("good_loot", 0.0))
	for n in floori(good) + (1 if sim.rng.randf() < fmod(good, 1.0) else 0):
		items.append(roll_good(sim.rng, tier))
	if e.tier == "boss" and sim.rng.randf() < float(rules.boss_special):
		var wore := e.worn.values().map(func(i: Item) -> String: return i.family).filter(can_be_special)
		if wore:
			items.append(special_of(sim.rng, wore, tier))
	if e.variant and sim.rng.randf() < float(rules.variant_drop):
		items.append(variant_reward(sim.rng, e.variant, tier))
	if sim.rng.randf() < float(rules.bonus_chance):
		if sim.rng.randf() < float(rules.good_share):
			items.append(roll_good(sim.rng, tier))
		else:
			items.append(Item.make("med_gel" if sim.rng.randf() < 0.6 else "charge_cell", tier))
	if Site.is_boss(sim, e):
		items.append(make_ghost(sim.rng, e.enemy_rank))
	elif e.enemy_rank >= int(rules.ghost_drop_from) and sim.rng.randf() < float(rules.ghost_drop_tough if tough else rules.ghost_drop):
		items.append(make_ghost(sim.rng, e.enemy_rank))  # an Echo or a Haunting, once in a long while
	if Errands.kind(sim) == "heist":
		items.append_array(Heist.spoils(e))
	elif Errands.kind(sim) == "grow":
		items.append_array(Grow.spoils(e))
	elif Errands.kind(sim) == "exchange":
		items.append_array(Exchange.spoils(sim, e))
	if Locker.here(sim):
		items = Locker.as_sold(sim, items)
	place(sim, e.pos, e.display_name, items)


## Every enemy pays a little, straight into the pockets of whoever beat it. A boss pays much more, a guard in the Dims half.
static func pay_for(sim: Simulation, e: SimActor, by: SimActor, mates: Array[SimActor]) -> void:
	var rules: Dictionary = GameData.gear.loot
	@warning_ignore("integer_division")
	var tier := clampi(e.enemy_rank / int(rules.ranks_per_tier), 0, GameData.gear.tiers.size() - 1)
	var times := float(rules.credits_boss if e.tier == "boss" else rules.credits_guard if Surge.is_guard(sim, e) or e.refill else rules.credits_times)
	hand_out(sim, by, mates, maxi(1, roundi(sim.rng.randi_range(int(rules.credits_low[tier]), int(rules.credits_high[tier])) * times * Contracts.mod(sim, "credits", 1.0))))


## Splits credits evenly. The odd ones go to whoever earned them.
static func hand_out(sim: Simulation, by: SimActor, mates: Array[SimActor], credits: int) -> void:
	@warning_ignore("integer_division")
	var part := credits / mates.size()
	for p in mates:
		var money := roundi((part + (credits % mates.size() if p == by else 0)) * p.perk("credits"))
		if money > 0:
			p.credits += money
			sim._emit("loot", {"text": "+%d credits" % money, "actor": p.id})


## Now and then a named variant carries a piece that matches what made it tough.
static func variant_reward(rng: RandomNumberGenerator, variant: String, tier: int) -> Item:
	var item := Item.make(["ring", "belt"][rng.randi_range(0, 1)], tier)
	var stat: String = GameData.enemies.variants.kinds[variant].reward
	item.mods[stat] = most(stat, int(GameData.gear.bonus_high[tier]) + 1)
	if item.family == "belt" and stat in GameData.attributes:  # as the original's belts: five times the bonus
		item.wants[stat] = clampi(int(item.mods[stat]) * 5, int(GameData.gear.rigged.need[0]), int(GameData.gear.rigged.need[1]))
	return item


## A ring or a belt. Necklaces only come from quests and special places, as in the original. Implants could be among it (`implant_share`), but are too strong to drop until they are reworked.
static func roll_good(rng: RandomNumberGenerator, tier: int) -> Item:
	if rng.randf() < float(GameData.gear.loot.implant_share):
		return Item.make(GameData.gear.implants[rng.randi_range(0, GameData.gear.implants.size() - 1)])
	if rng.randf() < float(GameData.gear.chips.good_share):
		var skills: Array = GameData.gear.chips.skills
		return Item.make_chip(skills[rng.randi_range(0, skills.size() - 1)], 1 + rng.randi_range(0, floori(tier / 2.0)))
	var luck := rng.randf()
	if luck < 0.5:
		return Item.make(GameData.gear.rings[rng.randi_range(0, GameData.gear.rings.size() - 1)], tier)
	if luck > 0.5 + float(GameData.gear.loot.belt_share):
		return Item.make("med_gel" if rng.randf() < 0.6 else "charge_cell", tier)
	return rigged_belt(rng, tier * int(GameData.gear.loot.ranks_per_tier) + rng.randi_range(0, int(GameData.gear.loot.ranks_per_tier) - 1))


## The original's random belt, by its formula: more bonuses and bigger ones with rank, and it asks for base attributes to match.
## Health is as rare as there. Stricter than there: no attribute twice, so a belt never beats the rings of its rank by much.
static func rigged_belt(rng: RandomNumberGenerator, rank: int) -> Item:
	var rules: Dictionary = GameData.gear.rigged
	var below := func(n: int) -> int: return rng.randi_range(0, maxi(n - 1, 0))
	var add := func(to: Dictionary, stat: String, amount: int, limits: Array) -> void:
		to[stat] = clampi(int(to.get(stat, 0)) + amount, int(limits[0]), int(limits[1]))
	@warning_ignore_start("integer_division")
	var item := Item.make("rigged_belt", rank / int(GameData.gear.loot.ranks_per_tier))
	var count: int = mini(5, 1 + below.call(rank / 4))
	var open: Array = GameData.attributes.duplicate()  # each attribute once at most
	for n in count:
		var stat: String = open.pop_at(below.call(open.size()))
		var amount: int = (rank / (count + 1) + 3) / 3 + below.call(rank / (count + 1) + 1)
		add.call(item.mods, stat, amount, rules.attribute)
		add.call(item.wants, stat, amount * 5, rules.need)
	count = mini(4, 1 + below.call(rank / 6))
	var skills: Array = GameData.gear.chips.skills
	for n in count:
		var skill: String = skills[below.call(skills.size())]
		var amount: int = (rank / (count + 2) + 4) / 3 + below.call(rank / (count + 2) + 1)
		add.call(item.mods, skill, amount, rules.skill)
	count = mini(3, 1 + below.call(rank / 8))
	for n in count:
		var luck := rng.randf()
		var pool := "health" if luck < float(rules.health_share) else "endurance" if luck < float(rules.endurance_share) else "charge" if luck < float(rules.charge_share) else ""
		var amount: int = below.call(16 + rank / (count + 1))
		if pool:
			add.call(item.mods, pool, amount, rules.pool)
	@warning_ignore_restore("integer_division")
	return item


## The original adds the same to every material: 4 to an attribute, 40 Health. Cheap gear gets less here, none gets more.
static func most(stat: String, amount: int) -> int:
	return mini(amount, int(GameData.gear.special.most.get(stat, GameData.gear.special.most.other)))


## Only weapons, shields, head and body pieces can be special, as in the original.
static func can_be_special(family: String) -> bool:
	var item := Item.make(family)
	return (item.can_wear_out() or item.def().has("blast")) and item.def().slot in GameData.gear.special.slots and not item.is_fixed()


## A special piece out of these families.
static func special_of(rng: RandomNumberGenerator, families: Array, tier: int) -> Item:
	var open := families.filter(can_be_special)
	var item := Item.make(open[rng.randi_range(0, open.size() - 1)], tier)
	make_special(item, rng)
	return item


## Turns plain gear into a named find. Two-handed weapons get double, as they fill two slots.
## As in the original, one in three plain finds has only an ending, and Health, Charge and Endurance are the rare endings.
## `wanted` asks for exactly so many bonuses, up to three.
static func make_special(item: Item, rng: RandomNumberGenerator, wanted := 0) -> void:
	if not can_be_special(item.family):
		return
	var table: Dictionary = GameData.gear.special
	var rolls := func(s: String) -> bool: return not table.only_on.has(s) or item.def().slot in table.only_on[s]
	var prefixes: Array = table.prefixes.keys().filter(rolls)
	var suffixes: Array = table.suffixes.keys().filter(rolls)
	var legendary := wanted == 3 if wanted else rng.randf() < float(table.legendary_share)
	item.affixes.append("" if wanted == 1 or not wanted and not legendary and rng.randf() < float(table.blank_share) else prefixes[rng.randi_range(0, prefixes.size() - 1)])
	for n in (2 if legendary else 1):
		var rare := rng.randf() < float(table.pool_share)
		var open := suffixes.filter(func(s: String) -> bool: return not s in item.affixes and (s in POOLS) == rare)
		item.affixes.append(open[rng.randi_range(0, open.size() - 1)])
	for stat in item.affixes:
		if stat == "":
			continue
		var amount := rng.randi_range(int(GameData.gear.bonus_low[item.tier]), int(GameData.gear.bonus_high[item.tier]))
		if stat in POOLS:
			amount *= int(GameData.gear.bonus_pool_multiplier)
		amount = most(stat, amount)
		if item.def().has("two_handed"):
			amount *= 2
		item.mods[stat] = int(item.mods.get(stat, 0)) + amount


static func add_bonuses(item: Item, rng: RandomNumberGenerator, count: int) -> void:
	for n in count:
		var stat: String = GameData.gear.bonus_stats[rng.randi_range(0, GameData.gear.bonus_stats.size() - 1)]
		var amount := rng.randi_range(int(GameData.gear.bonus_low[item.tier]), int(GameData.gear.bonus_high[item.tier]))
		if stat in ["health", "charge"]:
			amount *= int(GameData.gear.bonus_pool_multiplier)
		item.mods[stat] = int(item.mods.get(stat, 0)) + amount


## Takes everything within reach that fits.
static func take_loot(sim: Simulation, a: SimActor) -> void:
	var found := false
	for i in range(sim.loot.size() - 1, -1, -1):
		var pile: Dictionary = sim.loot[i]
		if a.pos.distance_to(pile.pos) > float(GameData.gear.loot.reach):
			continue
		found = true
		var items: Array[Item] = pile.items
		for item: Item in items.duplicate():
			var had := item.count
			var name := item.label()
			if Item.put(a.pack, item, int(GameData.gear.pack_size)):
				items.erase(item)
				sim._emit("loot", {"text": name, "actor": a.id})
			elif item.count < had:
				sim._emit("loot", {"text": "%s x%d" % [item.title(), had - item.count], "actor": a.id})
		if items.is_empty():
			sim.loot.remove_at(i)
		else:
			sim._reject(a, "Your pack is full")
	if not found:
		sim._reject(a, "Nothing to take here")


# --- Wear and repair --------------------------------------------------------

## A hit wears the weapon and the armor by its full force, whatever the armor stops. A Barrier spares the armor.
static func wear_from_hit(sim: Simulation, a: SimActor, t: SimActor, info: Dictionary, with_weapon: bool) -> void:
	var amount: float = float(info.raw) * float(GameData.gear.wear_per_damage) + float(GameData.gear.wear_flat)
	if with_weapon and a.is_player and a.worn.has("main"):
		wear(sim, a, "main", amount)
	amount -= 2.0 * int(info.barrier) * float(GameData.gear.wear_per_damage)
	if t.is_player and amount > 0.0:
		for slot: String in t.worn.keys():
			if (t.worn[slot] as Item).armor_value() > 0 and sim.rng.randi_range(0, 2) > 0:
				wear(sim, t, slot, amount)


static func wear(sim: Simulation, a: SimActor, slot: String, amount: float) -> void:
	var item: Item = a.worn[slot]
	if not item.can_wear_out():
		return
	item.wear += amount
	if item.wear < item.wear_limit():
		return
	item.wear = 0.0
	item.stage += 1
	if item.stage >= GameData.gear.conditions.size():
		a.worn.erase(slot)
		sim._emit("wear", {"actor": a.id, "text": "Your %s breaks apart" % item.title(), "bad": true})
	else:
		var last: bool = item.stage == GameData.gear.conditions.size() - 1
		sim._emit("wear", {"actor": a.id, "bad": last, "text": "Your %s is now %s%s" % [item.title(), str(item.condition().name).to_lower(), ". Repair it or it will break" if last else ""]})
	a.touch()


## Repairs one item, or with id 0 everything it can. Each try costs endurance and may fail.
static func repair(sim: Simulation, a: SimActor, item_id: int) -> void:
	if a.combat_ticks > 0:
		sim._reject(a, "You can't repair while fighting")
		return
	if not a.knows("repair"):
		sim._reject(a, "Tinker Brask can teach you Repair")
		return
	var list: Array[Item] = []
	for item: Item in a.worn.values() + a.spare.values() + a.pack:
		if item.stage > 0 and item.can_wear_out() and (item.id == item_id or item_id == 0):
			list.append(item)
	if list.is_empty():
		sim._reject(a, "Nothing needs repair")
		return
	var skill := a.skill_total("repair")
	var tried := false
	var reason := ""
	for item in list:
		var power := int(item.tier_data().power)
		if not item.repairable():
			reason = "%s can't be repaired" % item.title()
			continue
		if skill < power:
			reason = "%s needs Repair %d" % [item.title(), power]
			continue
		var cost := power * float(GameData.gear.repair_endurance_share)
		if a.endurance < cost:
			reason = "Not enough endurance to repair"
			continue
		tried = true
		a.endurance -= cost
		var chance := Rules.repair_chance(skill, power)
		if sim.rng.randf() < chance:
			item.stage = 0
			item.wear = 0.0
			sim._emit("info", {"sound": "loot", "text": "Repaired: %s" % item.title()})
		else:
			sim._emit("info", {"text": "Repair failed: %s (%.0f%% chance)" % [item.title(), chance * 100]})
	a.touch()
	if not tried or item_id != 0 and reason != "":
		sim._reject(a, reason)
