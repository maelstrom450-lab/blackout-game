class_name Trade
extends RefCounted
## Shop, storage and smith. Each needs its person within reach.


## Where you can buy and sell.
const COUNTERS: Array[String] = ["shop", "medium"]


static func handle(sim: Simulation, a: SimActor, c: SimCommand) -> bool:
	match c.type:
		SimCommand.Type.BUY:
			if _with(sim, a, COUNTERS):
				buy(sim, a, c.key, c.amount)
		SimCommand.Type.SELL:
			if _with(sim, a, COUNTERS):
				sell(sim, a, a.find_item(c.amount), c.key == "all")
		SimCommand.Type.SELL_WORSE:
			if _with(sim, a, COUNTERS):
				for item in worse(a):
					sell(sim, a, item)
		SimCommand.Type.STORE:
			if _with(sim, a, "storage"):
				if c.key == "all":
					store_all(sim, a)
				else:
					store(sim, a, c.amount)
		SimCommand.Type.UNSTORE:
			if _with(sim, a, "storage"):
				unstore(sim, a, c.amount)
		SimCommand.Type.HONE:
			if _with(sim, a, "smith"):
				hone(sim, a, c.amount, c.key)
		SimCommand.Type.CHIP_SET:
			if _with(sim, a, "smith"):
				set_chip(sim, a, a.find_item(c.amount), owned(a, c.target_id))
		SimCommand.Type.CHIP_MERGE:
			if _with(sim, a, "smith"):
				merge_chips(sim, a, a.find_item(c.amount), a.find_item(c.target_id))
		SimCommand.Type.CHIP_MERGE_ALL:
			if _with(sim, a, "smith"):
				merge_all(sim, a)
		SimCommand.Type.CHIP_TUNE:
			if _with(sim, a, "smith"):
				tune_chip(sim, a, a.find_item(c.amount), c.key)
		_:
			return false
	Quests.recount(a)
	return true


static func _with(sim: Simulation, a: SimActor, role: Variant) -> bool:
	var who := sim.arena.near(sim.arena.npcs, a.pos) if sim.arena else {}
	if who.is_empty() or not (who.role in role if role is Array else who.role == role):
		sim._reject(a, "Nobody here can help with that")
		return false
	return true


# --- Shop -------------------------------------------------------------------

## Haggle moves both prices toward the item's real worth.
static func _haggle(a: SimActor) -> float:
	return clampf(a.skill_total("haggle") / float(GameData.gear.haggle_full_at), 0.0, 1.0)


static func buy_price(item: Item, a: SimActor, arena: Arena = null) -> int:
	var markup := float(arena.data.trader.markup) if arena and arena.data.has("trader") else float(GameData.gear.shop.sell_multiplier)
	return maxi(1, ceili(item.price() * lerpf(markup, 1.0, _haggle(a))))


## Gels and cells drop so often that shops pay only a fifth of what they pay for anything else.
## With the original's numbers: a shop sells for twice the worth and pays half, and 300 Haggle closes the gap.
static func sell_price(item: Item, a: SimActor) -> int:
	var shop: Dictionary = GameData.gear.shop
	var share := float(shop.supply_share) if item.family in shop.supplies else 1.0
	return maxi(1, floori(item.price() * lerpf(shop.buy_multiplier, 1.0, _haggle(a)) * share + 0.0001))


## Fresh stock always on offer: supplies up to your rank, and gear up to one tier past what you can use,
## so there is always something to train for. Nothing for skills you can't learn.
static func stock(a: SimActor, arena: Arena = null) -> Array[Item]:
	if arena and arena.near(arena.npcs, a.pos).get("role", "") == "medium":
		return ghosts()
	var best := int(arena.data.trader.tier_max) if arena and arena.data.has("trader") else int(GameData.gear.shop.gear_tier_max)
	var out: Array[Item] = []
	@warning_ignore("integer_division")
	var most := clampi(a.rank() / int(GameData.gear.loot.ranks_per_tier), 0, GameData.gear.tiers.size() - 1)
	for family: String in GameData.gear.shop.stock:
		var supply: bool = GameData.gear.families[family].has("use")
		var single: bool = GameData.gear.families[family].has("single")
		if GameData.gear.families[family].get("needs", "") in GameData.origins[a.origin].get("not_sold", []):
			continue
		for tier in range(0, (0 if single else most if supply else best) + 1):
			var item := Item.make(family, tier)
			if item.need_skill() != "" and not a.knows(item.need_skill()):
				break
			out.append(item)
			if a.cannot_use(item) != "":
				break
	return out


