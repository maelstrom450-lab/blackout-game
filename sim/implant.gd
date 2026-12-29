class_name Implant
extends RefCounted
## The one implant Tinker Brask builds for each person: a main attribute that grows step by step, for Ghostglass and credits.
## Nobody can sell or drop it, and each step asks for a rank to wear, as rings do. Numbers are in gear.json under "implant".

const FAMILY := "brask_implant"


static func steps() -> Array:
	return GameData.gear.implant.steps


## The one this person has, wherever it is, or null.
static func of(a: SimActor) -> Item:
	for i: Item in a.worn.values() + a.spare.values() + a.pack + a.storage:
		if i.family == FAMILY:
			return i
	return null


static func stat_of(item: Item) -> String:
	return item.mods.keys()[0] if item and item.mods else ""


## How many steps have been built, from 1.
static func level(item: Item) -> int:
	return steps().filter(func(s: Dictionary) -> bool: return int(s.gives) <= int(item.mods.get(stat_of(item), 0))).size() if item else 0


## What Brask would do for this person with this attribute: {do, stat, gives, glass, count, credits, rank}, or {} when it is finished.
## Another attribute than the one it has costs the credits of the last step again, but no glass.
static func offer(a: SimActor, stat: String) -> Dictionary:
	var item := of(a)
	var at := level(item)
	var changes := item != null and stat != stat_of(item)
	if not changes and at >= steps().size():
		return {}
	var out: Dictionary = steps()[at - 1 if changes else at].duplicate()
	out.merge({"do": "change" if changes else "raise" if item else "build", "stat": stat})
	if changes:
		out.count = 0
	return out


## Why Brask can't do that now, or "".
static func blocked(a: SimActor, what: Dictionary) -> String:
	if what.is_empty():
		return "It is as strong as it gets"
	if a.rank() < int(what.rank):
		return "Needs rank %s" % GameData.rank_names[int(what.rank)]
	if Exchange.glass(a, int(what.glass)) < int(what.count):
		return "You need %d %s in your pack" % [int(what.count), glass_name(what)]
	if a.credits < int(what.credits):
		return "You need %d credits" % int(what.credits)
	if what.do == "build" and not Gear.fits(a, Item.make(FAMILY)):
		return "Your pack is full"
	return ""


static func glass_name(what: Dictionary) -> String:
	return GameData.gear.families.ghostglass.names[int(what.glass)]


static func work(sim: Simulation, a: SimActor, stat: String) -> void:
	if not stat in GameData.attributes:
		return
	var what := offer(a, stat)
	var reason := blocked(a, what)
	if reason != "":
		sim._reject(a, reason)
		return
	Exchange._spend(a, int(what.glass), int(what.count))
	a.credits -= int(what.credits)
	var item := of(a)
	if item == null:
		item = Item.make(FAMILY)
		a.pack.append(item)
	item.mods = {stat: int(what.gives)}
	a.touch()
	sim._emit("info", {"sound": "buff", "actor": a.id, "text": "Tinker Brask %s your implant: +%d %s" % [{"build": "built", "raise": "improved", "change": "rewired"}[what.do], int(what.gives), GameData.stat_name(stat)]})
