class_name Exchange
extends RefCounted
## The Dead Exchange: take the ghostglass, beat the guardian for a ring band, and have Professor Crumb make a ring of them.
## Everyone has glass of their own, so nobody in a group takes it from the others.
## Numbers are in gear.json under "exchange", and with each ring.


static func rules() -> Dictionary:
	return GameData.gear.exchange


# --- Glass ----------------------------------------------------------------------

## Which floor this is, from 0.
static func floor_of(arena: Arena) -> int:
	return int(arena.data.get("lift", 1)) - 1


static func _key(spot: Dictionary, a: SimActor) -> String:
	return "%s %d" % [spot.key, a.id]


static func is_there(sim: Simulation, a: SimActor, spot: Dictionary) -> bool:
	return int(sim.caches.get(_key(spot, a), 0)) <= sim.tick


static func near(sim: Simulation, a: SimActor) -> Dictionary:
	var left := (sim.arena.marks.glass as Array[Dictionary]).filter(func(s: Dictionary) -> bool: return is_there(sim, a, s))
	var spot := sim.arena.near(left, a.pos) if left else {}
	return {} if spot.is_empty() else {"do": "glass", "n": spot.index, "text": "Take the Ghostglass"}


static func use(sim: Simulation, a: SimActor, what: Dictionary) -> void:
	var item := Item.make("ghostglass", floor_of(sim.arena))
	var name := item.title()
	if not Gear.fits(a, item):
		sim._reject(a, "Your pack is full")
		return
	Item.put(a.pack, item, int(GameData.gear.pack_size))
	sim.caches[_key(sim.arena.marks.glass[what.n], a)] = sim.tick + GameData.ticks(rules().refill)
	sim._emit("loot", {"text": name, "actor": a.id})


static func notes(sim: Simulation, a: SimActor) -> Array[String]:
	var all: Array = sim.arena.marks.glass
	var left := all.filter(func(s: Dictionary) -> bool: return is_there(sim, a, s)).size()
	return ["Ghostglass left on this floor: %d of %d" % [left, all.size()]]


static func spots(sim: Simulation, a: SimActor) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s: Dictionary in sim.arena.marks.glass:
		if is_there(sim, a, s):
			out.append({"pos": s.pos, "on": true, "color": GameData.gear.families.ghostglass.hues[floor_of(sim.arena)]})
	return out


## The guardian always leaves a band, one for each player who is there.
static func spoils(sim: Simulation, e: SimActor) -> Array[Item]:
	var out: Array[Item] = []
	if e.tier == "boss":
		for p in Errands.players(sim):
			if p.pos.distance_to(e.pos) <= GameData.num("group_reach"):
				Item.put(out, Item.make(rules().bands[floor_of(sim.arena)]))
		if out.is_empty():
			out.append(Item.make(rules().bands[floor_of(sim.arena)]))
	return out


# --- Professor Crumb ------------------------------------------------------------

static func _with_crumb(sim: Simulation, a: SimActor) -> bool:
	var who := sim.arena.near(sim.arena.npcs, a.pos) if sim.arena else {}
	if who.get("role", "") == "glass":
		return true
	sim._reject(a, "Only Professor Crumb can do that")
	return false


static func glass(a: SimActor, tier: int) -> int:
	return Item.total(a.pack, func(i: Item) -> bool: return i.family == "ghostglass" and i.tier == tier)


static func _spend(a: SimActor, tier: int, count: int) -> void:
	for i: Item in a.pack.duplicate():
		while count > 0 and i in a.pack and i.family == "ghostglass" and i.tier == tier:
			Item.take(a.pack, i)
			count -= 1


