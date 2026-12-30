class_name Chores
extends RefCounted
## A place with a few things to do in order: find the reels, then start the projector. Each step is a set of spots to click.
## Some wake a guard or two. The last step brings out the boss. The steps are in data/errands.json, the spots are marks of the plan.
## A step can also be a choice between its spots, with a price for each (`pick`), or hand out something to wear (`dresses`).


static func rules(sim: Simulation) -> Dictionary:
	return Errands.rules("chores")[sim.arena.map_id]


static func steps(sim: Simulation) -> Array:
	return rules(sim).steps


static func boss_spawn(arena: Arena) -> int:
	for n in arena.spawns.size():
		if arena.spawns[n].tier == "boss":
			return n
	return -1


static func _due(sim: Simulation) -> bool:
	return int(sim.cleared.get("%s %d" % [sim.arena.map_id, boss_spawn(sim.arena)], 0)) <= sim.tick


static func begin(sim: Simulation) -> void:
	sim.place.merge({"step": 0, "did": [], "absent": [], "fell": 0, "dressed": [], "walls": [], "turning": false}, true)
	Errands.keep_away(sim, [boss_spawn(sim.arena)])
	Tide.begin(sim)
	if _due(sim):
		Gates.relock(sim)
	else:  # beaten a short while ago
		sim.place.step = steps(sim).size()


static func is_done(sim: Simulation) -> bool:
	return int(sim.place.step) >= steps(sim).size()


## Long after the boss has fallen, the place is back as it was.
static func step(sim: Simulation) -> void:
	Tide.step(sim)
	Turntable.step(sim)
	for w: Dictionary in sim.place.walls.duplicate():
		if sim.tick >= int(w.until):
			drop_wall(sim, w)
	if sim.tick % 20 == 0 and sim.tick > int(sim.place.fell) + 60 and is_done(sim) and boss_spawn(sim.arena) in sim.place.absent and _due(sim):
		sim.place.step = 0
		sim.place.did = []
		Gates.relock(sim)


## The step that gives you something to wear, or nothing.
static func _wardrobe(sim: Simulation) -> Dictionary:
	for s: Dictionary in steps(sim):
		if s.has("dresses"):
			return s
	return {}


static func near(sim: Simulation, a: SimActor) -> Dictionary:
	if not is_done(sim):
		var s: Dictionary = steps(sim)[sim.place.step]
		var m := sim.arena.near(sim.arena.marks[s.mark], a.pos)
		if not m.is_empty() and not m.index in sim.place.did:
			if s.has("pick"):
				return {"n": m.index, "text": "Bid %d credits on %s" % [s.pick[m.index].price, s.pick[m.index].name]}
			return {"n": m.index, "text": s.do}
	var w := _wardrobe(sim)  # whoever comes later, or lost theirs, finds another
	if w and int(sim.place.step) > steps(sim).find(w) and not a.id in sim.place.dressed and not sim.arena.near(sim.arena.marks[w.mark], a.pos).is_empty():
		return {"n": -1, "text": w.do}
	return {}


static func use(sim: Simulation, a: SimActor, what: Dictionary) -> void:
	if int(what.n) < 0:
		_dress(sim, a, _wardrobe(sim))
		return
	var s: Dictionary = steps(sim)[sim.place.step]
	var all: Array = sim.arena.marks[s.mark]
	var guards: Array = [s.guards] if s.has("guards") else []
	if s.has("pick"):
		var lot: Dictionary = s.pick[what.n]
		if a.credits < int(lot.price):
			sim._reject(a, "You need %d credits" % lot.price)
			return
		a.credits -= int(lot.price)
		sim.place.lot = {"n": what.n, "by": a.id}
		guards = lot.guards
	sim.place.did.append(what.n)
	var count := (sim.place.did as Array).size()
	sim._emit("chore", {"actor": a.id, "mark": s.mark, "n": what.n, "text": "%s%s" % [s.got, ": %d of %d" % [count, all.size()] if all.size() > 1 and not s.has("pick") else ""]})
	for g: Array in guards:
		Errands.ambush(sim, a, g[0], int(g[1]), int(g[2]), all[what.n].pos)
	if s.has("dresses"):
		_dress(sim, a, s)
	if count < all.size() and not s.has("pick"):
		return
	sim.place.step += 1
	sim.place.did = []
	if s.has("opens"):
		Gates.open_all(sim, s.opens)
	if is_done(sim):
		_wake(sim, a)


# --- Something to wear ----------------------------------------------------------------

