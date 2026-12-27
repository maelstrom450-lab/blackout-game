class_name Den
extends RefCounted
## The Dream Den: people lie in pods and dream for money. Pods overload near you, and the sleepers around them come at you.
## Three ways lead past the locked door upstairs: beat the bouncer who has the pass, crawl past the live cables, or lie down
## in the customer pod and win your own nightmare. The owner lives off the pods around her until you pull their plugs.

const SUITE := 4  # its place in the list of rooms the mixing desk can play to


static func rules() -> Dictionary:
	return GameData.errands.den


static func begin(sim: Simulation) -> void:
	var pods: Array = sim.arena.marks.pod.map(func(_m: Dictionary) -> Dictionary: return {"calm": 0, "blows": 0})
	var there := Gates.guard(sim) != null
	sim.place.merge({"tasks": {}, "pods": pods, "next": sim.tick + GameData.ticks(rules().first), "awake": {}, "empty": {}, "desk": -1, "dream": {},
		"feed": sim.arena.marks.feed.map(func(_m: Dictionary) -> bool: return there), "sip": 0, "called": 0, "freed": false, "back": {}}, true)


static func room(sim: Simulation, n: int) -> Rect2:
	return Site.area(sim.arena, rules().rooms[n].area)


# --- Pods --------------------------------------------------------------------------

## Only pods close to someone overload, one at a time.
static func _pick(sim: Simulation) -> int:
	var ready: Array[int] = []
	for i in sim.place.pods.size():
		var at: Vector2 = sim.arena.marks.pod[i].pos
		if int(sim.place.pods[i].calm) <= sim.tick and int(sim.place.pods[i].blows) == 0 and not (sim.place.desk >= 0 and room(sim, sim.place.desk).has_point(at)) \
				and Site.nearest_player(sim, at, float(rules().near)):
			ready.append(i)
	return ready[sim.rng.randi_range(0, ready.size() - 1)] if ready else -1


static func _pods(sim: Simulation) -> void:
	for i in sim.place.pods.size():
		var pod: Dictionary = sim.place.pods[i]
		if pod.blows and pod.blows <= sim.tick:
			_blow(sim, i)
	if sim.tick < int(sim.place.next):
		return
	var i := _pick(sim)
	if i < 0:
		sim.place.next = sim.tick + 20
		return
	sim.place.pods[i].blows = sim.tick + GameData.ticks(rules().fuse)
	sim.place.next = sim.tick + GameData.ticks(sim.rng.randf_range(rules().every[0], rules().every[1]))
	Site.say(sim, "A pod is overloading. Settle it before it blows, or the sleepers around it wake", sim.arena.marks.pod[i].pos, "alarm", "Overload!")


static func _settle(sim: Simulation, a: SimActor, i: int) -> void:
	sim.place.pods[i] = {"calm": sim.tick + GameData.ticks(rules().calm), "blows": 0}
	a.charge = minf(a.charge_max, a.charge + a.charge_max * float(rules().charge))
	Site.say(sim, "The pod settles down, and gives you some of its Charge", sim.arena.marks.pod[i].pos, "power", "Settled")


static func _blow(sim: Simulation, i: int) -> void:
	var at: Vector2 = sim.arena.marks.pod[i].pos
	sim.place.pods[i] = {"calm": sim.tick + GameData.ticks(rules().calm), "blows": 0}
	for p in Errands.players(sim):
		if p.pos.distance_to(at) <= float(rules().shock_reach):
			_shock(sim, p, float(rules().shock))
	var woken := 0
	var spots: Array = sim.arena.marks.sleep.filter(func(m: Dictionary) -> bool: return m.pos.distance_to(at) <= float(rules().wakes_reach) and asleep(sim, m.index))
	spots.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.pos.distance_squared_to(at) < y.pos.distance_squared_to(at))
	for m: Dictionary in spots:
		if woken < int(rules().wakes) and sim.place.awake.size() < int(rules().awake_most):
			wake(sim, m.index, m.pos)
			woken += 1
	Site.say(sim, "The pod blows%s" % (", and %d sleepers climb out" % woken if woken > 1 else ", and a sleeper climbs out" if woken else ""), at, "slam", "Awake!")


## It hurts, but it never kills.
static func _shock(sim: Simulation, a: SimActor, share: float) -> void:
	a.hp = maxf(1.0, a.hp - a.health_max * share)
	sim._emit("shock", {"actor": a.id, "pos": a.pos})


# --- Sleepers ------------------------------------------------------------------------

static func asleep(sim: Simulation, n: int) -> bool:
	return not sim.place.awake.has(n) and int(sim.place.empty.get(n, 0)) <= sim.tick


