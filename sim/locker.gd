class_name Locker
extends RefCounted
## The last lab: only credits get in, so everything else has to be in storage first, and no magic passes the last door.
## Should anyone still come in with something, it waits at the door until they leave.


const KEY := "keeper"  # the doors of his room
const HOLD := 3.0  # meters: an open door waits for someone this close
const CLEAR := 14.0  # and nobody may be hunting you this close when you open it
const STEP_IN := 0.9  # meters from the middle of the light


## Why someone may not go in yet, or "".
static func not_bare(a: SimActor) -> String:
	var many := Paths.would_lose(a)
	return "" if many == 0 else "Only credits may pass. Bank %s with the Locker clerk in the Station first" % ("your last item" if many == 1 else "your %d items" % many)


static func leave_gear(sim: Simulation, a: SimActor) -> void:
	if not sim.actors.any(func(p: SimActor) -> bool: return p.is_player and p != a):
		for key: String in sim.cleared.keys():
			if key.begins_with(sim.arena.map_id + " "):
				sim.cleared.erase(key)  # whoever left starts over
	if not a.left.is_empty():
		return
	if Paths.would_lose(a) == 0:
		sim._emit("info", {"text": "Nothing but your credits came through. The trader sells what you need"})
		return
	a.left = {"worn": a.worn, "spare": a.spare, "second": a.second, "pack": a.pack}
	a.worn = {}
	a.spare = {}
	a.second = false
	a.pack = []
	_settle(a)
	sim._emit("info", {"text": "Your gear stays at the door until you leave. The trader sells what you need"})


static func here(sim: Simulation) -> bool:
	return sim.arena != null and sim.arena.data.has("leave_gear")


## Enemies in there drop only what the trader sells: his kinds, his tiers, and nothing special about them.
static func as_sold(sim: Simulation, items: Array[Item]) -> Array[Item]:
	var out: Array[Item] = []
	@warning_ignore("integer_division")
	var supplies := int(sim.arena.data.ranks[1]) / int(GameData.gear.loot.ranks_per_tier)
	for item in items:
		if item.family in GameData.gear.shop.stock and item.tier <= int(sim.arena.data.trader.tier_max if not item.stacks() else supplies):
			var plain := Item.make(item.family, item.tier)
			plain.stage = item.stage
			out.append(plain)
	return out


## Whoever dies in there wakes up at the Station with their own things. What they bought or found inside is gone.
static func lost(sim: Simulation, a: SimActor) -> void:
	a.worn = {}
	a.spare = {}
	a.pack = []
	var had := not a.left.is_empty()
	give_back(a)
	_settle(a)
	sim._emit("info", {"text": "You wake up at the Station%s. What you bought behind the Threshold is gone" % (" with your own gear" if had else ". Your own things are with the Locker clerk")})
	sim.send_home(a)


## Your own things go back where they were. What you bought or found inside goes to the pack, or to storage if that is full.
static func give_back(a: SimActor) -> void:
	a.said_yes = false
	if a.left.is_empty():
		return
	var extra: Array = a.worn.values() + a.spare.values() + a.pack
	a.worn = a.left.worn
	a.spare = a.left.spare
	a.second = a.left.second
	a.pack = a.left.pack
	a.left = {}
	for item: Item in extra:
		if not Item.put(a.pack, item, int(GameData.gear.pack_size)) and not Item.put(a.storage, item, int(GameData.gear.storage.pages) * int(GameData.gear.storage.page_size)):
			a.pack.append(item)
	_settle(a)


static func _settle(a: SimActor) -> void:
	a.touch()
	a.hp = minf(a.hp, a.health_max)
	a.charge = minf(a.charge, a.charge_max)


## The last door: no magic gets through. Buffs and Barrier are gone, and a drone shuts down. Inside you can cast and build again.
static func at_door(sim: Simulation, a: SimActor) -> void:
	var inside := sim.arena.no_magic.has_point(a.pos)
	if inside == a.past_door:
		return
	a.past_door = inside
	if not inside:
		return
	var owner := sim.find(a.owner_id)
	if owner:
		a.alive = false
		owner.drone_out = false
		sim._emit("info", {"text": "Your drone shuts down at the door. You can build another one inside"})
		return
	a.buffs = []
	a.barrier = 0.0
	_settle(a)
	if a.is_player:
		sim._emit("info", {"text": "No magic gets through this door: your buffs are gone, and so is a Recall. He waits until you make the first move"})


# --- The room behind the last door ------------------------------------------------

static func _keeper_spawn(sim: Simulation) -> String:
	for n in sim.arena.spawns.size():
		if sim.arena.spawns[n].tier == "boss":
			return "%s %d" % [sim.arena.map_id, n]
	return ""


## He is dead and not back yet.
static func won(sim: Simulation) -> bool:
	return sim.arena != null and sim.arena.no_magic.has_area() and sim.cleared.has(_keeper_spawn(sim))


## Why his door won't open right now, or "".
static func busy(sim: Simulation, by: SimActor) -> String:
	for a in sim.actors:
		if a.is_player and a.alive and sim.arena.no_magic.has_point(a.pos):
			return "%s is in there. Shut until one of them is dead" % a.display_name
	if sim.actors.any(func(e: SimActor) -> bool: return e.alive and e.team == 1 and e.mind == SimActor.Mind.CHASE and e.pos.distance_to(by.pos) <= CLEAR):
		return "Something is still after you. Deal with it first, or it follows you in"
	return ""


## Whoever goes in opened a door first. It shuts behind them, or when they walk away, and all doors stand open once he is dead. After a win the room is safe,
## and the light there takes those who asked for it.
static func step(sim: Simulation) -> void:
	var arena := sim.arena
	var over := won(sim)
	var inside: Array[SimActor] = []
	for a in sim.actors:
		if a.is_player and a.alive and arena.no_magic.grow(-0.4).has_point(a.pos):
			inside.append(a)
	for g in arena.gates:
		if g.key != KEY or g.open == over:
			continue
		if not over:
			if sim.actors.any(func(a: SimActor) -> bool: return a.alive and (g.rect as Rect2).grow(0.45).has_point(a.pos)):
				continue
			if inside.is_empty() and sim.actors.any(func(a: SimActor) -> bool: return a.is_player and a.alive and a.pos.distance_to(g.pos) <= HOLD):
				continue
		arena.set_gate(g, over)
		if over or inside:
			sim._emit("info", {"sound": "door", "text": "The door is open" if over else "The door shuts behind you. You win, or you die"})
	arena.calm = arena.no_magic if over else Rect2()
	if not over or inside.is_empty():
		return
	var id := _keeper_spawn(sim)
	sim.cleared[id] = maxi(int(sim.cleared[id]), sim.tick + GameData.ticks(30.0))  # not while someone is reading
	for a in inside:
		if Paths.unpromoted(a) and not a.quests_done.has(GameData.path_rules.paragon_after):
			Quests.pay(sim, a, GameData.path_rules.paragon_after)
			sim._emit("info", {"text": "The old terminal in the corner wakes up"})
		if a.said_yes and a.pos.distance_to(arena.light) <= STEP_IN:
			Paths.ascend(sim, a)
			return


## At the terminal: yes, I know what it costs.
static func ask(sim: Simulation, a: SimActor) -> void:
	var who := sim.arena.near(sim.arena.npcs, a.pos) if sim.arena else {}
	if who.is_empty() or who.key != "light" or not won(sim) or not Paths.unpromoted(a) or Paths.lacking(a, "paragon") != "":
		sim._reject(a, "It doesn't answer")
		return
	a.said_yes = true
	sim._emit("info", {"text": "The light is waiting for you. Step into it"})
