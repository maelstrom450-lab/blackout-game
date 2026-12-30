class_name Hunter
extends RefCounted
## Something you can't fight. It walks a round, sees ahead and hears around it. Ferns hide you while you stand still.
## Being caught puts you back at the door without the lamp, and costs nothing else.

enum Mode { WALK, CHECK, CHASE, SEARCH }


static func begin(sim: Simulation) -> void:
	var rules := Errands.rules("hunter")
	var e := ActorFactory.enemy("elite", int(sim.arena.data.ranks[1]) + 6)
	ActorFactory.give_look(e, "gardener")
	e.display_name = rules.name
	e.mind = SimActor.Mind.ERRAND
	e.facing = Vector2.DOWN
	sim.add(e, sim.arena.marks.hunter[0].pos)
	sim.place.merge({"hunter": e.id, "mode": Mode.WALK, "alert": 0.0, "prey": 0, "seen_at": e.pos, "lost": 0, "wait": 0,
		"route": 0, "next": 3, "way": 1, "lamp": 0, "still": {}, "hidden": {}, "caught": 0, "again": 0})


# --- The lamp -------------------------------------------------------------------

static func near(sim: Simulation, a: SimActor) -> Dictionary:
	if sim.place.lamp != 0 or not Quests.wants(a, sim.arena.map_id, "fetch") or sim.arena.near(sim.arena.marks.lamp, a.pos).is_empty():
		return {}
	return {"text": "Take the lamp"}


static func use(sim: Simulation, a: SimActor) -> void:
	sim.place.lamp = a.id
	sim.place.route = 1
	sim.place.next = 0
	sim.place.way = 1
	sim._emit("quest", {"actor": a.id, "text": "You have the lamp. Now get out", "detail": "The Gardener noticed the light move, and its round changes"})


static func notes(sim: Simulation, a: SimActor) -> Array[String]:
	var out: Array[String] = []
	if sim.place.lamp == a.id:
		out.append("You have the lamp: take it to the door")
	if sim.place.hidden.get(a.id, false):
		out.append("Hidden")
	else:
		var reach := ceili(noise(sim, a))
		out.append("You can be heard %d m away" % reach if reach > 0 else "You make no sound")
	return out


# --- What it notices --------------------------------------------------------------

## How far away your steps can be heard.
static func noise(sim: Simulation, p: SimActor) -> float:
	if not p.moving:
		return 0.0
	var rules := Errands.rules("hunter")
	var loud := float(rules.noise[1 if p.winded else p.pace])
	if Arena.inside(sim.arena.glass, p.pos):
		loud *= float(rules.glass)
	elif Arena.inside(sim.arena.water, p.pos):
		loud *= float(rules.water)
	return loud * (sim.sneak_share(p) if p.sneaking else 1.0)


static func _hears(sim: Simulation, e: SimActor, p: SimActor) -> bool:
	var reach := noise(sim, p)
	if reach > 0.0 and not sim.arena.sees(e.pos, p.pos):
		reach *= float(Errands.rules("hunter").through_walls)
	return e.pos.distance_to(p.pos) <= reach


## Ahead of it, in the open. While it chases you it looks all around.
static func _sees(sim: Simulation, e: SimActor, p: SimActor) -> bool:
	var rules := Errands.rules("hunter")
	var gap := e.pos.distance_to(p.pos)
	if sim.arena.is_safe(p.pos) or gap > float(rules.sight) or not sim.arena.sees(e.pos, p.pos):
		return false
	if sim.place.hidden.get(p.id, false):
		return gap <= float(rules.finds_you_at)
	if gap <= float(rules.feels_you_at) or sim.place.mode == Mode.CHASE:
		return true
	return absf(rad_to_deg(e.facing.angle_to(p.pos - e.pos))) <= float(rules.sight_angle) and gap <= float(rules.sight) * float(p.pace_now().notice) * (sim.sneak_share(p) if p.sneaking else 1.0)


## Standing still in ferns hides you, unless it saw you go in.
static func _update_hiding(sim: Simulation, e: SimActor) -> void:
	var rules := Errands.rules("hunter")
	for p in Errands.players(sim):
		if p.moving or p.attacking or not Arena.inside(sim.arena.greens, p.pos):
			sim.place.still[p.id] = 0
			sim.place.hidden[p.id] = false
			continue
		sim.place.still[p.id] = int(sim.place.still.get(p.id, 0)) + 1
		var watched: bool = sim.place.mode == Mode.CHASE and sim.place.prey == p.id and sim.place.lost < GameData.ticks(rules.saw_you_hide)
		if sim.place.still[p.id] >= GameData.ticks(rules.hide_after) and not watched:
			sim.place.hidden[p.id] = true


# --- Every tick --------------------------------------------------------------------

static func step(sim: Simulation) -> void:
	var e := sim.find(sim.place.hunter)
	if e == null:
		return
	_update_hiding(sim, e)
	if sim.place.lamp == -1 and sim.tick >= int(sim.place.again):
		sim.place.lamp = 0
	for p in Errands.players(sim):
		if sim.place.lamp == p.id and sim.arena.is_safe(p.pos):
			sim.place.lamp = -1
			sim.place.again = sim.tick + GameData.ticks(Quests.back_after(sim.arena.map_id))
			sim.place.route = 0
			sim.place.next = 0
			for mate in sim.group_of(p):
				Quests.on_errand(sim, mate, "fetch")
		elif sim.place.mode == Mode.CHASE and sim.place.prey == p.id and p.pos.distance_to(e.pos) <= float(Errands.rules("hunter").catch) and not sim.arena.is_safe(p.pos):
			_catch(sim, e, p)