## Climbs out of its pod and goes for whoever is closest, or for the room where the dream is playing.
static func wake(sim: Simulation, n: int, at: Vector2) -> SimActor:
	var e := sim.add(ActorFactory.enemy("grunt", int(rules().sleeper_rank)), Arena.center(sim.arena.nearest_open(at)))
	Folk.settle(e, "dreamden", false, "sleeper")
	e.refill = true
	sim.place.awake[n] = e.id
	if sim.place.desk >= 0:
		e.mind = SimActor.Mind.ERRAND
		var to := room(sim, sim.place.desk).get_center()
		sim.place.back[e.id] = Stairs.toward(sim, e, Arena.center(sim.arena.nearest_open(to)))
	else:
		var p := Site.nearest_player(sim, at, 40.0)
		if p:
			Site.wake(sim, e, p)
	return e


## Someone who follows the dream. They doze off when they get there, or when they take the stairs to it.
static func think(sim: Simulation, e: SimActor) -> void:
	if not sim.place.back.has(e.id):
		return
	var to: Vector2 = sim.place.back[e.id]
	if e.pos.distance_to(to) < 1.8:
		_doze(sim, e)
	elif e.path.is_empty():
		e.path = sim.arena.find_path(e.pos, to)
		if e.path.is_empty():
			_doze(sim, e)


static func _doze(sim: Simulation, e: SimActor) -> void:
	Site.say(sim, "", e.pos, "", "zzz")
	_gone(sim, e)
	Site.dismiss(sim, e)


static func _gone(sim: Simulation, e: SimActor) -> void:
	sim.place.back.erase(e.id)
	for n: int in sim.place.awake.keys():
		if sim.place.awake[n] == e.id:
			sim.place.awake.erase(n)
			sim.place.empty[n] = sim.tick + GameData.ticks(rules().refill)


static func struck(sim: Simulation, t: SimActor, by: SimActor) -> void:
	if sim.place.back.erase(t.id):
		var p := sim.find(by.owner_id) if by.owner_id else by
		if p:
			Site.wake(sim, t, p)


static func fell(sim: Simulation, t: SimActor) -> void:
	_gone(sim, t)
	if t.tier == "boss":
		sim.place.feed.fill(false)
		sim._emit("info", {"text": "%s is down, and every pod in her suite goes quiet" % t.display_name})


# --- The cables -----------------------------------------------------------------------

static func cable(sim: Simulation, i: int) -> Rect2:
	return Rect2(sim.arena.marks.live[i].pos - Vector2(1, 1), Vector2(2, 4))


## Seconds until this cable changes. More than 0 while it is dead, less while it is live.
static func cable_time(sim: Simulation, i: int) -> float:
	var on := float(rules().cable_on)
	var all := on + float(rules().cable_off)
	var now := fposmod(sim.tick * Simulation.DT + i * 1.7, all)
	return now - on if now < on else all - now


static func _cables(sim: Simulation) -> void:
	for p in Errands.players(sim):
		if p.cooldowns.has("shocked"):
			continue
		for i in sim.arena.marks.live.size():
			var r := cable(sim, i)
			if cable_time(sim, i) < 0.0 and r.has_point(p.pos):
				p.cooldowns.shocked = GameData.ticks(0.6)
				_shock(sim, p, float(rules().cable_hurts))
				# Thrown back to the side you came from.
				var side := -1.0 if p.facing.x > 0.0 else 1.0
				p.pos = sim.arena.resolve(Vector2(r.get_center().x + side * 1.8, p.pos.y), GameData.num("actor_radius"), false)
				p.prev_pos = p.pos
				Site.say(sim, "", p.pos, "zap", "Live!")


# --- Going under ------------------------------------------------------------------------

static func dreamer(sim: Simulation) -> SimActor:
	return sim.find(sim.place.dream.who) if sim.place.dream else null


static func _go_under(sim: Simulation, a: SimActor) -> void:
	Stairs.move(sim, a, sim.arena._spot(rules().dream_in))
	var foe := Site.spawn(sim, "regular", int(rules().nightmare_rank), sim.arena.marks.nightmare[0].pos, "nightmare", "Your nightmare")
	Site.wake(sim, foe, a)
	sim.place.dream = {"who": a.id, "foe": foe.id, "wakes": 0}
	Site.say(sim, "", Vector2.INF, "power")
	sim._emit("info", {"actor": a.id, "text": "You go under. You know this room, and something in it knows you. Beat it, and you wake up past the locked door"})


