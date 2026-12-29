class_name Signature
extends RefCounted
## The moves that make each class its own: Toxin, Aftershock, Arc Field, Taunt and Breach.


## Damage over time, past armor, on the target and whoever stands beside it. Each cast adds a stack and starts the clock again.
static func toxin(sim: Simulation, a: SimActor, t: SimActor) -> void:
	var def: Dictionary = GameData.routines.toxin
	var reason := sim.hex_blocked(a, t, "toxin")
	if reason != "":
		sim._reject(a, reason)
		return
	a.charge -= a.charge_cost("toxin")
	a.cooldowns.toxin = a.recharge(def.cooldown)
	a.acted_ticks = Simulation.TICKS_PER_SECOND
	for o in sim.actors:
		if o == t or (o.alive and o.team == t.team and o.pos.distance_to(t.pos) <= float(def.spread) and sim.blocked_reason(a, o, float(def.range) + float(def.spread)) == ""):
			_poison(sim, a, o)


static func _poison(sim: Simulation, a: SimActor, t: SimActor) -> void:
	var def: Dictionary = GameData.routines.toxin
	var total := a.cast_power("toxin")
	var lands := sim.resist_roll(a, t, "toxin")
	if lands == Simulation.Lands.FAILS:
		return
	var immunity := t.skill_total("immunity")
	var left := Rules.blast_power(total, immunity)
	var b := Buff.make("toxin", a.id, sim.dampened(a, t, left) if lands == Simulation.Lands.WEAK else left)
	var old := t.find_buff("toxin")
	if old:
		b.stacks = mini(int(def.stacks), old.stacks + 1)
		b.power = maxi(b.power, old.power)
		t.buffs.erase(old)
	b.heal_per_second = -float(def.per_power) * b.power * b.stacks * a.dealt_share() * t.taken_share()
	t.buffs.append(b)
	sim._mark_combat(a, t)
	sim._emit("toxin", {"attacker": a.id, "target": t.id, "attacker_name": a.display_name, "target_name": t.display_name,
		"total": total, "immunity": immunity, "power": b.power, "stacks": b.stacks, "per_second": -b.heal_per_second, "seconds": def.duration, "weak": lands == Simulation.Lands.WEAK})
	sim._wake(t, a)


## Remembers a hit, so part of it lands again a moment later.
static func echo(a: SimActor, t: SimActor, info: Dictionary) -> void:
	var def: Dictionary = GameData.routines.aftershock
	if t.echoes.size() >= int(def.stacks):
		return
	info.echo = maxf(0.0, a.buff_sum("aftershock_power") * 2.0 * a.dealt_share() - t.armor_value()) * float(def.per_power) * t.taken_share()
	if info.echo <= 0.0:
		return
	t.echoes.append({"ticks": GameData.ticks(def.delay), "damage": info.echo, "source": a.id})


static func land_echoes(sim: Simulation, t: SimActor) -> void:
	for i in range(t.echoes.size() - 1, -1, -1):
		var e := t.echoes[i]
		e.ticks -= 1
		if e.ticks > 0:
			continue
		t.echoes.remove_at(i)
		var by := sim.find(e.source)
		sim._pay_damage(by, t, e.damage)
		t.hp -= e.damage
		sim._emit("echo", {"target": t.id, "attacker": e.source, "damage": e.damage})
		if t.hp <= 0.0:
			sim._check_death(t, by if by else t)
			return


## Shocks everything close by, but only while you are fighting, so it never wakes a room by itself.
static func pulse(sim: Simulation, a: SimActor) -> void:
	var def: Dictionary = GameData.routines.arc_field
	if a.cooldowns.has("arc_pulse"):
		return
	var reach := float(def.radius) * a.path_mod("blast_radius", 1.0)
	var struck: Array[SimActor] = []
	for o in sim.actors:
		if o.alive and o.team != a.team and o.combat_ticks > 0 and sim.blocked_reason(a, o, reach) == "":
			struck.append(o)
	if struck.is_empty():
		return
	a.cooldowns.arc_pulse = a.recharge(def.every)
	sim._emit("pulse", {"actor": a.id, "radius": reach})
	for o in struck:
		var immunity := o.skill_total("immunity")
		var power := Rules.blast_power(a.buff_sum("arc_power"), immunity)
		var info := {"attacker": a.id, "target": o.id, "attacker_name": a.display_name, "target_name": o.display_name, "hit": true, "label": "Arc Field",
			"power": power, "total": a.buff_sum("arc_power"), "immunity": immunity, "base": power * float(def.per_power), "kind": "pulse"}
		sim._mark_combat(a, o)
		sim._roll_damage(o, info)
		sim._emit("shock", info)
		sim._check_death(o, a)


## Everyone in earshot turns on you, and for a moment you take less from all of them.
static func taunt(sim: Simulation, a: SimActor) -> void:
	var def: Dictionary = GameData.routines.taunt
	if sim.arena and sim.arena.is_safe(a.pos):
		sim._reject(a, "No fighting through the safe zone")
		return
	if not sim._pay_move(a, "taunt"):
		return
	sim._emit("shout", {"actor": a.id, "radius": def.radius, "routine": "taunt"})
	for o in sim.actors:
		if o.alive and o.team != a.team and o.mind != SimActor.Mind.NONE and sim.blocked_reason(a, o, def.radius) == "":
			sim._wake(o, a)
			o.target_id = a.id
			sim._mark_combat(a, o)
	sim.apply_buff(a, a, "taunt", a.skill_total("taunt"))


## Both ends of a Breach hit everyone around the jumper.
static func burst(sim: Simulation, a: SimActor) -> void:
	var def: Dictionary = GameData.routines.breach
	sim._emit("sweep", {"actor": a.id, "radius": def.radius, "move": "breach"})
	var struck: Array[SimActor] = []
	for o in sim.actors:
		if o.alive and o.team != a.team and sim.blocked_reason(a, o, def.radius) == "":
			struck.append(o)
	for o in struck:
		sim._weapon_attack(a, o, a.skill_total("breach"), def.damage, "Breach")


## The drone looks after its owner, or itself if it is worse off.
static func patch(sim: Simulation, d: SimActor, owner: SimActor) -> void:
	if not owner.knows("patchwork") or maxi(owner.combat_ticks, d.combat_ticks) == 0 or (owner.hp >= owner.health_max and d.hp >= d.health_max) or d.cooldowns.has("patch"):
		return
	d.cooldowns.patch = GameData.ticks(GameData.num("patchwork_every"))
	var amount := owner.skill_total("patchwork") * GameData.num("patchwork_per_power")
	var who := owner if owner.hp / owner.health_max <= d.hp / d.health_max else d
	who.hp = minf(who.health_max, who.hp + amount)
	sim._emit("patch", {"actor": owner.id, "own": who == d, "amount": amount, "power": owner.skill_total("patchwork")})
