class_name Quests
extends RefCounted
## Accepting quests, counting progress from kills, and paying out.


static func handle(sim: Simulation, a: SimActor, c: SimCommand) -> bool:
	match c.type:
		SimCommand.Type.QUEST_ACCEPT:
			accept(sim, a, c.key)
		SimCommand.Type.QUEST_FINISH:
			finish(sim, a, c.key)
		SimCommand.Type.QUEST_DROP:
			_end(a, c.key)
		SimCommand.Type.QUEST_TRACK:
			a.tracked = c.key if a.quests.has(c.key) or (GameData.quests.has(c.key) and is_open(a, c.key)) else ""
		_:
			return false
	return true


static func quest(id: String) -> Dictionary:
	return GameData.quests[id]


## The cooler a quest is about, if you carry one.
static func box(a: SimActor, id: String) -> Item:
	return Heist.cooler(a, quest(id).get("gives", "cooler"))


static func is_ready(a: SimActor, id: String) -> bool:
	if a.quests.has(id) and quest(id).goal.kind == "cooler":
		var c := box(a, id)
		return c != null and c.holds.size() >= int(quest(id).goal.count)
	return a.quests.has(id) and int(a.quests[id]) >= int(quest(id).goal.count)


## What the cooler in your pack holds is how far you are.
static func recount(a: SimActor) -> void:
	for id: String in a.quests:
		if GameData.quests.has(id) and quest(id).goal.kind == "cooler":
			var c := box(a, id)
			a.quests[id] = c.holds.size() if c else 0


## Some work is for one class only, or for one arch class.
static func suits(a: SimActor, q: Dictionary) -> bool:
	if a.origin == "paragon" and q.has("no_paragon"):
		return false  # it teaches what they never learn, or learn elsewhere
	# One quest teaches a Paragon what the classes learn in one each. Whoever finished the first part before that still gets the rest.
	if a.origin == "paragon" and q.has("paragon_part_of") and (not a.quests_done.has(q.paragon_part_of) or a.knows(q.reward.skill)):
		return false
	var pick := Paths.is_pick(a, Paths.lesson(q))
	if pick and not Paths.may_pick(a, Paths.lesson(q)):
		return false
	return (not q.has("only") or a.origin in q.only or a.origin == "paragon") and (pick or not q.has("paths") or a.arch in q.paths)


## The rank it is offered at. A Paragon gets the moves of the arch classes no sooner than others choose one.
static func rank_for(a: SimActor, id: String) -> int:
	var q := quest(id)
	return maxi(int(q.rank), int(GameData.path_rules.from_rank)) if Paths.is_pick(a, Paths.lesson(q)) else int(q.rank)


static func is_open(a: SimActor, id: String) -> bool:
	var q := quest(id)
	if a.quests.has(id) or (a.quests_done.has(id) and not q.has("repeat")):
		return false
	if q.has("repeat") and not q.has("always") and a.rank() > int(q.rank) + int(GameData.quest_rules.out_leveled):
		return false
	if not suits(a, q):
		return false
	if q.has("unpromoted") and not Paths.unpromoted(a) or q.has("after_wing") and not a.wings.has(q.after_wing):
		return false
	return (a.rank() >= rank_for(a, id) or q.has("after_wing")) and (not q.has("after") or a.quests_done.has(q.after))


## This person's quests in the order shown: finished, under way, then on offer.
static func from(a: SimActor, giver: String) -> Array[String]:
	var ready: Array[String] = []
	var active: Array[String] = []
	var open: Array[String] = []
	for id: String in GameData.quests:
		if (taker(id) if a.quests.has(id) else quest(id).giver as String) != giver:
			continue
		if is_ready(a, id):
			ready.append(id)
		elif a.quests.has(id):
			active.append(id)
		elif is_open(a, id):
			open.append(id)
	return ready + active + open


## The recommended order for this character: every quest it can ever get, without the standing orders.
static func path(a: SimActor) -> Array[String]:
	var out: Array[String] = []
	for id: String in GameData.quest_rules.order:
		var q := quest(id)
		if not suits(a, q):
			continue
		if q.has("unpromoted") and not Paths.unpromoted(a) and not a.quests_done.has(id):
			continue
		out.append(id)
	return out


## The rank we recommend a quest at. A difficult one is on offer long before that.
static func advised(a: SimActor, id: String) -> int:
	return maxi(rank_for(a, id), int(quest(id).get("advised", 0)))


static func is_difficult(id: String) -> bool:
	return quest(id).has("advised")


## The first on that list you could be doing now.
static func recommended(a: SimActor) -> String:
	for id in path(a):
		if a.rank() >= advised(a, id) and (a.quests.has(id) or is_open(a, id)):
			return id
	return ""


