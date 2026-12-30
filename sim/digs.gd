class_name Digs
extends RefCounted
## Scrap piles. Some hold what you came for, some hold a hound, the rest is worth a few credits.


static func begin(sim: Simulation) -> void:
	var piles: Array[Dictionary] = []
	for what: String in sim.arena.marks:
		piles.append_array(sim.arena.marks[what])
	sim.place.piles = piles
	sim.place.digs = {}  # who is digging to {pile, left, hp}


static func is_dug(sim: Simulation, pile: Dictionary) -> bool:
	return int(sim.caches.get(pile.key, 0)) > sim.tick


static func near(sim: Simulation, a: SimActor) -> Dictionary:
	if sim.place.digs.has(a.id):
		var d: Dictionary = sim.place.digs[a.id]
		return {"pile": d.pile, "text": "Digging, %d%%" % roundi(100.0 * (1.0 - d.left / float(GameData.ticks(Errands.rules("dig").seconds))))}
	var left: Array[Dictionary] = []
	for pile: Dictionary in sim.place.piles:
		if not is_dug(sim, pile):
			left.append(pile)
	var pile := sim.arena.near(left, a.pos)
	if pile.is_empty():
		return {}
	return {"pile": pile, "text": {"good": "Dig: something glints in there", "hound": "Dig: something in there growls", "junk": "Dig: looks like ordinary parts"}[pile.kind]}


static func use(sim: Simulation, a: SimActor, what: Dictionary) -> void:
	if not sim.place.digs.has(a.id):
		a.attacking = false
		sim.place.digs[a.id] = {"pile": what.pile, "left": GameData.ticks(Errands.rules("dig").seconds), "hp": a.hp}


## Walking off, fighting back or getting hit all stop the digging.
static func step(sim: Simulation) -> void:
	for id: int in sim.place.digs.keys():
		var a := sim.find(id)
		var d: Dictionary = sim.place.digs[id]
		var hit: bool = a != null and a.hp < d.hp - 0.01
		if a == null or not a.alive or hit or a.moving or a.attacking or a.cast_routine != "" or is_dug(sim, d.pile):
			sim.place.digs.erase(id)
			if hit:
				sim._reject(a, "A hit stops your digging")
			continue
		d.hp = a.hp
		d.left -= 1
		if d.left <= 0:
			sim.place.digs.erase(id)
			_finish(sim, a, d.pile)


static func _finish(sim: Simulation, a: SimActor, pile: Dictionary) -> void:
	var rules := Errands.rules("dig")
	sim.caches[pile.key] = sim.tick + GameData.ticks(Quests.back_after(sim.arena.map_id) if pile.kind == "good" else float(rules.refill))
	match str(pile.kind):
		"hound":
			var h: Dictionary = rules.hound
			var ids := sim._place_group(h.tier, int(h.rank), int(h.count), "melee", pile.pos, h.name)
			for id in ids:
				ActorFactory.give_look(sim.find(id), "hound")
			sim._emit("info", {"text": "The pile growls, and gets up"})
			sim._notice(sim.find(ids[0]), a)
		"good":
			var needy := sim.group_of(a).filter(func(p: SimActor) -> bool: return Quests.wants(p, sim.arena.map_id, "dig"))
			if needy:
				for p: SimActor in needy:
					Quests.on_errand(sim, p, "dig")
			else:
				a.credits += int(rules.spare_credits)
				sim._emit("info", {"text": "A good bearing. Brask pays %d credits for a spare" % int(rules.spare_credits)})
		_:
			var items: Array[Item] = []
			if sim.rng.randf() < float(rules.junk_good_chance):
				items.append(Gear.roll_good(sim.rng, 0))
			Gear.place(sim, pile.pos, "Scrap", items)
			Gear.hand_out(sim, a, sim.group_of(a, GameData.num("group_reach")), sim.rng.randi_range(int(rules.junk_credits[0]), int(rules.junk_credits[1])))
			sim._emit("info", {"text": "You find parts worth a few credits"})
