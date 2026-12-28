class_name Drone
extends RefCounted
## A Breaker's companion: a machine that walks up to enemies, holds them, and can be destroyed.
## All of its numbers grow from its owner's Drone skill. It takes half damage, and your buffs and Mend work on it.


const STANCES: Array[String] = ["defend", "assist", "passive"]
const MASTER: Array[String] = ["guard", "go", "shield", "pull"]  # only a Dronemaster can ask for these
const PULLS: Array[int] = [0, 25, 50]
const MENDED := 25  # percent above that mark at which a hurt drone fights again


static func of(sim: Simulation, owner: SimActor) -> SimActor:
	for a in sim.actors:
		if a.owner_id == owner.id and a.alive:
			return a
	return null


## Sets every number from the power it runs on. Health keeps its share.
static func tune(d: SimActor, power: int) -> void:
	var def: Dictionary = GameData.routines.drone
	var p := floorf(power * float(def.body_share))
	var share := d.hp / d.health_max if d.drone_power else 1.0
	d.drone_power = power
	for key: String in def.attributes:
		d.attributes[key] = maxi(int(GameData.num("attribute_start")), _capped(p * 5.0 / float(def.attributes[key][0]), def.attributes[key][1]))
	for key: String in def.skills:
		d.skills[key] = maxi(1, _capped(p * 5.0 / float(def.skills[key][0]), def.skills[key][1]))
	d.base_health = _grown(p, def.health)
	d.natural = (def.body as Dictionary).duplicate()
	d.natural.weapon = [_grown(p, def.weapon)]
	d.natural.armor = _grown(p, def.armor)
	d.touch()
	d.hp = maxf(1.0, d.health_max * share)


static func _grown(p: float, by: Dictionary) -> int:
	return maxi(int(by.least), _capped(p * float(by.per) + float(by.flat), by.most))


## Past its ceiling only an eighth still counts.
static func _capped(value: float, most: float) -> int:
	return floori(minf(value, most) + maxf(0.0, value - most) / 8.0)


## The orders from its window. The stance and whether it draws enemies belong to you, so the next drone keeps them.
static func order(sim: Simulation, a: SimActor, c: SimCommand) -> void:
	if c.key in MASTER and a.arch != "dronemaster":
		sim._reject(a, "Only a Dronemaster can ask that of a drone")
		return
	if c.key == "pull":
		a.drone_pull = PULLS[(PULLS.find(a.drone_pull) + 1) % PULLS.size()]
		sim._emit("info", {"text": "Your drone comes back at %d%% health" % a.drone_pull if a.drone_pull else "Your drone fights to the end"})
		return
	if c.key in STANCES:
		a.drone_stance = c.key
	elif c.key == "quiet":
		a.drone_quiet = not a.drone_quiet
		sim._emit("info", {"text": "Your drone no longer draws enemies to itself" if a.drone_quiet else "Your drone draws the enemies it hits"})
		return
	var d := of(sim, a)
	if d == null:
		if not c.key in STANCES:
			sim._reject(a, "You have no drone out")
		return
	match c.key:
		"attack":
			var foe := sim.find(c.target_id)
			if foe == null or not foe.alive or foe.team == a.team:
				sim._reject(a, "Target an enemy for your drone first")
			else:
				use(sim, a, foe)
		"follow":
			use(sim, a, null)
		"wait":
			_hold(sim, d, d.pos)
			sim._emit("info", {"text": "Your drone holds this spot"})
		"go":
			_send(sim, a, d, c.direction)
		"guard":
			var friend := sim.find(c.target_id)
			if friend == null or friend == a or not friend.alive or not friend.is_player or friend.team != a.team:
				sim._reject(a, "Target a friend for your drone to guard")
				return
			_drop(d)
			d.holding = false
			d.guard_id = friend.id
			sim._emit("info", {"text": "Your drone looks after %s" % friend.display_name})
		"shield":
			_shield(sim, a, d, sim.find(c.target_id))
		"away":
			d.alive = false
			lost(sim, d)
			sim._emit("info", {"text": "Your drone shuts down"})
		"passive":
			_drop(d)
			sim._emit("info", {"text": "Your drone fights only when you tell it to"})
		"assist":
			sim._emit("info", {"text": "Your drone fights only what you fight"})
		"defend":
			sim._emit("info", {"text": "Your drone fights whatever attacks either of you"})


static func _hold(sim: Simulation, d: SimActor, at: Vector2) -> void:
	_drop(d)
	d.guard_id = 0
	d.holding = true
	d.post = at
	d.post_map = sim.arena.map_id


static func _send(sim: Simulation, a: SimActor, d: SimActor, to: Vector2) -> void:
	if not to.is_finite() or to.distance_to(a.pos) > float(GameData.routines.drone.leash) - 2.0:
		sim._reject(a, "That is too far for your drone")
		return
	var at := sim.arena.resolve(to, GameData.num("actor_radius"), false)
	if at.distance_to(to) > 1.0 or (not sim.arena.walkable(d.pos, at, false) and sim.arena.find_way(d.pos, at).is_empty()):
		sim._reject(a, "Your drone cannot get there")
		return
	_hold(sim, d, at)
	sim._emit("info", {"text": "Your drone goes there and holds the spot"})


