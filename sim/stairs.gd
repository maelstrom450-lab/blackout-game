class_name Stairs
extends RefCounted
## Places with several floors. All floors lie side by side on one map, and stairs take you from one to the other.
## Nobody who chases you comes along, but your drone does.

const REACH := 1.9


static func name_of(s: Dictionary) -> String:
	var text: String = (s.name as String).get_slice(",", 0)
	return text.left(1).to_lower() + text.substr(1)


## Some stairs are shut until you have come through them from the other end once.
static func shut(sim: Simulation, a: SimActor, s: Dictionary) -> bool:
	return s.far and not a.opened.has(key(sim, s))


static func key(sim: Simulation, s: Dictionary) -> String:
	return "%s stairs %s" % [sim.arena.map_id, s.key]


static func near(sim: Simulation, a: SimActor) -> Dictionary:
	for i in sim.arena.stairs.size():
		var s := sim.arena.stairs[i]
		if a.pos.distance_to(s.pos) <= REACH:
			return {"do": "stairs", "n": i, "text": "This door only opens from the other side" if shut(sim, a, s) else "Squeeze into the " + name_of(s) if s.hidden else "Take the " + name_of(s)}
	return {}


static func take(sim: Simulation, a: SimActor, n: int) -> void:
	var s := sim.arena.stairs[n]
	if a.stun_ticks > 0:
		return
	if shut(sim, a, s):
		sim._reject(a, "It only opens from the other side")
		return
	if s.hidden and not a.opened.has(key(sim, s)):
		a.opened[key(sim, s)] = true
		sim._emit("info", {"actor": a.id, "text": "You have found a secret room"})
	if s.shortcut and not a.opened.has(key(sim, s)):
		a.opened[key(sim, s)] = true
		sim._emit("info", {"actor": a.id, "text": "The %s are open from both sides now, for good" % name_of(s)})
	move(sim, a, s.to)
	Site.say(sim, "", Vector2.INF, "door")


## A secret way isn't on your map until you have been through it.
static func unknown(sim: Simulation, a: SimActor, s: Dictionary) -> bool:
	return s.hidden and not a.opened.has(key(sim, s))


## Puts someone, and their drone, somewhere else in the same place.
static func move(sim: Simulation, a: SimActor, to: Vector2) -> void:
	sim._stop_acting(a)
	a.move_dir = Vector2.ZERO
	a.pos = to
	while sim.actors.any(func(o: SimActor) -> bool: return o != a and o.alive and o.pos.distance_to(a.pos) < 0.6) and a.pos.distance_to(to) < 1.0:
		a.pos.x += 0.35
	a.pos = sim.arena.resolve(a.pos, GameData.num("actor_radius"), false)
	a.prev_pos = a.pos
	var d := Drone.of(sim, a)
	if d:
		Drone._come_back(d, a)


## Where to walk next to get somewhere: the spot itself, or the first stairs on the shortest way to it.
static func toward(sim: Simulation, a: SimActor, to: Vector2) -> Vector2:
	if reaches(sim.arena, a.pos, to):
		return to
	var line: Array = [[a.pos, Vector2.INF]]
	var used := {}
	while line:
		var here: Array = line.pop_front()
		for i in sim.arena.stairs.size():
			var s := sim.arena.stairs[i]
			if used.has(i) or shut(sim, a, s) or not reaches(sim.arena, here[0], s.pos):
				continue
			used[i] = true
			var first: Vector2 = s.pos if here[1] == Vector2.INF else here[1]
			if reaches(sim.arena, s.to, to):
				return first
			line.append([s.to, first])
	return to


static func reaches(arena: Arena, from: Vector2, to: Vector2) -> bool:
	if from.distance_to(to) < 1.5:
		return true
	var way := arena.find_way(from, to)
	return not way.is_empty() and way[-1].distance_to(to) < 1.9