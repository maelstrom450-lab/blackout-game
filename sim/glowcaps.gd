class_name Glowcaps
extends RefCounted
## Glowing mushrooms in the ward's quiet corners. Eat one raw, or carry an empty vial and it becomes a proper supply.


static func all(arena: Arena) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for kind: String in ["red_cap", "blue_cap"]:
		out.append_array(arena.marks.get(kind, []))
	return out


static func is_ripe(sim: Simulation, cap: Dictionary) -> bool:
	return int(sim.caches.get(cap.key, 0)) <= sim.tick


static func near(sim: Simulation, a: SimActor) -> Dictionary:
	var ripe := all(sim.arena).filter(func(c: Dictionary) -> bool: return is_ripe(sim, c))
	return sim.arena.near(ripe, a.pos) if ripe else {}


static func use_text(a: SimActor, cap: Dictionary) -> String:
	var def: Dictionary = GameData.gear.families[cap.kind]
	if _find(a, "vial"):
		return "Pick %s, makes a %s" % [def.name, Item.make(def.makes).title()]
	return "Pick %s: +%d %s" % [def.name, int(def.amount[0]), def.use]


static func pick(sim: Simulation, a: SimActor) -> void:
	var cap := near(sim, a) if sim.arena else {}
	if cap.is_empty():
		return
	var item := Item.make(cap.kind)
	var vial := _find(a, "vial")
	var filled := vial != null and (vial.count == 1 or Gear.fits(a, Item.make(item.def().makes)))
	if not filled and not Gear.fits(a, item):
		sim._reject(a, "Your pack is full")
		return
	sim.caches[cap.key] = sim.tick + GameData.ticks(GameData.world.glowcaps.refill)
	if filled:
		_fill(sim, a, item, vial)
	else:
		Item.put(a.pack, item)
		sim._emit("info", {"text": "%s. Eat it, or bring it an Empty Vial" % item.title(), "actor": a.id})


## Every cap you carry goes into an empty vial, as long as there are vials.
static func mix(sim: Simulation, a: SimActor) -> bool:
	var made := false
	for cap: Item in a.pack.duplicate():
		while cap.def().has("makes") and cap in a.pack:
			var vial := _find(a, "vial")
			if vial == null or (cap.count > 1 and vial.count > 1 and not Gear.fits(a, Item.make(cap.def().makes))):
				break
			Item.take(a.pack, cap)
			_fill(sim, a, cap, vial)
			made = true
	return made


static func _fill(sim: Simulation, a: SimActor, cap: Item, vial: Item) -> void:
	var supply := Item.make(cap.def().makes)
	Item.take(a.pack, vial)
	Item.put(a.pack, supply)
	sim._emit("info", {"text": "%s and a vial make a %s" % [cap.title(), supply.title()], "actor": a.id})


static func _find(a: SimActor, family: String) -> Item:
	for i in a.pack:
		if i.family == family:
			return i
	return null