## As much armor as a fresh Barrier of the drone's power gives, for as long as the original's Guard lasts.
static func _shield(sim: Simulation, a: SimActor, d: SimActor, friend: SimActor) -> void:
	var def: Dictionary = GameData.routines.drone_shield
	var who := friend if friend and friend.alive and friend.team == a.team and friend.is_player else a
	var cost := a.charge_cost("drone_shield")
	if a.cooldowns.has("drone_shield"):
		sim._reject(a, "The drone's shield is recharging")
	elif a.charge < cost:
		sim._reject(a, "Not enough Charge for the drone's shield")
	elif d.pos.distance_to(who.pos) > float(def.range) or not sim.arena.sees(d.pos, who.pos):
		sim._reject(a, "Your drone is too far from %s" % ("you" if who == a else who.display_name))
	elif sim.apply_buff(a, who, "drone_shield", d.drone_power):
		a.charge -= cost
		a.cooldowns.drone_shield = a.recharge(def.cooldown)


## Whether this one hits without making enemies turn on it.
static func keeps_quiet(sim: Simulation, d: SimActor) -> bool:
	var owner := sim.find(d.owner_id) if d.owner_id else null
	return owner != null and owner.drone_quiet


static func _drop(d: SimActor) -> void:
	d.order_id = 0
	d.target_id = 0
	d.attacking = false
	d.path.clear()


## One key does it all: build one, send it at your target, or call it back to your side.
static func use(sim: Simulation, a: SimActor, t: SimActor) -> void:
	var def: Dictionary = GameData.routines.drone
	var foe := t if t and t.alive and t.team != a.team else null
	if foe and not sim.can_see(a, foe):
		sim._reject(a, "Too dark to see the target")
		return
	if foe and sim.arena.is_safe(a.pos):
		sim._reject(a, "Your drone won't fight while you stand in the safe zone")
		return
	var d := of(sim, a)
	if d:
		if foe:
			d.order_id = foe.id
			d.resting = false
			sim._emit("info", {"text": "Your drone goes for %s" % foe.display_name})
		elif a.cooldowns.has("drone_recall"):
			sim._reject(a, "Your drone was only just called back")
		else:
			a.cooldowns.drone_recall = GameData.ticks(def.recall_wait)
			_come_back(d, a)
			sim._emit("info", {"text": "Your drone comes back to you"})
		return
	var cost := a.charge_cost("drone")
	if a.cooldowns.has("drone"):
		sim._reject(a, "Drone is recharging")
		return
	if a.charge < cost:
		sim._reject(a, "Not enough Charge for Drone")
		return
	a.charge -= cost
	if Spells.fizzles(sim, a, "drone"):
		return
	a.drone_out = true
	d = ActorFactory._blank()
	d.display_name = "Drone"
	d.tier = "drone"
	d.owner_id = a.id
	d.speed = float(def.speed)
	tune(d, a.cast_power("drone"))
	d.natural.tactics = a.skill_total("tactics")
	d.mind = SimActor.Mind.FOLLOW
	d.order_id = foe.id if foe else 0
	sim.add(d, _beside(sim, a))
	d.facing = a.facing
	d.past_door = sim.arena != null and sim.arena.no_magic.has_point(d.pos)  # built inside, it may stay
	sim._emit("info", {"caster": a.id, "text": "Your drone wakes up: %d health, damage %d-%d, armor %d" % [d.health_max, d.weapon_value(), d.swing_most(), d.armor_value()]})


static func _beside(sim: Simulation, a: SimActor) -> Vector2:
	var spot := a.pos + a.facing.normalized().rotated(0.8) * 1.2
	return sim.arena.resolve(spot, GameData.num("actor_radius"), false) if sim.arena and sim.arena.walkable(a.pos, spot, false) else a.pos + Vector2(0.1, 0)


static func _come_back(d: SimActor, owner: SimActor) -> void:
	_drop(d)
	d.holding = false
	d.guard_id = 0
	d.pos = owner.pos - owner.facing.normalized() * 0.3
	d.prev_pos = d.pos


## A destroyed drone takes a while to replace.
static func lost(sim: Simulation, d: SimActor) -> void:
	var owner := sim.find(d.owner_id)
	if owner:
		owner.drone_out = false
		owner.cooldowns.drone = owner.recharge(GameData.routines.drone.cooldown)


