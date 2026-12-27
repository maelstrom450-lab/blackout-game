class_name Forecast
extends RefCounted
## Expected outcomes for the interface, using the same formulas as the simulation.


## The average of a swing over luck and what Muscle adds.
static func _swing(a: SimActor, multiplier: float, extra: float, armor: int, crit := 1.0) -> float:
	var sum := 0.0
	var luck := int(GameData.num("weapon_roll"))
	var most := maxi(0, a.muscle_most() - 1)
	for i in 11:
		for n in luck + 1:
			sum += Rules.mitigate(((a.weapon_value() + n + most * i / 10.0) * multiplier + extra) * crit, armor)
	return sum / (11.0 * (luck + 1))


## `defense` is the situational change to the target's Parry.
static func attack(attacker: SimActor, defender: SimActor, defense: int) -> Dictionary:
	var armor := defender.armor_value()
	var out := {"name": attacker.weapon_name()}
	var parry := defender.parry_total() + defense
	var extra := Rules.advantage(attacker.attack_total(), parry)
	out.hit = Rules.hit_percent(attacker.attack_total(), parry)
	out.crit = attacker.crit_chance()
	var finesse := attacker.dealt_share()
	out.low = Rules.mitigate((attacker.weapon_value() + extra) * finesse, armor)
	out.high = Rules.mitigate((attacker.swing_most() + extra) * finesse, armor)
	out.average = _swing(attacker, 1.0, extra, armor, finesse)
	if attacker.origin != "":
		var every := GameData.num("finisher_every")
		var plain: float = out.average + out.crit / 100.0 * (_swing(attacker, 1.0, extra, armor, finesse * attacker.crit_multiplier()) - out.average)
		out.average = (plain * (every - 1) + _swing(attacker, GameData.num("finisher_damage"), extra, armor, finesse)) / every
	var share := defender.taken_share()
	out.low *= share
	out.high *= share
	out.average = out.average * share + maxf(0.0, attacker.buff_sum("aftershock") * 2.0 * finesse - armor) * float(GameData.routines.aftershock.per_power) * share
	# Someone who stands and parries only has the pistol.
	var swings := not attacker.is_player or attacker.fight_back or attacker.attacking
	out.per_second = out.average * out.hit / 100.0 * attacker.attack_rate() if swings else 0.0
	out.dps = out.per_second  # with the pistol too
	out.blast = 0.0
	if attacker.knows("blast") and attacker.has_gun() and (attacker.is_player or uses_blast(attacker, defender)):
		var def: Dictionary = GameData.routines.blast
		var power := Rules.blast_power(attacker.blast_total(), defender.skill_total("immunity"))
		out.blast = Rules.mitigate(power * float(def.damage_per_power) * attacker.blast_share() * finesse, armor, "shot") * share
		var wait := attacker.recharge(float(def.cooldown) * attacker.path_mod("blast_cooldown", 1.0)) * Simulation.DT
		# Every parry loads the next shot.
		if attacker.is_player and defender.attacking:
			var parries := defender.attack_rate() * (1.0 - Rules.hit_percent(defender.attack_total(), attacker.parry_total()) / 100.0)
			wait /= 1.0 + attacker.parry_loads() * minf(parries, 1.0 / float(GameData.routines.blast.load_gap))
		out.wait = wait
		if attacker.is_player:  # no swinging while you cast
			out.hands = Spells.seconds("blast")
			out.per_second *= maxf(0.0, 1.0 - out.hands / wait)
			out.dps = out.per_second
		out.dps += out.blast / wait
	out.time = _time_to_kill(out, defender)
	return out


## Swings come steadily and shots one at a time, the first at once. INF means the defender out-heals it all.
static func _time_to_kill(out: Dictionary, defender: SimActor) -> float:
	# The defender keeps healing at the rate for what it is doing. The last hit usually overshoots by most of its damage.
	var net: float = out.per_second - defender.natural_regen(defender.stance() if defender.is_player else SimActor.Stance.FIGHTING)
	var pool: float = defender.hp + (out.average * 0.8 if out.per_second > 0.0 else 0.0)
	if out.blast <= 0.0:
		return pool / net if net > 0.0 else INF
	# Count how likely each further shot is still needed. Swings vary, so it is rarely all or nothing.
	var varies: float = out.blast * 0.1
	var time: float = out.get("hands", 0.0)
	for shot in range(1, 200):
		var spread: float = varies * sqrt(shot)
		var short: float = pool - net * out.wait * (shot - 1) - out.blast * shot
		var needed := clampf(0.5 + short / spread, 0.0, 1.0)
		if needed <= 0.0:
			return time
		# Swings may finish it before the next shot is ready.
		var left := maxf(short, 0.0) + spread * 0.25 * (1.0 - needed)
		time += needed * (minf(out.wait, left / net) if net > 0.0 else out.wait)
	return INF


## Enemies save Blast for targets their weapon struggles against.
static func uses_blast(a: SimActor, t: SimActor) -> bool:
	return t.armor_value() + int(GameData.routines.blast.armor_edge) > a.heavy_value()
