class_name Locker
extends RefCounted
## The last lab: everything you carry stays at the door, you get it back when you leave, and no magic passes the last door.


static func leave_gear(sim: Simulation, a: SimActor) -> void:
	if not a.left.is_empty():
		return
	a.left = {"worn": a.worn, "spare": a.spare, "pack": a.pack}
	a.worn = {}
	a.spare = {}
	a.pack = []
	_settle(a)
	sim._emit("info", {"text": "Your gear stays at the door until you leave. The trader sells what you need"})


## Your own things go back where they were. What you bought or found inside goes to the pack, or to storage if that is full.
static func give_back(a: SimActor) -> void:
	if a.left.is_empty():
		return
	var extra: Array = a.worn.values() + a.spare.values() + a.pack
	a.worn = a.left.worn
	a.spare = a.left.spare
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
	a.buffs = a.buffs.filter(func(b: Buff) -> bool: return b.routine == "recall")
	a.barrier = 0.0
	_settle(a)
	if a.is_player:
		sim._emit("info", {"text": "No magic gets through this door: your buffs are gone. He waits until you make the first move"})