static func _dress(sim: Simulation, a: SimActor, s: Dictionary) -> void:
	sim.place.dressed.append(a.id)
	sim._emit("info", {"actor": a.id, "text": s.dresses})


## Whether this one takes you for one of their own. The foremen and the boss know better.
static func fooled(sim: Simulation, e: SimActor, p: SimActor) -> bool:
	return p.id in sim.place.get("dressed", []) and not e.tier in ["elite", "boss"]


## It works until you raise a hand.
static func unmask(sim: Simulation, by: SimActor) -> void:
	var who := by.owner_id if by.owner_id else by.id
	if who in sim.place.get("dressed", []):
		sim.place.dressed.erase(who)
		sim._emit("info", {"actor": who, "text": _wardrobe(sim).lost})


# --- Walls that were not there a moment ago ----------------------------------------------

## Puts up a wall for a while. Only free ground is taken, and only that is given back.
static func raise_wall(sim: Simulation, r: Rect2, ticks: int) -> void:
	var cells: Array = []
	for x in range(int(r.position.x), int(r.end.x)):
		for y in range(int(r.position.y), int(r.end.y)):
			var c := sim.arena.cell(Vector2(x + 0.5, y + 0.5))
			if sim.arena.is_open(c):
				cells.append(c)
	var w := {"rect": r, "until": sim.tick + ticks, "cells": cells}
	sim.place.walls.append(w)
	sim.arena.tall.append(r)
	block(sim.arena, w, true)


static func block(arena: Arena, w: Dictionary, solid: bool) -> void:
	for c: Vector2i in w.cells:
		arena.grid.set_point_solid(c, solid)


static func drop_wall(sim: Simulation, w: Dictionary) -> void:
	sim.place.walls.erase(w)
	sim.arena.tall.erase(w.rect)
	block(sim.arena, w, false)


static func _wake(sim: Simulation, a: SimActor) -> void:
	sim.place.absent.erase(boss_spawn(sim.arena))
	sim._check_groups()
	var boss := Gates.guard(sim)
	if boss == null:
		return
	if not rules(sim).has("waits"):
		boss.mind = SimActor.Mind.CHASE
		boss.target_id = a.id
	sim._emit("wakes", {"actor": boss.id, "text": rules(sim).wakes})


static func fell(sim: Simulation, t: SimActor) -> void:
	if t.tier == "boss" and not boss_spawn(sim.arena) in sim.place.absent:
		sim.place.absent.append(boss_spawn(sim.arena))
		sim.place.fell = sim.tick
		for w: Dictionary in sim.place.walls.duplicate():
			drop_wall(sim, w)
		if sim.place.has("lot"):
			_open_lot(sim, t)


## What somebody paid for, in their own size. The more it cost, the more bonuses it has.
static func _open_lot(sim: Simulation, t: SimActor) -> void:
	var lot: Dictionary = sim.place.lot
	sim.place.erase("lot")
	var by := sim.find(lot.by)
	if by == null:
		return
	@warning_ignore("integer_division")
	var tier := clampi(int(sim.arena.data.ranks[0]) / int(GameData.gear.loot.ranks_per_tier), 0, GameData.gear.tiers.size() - 1)
	var item := Item.make(ActorFactory.suited(by, ["vest", "helmet"][sim.rng.randi_range(0, 1)]), tier)
	Gear.make_special(item, sim.rng, lot.n + 1)
	var items: Array[Item] = [item]
	Gear.place(sim, t.pos, "Your lot", items)
	sim._emit("info", {"text": "The lot is open: %s" % item.title()})


static func notes(sim: Simulation, a: SimActor) -> Array[String]:
	var out: Array[String] = []
	if a.id in sim.place.dressed:
		out.append(_wardrobe(sim).worn)
	if not is_done(sim):
		var s: Dictionary = steps(sim)[sim.place.step]
		var all: Array = sim.arena.marks[s.mark]
		out.append(s.note + (": %d of %d" % [sim.place.did.size(), all.size()] if all.size() > 1 and not s.has("pick") else ""))
		return out
	var boss := Gates.guard(sim)
	if boss:
		out.append("Beat %s" % boss.display_name)
	return out


static func spots(sim: Simulation) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not is_done(sim):
		var s: Dictionary = steps(sim)[sim.place.step]
		for m: Dictionary in sim.arena.marks[s.mark]:
			if not m.index in sim.place.did:
				out.append({"pos": m.pos, "on": false, "color": "ffd27a"})
	return out
