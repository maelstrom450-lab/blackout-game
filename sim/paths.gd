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


## The moves of the arch classes. A Paragon learns only a few of them, from quests, when others choose an arch class.
static func is_pick(a: SimActor, skill: String) -> bool:
	return a.origin == "paragon" and skill in GameData.path_rules.signatures


## What a quest teaches: a skill, or a move that has no level.
static func lesson(q: Dictionary) -> String:
	return q.reward.get("skill", q.reward.get("move", ""))


static func has(a: SimActor, s: String) -> bool:
	return a.knows(s) or GameData.routines.has(s) and a.can_use(s)


static func name_of(s: String) -> String:
	return GameData.stat_name(s) if GameData.skills.has(s) else GameData.move_name(s)


static func text_of(s: String) -> String:
	return str((GameData.skills if GameData.skills.has(s) else GameData.routines)[s].text)


## How many of them a Paragon knows or is working for, apart from this one.
static func picked(a: SimActor, but := "") -> int:
	var out := 0
	for s: String in GameData.path_rules.signatures:
		if s != but and (has(a, s) or a.quests.keys().any(func(q: String) -> bool: return lesson(GameData.quests[q]) == s)):
			out += 1
	return out


static func may_pick(a: SimActor, skill: String) -> bool:
	return has(a, skill) or picked(a, skill) < int(GameData.path_rules.picks)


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


## A new Private with every basic skill, who has the Cold Sites and their perk points ahead again, as in the original. What was worn goes to storage, or stays in the pack if that is full.
static func _start_over(sim: Simulation, a: SimActor) -> void:
	var fresh := ActorFactory.player("paragon")
	fresh.id = a.id
	fresh.display_name = "Paragon" if a.display_name == a.class_title() else a.display_name
	for key: String in ["credits", "face", "found", "shrines", "explored", "offer_seed", "contracts_done", "depth_best", "kills", "deaths", "mend_as_regen", "fight_back", "pos", "prev_pos"]:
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


## Out of the Gatekeeper's room and into a new life, at the starting spot of the Station.
static func ascend(sim: Simulation, a: SimActor) -> void:
	Locker.give_back(a)
	_start_over(sim, a)
	sim.send_home(sim.find(a.id))


static func promote(sim: Simulation, a: SimActor, id: String) -> void:
	if id == "light":
		Locker.ask(sim, a)
		return
	var who := sim.arena.near(sim.arena.npcs, a.pos) if sim.arena else {}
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
