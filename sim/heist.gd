class_name Heist
extends RefCounted
## Bargain Mile: nine stores to rob for the nine things that go into Auntie Fizz's cooler.
## Front shutters open at once, but the crash brings company. Service doors take a few quiet seconds.
## The vault's dial only turns while the Floor Manager is down.

const REACH := 1.6  # meters from the face of a door


static func rules() -> Dictionary:
	return GameData.errands.heist


static func begin(sim: Simulation) -> void:
	sim.place.tasks = {}  # who is busy to {do, n, left, of, hp}
	sim.place.opened = {}  # door number to the tick it was opened
	_bring_manager(sim)


# --- The Floor Manager ----------------------------------------------------------

static func manager(sim: Simulation) -> SimActor:
	for e in sim.actors:
		if e.team == 1 and e.alive and e.look == "manager":
			return e
	return null


## The tick he comes back, or 0 if nobody has beaten him yet.
static func manager_back(sim: Simulation) -> int:
	return int(sim.cleared.get("bargainmile manager", 0))


static func _bring_manager(sim: Simulation) -> void:
	if manager(sim) or manager_back(sim) > sim.tick:
		return
	var at: Vector2 = sim.arena.marks.manager[0].pos
	var again := manager_back(sim) > 0
	if again and Errands.players(sim).any(func(p: SimActor) -> bool: return p.pos.distance_to(at) < GameData.num("spawn_min_distance")):
		return
	var who: Dictionary = rules().manager
	var e := sim.find(sim._place_group(who.tier, int(who.rank), 1, "melee", at, who.name)[0])
	ActorFactory.give_look(e, "manager")
	sim.cleared.erase("bargainmile manager")
	if again:
		Gates.relock(sim)
		sim._emit("info", {"text": "The Floor Manager is back from his break. The vault is shut again"})


static func fell(sim: Simulation, t: SimActor) -> void:
	if t.look != "manager":
		return
	var back: Array = rules().manager.back
	sim.cleared["bargainmile manager"] = sim.tick + GameData.ticks(sim.rng.randf_range(back[0], back[1]))
	sim._emit("info", {"text": "The Floor Manager is down. Nobody is watching the vault dial now"})


# --- Stores ---------------------------------------------------------------------

static func store_of(folk: String) -> Dictionary:
	for s: Dictionary in rules().stores:
		if s.folk != "" and folk == "bargainmile " + s.folk:
			return s
	return {}


## Everyone who holds a store carries some of what it sold, as every Ratling had its own eyes.
static func spoils(e: SimActor) -> Array[Item]:
	var out: Array[Item] = []
	var s := store_of(e.folk)
	if s:
		out.append(Item.make(s.part))
	return out


static func _shelf_key(n: int, a: SimActor) -> String:
	return "bargainmile shelf %d %d" % [n, a.id]


## Whether there is something on a store's shelf for this player. Everyone in a group finds their own.
static func stocked(sim: Simulation, a: SimActor, n: int) -> bool:
	return int(sim.cleared.get(_shelf_key(n, a), 0)) <= sim.tick


# --- What you can do ------------------------------------------------------------

static func _vault_shut(sim: Simulation) -> bool:
	return not Gates.is_open(sim.arena, "1")


static func near(sim: Simulation, a: SimActor) -> Dictionary:
	if sim.place.tasks.has(a.id):
		var t: Dictionary = sim.place.tasks[a.id]
		return {"text": "%s, %d%%" % [{"pry": "Prying it open", "take": "Taking it", "dial": "Turning the dial"}[t.do], roundi(100.0 * (1.0 - t.left / float(t.of)))]}
	for n in sim.arena.shutters.size():
		var s: Dictionary = sim.arena.shutters[n]
		var r: Rect2 = s.rect
		if s.down and a.pos.distance_to(a.pos.clamp(r.position, r.end)) <= REACH:
			if s.quiet:
				return {"do": "pry", "n": n, "text": "Pry the service door open: slow, but quiet"}
			return {"do": "smash", "n": n, "text": "Kick the shutter in: fast, but the crash brings company"}
	if _vault_shut(sim) and not sim.arena.near(sim.arena.marks.dial, a.pos).is_empty():
		return {"do": "dial", "n": 0, "text": "The Floor Manager is watching this dial" if manager(sim) else "Turn the vault dial: the whole store will hear it"}
	for n in rules().stores.size():
		var s: Dictionary = rules().stores[n]
		if not sim.arena.near(sim.arena.marks[s.mark], a.pos).is_empty() and stocked(sim, a, n):
			return {"do": "take", "n": n, "text": "Take: %s" % GameData.gear.families[s.part].name}
	return {}