static func think(sim: Simulation, d: SimActor) -> void:
	var owner := sim.find(d.owner_id)
	if owner == null or not owner.alive:
		d.alive = false
		return
	var def: Dictionary = GameData.routines.drone
	owner.drone_out = true
	if d.pos.distance_to(owner.pos) > float(def.leash) or (d.holding and d.post_map != sim.arena.map_id):
		_come_back(d, owner)
	# It keeps up with your training by itself between fights.
	if d.combat_ticks == 0 and owner.cast_power("drone") > d.drone_power:
		tune(d, owner.cast_power("drone"))
	d.natural.tactics = owner.skill_total("tactics")
	Signature.patch(sim, d, owner)
	if d.guard_id and _guarded(sim, d) == null:
		d.guard_id = 0
	_nurse(sim, d, owner)
	var t := _pick(sim, d, owner)
	d.lost_ticks = 0 if t == null or _in_view(sim, d, owner, t) else d.lost_ticks + 1
	d.attacking = t != null
	d.target_id = t.id if t else 0
	if t:
		_walk(sim, d, t.pos, d.reach() * 0.8)
	elif d.holding:
		_walk(sim, d, d.post, 0.4)
	else:
		_walk(sim, d, _home(sim, d, owner), float(def.follow))
	sim._follow_path(d)


## The friend it looks after, or null.
static func _guarded(sim: Simulation, d: SimActor) -> SimActor:
	var friend := sim.find(d.guard_id) if d.guard_id else null
	return friend if friend and friend.alive else null


## Where it belongs: its post, the friend it guards, or you.
static func _home(sim: Simulation, d: SimActor, owner: SimActor) -> Vector2:
	var friend := _guarded(sim, d)
	return d.post if d.holding else friend.pos if friend else owner.pos


## Hurt enough, it comes back by itself and stays out of the fight until it is repaired or you send it again.
static func _nurse(sim: Simulation, d: SimActor, owner: SimActor) -> void:
	var share := 100.0 * d.hp / d.health_max
	if share >= owner.drone_pull + MENDED or owner.drone_pull == 0:
		d.pulled = false
		d.resting = false
	elif share < owner.drone_pull and not d.pulled:
		_come_back(d, owner)
		d.pulled = true
		d.resting = true
		sim._emit("info", {"text": "Your drone is hurt and comes back to you"})


static func _walk(sim: Simulation, d: SimActor, to: Vector2, stop: float) -> void:
	if d.pos.distance_to(to) <= stop and sim.arena.sees(d.pos, to):
		d.path.clear()
	elif sim.arena.walkable(d.pos, to, false):
		d.path = [to]
	elif d.path.is_empty() or (sim.tick + d.id) % 5 == 0:
		d.path = sim.arena.find_way(d.pos, to)


static func _fair(sim: Simulation, d: SimActor, owner: SimActor, t: SimActor) -> bool:
	return t != null and t.alive and t.team != d.team and t.look != "gardener" and not Fighters.NOT_NOW.has(t.habit) \
		and not sim.arena.is_safe(t.pos) and not sim.arena.is_safe(owner.pos) and t.pos.distance_to(_home(sim, d, owner)) <= float(GameData.routines.drone.roam)


## It fights what you can see, or what stands right beside it, never something a room away.
static func _in_view(sim: Simulation, d: SimActor, owner: SimActor, t: SimActor) -> bool:
	return (not d.holding and sim.arena.sees(_home(sim, d, owner), t.pos)) or (d.holding and sim.arena.sees(d.pos, t.pos)) or t.pos.distance_to(d.pos) <= float(GameData.routines.drone.beside) and sim.arena.sees(d.pos, t.pos)


## Someone it already goes for may step out of view for a moment.
static func _keeps(sim: Simulation, d: SimActor, owner: SimActor, t: SimActor) -> bool:
	return _fair(sim, d, owner, t) and (_in_view(sim, d, owner, t) or d.target_id == t.id and d.lost_ticks < GameData.ticks(GameData.routines.drone.forgets_in))


## Holding a spot, it leaves alone what does not come to it.
static func _near_post(d: SimActor, t: SimActor) -> bool:
	return not d.holding or t.pos.distance_to(d.post) <= float(GameData.routines.drone.holds)


## Your order first, then whom it is already fighting, then whom you fight, then the nearest one after either of you.
static func _pick(sim: Simulation, d: SimActor, owner: SimActor) -> SimActor:
	var ordered := sim.find(d.order_id)
	if _keeps(sim, d, owner, ordered):
		return ordered
	d.order_id = 0
	if owner.drone_stance == "passive" or d.resting:
		return null
	var friend := _guarded(sim, d)
	if friend:
		return _after(sim, d, owner, friend)
	var now := sim.find(d.target_id)
	if owner.drone_stance == "defend" and _keeps(sim, d, owner, now) and now.combat_ticks > 0 and _near_post(d, now):
		return now
	var yours := sim.find(owner.target_id)
	if owner.attacking and _fair(sim, d, owner, yours) and _in_view(sim, d, owner, yours) and _near_post(d, yours):
		return yours
	if owner.drone_stance == "assist":
		return null
	return _after(sim, d, owner, owner)


## The nearest one that is after this friend or the drone.
static func _after(sim: Simulation, d: SimActor, owner: SimActor, friend: SimActor) -> SimActor:
	var best: SimActor = null
	for o in sim.actors:
		if o.team != d.team and o.target_id in [friend.id, d.id] and o.attacking and _fair(sim, d, owner, o) and _in_view(sim, d, owner, o) and _near_post(d, o) and (best == null or o.pos.distance_squared_to(friend.pos) < best.pos.distance_squared_to(friend.pos)):
			best = o
	return best
