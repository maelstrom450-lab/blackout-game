class_name Loom
extends RefCounted
## A machine that imprints an attribute on gear, or overloads it and hopes. Once each for every item.


## Switched off until it is balanced again: +2 on every piece for a few credits was far too much.
static func is_off() -> bool:
	return GameData.gear.loom.get("off", false)


static func price(item: Item, kind: String) -> int:
	var rules: Dictionary = GameData.gear.loom[kind]
	return int(rules.price_flat) + roundi(item.price() * float(rules.price_share))


## Why this can't be done to an item, or "".
static func blocked(a: SimActor, item: Item, kind: String) -> String:
	if is_off():
		return "The Loom is out of order"
	if item == null or item.slots().is_empty():
		return "Choose something you can wear"
	if item.is_fixed():
		return "Nothing can be added to a %s" % item.title()
	if item.mods.has("imprinted" if kind == "imprint" else "overloaded"):
		return "Already imprinted" if kind == "imprint" else "Already overloaded"
	return "" if a.credits >= price(item, kind) else "Not enough credits"


static func use(sim: Simulation, a: SimActor, item: Item, choice: String) -> void:
	var who := sim.arena.near(sim.arena.npcs, a.pos) if sim.arena else {}
	var kind := "overload" if choice == "overload" else "imprint"
	var reason := blocked(a, item, kind)
	if who.is_empty() or who.role != "loom":
		reason = "The Loom is in Lantern Ward"
	elif kind == "imprint" and not GameData.attributes.has(choice):
		reason = "Choose an attribute"
	if reason != "":
		sim._reject(a, reason)
		return
	a.credits -= price(item, kind)
	if kind == "imprint":
		var amount := int(GameData.gear.loom.imprint.amount)
		item.mods.imprinted = 1
		item.mods[choice] = int(item.mods.get(choice, 0)) + amount
		sim._emit("info", {"sound": "buff", "text": "Imprinted %s: +%d %s" % [item.title(), amount, GameData.stat_name(choice)]})
	else:
		item.mods.overloaded = 1
		_overload(sim, item)
	a.touch()


static func _overload(sim: Simulation, item: Item) -> void:
	var roll := sim.rng.randf()
	for o: Dictionary in GameData.gear.loom.overload.outcomes:
		roll -= float(o.chance)
		if roll >= 0.0:
			continue
		if o.has("bonuses"):
			Gear.add_bonuses(item, sim.rng, int(o.bonuses))
		# The last stage before breaking is as far as this goes.
		if o.has("wear") and item.can_wear_out():
			item.stage = maxi(item.stage, mini(item.stage + 1, GameData.gear.conditions.size() - 2))
		sim._emit("info", {"sound": "buff", "text": "Overloaded %s: %s" % [item.title(), o.text]})
		return
	sim._emit("info", {"sound": "buff", "text": "Overloaded %s: nothing" % item.title()})
