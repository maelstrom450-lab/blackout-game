class_name Strikes
extends RefCounted
## Beat everyone who belongs to a quest area, in as many visits as you like, and you get a bonus: half of what
## they were worth together. It stays done until everyone has left the area, and starts over for whoever comes next.
## Everyone keeps a count of their own, saved with the character, so enemies who come back don't undo it.

## These give up or tap out instead of dying, or can't be beaten at all.
const SPARED: Array[String] = ["thief", "gardener", "dunn", "nell", "marrow"]

static var _wanted: Dictionary = {}  # map to who belongs there: "spawn:number" to true


## Everyone who belongs here. Empty in areas without strikes.
static func wanted(arena: Arena) -> Dictionary:
	if arena == null or arena.map_id == Contracts.MAP:
		return {}
	if not _wanted.has(arena.map_id):
		var out := {}
		var d: Dictionary = arena.data
		# The Dim and Canal Blocks have surges, Bargain Mile and the Grow have a cooler to fill, and Cold Sites have their jobs.
		if d.has("ranks") and not d.get("errand", "") in ["surge", "heist", "grow"] and not d.has("wing") and not d.has("keeper"):
			for n in arena.spawns.size():
				if not arena.spawns[n].get("look", "") in SPARED:
					for i in int(arena.spawns[n].count):
						out["%d:%d" % [n, i]] = true
		_wanted[arena.map_id] = out if out.size() >= int(GameData.num("strike_least")) else {}
	return _wanted[arena.map_id]


static func too_easy(arena: Arena, p: SimActor) -> bool:
	return Rules.gap_multiplier(int(arena.data.ranks[1]), p.rank()) <= 0.0


## Finished, and nobody has emptied the area since.
static func is_done(sim: Simulation, p: SimActor) -> bool:
	return sim.arena != null and p.strikes.get(sim.arena.map_id, {}).has("done")


## Someone comes in. A strike finished here on an earlier visit starts over; one finished while others stayed does not.
static func arrive(sim: Simulation, p: SimActor) -> void:
	if is_done(sim, p) and not p.id in sim.place.get("struck", []):
		p.strikes.erase(sim.arena.map_id)


## Who is still to be beaten. Whoever stays away because of a quest is not asked for.
static func left(sim: Simulation, p: SimActor) -> Array[String]:
	var out: Array[String] = []
	if is_done(sim, p):
		return out
	var done: Dictionary = p.strikes.get(sim.arena.map_id, {}) if sim.arena else {}
	for key: String in wanted(sim.arena):
		if not done.has(key) and not int(key.get_slice(":", 0)) in sim.place.get("absent", []):
			out.append(key)
	return out


static func on_kill(sim: Simulation, p: SimActor, t: SimActor) -> void:
	var all := wanted(sim.arena)
	if all.is_empty() or too_easy(sim.arena, p) or is_done(sim, p):
		return
	var key := ""
	for g in sim.groups:
		var i: int = g.ids.find(t.id)
		if i >= 0:
			key = "%d:%d" % [g.spawn, i]
	var map := sim.arena.map_id
	if not all.has(key) or p.strikes.get(map, {}).has(key):
		return
	if not p.strikes.has(map):
		p.strikes[map] = {}
	# Worth the same to everyone: what it pays someone of its own rank.
	p.strikes[map][key] = Rules.kill_xp_tenths(ActorFactory.worth(t), ActorFactory.pay(t), t.enemy_rank, t.enemy_rank)
	var still := left(sim, p).size()
	if still > 0:
		if still % 10 == 0 or still <= 5:
			sim._emit("strike", {"actor": p.id, "left": still, "name": sim.arena.data.name, "tenths": 0})
		return
	var worth := 0
	for k: String in p.strikes[map]:
		worth += int(p.strikes[map][k])
	var bonus := Rules.whole_xp(worth * GameData.num("strike_share"))
	p.strikes[map] = {"done": 1}
	sim.place["struck"] = sim.place.get("struck", []) + [p.id]
	sim._emit("strike", {"actor": p.id, "left": 0, "name": sim.arena.data.name, "tenths": bonus})
	sim._grant_xp(p, bonus)


## The line under "To do", or "".
static func note(sim: Simulation, p: SimActor) -> String:
	var all := wanted(sim.arena).size()
	if all == 0 or too_easy(sim.arena, p):
		return ""
	if is_done(sim, p):
		return "Strike complete. Leave the area to start it over"
	# Someone who has yet to show up is neither beaten nor asked for.
	var still := left(sim, p).size()
	var beaten: int = p.strikes.get(sim.arena.map_id, {}).size()
	return "Strike: %d / %d%s" % [beaten, beaten + still, ", the last ones are ringed on your map" if still in range(1, 6) else ""]


## Where the last five belong, for the map.
static func last_spots(sim: Simulation, p: SimActor) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if wanted(sim.arena).is_empty() or too_easy(sim.arena, p):
		return out
	var still := left(sim, p)
	if still.size() <= 5:
		for key in still:
			var at: Vector2 = sim.arena.spawns[int(key.get_slice(":", 0))].pos
			if not at in out:
				out.append(at)
	return out