static func _dream(sim: Simulation) -> void:
	var d: Dictionary = sim.place.dream
	if d.is_empty():
		return
	var a := dreamer(sim)
	var foe := sim.find(d.foe)
	if a == null or not a.alive or not Site.area(sim.arena, rules().dream_room).has_point(a.pos):
		_wake_up(sim)
	elif d.wakes:
		if d.wakes <= sim.tick:
			_wake_up(sim)
			Stairs.move(sim, a, sim.arena.marks.wake[0].pos)
			sim._emit("info", {"actor": a.id, "text": "You wake up in a pod that isn't the one you lay down in. The locked door is behind you"})
	elif foe == null or not foe.alive:
		d.wakes = sim.tick + GameData.ticks(1.5)
	elif foe.mind != SimActor.Mind.CHASE:
		Site.wake(sim, foe, a)  # there is nowhere to hide from this one


static func _wake_up(sim: Simulation) -> void:
	var foe := sim.find(sim.place.dream.foe)
	sim.place.dream = {}
	if foe and foe.alive:
		Site.dismiss(sim, foe)


## Nobody dies in a dream. True means the blow has been dealt with.
static func spared(sim: Simulation, t: SimActor) -> bool:
	if sim.place.dream.is_empty() or t.id != sim.place.dream.who:
		return false
	_wake_up(sim)
	sim._send_back(t)
	Stairs.move(sim, t, Arena.center(sim.arena.nearest_open(sim.arena.marks.under[0].pos + Vector2(0, 2))))
	t.hp = t.health_max * 0.5
	sim._emit("info", {"actor": t.id, "text": "You wake up in the customer pod, soaked in sweat. You lost nothing. You can go under again"})
	return true


# --- Madam Reverie -------------------------------------------------------------------------

static func plugged(sim: Simulation) -> int:
	return sim.place.feed.count(true)


static func _boss(sim: Simulation) -> void:
	var boss := Gates.guard(sim)
	if boss == null:
		return
	if sim.place.freed:  # she is back, and so are her pods
		sim.place.freed = false
		sim.place.feed.fill(true)
	if boss.mind != SimActor.Mind.CHASE:
		if boss.hp >= boss.health_max * 0.98:
			sim.place.called = 0
		return
	sim.place.sip += 1
	if sim.place.sip >= GameData.ticks(rules().sip_every):
		sim.place.sip = 0
		if plugged(sim) and boss.hp < boss.health_max:
			boss.hp = minf(boss.health_max, boss.hp + boss.health_max * float(rules().sip) * plugged(sim))
			sim._emit("sip", {"actor": boss.id, "from": _feeding(sim)})
			Site.say(sim, "The pods heal %s. Pull their plugs" % boss.display_name, boss.pos, "", "Fed!")
	var calls: Array = rules().calls
	if sim.place.called < calls.size() and boss.hp < boss.health_max * float(calls[sim.place.called]):
		sim.place.called += 1
		if sim.place.desk == SUITE:
			Site.say(sim, "%s calls her sleepers, but they like the dream you play them better" % boss.display_name, boss.pos, "", "Nobody comes")
			return
		var from := _feeding(sim).slice(0, 2)
		for at: Vector2 in from:
			var e := wake(sim, 1000 + sim.place.called * 10 + from.find(at), at)
			var p := Site.nearest_player(sim, at, 40.0)
			if p:
				Site.wake(sim, e, p)
		if from:
			Site.say(sim, "%s wakes the sleepers she still feeds on" % boss.display_name, boss.pos, "alarm", "Up!")


static func _feeding(sim: Simulation) -> Array:
	return sim.arena.marks.feed.filter(func(m: Dictionary) -> bool: return sim.place.feed[m.index]).map(func(m: Dictionary) -> Vector2: return m.pos)


# --- What you can do ---------------------------------------------------------------------------

static func step(sim: Simulation) -> void:
	Timed.step(sim, _finish)
	_pods(sim)
	_cables(sim)
	_dream(sim)
	_boss(sim)


static func near(sim: Simulation, a: SimActor) -> Dictionary:
	var busy := Timed.text(sim, a)
	if busy:
		return busy
	var marks := sim.arena.marks
	for m: Dictionary in marks.pod:
		if sim.place.pods[m.index].blows and a.pos.distance_to(m.pos) <= float(rules().reach):
			return {"do": "settle", "n": m.index, "text": "Settle the pod, %d s left" % ceili((sim.place.pods[m.index].blows - sim.tick) * Simulation.DT)}
	for m: Dictionary in marks.feed:
		if sim.place.feed[m.index] and a.pos.distance_to(m.pos) <= float(rules().reach):
			return {"do": "feed", "n": m.index, "text": "Pull the plug: this pod feeds the owner"}
	if not sim.place.freed and a.pos.distance_to(marks.friend[0].pos) <= float(rules().reach):
		return {"do": "friend", "n": 0, "text": "Somebody is watching this pod" if Gates.guard(sim) else "Wake the man in this pod"}
	if not sim.arena.near(marks.under, a.pos).is_empty():
		return {"do": "under", "n": 0, "text": "Lie down and go under: a dream, a fight, and you wake up past the locked door"}
	if not sim.arena.near(marks.board, a.pos).is_empty():
		return {"do": "desk", "n": 0, "text": "Mixing desk: play the dream in the %s" % rules().rooms[(sim.place.desk + 1) % rules().rooms.size()].name}
	return {}


