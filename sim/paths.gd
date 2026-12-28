class_name Paths
extends RefCounted
## Promotion to an arch class, and the moves that only arch classes have.


## As in the original, the last lab before promotion opens the choice. The Gatekeeper is only for those who want to start over.
static func can_choose(a: SimActor) -> bool:
	return unpromoted(a) and a.rank() >= int(GameData.path_rules.from_rank) and has_labs(a)


static func unpromoted(a: SimActor) -> bool:
	return a.arch == "" and a.origin != "paragon"


## Characters from before this rule may have beaten the Gatekeeper without the third wing.
static func has_labs(a: SimActor) -> bool:
	return a.wings.has(GameData.path_rules.after_wing) or a.quests_done.has(GameData.path_rules.paragon_after)


## A Paragon who is back at this rank learns one move of another class.
static func can_borrow(a: SimActor) -> bool:
	return a.origin == "paragon" and a.signature == "" and a.rank() >= int(GameData.path_rules.from_rank) and has_labs(a)


## What a path still asks for: your own points in its two main stats. Gear and buffs do not count.
static func lacking(a: SimActor, id: String) -> String:
	if id == "paragon":
		return "" if a.quests_done.has(GameData.path_rules.paragon_after) else "a win over the Gatekeeper"
	var short: Array[String] = []
	var needs: Dictionary = GameData.paths.get(id, {}).get("needs", {})
	for stat: String in needs:
		if a.stat_base(stat) < int(needs[stat]):
			short.append("%s %d (yours is %d)" % [GameData.stat_name(stat), int(needs[stat]), a.stat_base(stat)])
	return " and ".join(short)


static func open_to(a: SimActor) -> Array[String]:
	var out: Array[String] = []
	for id: String in GameData.paths:
		if GameData.paths[id].origin == a.origin:
			out.append(id)
	out.append("paragon")
	return out


## A new Private with every basic skill. What was worn goes to storage, or stays in the pack if that is full.
static func _start_over(sim: Simulation, a: SimActor) -> void:
	var fresh := ActorFactory.player("paragon")
	fresh.id = a.id
	fresh.display_name = "Paragon" if a.display_name == a.class_title() else a.display_name
	for key: String in ["credits", "face", "found", "shrines", "explored", "wings", "perks", "offer_seed", "contracts_done", "depth_best", "kills", "deaths", "mend_as_regen", "fight_back", "pos", "prev_pos"]:
		fresh.set(key, a.get(key))
	fresh.pack = a.pack
	fresh.storage = a.storage
	for item: Item in a.worn.values() + a.spare.values():
		if fresh.storage.size() < int(GameData.gear.storage.pages) * int(GameData.gear.storage.page_size):
			fresh.storage.append(item)
		else:
			fresh.pack.append(item)
	sim.actors[sim.actors.find(a)] = fresh
	sim.by_id[a.id] = fresh
	grow_blade(fresh)
	sim._emit("quest", {"actor": a.id, "text": "You are a Paragon. Begin again", "detail": str(GameData.path_rules.paragon_text)})


## The Lanternbrand gets stronger with each shrine its owner has found, and in no other way: whatever else was on it goes.
static func grow_blade(a: SimActor) -> void:
	for item: Item in a.worn.values() + a.spare.values() + a.pack + a.storage:
		if item.family == "lanternbrand":
			item.mods = {"value": a.shrines.size() * int(GameData.shrines.weapon_each)}
	a.touch()


static func promote(sim: Simulation, a: SimActor, id: String) -> void:
	var who := sim.arena.near(sim.arena.npcs, a.pos) if sim.arena else {}
	if not who.is_empty() and who.key == GameData.path_rules.giver and can_borrow(a) and id in GameData.path_rules.signatures and not a.knows(id):
		a.signature = id
		a.skills[id] = int(GameData.quest_rules.new_skill)
		a.touch()
		sim._emit("quest", {"actor": a.id, "text": "You learned %s" % GameData.stat_name(id), "detail": str(GameData.skills[id].text), "skill": id})
		return
	if who.is_empty() or who.key != GameData.path_rules.giver or not can_choose(a) or not id in open_to(a):
		sim._reject(a, "You can't choose that here")
		return
	if lacking(a, id) != "":
		sim._reject(a, "There is still room for improvement. A %s needs %s" % [GameData.paths[id].name if GameData.paths.has(id) else "Paragon", lacking(a, id)])
		return
	if id == "paragon":
		_start_over(sim, a)
		return
	take(a, id, int(GameData.quest_rules.new_skill))
	a.quests.erase(GameData.path_rules.paragon_after)
	sim._emit("quest", {"actor": a.id, "text": "You are now a %s" % a.class_title(), "detail": str(GameData.paths[id].text)})
	for s: String in GameData.paths[id].skills:
		sim._emit("quest", {"actor": a.id, "text": "You know %s" % GameData.stat_name(s), "detail": str(GameData.skills[s].text), "skill": s})


static func take(a: SimActor, id: String, skill: int) -> void:
	a.arch = id
	for s: String in GameData.paths[id].skills:
		if not a.knows(s):
			a.skills[s] = skill
	a.touch()


# --- Rend and Rally ---------------------------------------------------------

## A heavy strike. Part of the damage is dealt again over a few seconds, past armor.
static func rend(sim: Simulation, a: SimActor, t: SimActor) -> void:
	var def: Dictionary = GameData.routines.rend
	var reason := "Rend needs an enemy target" if t.team == a.team else sim.blocked_reason(a, t, a.reach())
	if reason != "":
		sim._reject(a, reason)
		return
	if not sim._pay_move(a, "rend"):
		return
	sim._emit("swing", {"actor": a.id, "arc": 60.0, "radius": a.reach(), "finisher": true, "move": "rend"})
	var before := t.hp
	sim._weapon_attack(a, t, a.skill_total("rend"), def.damage, "Rend")
	var dealt := before - t.hp
	if not t.alive or dealt <= 0.0:
		return
	var b := Buff.make("rend", a.id, a.skill_total("rend"))
	b.heal_per_second = -dealt * float(def.bleed_share) / float(def.duration)
	var old := t.find_buff("rend")
	if old:
		b.heal_per_second = minf(b.heal_per_second, old.heal_per_second)
		t.buffs.erase(old)
	t.buffs.append(b)


static func rally(sim: Simulation, a: SimActor) -> void:
	if not sim._pay_move(a, "rally"):
		return
	sim._emit("shout", {"actor": a.id, "radius": GameData.routines.rally.radius, "routine": "rally"})
	for o in sim.actors:
		if o.alive and o.team == a.team and o.pos.distance_to(a.pos) <= float(GameData.routines.rally.radius):
			sim.apply_buff(a, o, "rally", a.skill_total("rally"))