## What the Medium sells: every chip whole, with all its uses.
static func ghosts() -> Array[Item]:
	var out: Array[Item] = []
	for family: String in GameData.gear.shop.ghosts:
		for tier in int(GameData.gear.shop.ghost_tier_max) + 1:
			var item := Item.make(family, tier)
			item.count = int(item.def().uses)
			out.append(item)
	return out


## Buys fresh stock by "family tier", or "family tier count" for several of what stacks, or something another customer sold by its id.
static func buy(sim: Simulation, a: SimActor, key: String, item_id: int) -> void:
	var item: Item = null
	var price := 0
	var parts := key.split(" ")
	var count := clampi(int(parts[2]), 1, Item.stack_size()) if parts.size() == 3 else 1
	key = " ".join(parts.slice(0, 2))
	for offer in sim.resale:
		if item_id != 0 and offer.item.id == item_id:
			item = offer.item
			price = offer.price
	if item == null:
		for fresh in stock(a, sim.arena):
			if key == "%s %d" % [fresh.family, fresh.tier]:
				item = fresh
				price = buy_price(fresh, a, sim.arena)
				# As many as you can pay for and carry.
				if fresh.stacks():
					var lot := int(fresh.def().get("uses", 1))
					@warning_ignore("integer_division")
					fresh.count = lot * clampi(a.credits / (price * lot), 1, clampi(count, 1, Item.stack_size() / lot))
					while fresh.count > lot and not Gear.fits(a, fresh):
						fresh.count -= lot
					price *= fresh.count
	if item == null:
		sim._reject(a, "That is no longer for sale")
	elif a.credits < price:
		sim._reject(a, "You need %d credits" % price)
	elif not Gear.fits(a, item):
		sim._reject(a, "Your pack is full")
	else:
		var name := item.label()
		a.credits -= price
		Item.put(a.pack, item)
		sim.resale = sim.resale.filter(func(o: Dictionary) -> bool: return o.item != item)
		sim._emit("info", {"sound": "coins", "text": "Bought %s for %d credits" % [name, price]})
		Glowcaps.mix(sim, a)


## What you sell can be bought back at the same price until you leave the station. Sells one of a stack, or all of it.
static func sell(sim: Simulation, a: SimActor, item: Item, whole := false) -> void:
	if item == null:
		return
	var price := sell_price(item, a)
	if whole or item.count == 1:
		price *= item.count
		a.pack.erase(item)
	else:
		var one := item.copy()
		one.count = 1
		item.count -= 1
		item = one
	a.credits += price
	sim.resale.push_front({"item": item, "price": price})
	if sim.resale.size() > int(GameData.gear.shop.resale_max):
		sim.resale.pop_back()
	sim._emit("info", {"sound": "coins", "text": "Sold %s for %d credits" % [item.label(), price]})


## Plain gear in the pack that is no better than what you wear in the same place.
static func worse(a: SimActor) -> Array[Item]:
	var out: Array[Item] = []
	for item in a.pack:
		if not item.can_wear_out() or not item.mods.is_empty():
			continue
		var slot := item.slots()[0]
		if a.worn.has(slot) and (a.worn[slot] as Item).tier >= item.tier:
			out.append(item)
	return out


# --- Storage ----------------------------------------------------------------

static func store(sim: Simulation, a: SimActor, item_id: int) -> void:
	var item := a.find_item(item_id)
	if item == null:
		return
	if Item.put(a.storage, item, int(GameData.gear.storage.pages) * int(GameData.gear.storage.page_size)):
		a.pack.erase(item)
	else:
		sim._reject(a, "Your storage is full")


## Everything you wear, in both sets, and everything you carry.
static func store_all(sim: Simulation, a: SimActor) -> void:
	var most := int(GameData.gear.storage.pages) * int(GameData.gear.storage.page_size)
	var count := 0
	for from: Dictionary in [a.worn, a.spare]:
		for slot: String in from.keys():
			if Item.put(a.storage, from[slot], most):
				from.erase(slot)
				count += 1
	for item: Item in a.pack.duplicate():
		if Item.put(a.storage, item, most):
			a.pack.erase(item)
			count += 1
	Locker._settle(a)
	if Paths.would_lose(a) > 0:
		sim._reject(a, "Your storage is full. You still have %d items on you" % Paths.would_lose(a))
	else:
		a.second = false
		sim._emit("info", {"text": "The Locker clerk keeps all %d items. You have only your credits on you" % count})


static func unstore(sim: Simulation, a: SimActor, item_id: int) -> void:
	var item := a.find_item(item_id, a.storage)
	if item == null:
		return
	if Item.put(a.pack, item, int(GameData.gear.pack_size)):
		a.storage.erase(item)
	else:
		sim._reject(a, "Your pack is full")