## Why it is not on offer yet.
static func waits_for(a: SimActor, id: String) -> String:
	var q := quest(id)
	if q.has("after") and not a.quests_done.has(q.after):
		return "after " + str(quest(q.after).name)
	if a.rank() < rank_for(a, id):
		return "at %s" % GameData.rank_names[rank_for(a, id)]
	if q.has("after_wing") and not a.wings.has(q.after_wing):
		return "after " + str(GameData.maps[q.after_wing].name)
	return ""


## Whoever has the work. They may stand outside the ward.
static func giver(id: String) -> Dictionary:
	return GameData.maps[map_of(quest(id).giver)].npcs[quest(id).giver]


## Whoever takes it when it is done, which can be someone else.
static func taker(id: String) -> String:
	return quest(id).get("to", quest(id).giver)


## The map this person stands in.
static func map_of(who: String) -> String:
	if GameData.maps[GameData.home_map].npcs.has(who):
		return GameData.home_map
	for map: String in GameData.maps:
		if GameData.maps[map].get("npcs", {}).has(who):
			return map
	return GameData.home_map


## The next map on the way from one to another: through the one you came in by, or further in.
static func next_map(from: String, to: String) -> String:
	var way := to
	while way != GameData.home_map:
		var before := Arena.way_out(way)
		if before == from:
			return way
		way = before
	return Arena.way_out(from)


## "?" when a reward is waiting, "!" when there is something new, or "".
static func mark(a: SimActor, giver: String) -> String:
	var out := ""
	if giver == GameData.path_rules.giver and Paths.can_ascend(a):
		return "?"
	for id in from(a, giver):
		if is_ready(a, id):
			return "?"
		if not a.quests.has(id) and not quest(id).has("repeat"):
			out = "!"
	return out


static func goal_text(id: String) -> String:
	var g: Dictionary = quest(id).goal
	var place: String = GameData.maps[g.map].name
	var where := "on" if g.map == "longroad" else "at" if GameData.maps[g.map].get("way_out", "") == "longroad" else "in"
	if g.kind == "deliver":
		return g.text
	if g.has("text"):
		return str(g.text) if g.map == "longroad" else "%s %s %s" % [g.text, where, place]
	if g.kind == "collect":
		return "Collect %d x %s from enemies %s %s" % [g.count, g.item, where, place]
	if g.get("tier", "") == "boss":
		return "Defeat %s %s %s" % [boss_name(g.map), where, place]
	return "Defeat %d enemies %s %s" % [g.count, where, place.replace("The Long", "the Long")]


static func boss_name(map: String) -> String:
	var m: Dictionary = GameData.maps[map]
	return m.boss if m.has("plan") else m.generate.boss if m.has("generate") else m.spawns.B.name


static func xp(id: String) -> int:
	if quest(id).reward.has("xp"):
		return int(quest(id).reward.xp)
	var rank := int(quest(id).rank)
	return roundi((GameData.rank_xp[rank + 1] - GameData.rank_xp[rank]) * float(quest(id).reward.xp_share))


static func reward_item(id: String, a: SimActor) -> Item:
	var r: Dictionary = quest(id).reward
	if not r.has("item"):
		return null
	var item := Item.make(ActorFactory.suited(a, r.item.family), int(r.item.tier))
	for mod: String in r.item.mods:
		item.mods[mod] = int(r.item.mods[mod])
	item.count = int(r.item.get("count", 1))
	return item


static func reward_text(a: SimActor, id: String) -> String:
	var r: Dictionary = quest(id).reward
	var parts: Array[String] = []
	if xp(id) > 0:
		parts.append("%s XP" % LogFormat.xp(xp(id) * 10))
	if int(r.credits) > 0:
		parts.append("%d credits" % r.credits)
	for s in _new_skills(a, r):
		parts.append("learn " + GameData.stat_name(s))
	if r.has("move"):
		parts.append("learn " + GameData.move_name(r.move))
	var item := reward_item(id, a)
	if item:
		parts.append("%s (%s)" % [item.title(), ", ".join(item.bonus_text())] if item.bonus_text() else item.label())
	return ", ".join(parts)


static func _giver_near(sim: Simulation, a: SimActor, id: String, handing_in := false) -> bool:
	var who := sim.arena.near(sim.arena.npcs, a.pos) if sim.arena else {}
	if not GameData.quests.has(id) or who.is_empty() or who.key != (taker(id) if handing_in else quest(id).giver as String):
		sim._reject(a, "Nobody here has that quest")
		return false
	return true


static func _end(a: SimActor, id: String) -> void:
	a.quests.erase(id)
	if a.tracked == id:
		a.tracked = ""