static func use(sim: Simulation, a: SimActor, what: Dictionary) -> void:
	match str(what.get("do", "")):
		"settle":
			_settle(sim, a, what.n)
		"feed":
			Timed.start(sim, a, "feed", what.n, float(rules().unplug), "Pulling the plug")
		"friend":
			if Gates.guard(sim):
				sim._reject(a, "Not while %s is watching" % Gates.guard(sim).display_name)
			else:
				Timed.start(sim, a, "friend", 0, 2.0, "Waking him up")
		"under":
			if a.combat_ticks > 0:
				sim._reject(a, "Not while fighting")
			elif sim.place.dream:
				sim._reject(a, "%s is under right now. Wait until they wake up" % dreamer(sim).display_name)
			else:
				_go_under(sim, a)
		"desk":
			sim.place.desk = (sim.place.desk + 1) % rules().rooms.size()
			var here := room(sim, sim.place.desk)
			for m: Dictionary in sim.arena.marks.pod:
				if here.has_point(m.pos):
					sim.place.pods[m.index].blows = 0
			Site.say(sim, "The dream plays in the %s. Pods there stay calm, and sleepers who wake walk to it" % rules().rooms[sim.place.desk].name, a.pos, "power")


static func _finish(sim: Simulation, a: SimActor, t: Dictionary) -> void:
	if t.do == "feed":
		sim.place.feed[t.n] = false
		var left := plugged(sim)
		Site.say(sim, "The plug is out. %s" % ("%d pods still feed her" % left if left > 1 else "One pod still feeds her" if left else "Nothing feeds her anymore"), a.pos, "power", "Unplugged")
	elif not sim.place.freed:
		sim.place.freed = true
		for p in Errands.players(sim):
			Quests.on_errand(sim, p, "wake")
		Site.say(sim, "Milo sits up and asks what year it is. He'll find his own way out", a.pos, "bell")


# --- On screen -------------------------------------------------------------------------------------

static func notes(sim: Simulation, a: SimActor) -> Array[String]:
	var out: Array[String] = []
	if sim.place.dream and sim.place.dream.who == a.id:
		out.append("Beat your nightmare to wake up past the locked door. Losing costs nothing")
		return out
	var boss := Gates.guard(sim)
	var past := Site.area(sim.arena, rules().past).has_point(a.pos)
	if boss and not past and not Gates.is_open(sim.arena, "1"):
		out.append("Get past the locked door upstairs, one of three ways: beat the Head Bouncer for his pass, crawl through the cable tunnel, or lie down in the customer pod in the Lounge")
	elif boss:
		out.append("Beat %s. %s" % [boss.display_name, "%d pods still feed her: pull their plugs" % plugged(sim) if plugged(sim) else "Nothing feeds her anymore"])
	elif not sim.place.freed and Quests.wants(a, sim.arena.map_id, "wake"):
		out.append("Wake Milo. His pod is at the back of the suite")
	for m: Dictionary in sim.arena.marks.pod:
		var blows := int(sim.place.pods[m.index].blows)
		if blows and a.pos.distance_to(m.pos) < 24.0:
			out.append("A pod is overloading: settle it within %d s" % ceili((blows - sim.tick) * Simulation.DT))
	if sim.place.desk >= 0:
		out.append("The dream plays in the " + str(rules().rooms[sim.place.desk].name))
	return out


static func spots(sim: Simulation) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for m: Dictionary in sim.arena.marks.pod:
		if sim.place.pods[m.index].blows:
			out.append({"pos": m.pos, "on": true, "color": "ff3b30"})
	for m: Dictionary in sim.arena.marks.feed:
		out.append({"pos": m.pos, "on": sim.place.feed[m.index], "color": "e04fc0"})
	out.append({"pos": sim.arena.marks.under[0].pos, "on": true, "color": "59d185"})
	out.append({"pos": sim.arena.marks.board[0].pos, "on": true, "color": "4f9dff"})
	out.append({"pos": sim.arena.marks.friend[0].pos, "on": not sim.place.freed, "color": "ffffff"})
	return out