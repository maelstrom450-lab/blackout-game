class_name AmpShop
extends RefCounted
## The vault in the Dim Blocks. It opens for good with your first surge and sells for Amps.
## As with the Black Stronghold's points, what is on offer fits whoever is looking.

const OPEN := "dimblocks vault"


static func rules() -> Dictionary:
	return GameData.gear.amp_shop


## Everything on offer for this person: {key, kind, price, item, text}.
static func offers(a: SimActor) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	@warning_ignore("integer_division")
	var tier := clampi(a.rank() / int(GameData.gear.loot.ranks_per_tier), 0, GameData.gear.tiers.size() - 1)
	for family: String in rules().weapons[a.origin]:
		_gear(out, a, family, "weapon")
	for family: String in ActorFactory.outfit(a.origin, "shield"):
		if GameData.gear.families[family].has("armor") and Gear.can_be_special(family):  # the rest would be plain, and the town sells that
			_gear(out, a, family, "armor")
	for skill: String in GameData.gear.chips.skills:
		if a.knows(skill):
			out.append({"key": "chip " + skill, "kind": "chip", "price": _price("chip", tier), "item": Item.make_chip(skill, tier + 1), "text": ""})
	for family: String in GameData.gear.implants:
		out.append({"key": "implant " + family, "kind": "implant", "price": int(rules().implant), "item": Item.make(family), "text": ""})
	for family: String in ["med_gel", "charge_cell"]:
		out.append({"key": "supply " + family, "kind": "supply", "price": _price("supply", tier), "item": Item.make(family, tier), "text": "You get %d" % int(rules().supply_count)})
	out.append({"key": "credits", "kind": "credits", "price": _price("credits", tier), "item": null, "text": "%d credits" % credits(tier)})
	return out


static func credits(tier: int) -> int:
	return roundi(float(GameData.gear.tiers[tier].price) * float(rules().credits_worth))


## About what someone earns here in so many hours.
static func _price(kind: String, tier: int) -> int:
	return roundi(float(rules().an_hour[tier]) * float(rules().hours[kind]) / 10.0) * 10


## The best of its kind this person can use, if any.
static func _gear(out: Array[Dictionary], a: SimActor, family: String, kind: String) -> void:
	for tier in range(GameData.gear.tiers.size() - 1, Item.lowest(family) - 1, -1):
		var item := Item.make(family, tier)
		if a.cannot_use(item) == "":
			out.append({"key": "gear " + family, "kind": kind, "price": _price(kind, tier), "item": item, "text": "Comes with at least one random bonus"})
			return


static func buy(sim: Simulation, a: SimActor, key: String) -> void:
	var who := sim.arena.near(sim.arena.npcs, a.pos) if sim.arena else {}
	if who.is_empty() or who.role != "amps":
		sim._reject(a, "Nobody here takes Amps")
		return
	if not a.opened.has(OPEN):
		sim._reject(a, "The vault opens after your first surge")
		return
	for o in offers(a):
		if o.key != key:
			continue
		var count := int(rules().supply_count) if o.kind == "supply" else 1 if o.item else 0
		if o.item:
			o.item.count = count
		if a.amps < int(o.price):
			sim._reject(a, "You need %d Amps" % o.price)
		elif o.item and not Gear.fits(a, o.item):
			sim._reject(a, "Your pack is full")
		else:
			a.amps -= int(o.price)
			var name: String = o.text
			if o.kind == "credits":
				@warning_ignore("integer_division")
				a.credits += credits(clampi(a.rank() / int(GameData.gear.loot.ranks_per_tier), 0, 5))
			else:
				if o.kind in ["weapon", "armor"]:
					Gear.make_special(o.item, sim.rng)
				name = o.item.label()
				Item.put(a.pack, o.item)
			sim._emit("info", {"sound": "coins", "text": "Bought %s for %d Amps" % [name, o.price]})
		return
	sim._reject(a, "That is not on offer")