static func accept(sim: Simulation, a: SimActor, id: String) -> void:
	if not _giver_near(sim, a, id) or not is_open(a, id):
		return
	if quest(id).has("gives") and box(a, id) == null and Gear.room(a) < 1:
		sim._reject(a, "Make room in your pack first")
		return
	# One of you talks, and everyone in the group here who could take it has it too.
	for p in sim.group_of(a):
		if is_open(p, id):
			p.quests[id] = 0
			if quest(id).has("gives") and box(p, id) == null:
				(p.pack if Gear.room(p) > 0 else p.storage).append(Item.make(quest(id).gives))
			recount(p)
			sim._emit("quest", {"actor": p.id, "text": "New quest%s: %s" % ["" if p == a else " from " + a.display_name, quest(id).name], "detail": goal_text(id), "begins": id})


static func finish(sim: Simulation, a: SimActor, id: String) -> void:
	if not _giver_near(sim, a, id, true) or not is_ready(a, id):
		return
	var cooler: bool = quest(id).goal.kind == "cooler"
	if quest(id).reward.has("item") and Gear.room(a) < 1 and not cooler:
		sim._reject(a, "Make room in your pack first")
		return
	# Handed in once for the whole group: everyone here who has the quest is paid now, so nobody hands it in twice.
	for p in sim.group_of(a):
		if p == a or (p.quests.has(id) and (not cooler or is_ready(p, id))):  # everyone brings a cooler of their own
			pay(sim, p, id, "" if p == a else a.display_name)
	if sim.shared and a.group:
		sim.handed.append({"group": a.group, "quest": id, "by": a.display_name})  # those elsewhere who are done with it


## What the giver tells you.
static func words(a: SimActor, id: String) -> String:
	var q := quest(id)
	return q.paragon_text if a.origin == "paragon" and q.has("paragon_text") else q.text


## Ends a quest and gives everything it promised.
static func pay(sim: Simulation, a: SimActor, id: String, by := "") -> void:
	var r: Dictionary = quest(id).reward
	var item := reward_item(id, a)
	var paid := reward_text(a, id)
	if quest(id).goal.kind == "cooler" and box(a, id):
		a.pack.erase(box(a, id))
	_end(a, id)
	for other: String in a.quests.keys():
		if a.origin == "paragon" and quest(other).get("paragon_part_of", "") == id:
			_end(a, other)
	a.quests_done[id] = int(a.quests_done.get(id, 0)) + 1
	a.credits += int(r.credits)
	if Errands.kind(sim) == "road":
		Road.light(sim)
	if not quest(id).has("repeat"):
		a.luck += int(GameData.num("luck_quest"))
	if item:
		if not Item.put(a.pack, item, int(GameData.gear.pack_size)):
			Item.put(a.storage, item)
	for s in _new_skills(a, r):
		a.skills[s] = int(GameData.quest_rules.new_skill)
		a.touch()
		sim._emit("quest", {"actor": a.id, "text": "You learned %s" % GameData.stat_name(s), "detail": str(GameData.skills[s].text), "skill": s})
	if r.has("move"):
		sim._emit("quest", {"actor": a.id, "text": "You learned %s" % GameData.move_name(r.move), "detail": str(GameData.routines[r.move].text), "skill": r.move})
	sim._emit("quest", {"actor": a.id, "text": "%s: %s" % ["Finished" if by == "" else by + " handed in", quest(id).name], "detail": paid, "ends": id})
	if xp(id) > 0:
		sim._grant_xp(a, xp(id) * 10)


static func wants(a: SimActor, map: String, kind: String) -> bool:
	return a.quests.keys().any(func(id: String) -> bool: return quest(id).goal.kind == kind and quest(id).goal.map == map and not is_ready(a, id))


## Seconds until what a quest here asks for is back, so nobody has to empty the area first. 0 where nothing is.
static func back_after(map: String) -> float:
	for seconds: String in GameData.world.quest_back:
		if map in GameData.world.quest_back[seconds]:
			return float(seconds)
	return 0.0


## One more of what a place's own job asks for.
static func on_errand(sim: Simulation, a: SimActor, kind: String, also: Array = []) -> void:
	for id: String in a.quests:
		var g: Dictionary = quest(id).goal
		if g.kind == kind and (g.map == sim.arena.map_id or g.map in also) and not is_ready(a, id):
			a.quests[id] = int(a.quests[id]) + 1
			sim._emit("quest", {"actor": a.id, "text": "%s: %d / %d%s" % [g.get("item", quest(id).name), a.quests[id], g.count, ", ready to hand in" if is_ready(a, id) else ""], "detail": goal_text(id)})


