class_name Rules
extends RefCounted
## Every formula in the brief, as pure functions. XP held by actors is in tenths of a point, always a whole number of points.


@warning_ignore("integer_division")
static func skill_cost(n: int, d: int) -> int:
	return maxi(n, n * n * n * d / 40)


@warning_ignore("integer_division")
static func attribute_cost(n: int, d: int) -> int:
	return n * n * n * d / 20


static func pool_cost(n: int, d: int) -> int:
	return n * d


static func rank_for_xp(xp: int) -> int:
	var rank := 0
	while rank + 1 < GameData.rank_xp.size() and xp >= GameData.rank_xp[rank + 1]:
		rank += 1
	return rank


static func hit_percent(attack: int, parry: int) -> float:
	return clampf(GameData.num("hit_even") + (attack - parry) * GameData.num("hit_per_point"), GameData.num("hit_min"), GameData.num("hit_max"))


## Damage added by far more skill than the target's defense, or lost by far less.
static func advantage(attack: int, parry: int) -> float:
	var gap := attack - parry
	var step := int(GameData.num("advantage_step"))
	@warning_ignore("integer_division")
	var index := (absi(gap) - int(GameData.num("advantage_from"))) / step
	if absi(gap) < int(GameData.num("advantage_from")):
		return 0.0
	var table: Array = GameData.tuning.advantage_above if gap > 0 else GameData.tuning.advantage_below
	return float(table[mini(index, table.size() - 1)])


## What gets through armor: all of it comes off, but a hit from a weapon always keeps a tenth of its force. Of the rest a quarter
## lands from a weapon, and more from a shot, which comes less often.
static func mitigate(raw: float, armor: int, kind := "hit") -> float:
	var least := raw * GameData.num("armor_floor") if kind == "hit" else 0.0
	return maxf(maxf(0.0, raw - armor), least) * float(GameData.tuning.lands[kind])


@warning_ignore("integer_division")
static func blast_power(blast: int, immunity: int) -> int:
	return maxi(1, blast - immunity / 2)


static func buff_amount(power: int, mod: Dictionary) -> int:
	var amount := floori(absf(power / float(mod.per))) * int(signf(float(mod.per))) + int(mod.flat)
	return clampi(amount, -int(mod.max), int(mod.max)) if mod.has("max") else amount


static func gap_multiplier(enemy_rank: int, player_rank: int) -> float:
	var gap := enemy_rank - player_rank
	var table: Array = GameData.tuning.gap_above if gap >= 0 else GameData.tuning.gap_below
	gap = absi(gap)
	if gap >= table.size():
		return table[-1] if enemy_rank > player_rank else 0.0
	return table[gap]


## Tenths of XP rounded to a whole point.
static func whole_xp(tenths: float) -> int:
	return roundi(tenths / 10.0) * 10


## Grows with the square root of everything the victim has earned. In whole points.
static func kill_xp_tenths(victim_xp: float, pay: float, enemy_rank: int, player_rank: int) -> int:
	var full := sqrt(maxf(0.0, victim_xp)) / GameData.num("kill_xp_divisor") + GameData.num("kill_xp_flat")
	return whole_xp(full * 10.0 * pay * gap_multiplier(enemy_rank, player_rank))


## XP lost by dying: a growing share of the current rank's span, never dropping a rank.
static func death_loss(xp: int, rank: int) -> int:
	if rank < int(GameData.num("death_free_below")) or rank + 1 >= GameData.rank_xp.size():
		return 0
	var share := lerpf(GameData.num("death_loss_low"), GameData.num("death_loss_high"), rank / 24.0)
	return mini(xp - GameData.rank_xp[rank], floori((GameData.rank_xp[rank + 1] - GameData.rank_xp[rank]) * share))


static func repair_chance(skill: int, power: int) -> float:
	if power <= 0 or skill < power:
		return 0.0
	var best := mini(int(GameData.gear.repair_roll_max), floori(skill * float(GameData.gear.repair_roll) / power))
	return minf(1.0, (best + 1) / 20.0)


## An enemy does not even try with odds this poor, as in the original. This is what makes Resistance a gate.
static func gives_up(hex: String, power: int, resistance: int) -> bool:
	return resistance >= gate(hex, power)


## The Resistance that stops a caster of this skill from trying.
static func gate(hex: String, power: int) -> int:
	return ceili(power * float(GameData.tuning.resist.gives_up[hex]))


## How often a spell fails on its own, in percent: the original's one in twenty, twice that for a drone.
## Bad luck makes it worse: one step at once, and one more for every 500 below zero.
static func fizzle_percent(routine: String, luck: int) -> float:
	var def: Dictionary = GameData.tuning.fizzle
	var chance := float(def.get(routine, def.chance))
	if chance > 0.0 and luck < 0:
		chance += float(def.bad_luck) * (1 + floori(-luck / float(def.per_luck)))
	return minf(chance, float(def.most))


## How likely Slow, Curse and the like get past someone's Resistance, in percent. The original's formula, in twentieths.
## `against` is what each point of Resistance counts for; players casting get one twentieth extra.
static func land_percent(ease: float, power: int, resistance: int, against: float, by_player: bool) -> float:
	var def: Dictionary = GameData.tuning.resist
	if resistance >= power * float(def.stops_at):
		return 0.0
	return minf(100.0, (minf(ease * power / (against * maxi(1, resistance)), def.most) + (2.0 if by_player else 1.0)) * 5.0)
