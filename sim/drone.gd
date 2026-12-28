class_name Drone
extends RefCounted
## A Breaker's companion: a machine that walks up to enemies, holds them, and can be destroyed.
## All of its numbers grow from its owner's Drone skill. It takes half damage, and your buffs and Mend work on it.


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
	d.order_id = 0
	d.target_id = 0
	d.attacking = false
	d.path.clear()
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
	if d.pos.distance_to(owner.pos) > float(def.leash):
		_come_back(d, owner)
	# It keeps up with your training by itself between fights.
	if d.combat_ticks == 0 and owner.cast_power("drone") > d.drone_power:
		tune(d, owner.cast_power("drone"))
	d.natural.tactics = owner.skill_total("tactics")
	Signature.patch(sim, d, owner)
	var t := _pick(sim, d, owner)
	d.lost_ticks = 0 if t == null or _in_view(sim, d, owner, t) else d.lost_ticks + 1
	d.attacking = t != null
	d.target_id = t.id if t else 0
	if t:
		_walk(sim, d, t.pos, d.reach() * 0.8)
	else:
		_walk(sim, d, owner.pos, float(def.follow))
	sim._follow_path(d)


static func _walk(sim: Simulation, d: SimActor, to: Vector2, stop: float) -> void:
	if d.pos.distance_to(to) <= stop and sim.arena.sees(d.pos, to):
		d.path.clear()
	elif sim.arena.walkable(d.pos, to, false):
		d.path = [to]
	elif d.path.is_empty() or (sim.tick + d.id) % 5 == 0:
		d.path = sim.arena.find_way(d.pos, to)


static func _fair(sim: Simulation, d: SimActor, owner: SimActor, t: SimActor) -> bool:
	return t != null and t.alive and t.team != d.team and t.look != "gardener" and not Fighters.NOT_NOW.has(t.habit) \
		and not sim.arena.is_safe(t.pos) and not sim.arena.is_safe(owner.pos) and t.pos.distance_to(owner.pos) <= float(GameData.routines.drone.roam)


## It fights what you can see, or what stands right beside it, never something a room away.
static func _in_view(sim: Simulation, d: SimActor, owner: SimActor, t: SimActor) -> bool:
	return sim.arena.sees(owner.pos, t.pos) or t.pos.distance_to(d.pos) <= float(GameData.routines.drone.beside) and sim.arena.sees(d.pos, t.pos)


## Someone it already goes for may step out of view for a moment.
static func _keeps(sim: Simulation, d: SimActor, owner: SimActor, t: SimActor) -> bool:
	return _fair(sim, d, owner, t) and (_in_view(sim, d, owner, t) or d.target_id == t.id and d.lost_ticks < GameData.ticks(GameData.routines.drone.forgets_in))


## Your order first, then whom it is already fighting, then whom you fight, then the nearest one after either of you.
static func _pick(sim: Simulation, d: SimActor, owner: SimActor) -> SimActor:
	var ordered := sim.find(d.order_id)
	if _keeps(sim, d, owner, ordered):
		return ordered
	d.order_id = 0
	var now := sim.find(d.target_id)
	if _keeps(sim, d, owner, now) and now.combat_ticks > 0:
		return now
	var yours := sim.find(owner.target_id)
	if owner.attacking and _fair(sim, d, owner, yours) and _in_view(sim, d, owner, yours):
		return yours
	var best: SimActor = null
	for o in sim.actors:
		if o.team != d.team and o.target_id in [owner.id, d.id] and o.attacking and _fair(sim, d, owner, o) and _in_view(sim, d, owner, o) and (best == null or o.pos.distance_squared_to(owner.pos) < best.pos.distance_squared_to(owner.pos)):
			best = o
	return best
