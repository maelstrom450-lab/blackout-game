extends "res://tests/run_tests.gd"
## Compares the enemies of today with the same ones built by MonsterTemplate. Changes nothing in the game.
## -- list 9 10 11            every enemy before and after
## -- fight breaker 9 plain   against a few groups with nothing but its own spells. "drugs" adds Scab and Med Gels, "ghosts" bought spells too.
##                            "old" is drugs against the enemies of today, "oldplain" the same without. Who can learn Dispel has it, except in "old" and "new"

var _only := ""
var _count := 24
const TIERS := ["regular", "elite", "grid", "grunt", "stray", "gunner", "boss"]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for a in args:
		if "=" in a:  # boss=1.0 tries another strength
			for r in 25:
				MonsterTemplate.def().strength.get_or_add(a.get_slice("=", 0), {})[str(r)] = float(a.get_slice("=", 1))
		elif a.begins_with("bosshealth:"):
			MonsterTemplate.def().roles.boss.health = float(a.trim_prefix("bosshealth:"))
		elif a.begins_with("fights:"):
			_count = int(a.trim_prefix("fights:"))
		elif a.begins_with("only:"):
			_only = a.trim_prefix("only:")
	args = PackedStringArray(Array(args).filter(func(a: String) -> bool: return not "=" in a and not ":" in a))
	if args[0] == "list":
		for r in args.slice(1):
			_list(int(r))
	else:
		_fights(args[1], int(args[2]), not args[3].begins_with("old"), args[1] in ["breaker", "paragon"] and args[3] in ["dispel", "plain", "drugs", "ghosts", "oldplain"], args[3])
	quit()


func _list(rank: int) -> void:
	for tier: String in TIERS:
		_row(tier, rank, GameData.sheets[tier][rank], tier)
	for family: String in GameData.breeds.families:
		if GameData.breeds.families[family].has(str(rank)):
			_row(family, rank, GameData.breeds.families[family][str(rank)], "regular")


func _row(label: String, rank: int, old: Dictionary, tier: String) -> void:
	var role := MonsterTemplate.role_of(old, tier)
	var now := MonsterTemplate.sheet(old, rank, role)
	var line := "%s|%s|%s" % [GameData.rank_names[rank], label, role]
	for s: Dictionary in [old, now]:
		var hex := 0
		for h: String in s.get("hexes", {}):
			@warning_ignore("integer_division")
			hex = maxi(hex, int(s.hexes[h]) + (int(s.stats[0]) + 2 * int(s.stats[2])) / 5)
		line += "|hit %d hp %d ch %d res %d hex %d att %s" % [s.hit, s.health, s.charge, int(s.resistance), hex, s.stats]
	print(line)


func _fights(origin: String, rank: int, new: bool, dispels: bool, help: String) -> void:
	if new:
		for tier: String in TIERS:
			var old: Dictionary = GameData.sheets[tier][rank]
			GameData.sheets[tier][rank] = MonsterTemplate.sheet(old, rank, MonsterTemplate.role_of(old, tier))
		for family: String in GameData.breeds.families:
			if GameData.breeds.families[family].has(str(rank)):
				var old: Dictionary = GameData.breeds.families[family][str(rank)]
				GameData.breeds.families[family][str(rank)] = MonsterTemplate.sheet(old, rank, MonsterTemplate.role_of(old, "regular"))
	var fighter := "lizard_knight"
	var cases := {"one fighter": [["regular", fighter]], "one mixed": [["regular", "greenling"]], "one caster": [["stray", ""]], "three fighters": [["regular", fighter], ["regular", fighter], ["regular", fighter]],
		"two and a caster": [["regular", fighter], ["regular", fighter], ["stray", ""]], "three mixed": [["regular", "greenling"], ["regular", "greenling"], ["regular", "greenling"]], "boss": [["boss", ""]]}
	var hero := ActorFactory.typical(origin, rank)
	if rank >= 4:
		_teach_own(hero, rank)
	if dispels:  # about 4% of its XP
		hero.skills.purge = 1
		ActorFactory.spend(hero, {"purge": 1.0}, GameData.rank_xp[rank] * 0.04)
		hero.touch()
	print("HERO|%s|%d|hit %d parry %d hp %d res %d imm %d" % [origin, rank, hero.attack_total(), hero.parry_total(), hero.health_max, hero.skill_total("resistance"), hero.skill_total("immunity")])
	for label: String in cases:
		if _only and _only != label.replace(" ", "_"):
			continue
		var wins := 0
		var left := 0.0
		var secs := 0.0
		var gels := 0
		var hexed := 0
		var hexed_ticks := 0
		var fights := _count
		for i in fights:
			var dice := RandomNumberGenerator.new()
			dice.seed = 42 + i
			var sim := Simulation.new(20000 + i, true, true)
			sim.record_events = false
			sim.respawn_players = false
			var p := sim.add(hero.copy(), Vector2(0, -4))
			if not help.ends_with("plain"):
				_prepare(p, rank, help == "ghosts")
			for buff: String in ["overclock", "plating", "sharpen"]:
				if p.knows(buff):
					sim.apply_buff(p, p, buff, p.skill_total(buff))
			var n := 0
			for f: Array in cases[label]:
				var e := sim.add(ActorFactory.enemy(f[0], rank, false, dice, f[1]), Vector2(9, -4 + (n - (cases[label].size() - 1) / 2.0) * 1.6))
				e.facing = Vector2.LEFT
				n += 1
			sim._notice(sim.actors[-n], p)
			var got := false
			while p.alive and sim.living_enemies() > 0 and sim.tick < 4000:
				_take_brought(sim, p)
				if p.hp < p.health_max * 0.4:
					for item in p.pack:
						if item.family == "med_gel" and p.cannot_use(item) == "":
							order_only(sim, p, SimCommand.Type.USE_ITEM, "", 0, item.id)
							break
				if dispels and not p.cooldowns.has("purge") and p.charge >= p.charge_cost("purge") and (p.find_buff("curse") or p.find_buff("slow")):
					order_only(sim, p, SimCommand.Type.CAST, "purge", p.id)
				else:
					_play(sim, p)
				hexed_ticks += 1 if p.find_buff("curse") or p.find_buff("slow") else 0
				sim.step()
				got = got or p.find_buff("curse") != null or p.find_buff("slow") != null
			hexed += 1 if got else 0
			for item in p.pack:
				if item.family == "med_gel":
					gels += 10 - item.count
			if p.alive and sim.living_enemies() == 0:
				wins += 1
				left += p.hp / p.health_max
			secs += sim.tick * Simulation.DT
		print("FIGHT|%s|%d|%s|%s|%d|%d|%.1f|%.1f|%d%%" % [origin, rank, help, label, wins * 100 / fights, roundi(left * 100 / maxi(1, wins)), secs / fights, float(gels) / fights, roundi(hexed_ticks * Simulation.DT * 100 / secs)])