static func use(sim: Simulation, a: SimActor, what: Dictionary) -> void:
	if not what.has("do"):
		return
	match str(what.do):
		"smash":
			var s: Dictionary = sim.arena.shutters[what.n]
			_open(sim, what.n)
			sim._emit("crash", {"actor": a.id, "door": what.n, "pos": s.pos, "text": "The shutter goes in with a crash. Somebody heard that"})
			alarm(sim, a, s.pos, float(rules().loud), float(rules().loud_walk), int(rules().loud_most))
			return
		"dial":
			if manager(sim):
				sim._reject(a, "Not while the Floor Manager is watching")
				return
		"take":
			if a.combat_ticks > 0:
				sim._reject(a, "Not while fighting")
				return
			if chased(sim, a):
				sim._reject(a, "Not with somebody after you")
				return
			if not Gear.fits(a, Item.make(rules().stores[what.n].part)):
				sim._reject(a, "Your pack is full")
				return
	a.attacking = false
	var time := GameData.ticks(rules()[what.do])
	sim.place.tasks[a.id] = {"do": what.do, "n": what.n, "left": time, "of": time, "hp": a.hp}


## Whether anyone here is coming for you. Running past them all and grabbing the goods is no way to shop.
static func chased(sim: Simulation, a: SimActor) -> bool:
	return sim.actors.any(func(e: SimActor) -> bool: return e.team == 1 and e.alive and e.mind == SimActor.Mind.CHASE and e.target_id == a.id and e.pos.distance_to(a.pos) < 16.0)


## Walking off, fighting back or getting hit all stop the work.
static func step(sim: Simulation) -> void:
	for id: int in sim.place.tasks.keys():
		var a := sim.find(id)
		var t: Dictionary = sim.place.tasks[id]
		var hit: bool = a != null and a.hp < t.hp - 0.01
		if a == null or not a.alive or hit or a.moving or a.attacking or a.cast_routine != "" or _pointless(sim, a, t):
			sim.place.tasks.erase(id)
			if hit:
				sim._reject(a, "A hit stops you")
			continue
		t.hp = a.hp
		t.left -= 1
		if t.left <= 0:
			sim.place.tasks.erase(id)
			_finish(sim, a, t)
	if sim.tick % 20 == 0:
		_bring_manager(sim)
		_shut_again(sim)


## Someone else was faster.
static func _pointless(sim: Simulation, a: SimActor, t: Dictionary) -> bool:
	match str(t.do):
		"pry":
			return not sim.arena.shutters[t.n].down
		"dial":
			return not _vault_shut(sim) or manager(sim) != null
	return not stocked(sim, a, t.n)


static func _finish(sim: Simulation, a: SimActor, t: Dictionary) -> void:
	match str(t.do):
		"pry":
			_open(sim, t.n)
			sim._emit("info", {"actor": a.id, "sound": "door", "text": "The service door gives. Nobody heard it"})
		"dial":
			Gates.open_all(sim, "1")
			alarm(sim, a, a.pos, float(rules().dial_loud), float(rules().dial_walk), int(rules().dial_most), "bargainmile store")
		"take":
			var s: Dictionary = rules().stores[t.n]
			var item := Item.make(s.part)
			if not Item.put(a.pack, item, int(GameData.gear.pack_size)):
				sim._reject(a, "Your pack is full")
				return
			# The vault is only filled up again when its keeper comes back.
			var again := sim.tick + GameData.ticks(rules().refill)
			sim.cleared[_shelf_key(t.n, a)] = maxi(manager_back(sim), sim.tick + GameData.ticks(rules().manager.back[0])) if s.folk == "" else again
			sim._emit("info", {"actor": a.id, "sound": "loot", "text": "You take: %s" % item.title()})


# --- Doors and noise ------------------------------------------------------------

static func _open(sim: Simulation, n: int) -> void:
	sim.arena.raise_shutter(sim.arena.shutters[n])
	sim.place.opened[n] = sim.tick


## Doors fall shut after a while, when nobody is close and nobody is on the way through.
static func _shut_again(sim: Simulation) -> void:
	if sim.place.opened.is_empty() or sim.actors.any(func(e: SimActor) -> bool: return e.team == 1 and e.alive and e.mind in [SimActor.Mind.CHASE, SimActor.Mind.RETURN]):
		return
	for n: int in sim.place.opened.keys():
		var s: Dictionary = sim.arena.shutters[n]
		if sim.place.opened[n] + GameData.ticks(rules().shuts_after) <= sim.tick and not sim.actors.any(func(a: SimActor) -> bool: return a.alive and a.pos.distance_to(s.pos) < (float(rules().shuts_clear) if a.team == 0 else 3.0)):
			sim.arena.drop_shutter(s)
			sim.place.opened.erase(n)


## Brings the closest few who heard it and can get here. Returns how many came.
static func alarm(sim: Simulation, a: SimActor, at: Vector2, reach: float, walk: float, most: int, only := "") -> int:
	var close: Array[SimActor] = sim.actors.filter(func(e: SimActor) -> bool:
		return e.team == 1 and e.alive and e.mind in [SimActor.Mind.WANDER, SimActor.Mind.NONE] and e.pos.distance_to(at) <= reach and (only == "" or e.folk == only))
	close.sort_custom(func(x: SimActor, y: SimActor) -> bool:
		var gap := x.pos.distance_squared_to(at) - y.pos.distance_squared_to(at)
		return gap < 0.0 if gap != 0.0 else x.id < y.id)
	var came := 0
	for e in close:
		if came >= most:
			break
		if e.mind == SimActor.Mind.CHASE:
			continue
		var way := sim.arena.find_path(e.pos, a.pos)
		if way.is_empty():
			continue
		var length := e.pos.distance_to(way[0])
		for i in way.size() - 1:
			length += way[i].distance_to(way[i + 1])
		if length > walk or way[-1].distance_to(a.pos) > 3.0:
			continue
		sim._notice(e, a)
		came = close.filter(func(o: SimActor) -> bool: return o.mind == SimActor.Mind.CHASE).size()
	return came


