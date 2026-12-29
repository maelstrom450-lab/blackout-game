class_name Folk
extends RefCounted
## Who lives where. Every place has its own three kinds of enemy, named and shaped to fit it, see data/folk.json.
## The Dim Blocks have one type for each set of ranks instead, and every rank of it counts as a kind of its own.


## The kind behind a key such as "drains weak", or {}.
static func def(key: String) -> Dictionary:
	if key == "":
		return {}
	var cut := key.rfind(" ")
	return GameData.folk.places.get(key.left(cut), {}).get(key.substr(cut + 1), {})


static func body(key: String) -> Dictionary:
	return GameData.folk.bodies.get(def(key).get("body", ""), {})


## Whose place this is. A map can borrow the locals of another, so all the Blocks share one set of first kills.
static func place_of(arena: Arena) -> String:
	if arena == null:
		return ""
	return GameData.folk.contracts.get(arena.data.get("name", ""), arena.map_id) if arena.data.has("contract") else str(arena.data.get("folk", arena.map_id))


## Makes a fresh enemy one of the locals. Bosses and people with a name keep it.
## A crew is a kind of its own within a place, whatever its tier.
static func settle(e: SimActor, place: String, named: bool, crew := "") -> void:
	var role: String = crew if crew else GameData.folk.roles.get(e.tier, "")
	if role == "" or not GameData.folk.places.has(place):
		return
	for step: Array in GameData.folk.sets.get(place, []):
		if e.enemy_rank <= int(step[1]):
			role = step[0]
			break
	e.folk = "%s %s" % [place, role]
	if not named:
		e.display_name = str(def(e.folk).name) + (" Gunner" if e.has_gun() else "")
	var b := body(e.folk)
	e.speed *= float(b.get("speed", 1.0))
	e.tempo *= float(b.get("tempo", 1.0))
	e.base_health = roundi(e.base_health * float(b.get("health", 1.0)))
	e.rank_pool_share *= float(b.get("health", 1.0))
	ActorFactory._fill(e)


## The family this kind of enemy comes from here, "own" for one with the usual stats in such a place, or "". Contracts borrow a place's looks but bring their own ranks.
static func breed(arena: Arena, tier: String) -> String:
	if arena == null or arena.data.has("contract"):
		return ""
	return GameData.breeds.places[arena.map_id].get(GameData.folk.roles.get(tier, tier), "own") if GameData.breeds.places.has(arena.map_id) else ""


static func has_ranks(e: SimActor) -> bool:
	return e.folk != "" and GameData.folk.sets.has(e.folk.left(e.folk.rfind(" ")))


## Those told apart by rank darken or redden as they rise through their set.
static func color(e: SimActor) -> Color:
	var d := def(e.folk)
	var low := Color(str(d.color))
	if not has_ranks(e):
		return low
	var from := 0
	for step: Array in GameData.folk.sets[e.folk.left(e.folk.rfind(" "))]:
		if e.folk.ends_with(" " + str(step[0])):
			return low.lerp(Color(str(d.high)), clampf((e.enemy_rank - from) / float(mini(int(step[1]), GameData.rank_names.size() - 1) - from), 0.0, 1.0))
		from = int(step[1]) + 1
	return low


## The kind without its role: "drains weak" belongs to "drains".
static func family(folk: String) -> String:
	for role: String in GameData.folk.roles.values():
		if folk.ends_with(" " + role):
			return folk.left(-role.length() - 1)
	return folk


## What counts as "the same kind" for the first-kill bonus. As in the original, weak or strong, with or without a gun, they are one kind.
static func kind(e: SimActor) -> String:
	if e.tier == "boss" or not GameData.enemies.tiers.has(e.tier):
		return "%s %d" % [e.display_name, e.enemy_rank]
	if has_ranks(e):
		return "%s %d" % [e.folk, e.enemy_rank]
	var gun := " Gunner" if e.has_gun() else ""
	return family(e.folk) if e.folk else "%s%s %d" % [GameData.enemies.tiers[e.tier].name, gun, e.enemy_rank]