## Every player who gets XP for a kill also gets quest progress for it.
static func on_kill(sim: Simulation, a: SimActor, t: SimActor) -> void:
	if sim.arena == null:
		return
	for id: String in a.quests:
		var g: Dictionary = quest(id).goal
		if not g.kind in ["kill", "collect"] or g.map != sim.arena.map_id or is_ready(a, id) or (g.has("tier") and g.tier != t.tier):
			continue
		if g.has("chance") and sim.rng.randf() >= float(g.chance):
			continue
		a.quests[id] = int(a.quests[id]) + 1
		sim._emit("quest", {"actor": a.id, "text": "%s: %d / %d%s" % [g.get("item", quest(id).name), a.quests[id], g.count, ", ready to hand in" if is_ready(a, id) else ""], "detail": goal_text(id)})

static func wants_switch(a: SimActor, map: String) -> bool:
	return wants(a, map, "switch")


static func on_switch(sim: Simulation, a: SimActor) -> void:
	for id: String in a.quests:
		if quest(id).goal.kind == "switch" and quest(id).goal.map == sim.arena.map_id and not is_ready(a, id):
			a.quests[id] = int(quest(id).goal.count)
			sim._emit("quest", {"actor": a.id, "text": "%s: ready to hand in" % quest(id).name, "detail": goal_text(id)})


## Where to go next on this map, as {pos, text}: the quest you track. Without one, what you can hand in, then what you are doing, then new work.
static func lead(sim: Simulation, a: SimActor) -> Dictionary:
	var arena := sim.arena
	var fetch := not a.quests.has(a.tracked) and GameData.quests.has(a.tracked) and is_open(a, a.tracked)  # tracked, but not accepted yet
	var newest_first: Array = [a.tracked] if fetch or a.quests.has(a.tracked) else a.quests.keys()
	newest_first.reverse()
	for ready: bool in [true, false]:
		for id: String in newest_first:
			if (fetch or is_ready(a, id)) != ready:
				continue
			var person: String = quest(id).giver if fetch else taker(id)
			for n in arena.npcs:
				if ready and n.key == person:
					return {"pos": n.pos, "text": n.name}
			var there: String = map_of(person) if ready else quest(id).goal.map
			if there == arena.map_id:
				return {}
			there = next_map(arena.map_id, there)
			for e in arena.exits:
				if e.to == there:
					return {"pos": e.pos, "text": GameData.maps[there].name}
			for n in arena.npcs:
				if n.role == "transit":
					return {"pos": n.pos, "text": "%s, to %s" % [n.name, GameData.maps[there].name]}
			for e in arena.exits:
				if e.to == Arena.way_out(arena.map_id):
					return {"pos": e.pos, "text": GameData.maps[e.to].name}
	var best := {}
	var advised := recommended(a)
	for n in arena.npcs:
		if advised and n.key == quest(advised).giver:
			return {"pos": n.pos, "text": n.name}  # whoever has the next one we recommend comes before whoever is close
		if mark(a, n.key) != "" and (best.is_empty() or a.pos.distance_to(n.pos) < a.pos.distance_to(best.pos)):
			best = {"pos": n.pos, "text": n.name}
	return best


## What a reward teaches that you don't know yet.
static func _new_skills(a: SimActor, reward: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for s: String in ([reward.skill] if reward.has("skill") else []) + also(reward) + (reward.get("paragon_also", []) if a.origin == "paragon" else []):
		if not a.knows(s) and not s in GameData.origins[a.origin].get("never_learns", []):
			out.append(s)
	return out


## For testing: every skill the quests would teach this character, without their pay. The quests stay open and can still be done,
## but for one that teaches a move: it counts as done, since that is what the move asks for.
## A Paragon still picks two of the arch classes' moves in their quests.
static func teach_all(a: SimActor) -> Array:
	var out: Array = []
	for id: String in GameData.quests:
		var q := quest(id)
		if q.has("only") and not a.origin in q.only and a.origin != "paragon" or q.has("paths") and not a.arch in q.paths:
			continue
		if a.origin == "paragon" and q.has("no_paragon") or Paths.is_pick(a, Paths.lesson(q)):
			continue
		for s in _new_skills(a, q.reward):
			a.skills[s] = int(GameData.quest_rules.new_skill)
			out.append(s)
		var move: String = q.reward.get("move", "")
		if move and GameData.routines[move].has("quest") and not a.can_use(move):
			a.quests_done[id] = 1
			out.append(move)
	a.touch()
	return out


## What a reward teaches besides its main skill.
static func also(reward: Dictionary) -> Array:
	return reward.get("also", [])