## Glass into a gem of any kind you like. The key is the kind, the amount is the recipe.
static func make_gem(sim: Simulation, a: SimActor, kind: String, n: int) -> void:
	if not _with_crumb(sim, a) or not rules().gems.has(kind) or n < 0 or n >= rules().recipes.size():
		return
	var r: Dictionary = rules().recipes[n]
	if glass(a, int(r.glass)) < int(r.count):
		sim._reject(a, "That takes %d %s" % [int(r.count), GameData.gear.families.ghostglass.names[int(r.glass)]])
		return
	var made := Item.make("ghost_gem", int(r.size))
	made.gem = kind
	var name := made.title()
	_spend(a, int(r.glass), int(r.count))
	if not Gear.fits(a, made):  # a bigger stack may not free a slot
		var back := Item.make("ghostglass", int(r.glass))
		back.count = int(r.count)
		Item.put(a.pack, back)
		sim._reject(a, "Your pack is full")
		return
	Item.put(a.pack, made)
	sim._emit("info", {"sound": "buff", "actor": a.id, "text": "Professor Crumb made you a %s" % name})
	sim._emit("transmute", {"actor": a.id, "color": rules().gems[kind]})


## Why this gem can't go into this band, or "".
static func set_blocked(band: Item, gem: Item) -> String:
	if band == null or gem == null or not band.def().has("makes_ring") or gem.family != "ghost_gem":
		return "That takes a band and a gem"
	var sizes: Array = GameData.gear.families[band.def().makes_ring].sizes
	if not sizes.any(func(s: float) -> bool: return int(s) == gem.tier):
		return "A %s doesn't fit into a %s" % [gem.title(), band.title()]
	return ""


## The ring those two make.
static func ring(band: Item, gem: Item) -> Item:
	var made := Item.make(band.def().makes_ring, gem.tier - int(GameData.gear.families[band.def().makes_ring].sizes[0]))
	made.gem = gem.gem
	made.charge = GameData.ticks(rules().charge)
	return made


static func set_gem(sim: Simulation, a: SimActor, band: Item, gem: Item) -> void:
	if not _with_crumb(sim, a):
		return
	var reason := set_blocked(band, gem)
	if reason == "" and band.count > 1 and gem.count > 1 and Gear.room(a) < 1:
		reason = "Your pack is full"
	if reason != "":
		sim._reject(a, reason)
		return
	var made := ring(band, gem)
	Item.take(a.pack, band)
	Item.take(a.pack, gem)
	a.pack.append(made)
	sim._emit("info", {"sound": "loot", "actor": a.id, "text": "You have a new ring: %s" % made.title()})
	sim._emit("transmute", {"actor": a.id, "color": rules().gems[made.gem]})


# --- Rings that switch on ---------------------------------------------------------

## On for the bigger bonus, off to save its power. An empty one takes a piece of glass from your pack, the dimmest first.
static func flip(sim: Simulation, a: SimActor, item: Item) -> void:
	if item == null or not item.def().has("sizes"):
		return
	if not item in a.worn.values():
		sim._reject(a, "Put the ring on first")
		return
	if not item.on and item.charge <= 0:
		var spare: Item = null
		for i in a.pack:
			if i.family == "ghostglass" and (spare == null or i.tier < spare.tier):
				spare = i
		if spare == null:
			sim._reject(a, "The ring is out of power. A piece of Ghostglass refills it")
			return
		var used := spare.title()
		Item.take(a.pack, spare)
		item.charge = GameData.ticks(rules().charge)
		sim._emit("info", {"actor": a.id, "text": "The ring takes a piece of %s" % used})
	item.on = not item.on
	a.touch()
	sim._emit("info", {"sound": "buff", "actor": a.id, "text": "%s is %s" % [item.title(), "on: +%d" % item._from_gem(true) if item.on else "off"]})


## Every tick for a player. Nothing runs down where nobody can fight.
static func run_down(sim: Simulation, a: SimActor) -> void:
	for slot: String in ["ring_left", "ring_right"]:
		var item: Item = a.worn.get(slot)
		if item == null or not item.on or (sim.arena and sim.arena.is_safe(a.pos)):
			continue
		item.charge -= 1
		if item.charge <= 0:
			item.charge = 0
			item.on = false
			a.touch()
			sim._emit("wear", {"actor": a.id, "bad": true, "text": "%s is out of power. Switch it on again to use a piece of Ghostglass" % item.title()})