static func _catch(sim: Simulation, e: SimActor, p: SimActor) -> void:
	var had: bool = sim.place.lamp == p.id
	if had:
		sim.place.lamp = 0
	sim.place.caught += 1
	sim._send_back(p)
	_go_on(sim, e)
	if had:
		sim.place.route = 0
	sim.place.next = 0
	sim._emit("caught", {"actor": p.id, "text": "The Gardener carries you to the door%s" % (", and takes the lamp" if had else "")})


static func _go_on(sim: Simulation, e: SimActor) -> void:
	sim.place.mode = Mode.WALK
	sim.place.alert = 0.0
	sim.place.prey = 0
	sim.place.wait = 0
	e.path.clear()


static func think(sim: Simulation, e: SimActor) -> void:
	var rules := Errands.rules("hunter")
	var place := sim.place
	var seen: SimActor = null
	var heard: SimActor = null
	for p in Errands.players(sim):
		if _sees(sim, e, p) and (seen == null or p.pos.distance_to(e.pos) < seen.pos.distance_to(e.pos)):
			seen = p
		elif heard == null and not sim.arena.is_safe(p.pos) and _hears(sim, e, p):
			heard = p
	place.wait = maxi(0, int(place.wait) - 1)
	if place.mode == Mode.CHASE:
		_chase(sim, e, rules, seen, heard)
		return
	if seen:
		var gap := e.pos.distance_to(seen.pos)
		place.alert += Simulation.DT / lerpf(float(rules.spot_near), float(rules.spot_far), clampf(gap / float(rules.sight), 0.0, 1.0))
		place.seen_at = seen.pos
		if gap <= float(rules.feels_you_at) or place.alert >= 1.0:
			place.mode = Mode.CHASE
			place.alert = 1.0
			place.prey = seen.id
			place.lost = 0
			place.wait = GameData.ticks(rules.startled)
			e.path.clear()
			sim._emit("spotted", {"actor": e.id, "text": "The Gardener has seen you. Run and hide"})
			return
		if place.alert >= 0.4 and place.mode == Mode.WALK:
			_go_look(sim, e, seen.pos)
	else:
		place.alert = maxf(0.4 if place.mode != Mode.WALK else 0.0, place.alert - Simulation.DT / float(rules.forgets_in))
		if heard and (sim.tick % 4 == 0 or place.mode == Mode.WALK):
			_go_look(sim, e, heard.pos)
	match int(place.mode):
		Mode.WALK:
			_walk(sim, e, rules)
		Mode.CHECK:
			e.speed = float(rules.hurry)
			if e.path.is_empty():
				place.mode = Mode.SEARCH
				place.wait = GameData.ticks(rules.listen)
		Mode.SEARCH:
			e.facing = e.facing.rotated(Simulation.DT * 1.6)
			if place.wait == 0:
				_go_on(sim, e)


static func _go_look(sim: Simulation, e: SimActor, at: Vector2) -> void:
	if sim.place.mode == Mode.WALK:
		sim._emit("spotted", {"actor": e.id, "text": "The Gardener heard or saw something", "unsure": true})
	sim.place.mode = Mode.CHECK
	sim.place.seen_at = at
	sim.place.alert = maxf(sim.place.alert, 0.4)
	e.path = sim.arena.find_path(e.pos, at)


static func _chase(sim: Simulation, e: SimActor, rules: Dictionary, seen: SimActor, heard: SimActor) -> void:
	var place := sim.place
	var prey := sim.find(place.prey)
	if prey == null or sim.arena.is_safe(prey.pos):
		_go_on(sim, e)
		return
	e.speed = float(rules.chase)
	if seen == prey or heard == prey:
		place.lost = 0
		place.seen_at = prey.pos
	else:
		place.lost += 1
	if place.lost > GameData.ticks(rules.loses_you_after):
		place.mode = Mode.SEARCH
		place.wait = GameData.ticks(rules.search)
		place.alert = 0.4
		e.path.clear()
		return
	if place.wait > 0:
		return  # startled: your moment to run
	var goal: Vector2 = place.seen_at
	if sim.arena.walkable(e.pos, goal, true):
		e.path = [goal]
	elif sim.tick % 4 == 0 or e.path.is_empty():
		e.path = sim.arena.find_path(e.pos, goal)


## Its round. The first is a loop, the second goes back and forth.
static func _walk(sim: Simulation, e: SimActor, rules: Dictionary) -> void:
	var place := sim.place
	var route: Array = sim.arena.routes[place.route]
	e.speed = float(rules.hurry if place.route == 1 else rules.walk)
	if e.path or place.wait > 0:
		return
	var goal: Vector2 = route[place.next]
	if e.pos.distance_to(goal) > 1.0:
		e.path = sim.arena.find_path(e.pos, goal)
		return
	place.wait = GameData.ticks(rules.pause)
	if place.route == 0:
		place.next = (int(place.next) + 1) % route.size()
	else:
		if place.next + place.way < 0 or place.next + place.way >= route.size():
			place.way = -place.way
		place.next += place.way
