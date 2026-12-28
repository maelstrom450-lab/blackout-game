class_name Threat
extends RefCounted
## How dangerous an enemy is to you, worked out with the same formulas as the fight, both at full health.

enum { NONE, EASY, FAIR, HARD, DEADLY }
const WORDS: Array[String] = ["No threat", "Easy", "Fair fight", "Hard", "Deadly"]
const COLORS: Array[Color] = [Color("a8b0b8"), Color("6fdc7a"), Color("ffe27a"), Color("ff9a3c"), Color("ff4a3c")]


## Your time to lose divided by your time to win, one against one.
static func odds(p: SimActor, e: SimActor, drone: SimActor = null) -> float:
	var mine := _dps(p, e)
	if drone:
		mine += _dps(drone, e)
	var theirs := _dps(e, p)
	if theirs <= 0.0:
		return INF
	return (p.health_max / theirs) / (e.health_max / maxf(mine, 0.01))


## Someone who stands their ground still has a blade: judge them as if they used it.
static func _dps(a: SimActor, t: SimActor) -> float:
	var f := Forecast.attack(a, t, 0)
	return maxf(float(f.average) * float(f.hit) / 100.0 * a.attack_rate(), float(f.dps))


static func of(p: SimActor, e: SimActor, drone: SimActor = null) -> int:
	var share := odds(p, e, drone)
	var steps: Array = GameData.tuning.threat_odds
	for i in steps.size():
		if share >= float(steps[i]):
			return i
	return DEADLY


## The first and last rank a place is meant for, or empty. A wing of the Descent ends with a boss, so its last rank counts.
static func ranks(map: String) -> Array:
	var m: Dictionary = GameData.maps[map]
	if not m.has("ranks"):
		return []
	return [int(m.ranks[1]), int(m.ranks[1])] if m.has("wing") else [int(m.ranks[0]), int(m.ranks[1])]


## The ranks to show as insignia for a place, or empty.
static func marks(map: String) -> Array:
	return [int(GameData.maps[map].least_rank), int(GameData.maps[map].least_rank)] if GameData.maps[map].has("shaft") else ranks(map)


## "Corporal", or "Corporal to Sergeant".
static func names(from: int, to: int) -> String:
	return str(GameData.rank_names[from]) if from == to else "%s to %s" % [GameData.rank_names[from], GameData.rank_names[to]]


## "Recommended: Corporal to Sergeant", or "" for a place without enemies of its own.
static func advice(map: String) -> String:
	if GameData.maps[map].has("shaft"):
		return "Recommended: %s and up" % GameData.rank_names[int(GameData.maps[map].least_rank)]
	if GameData.maps[map].has("waves"):
		return "Any rank, enemies match yours"
	var r := ranks(map)
	return "" if r.is_empty() else "Recommended: " + names(r[0], r[1])


## The Resistance that stops every ordinary caster in a place, or 0 where there are none or nobody has worked it out.
static func gate(map: String) -> int:
	return int(GameData.breeds.gates.get(map, 0))


static func gate_words(map: String, resistance: int) -> String:
	var need := gate(map)
	return "" if need == 0 else "Casters here. Resistance %d stops them, you have %d" % [need, resistance]


## What a place is for someone of this rank, on the same scale as an enemy.
static func of_place(rank: int, map: String) -> int:
	var r := ranks(map)
	if r.is_empty():
		return NONE
	if rank < r[0]:
		return HARD if rank == r[0] - 1 else DEADLY
	return FAIR if rank <= r[1] else EASY if rank <= r[1] + 2 else NONE


static func place_words(rank: int, map: String) -> String:
	var text := advice(map)
	return text + ", %s for you" % ["far too easy", "easy", "right", "hard", "deadly"][of_place(rank, map)] if ranks(map) else text