# --- Echo chips -------------------------------------------------------------

## Something worn or in the pack.
static func owned(a: SimActor, item_id: int) -> Item:
	for i: Item in a.worn.values() + a.pack:
		if i.id == item_id:
			return i
	return null


## Why this chip can't go into this item, or "".
static func chip_blocked(chip: Item, gear: Item) -> String:
	if chip == null or not chip.is_chip() or gear == null or gear.is_chip() or gear.is_supply():
		return "Echo Chips only go into gear"
	if gear.is_fixed():
		return "Nothing can be added to a %s" % gear.title()
	if not chip.chip_skill() in GameData.gear.chips.skills:
		return "%s chips no longer work. Tune it to another skill, for free" % GameData.bonus_name(chip.chip_skill())
	if gear.mods.has("chip"):
		return "%s already holds a chip" % gear.title()
	if chip.chip_level() > gear.chip_limit():
		return "%s holds chips up to level %d" % [gear.title(), gear.chip_limit()]
	return ""


static func set_chip(sim: Simulation, a: SimActor, chip: Item, gear: Item) -> void:
	var reason := chip_blocked(chip, gear)
	if reason != "":
		sim._reject(a, reason)
		return
	a.pack.erase(chip)
	gear.mods[chip.chip_skill()] = int(gear.mods.get(chip.chip_skill(), 0)) + chip.chip_level()
	gear.mods.chip = 1
	a.touch()
	sim._emit("info", {"text": "%s set into %s" % [chip.title(), gear.title()]})


## Two chips of one level become one a level higher, with the first one's skill.
static func merge_chips(sim: Simulation, a: SimActor, first: Item, second: Item, quiet := false) -> bool:
	if first == null or second == null or first == second or not first.is_chip() or not second.is_chip():
		return false
	if first.chip_level() != second.chip_level() or first.chip_level() >= int(GameData.gear.chips.level_max):
		if not quiet:
			sim._reject(a, "Merge two chips of the same level, below %d" % int(GameData.gear.chips.level_max))
		return false
	var made := Item.make_chip(first.chip_skill(), first.chip_level() + 1)
	a.pack[a.pack.find(first)] = made
	a.pack.erase(second)
	sim._emit("info", {"text": "Merged into %s" % made.title()})
	return true


## Merges every pair with the same level and skill.
static func merge_all(sim: Simulation, a: SimActor) -> void:
	var again := true
	while again:
		again = false
		for x in a.pack:
			for y in a.pack:
				if x != y and x.is_chip() and y.is_chip() and x.mods == y.mods and merge_chips(sim, a, x, y, true):
					again = true
					break
			if again:
				break


static func tune_price(chip: Item) -> int:
	if not chip.chip_skill() in GameData.gear.chips.skills:
		return 0
	return int(GameData.gear.chips.tune_price) * chip.chip_level() * chip.chip_level()


static func tune_chip(sim: Simulation, a: SimActor, chip: Item, skill: String) -> void:
	if chip == null or not chip.is_chip() or not skill in GameData.gear.chips.skills or skill == chip.chip_skill():
		return
	if a.credits < tune_price(chip):
		sim._reject(a, "You need %d credits" % tune_price(chip))
		return
	a.credits -= tune_price(chip)
	chip.mods = {skill: chip.chip_level()}
	sim._emit("info", {"text": "Tuned to %s" % chip.title()})


# --- Smith ------------------------------------------------------------------

static func hone_price(item: Item) -> int:
	return int(GameData.gear.hone.price_flat) + ceili(item.price() * float(GameData.gear.hone.price_share))


## Each weapon, shield, gun or armor piece can be honed once.
static func can_hone(item: Item) -> bool:
	return not GameData.gear.hone.choices.is_empty() and item.can_wear_out() and not item.is_fixed() and not item.mods.has("honed")


static func hone(sim: Simulation, a: SimActor, item_id: int, choice: String) -> void:
	var item := owned(a, item_id)
	if item == null or not GameData.gear.hone.choices.has(choice):
		return
	if not can_hone(item):
		sim._reject(a, "%s can't be honed again" % item.title())
	elif a.credits < hone_price(item):
		sim._reject(a, "You need %d credits" % hone_price(item))
	else:
		a.credits -= hone_price(item)
		var mods: Dictionary = GameData.gear.hone.choices[choice].mods
		for mod: String in mods:
			item.mods[mod] = int(item.mods.get(mod, 0)) + int(mods[mod])
		item.mods.honed = 1
		a.touch()
		sim._emit("info", {"text": "Honed %s: %s" % [item.title(), GameData.gear.hone.choices[choice].name]})
