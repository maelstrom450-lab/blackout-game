class_name Descent
extends RefCounted
## The Cold Sites, opened in order. One gate in town always takes you to the next. The first win in each gives perk points.


static func wings() -> Array[String]:
	var out: Array[String] = []
	for id: String in GameData.maps:
		if GameData.maps[id].has("wing"):
			out.append(id)
	out.sort_custom(func(x: String, y: String) -> bool: return GameData.maps[x].wing < GameData.maps[y].wing)
	return out


## Where the gate in town takes you: the first one you have not beaten.
static func next(a: SimActor) -> String:
	for id in wings():
		if not a.wings.has(id):
			return id
	return wings()[-1]


## The map behind a way out. The gate in town is the only one that depends on who asks.
static func behind(a: SimActor, way: Dictionary) -> String:
	return next(a) if way.has("next") else str(way.to)


## The wing that must be beaten first, if it is still in the way.
static func blocked(a: SimActor, map: String) -> String:
	var rules: Dictionary = GameData.maps[map]
	if rules.has("unpromoted") and not Paths.unpromoted(a):
		return "Only for those who have not chosen a path yet"
	if rules.has("after_wing") and not a.wings.has(rules.after_wing):
		return "Beat %s first" % GameData.maps[rules.after_wing].name
	if rules.has("after_quest") and not a.quests_done.has(rules.after_quest) and not a.wings.has(map):
		return "Finish \"%s\" first" % Quests.quest(rules.after_quest).name
	var n := int(rules.get("wing", 0))
	if n <= 1:
		return ""
	var all := wings()  # the numbers have gaps until every site is built
	var above := all[maxi(0, all.find(map) - 1)]
	if n >= int(GameData.path_rules.arch_from_wing) and Paths.unpromoted(a) and not a.wings.has(map):
		return "Choose your class first, at the shrines in Cold Site 13"
	return "" if a.wings.has(above) else "Beat %s first" % GameData.maps[above].name


static func points(a: SimActor) -> int:
	var spent := 0
	for id: String in a.perks:
		spent += int(a.perks[id])
	var beaten := a.wings.keys().filter(func(id: String) -> bool: return not GameData.maps.get(id, {}).has("quiet")).size()  # the one with the shrines pays nothing
	return beaten * int(GameData.descent.points_per_wing) - spent


static func on_boss(sim: Simulation, p: SimActor) -> void:
	if Site.here(sim):
		Site.won(sim, p)
	if sim.arena == null or not sim.arena.data.has("wing") or p.wings.has(sim.arena.map_id):
		return
	p.wings[sim.arena.map_id] = true
	p.luck += int(GameData.num("luck_wing"))
	sim._emit("quest", {"actor": p.id, "text": "%s is beaten" % sim.arena.data.name, "detail": "+%d perk points, from Warden Teel" % int(GameData.descent.points_per_wing)})


## Buys one level of a perk, or takes everything back when the key is empty. Both are free.
static func choose(sim: Simulation, a: SimActor, id: String) -> void:
	var who := sim.arena.near(sim.arena.npcs, a.pos) if sim.arena else {}
	if who.is_empty() or who.role != "descent":
		sim._reject(a, "Nobody here can teach that")
	elif id == "":
		a.perks.clear()
		a.touch()
	elif not GameData.descent.perks.has(id) or int(a.perks.get(id, 0)) >= int(GameData.descent.most_levels):
		sim._reject(a, "That perk is already at its highest")
	elif points(a) <= 0:
		sim._reject(a, "No perk points left")
	else:
		a.perks[id] = int(a.perks.get(id, 0)) + 1
		a.touch()