# --- The cooler -----------------------------------------------------------------

## What each kind of cooler is for: the place its goods come from.
const BOXES := {"cooler": "heist", "green_cooler": "grow"}


## Everything that goes into a kind of cooler, and who has it.
static func parts(box: String) -> Array:
	return GameData.errands[BOXES[box]].stores


static func box_for(part: String) -> String:
	for box: String in BOXES:
		if parts(box).any(func(s: Dictionary) -> bool: return s.part == part):
			return box
	return ""


## The fullest cooler of a kind that someone carries, or null.
static func cooler(a: SimActor, box := "cooler") -> Item:
	var best: Item = null
	for i in a.pack:
		if i.family == box and (best == null or i.holds.size() > best.holds.size()):
			best = i
	return best


static func missing(c: Item) -> Array[String]:
	var out: Array[String] = []
	for s: Dictionary in parts(c.family):
		if not s.part in c.holds:
			out.append(s.part)
	return out

## The store that has it, for the list of what is still missing.
static func _sold_at(part: String) -> String:
	for s: Dictionary in parts(box_for(part)):
		if s.part == part:
			return (s.name as String).trim_prefix("the ")
	return ""


## An ingredient goes into the cooler. Clicking the cooler puts in one of everything it lacks.
static func pack(sim: Simulation, a: SimActor, item: Item) -> void:
	var box := item.family if BOXES.has(item.family) else box_for(item.family)
	var c := item if BOXES.has(item.family) else cooler(a, box)
	if item != c and (c == null or item.family in c.holds):
		taste(sim, a, item)
		return
	var put: Array[String] = []
	for i: Item in a.pack.duplicate():
		if i.def().has("part") and box_for(i.family) == box and (i == item or item == c) and not i.family in c.holds:
			c.holds.append(i.family)
			put.append(i.title())
			Item.take(a.pack, i)
	if put.is_empty():
		sim._reject(a, "The cooler is full" if missing(c).is_empty() else "You carry nothing the cooler still needs")
		return
	sim._emit("info", {"actor": a.id, "sound": "loot", "text": "Into the cooler: %s. %s" % [", ".join(put), "That's all nine. Take it to Auntie Fizz" if missing(c).is_empty() else "%d of 9" % c.holds.size()]})


## One that the cooler doesn't need also does something by itself: a little, and not for long. The one from the vault does more.
static func taste(sim: Simulation, a: SimActor, item: Item) -> void:
	var id := "founders_taste" if item.def().has("best") else "taste"
	var strong := a.find_buff("founders_taste")
	var old := a.find_buff(id)
	if a.cooldowns.has("supply"):
		sim._reject(a, "You used one a moment ago. Wait a little")
	elif a.find_buff("scab") or (strong and id == "taste") or (old and old.ticks_left > GameData.ticks(GameData.routines[id].duration) / 2):
		sim._reject(a, "The last one is still working")
	elif sim.arena and sim.arena.no_magic.has_point(a.pos):
		sim._reject(a, "That doesn't work in this room")
	else:
		var weak := a.find_buff("taste")
		a.buffs.erase(weak)
		Item.take(a.pack, item)
		a.cooldowns.supply = GameData.ticks(GameData.gear.use_cooldown)
		sim.apply_buff(a, a, id, int(item.def().get("strength", 0)))


# --- On screen ------------------------------------------------------------------

static func box_notes(a: SimActor, box: String) -> Array[String]:
	var out: Array[String] = []
	var c := cooler(a, box)
	if c and not missing(c).is_empty():
		var names := missing(c).map(func(f: String) -> String: return "%s (%s)" % [GameData.gear.families[f].name, _sold_at(f)])
		out.append("Still missing: " + ", ".join(names.slice(0, 3)) + (" and %d more" % (names.size() - 3) if names.size() > 3 else ""))
	elif c:
		out.append("The cooler is full. Back to Auntie Fizz")
	return out


static func notes(sim: Simulation, a: SimActor) -> Array[String]:
	var out := box_notes(a, "cooler")
	if manager(sim) == null and manager_back(sim) > sim.tick:
		out.append("The Floor Manager is back in %d min%s" % [ceili((manager_back(sim) - sim.tick) * Simulation.DT / 60.0), "" if _vault_shut(sim) else ". The vault is open"])
	return out


static func spots(sim: Simulation) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s: Dictionary in rules().stores:
		out.append({"pos": sim.arena.marks[s.mark][0].pos, "on": true, "color": GameData.gear.families[s.part].hue})
	if _vault_shut(sim):
		out.append({"pos": sim.arena.marks.dial[0].pos, "on": manager(sim) == null, "color": "ffc94a"})
	return out
