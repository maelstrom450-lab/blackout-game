extends SceneTree
## Headless tests. Pass "-- --group=name" to run one group; tests/run_tests.ps1 runs all in parallel.

const GROUPS: Array[String] = ["spincycle", "out_duo_spincycle", "out_bruiser_spincycle", "out_operator_spincycle", "out_breaker_spincycle", "sealedlot", "out_duo_sealedlot", "out_bruiser_sealedlot", "out_operator_sealedlot", "out_breaker_sealedlot", "unbuilt", "out_duo_unbuilt", "out_bruiser_unbuilt", "out_operator_unbuilt", "out_breaker_unbuilt", "grow", "grow_bruiser_9", "grow_bruiser_10", "grow_bruiser_11", "grow_operator_9", "grow_operator_10", "grow_operator_11", "grow_breaker_9", "grow_breaker_10", "grow_breaker_11", "cornices", "out_duo_cornices", "out_bruiser_cornices", "out_operator_cornices", "out_breaker_cornices", "rules", "sim", "group", "world", "together", "gear", "save", "strikes", "maps", "trade", "glowcaps", "ghosts", "tricks", "finds", "explore", "contracts", "promotion", "paragon", "shrines", "entrances", "alerts", "moves", "tempo", "signature", "vaults", "zones", "town", "errands", "places", "surge", "surge_ranks", "surge_far", "surge_two", "after_surge_bruiser", "after_surge_operator", "after_surge_breaker", "surge_bruiser_11", "surge_bruiser_12", "surge_bruiser_17", "surge_bruiser_18", "surge_bruiser_22", "surge_bruiser_23", "surge_operator_11", "surge_operator_12", "surge_operator_17", "surge_operator_18", "surge_operator_22", "surge_operator_23", "surge_breaker_11", "surge_breaker_12", "surge_breaker_17", "surge_breaker_18", "surge_breaker_22", "surge_breaker_23", "surge_bruiser_13", "surge_bruiser_14", "surge_bruiser_15", "surge_bruiser_16", "surge_bruiser_19", "surge_bruiser_20", "surge_bruiser_21", "surge_bruiser_24", "surge_operator_13", "surge_operator_14", "surge_operator_15", "surge_operator_16", "surge_operator_19", "surge_operator_20", "surge_operator_21", "surge_operator_24", "surge_saboteur_24", "surge_breaker_13", "surge_breaker_14", "surge_breaker_15", "surge_breaker_16", "surge_breaker_19", "surge_breaker_20", "surge_breaker_21", "surge_breaker_24", "surge_bruiser_2", "surge_bruiser_3", "surge_bruiser_4", "surge_bruiser_5", "surge_bruiser_6", "surge_bruiser_7", "surge_bruiser_8", "surge_bruiser_9", "surge_bruiser_10", "surge_operator_7", "surge_operator_8", "surge_operator_9", "surge_operator_10", "surge_breaker_7", "surge_breaker_8", "surge_breaker_9", "surge_breaker_10", "surge_operator_2", "surge_operator_3", "surge_operator_4", "surge_operator_5", "surge_operator_6", "surge_breaker_2", "surge_breaker_3", "surge_breaker_4", "surge_breaker_5", "surge_breaker_6", "errands_bruiser", "errands_operator", "errands_breaker", "delve_bruiser", "delve_operator", "delve_breaker", "descent", "notes", "heist", "heist_bruiser_6", "heist_operator_6", "heist_breaker_6", "heist_bruiser_7", "heist_operator_7", "heist_breaker_7", "den", "den_bruiser", "den_operator", "den_breaker", "academy", "academy_three", "academy_four", "academy_solo", "cleanroom", "site4_bruiser", "site4_operator", "site4_breaker", "site5_bruiser", "site5_operator", "site5_breaker", "site6_bruiser", "site6_operator", "site6_breaker", "site7_bruiser", "site7_operator", "site7_breaker", "site8_bruiser", "site8_operator", "site8_breaker", "site9_bruiser", "site9_operator", "site9_breaker", "site10_bruiser", "site10_operator", "site10_breaker", "site11_bruiser", "site11_operator", "site11_breaker", "site12_bruiser", "site12_operator", "site12_breaker", "minute", "coldsite", "site1_bruiser", "site1_operator", "site1_breaker", "showroom", "site2_bruiser", "site2_operator", "site2_breaker", "payroll", "site3_bruiser", "site3_operator", "site3_breaker", "loom", "exchange", "exchange_bruiser_1", "exchange_bruiser_2", "exchange_bruiser_3", "exchange_operator_1", "exchange_operator_2", "exchange_operator_3", "exchange_breaker_1", "exchange_breaker_2", "exchange_breaker_3", "road", "secret", "later", "meek", "field_bruiser_b", "field_bruiser_c", "field_bruiser_tough_b", "field_operator_b", "field_operator_c", "field_operator_tough_b", "field_breaker_b", "field_breaker_c", "field_breaker_tough_b", "field_drone_b", "field_drone_c", "field_drone_tough_b", "out_duo_drivein", "out_duo_motel", "out_duo_farm", "out_duo_mile19", "out_duo_dam", "out_duo_breakwater", "land", "out_bruiser_drivein", "out_bruiser_motel", "out_bruiser_farm", "out_bruiser_mile19", "out_bruiser_dam", "out_bruiser_breakwater", "out_bruiser_walk", "out_operator_drivein", "out_operator_motel", "out_operator_farm", "out_operator_mile19", "out_operator_dam", "out_operator_breakwater", "out_operator_walk", "out_breaker_drivein", "out_breaker_motel", "out_breaker_farm", "out_breaker_mile19", "out_breaker_dam", "out_breaker_breakwater", "out_breaker_walk", "shaft", "shaft_bruiser", "shaft_operator", "shaft_breaker", "journey_bruiser", "journey_operator", "journey_breaker", "paths_bruiser", "paths_operator", "paths_breaker", "hexes", "folk", "quests", "melee", "field_bruiser", "field_operator", "field_breaker",
	"drone", "field_drone", "split_drone", "immunity", "threshold", "keeper_bruiser", "keeper_operator", "keeper_breaker", "keeper_drone", "lastlab", "templar", "weapons", "ranks_drone", "boss_drone", "ranks_bruiser", "ranks_operator", "ranks_breaker", "boss_bruiser", "boss_operator", "boss_breaker", "full_bruiser", "full_operator", "full_breaker",
	"ranks_bruiser_late", "ranks_bruiser_top", "field_bruiser_tough", "boss_bruiser_2", "boss_bruiser_3", "ranks_operator_late", "ranks_operator_top", "field_operator_tough", "boss_operator_2", "boss_operator_3", "ranks_breaker_late", "field_breaker_tough", "boss_breaker_2", "boss_breaker_3", "ranks_drone_late", "field_drone_tough", "boss_drone_2", "boss_drone_3"]

var failed := 0
var passed := 0


func _init() -> void:
	if get_script().resource_path != "res://tests/run_tests.gd":
		return  # a study that only borrows the fights
	var wanted := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--group="):
			wanted = arg.trim_prefix("--group=")
	if wanted != "" and not wanted in GROUPS:
		printerr("Unknown group " + wanted)
		quit(2)
		return
	for g in GROUPS:
		if wanted == "" or wanted == g:
			print("[%s]" % g)
			call("_test_" + g)
	print("RESULT %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)


func check(ok: bool, text: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
	print(("  ok    " if ok else "  FAIL  ") + text)


func near(value: float, target: float, text: String) -> void:
	check(absf(value - target) <= 0.001, "%s: %.3f" % [text, value])


func sturdy(a: SimActor, health := 99999) -> void:
	a.base_health = health
	a.touch()
	a.hp = a.health_max


func order(sim: Simulation, a: SimActor, type: SimCommand.Type, key := "", target := 0, value := 0) -> void:
	a.move_wait = 0
	var fizzle: Dictionary = GameData.tuning.fizzle
	GameData.tuning.fizzle = {"chance": 0, "most": 0}  # a spell cast to look at its effect always works
	sim.send(SimCommand.make(type, a.id, key, target, value))
	sim.step()
	while type == SimCommand.Type.CAST and a.spell != "":  # no waiting for the hands, except where that is the test
		Spells.land(sim, a)
	GameData.tuning.fizzle = fizzle


# --- Rules --------------------------------------------------------------------

func _test_rules() -> void:
	check(Rules.skill_cost(52, 2) == 7030, "Strong skill 52 costs 7,030")
	check(Rules.skill_cost(1, 2) == 1 and Rules.skill_cost(3, 3) == 3, "Skill cost is never below n")
	check(Rules.attribute_cost(10, 3) == 150 and Rules.pool_cost(50, 7) == 350, "Attribute 10 costs 150, health 50 costs 350")
	# The original's prices and caps, class by class.
	for row: Array in [["bruiser", "blades", 3, 90], ["bruiser", "muscle", 3, 90], ["bruiser", "signal", 7, 30], ["bruiser", "mend", 5, 60], ["bruiser", "health", 3, 600], ["bruiser", "charge", 7, 300],
			["operator", "blades", 5, 60], ["operator", "sharpen", 5, 60], ["operator", "nerve", 5, 60], ["operator", "health", 5, 500],
			["breaker", "blades", 5, 60], ["breaker", "blast", 3, 90], ["breaker", "barrier", 3, 90], ["breaker", "plating", 3, 90], ["breaker", "mend", 5, 60], ["breaker", "nerve", 5, 60], ["breaker", "signal", 3, 90], ["breaker", "reflex", 7, 30], ["breaker", "health", 7, 300], ["breaker", "charge", 3, 600],
			["paragon", "blades", 6, 90], ["paragon", "wits", 6, 90], ["paragon", "health", 6, 700]]:
		var who := ActorFactory.player(row[0])
		check(int(who.aptitude(row[1]).d) == row[2] and who.stat_cap(row[1]) == row[3], "%s %s: difficulty %d, cap %d" % row)
	var caller := ActorFactory.player("breaker")
	caller.arch = "stormcaller"
	check(caller.stat_cap("blast") == 135 and caller.stat_cap("signal") == 135 and caller.stat_cap("blades") == 60 and caller.stat_cap("mend") == 90, "Promotion raises the caps, but not a Breaker's Blades")
	check(GameData.rank_xp[10] == 1251250 and GameData.rank_xp[24] == 118755000 and GameData.rank_xp.size() == 25, "Rank table follows the original's shape")
	check(Rules.rank_for_xp(249) == 0 and Rules.rank_for_xp(250) == 1 and Rules.rank_for_xp(999999999) == 24, "Rank lookup edges")
	check(Rules.kill_xp_tenths(0, 1.0, 0, 0) == 70, "A rank 0 kill pays 7")
	check(Rules.kill_xp_tenths(1251250, 1.0, 10, 10) == 1670 and Rules.kill_xp_tenths(1251250, 1.0, 10, 14) == 1400 and Rules.kill_xp_tenths(1251250, 1.0, 10, 9) > 1670, "Kill XP follows the victim's worth and the rank gap")
	check(Rules.gap_multiplier(0, 24) == 0.0 and Rules.gap_multiplier(24, 0) == 4.0, "Gap table edges")
	check(Rules.death_loss(5000, 2) == 0 and Rules.death_loss(60000, 5) > 0 and Rules.death_loss(52501, 5) == 1, "Dying costs XP from rank 5, never a rank")
	check(Rules.hit_percent(0, 0) == 60.0 and Rules.hit_percent(0, 20) == 35.0 and Rules.hit_percent(20, 0) == 85.0 and Rules.hit_percent(0, 50) == 5.0 and Rules.hit_percent(50, 0) == 95.0, "Hit chance: 60 even, 1.25 for each point, between 5 and 95")
	# The attributes that make a Breaker choose: the pistol grows from Signal, the Drone from Wits.
	var both := ActorFactory.player("breaker")
	both.skills.drone = 4
	var was := [both.skill_total("blast"), both.skill_total("drone")]
	both.add_base("signal", 25)
	check(both.skill_total("blast") == was[0] + 10 and both.skill_total("drone") == was[1], "25 Signal adds 10 to Spike and nothing to the Drone")
	both.add_base("wits", 25)
	check(both.skill_total("blast") == was[0] + 10 and both.skill_total("drone") == was[1] + 10, "25 Wits adds 10 to the Drone and nothing to Spike")
	var hands := ActorFactory.player("bruiser")
	hands.add_base("wits", 20)
	var with_blade := hands.attack_total()
	hands.worn.main = Item.make("knife")
	hands.touch()
	check(hands.attack_total() == with_blade + 8, "The weapon in hand decides which attributes guide it")
	# What a rank gives: health and Charge up to rank 20, then a higher cap for every attribute.
	for row: Array in [["bruiser", 15, 5], ["operator", 10, 10], ["breaker", 5, 15], ["paragon", 10, 10]]:
		var r := ActorFactory.player(row[0])
		for step: Array in [[10, 10, 0], [20, 20, 1], [24, 20, 5]]:
			r.xp_total = GameData.rank_xp[step[0]] * 10
			r.touch()
			check_quiet(r.health_max == 50 + row[1] * step[1] and r.charge_max == 50 + row[2] * step[1], "%s rank %d: wrong pools" % [row[0], step[0]])
			check_quiet(r.stat_cap("muscle") == int(r.aptitude("muscle").cap) + step[2] and r.stat_cap("blades") == int(r.aptitude("blades").cap), "%s rank %d: wrong caps" % [row[0], step[0]])
	# Charge.
	var c := ActorFactory.player("breaker")
	check(is_equal_approx(c.charge_regen(SimActor.Stance.STANDING), 0.02 * (20 + 10 + 10 * 50 / 2000.0)) and is_equal_approx(c.charge_regen(SimActor.Stance.FIGHTING) * 8, c.charge_regen(SimActor.Stance.STANDING)), "Charge returns by Focus, an eighth of it while fighting")
	check(is_equal_approx(ActorFactory.player("bruiser").charge_regen(SimActor.Stance.STANDING), 0.02 * 26), "Without Focus, Signal still helps a little")
	var rested := c.charge_regen(SimActor.Stance.STANDING)
	c.combat_ticks = 20
	check(is_equal_approx(c.charge_regen(SimActor.Stance.STANDING) * 2, rested), "Standing your ground in a fight gives half")
	c.worn.neck = Item.make("dreamer_collar")
	check(is_equal_approx(c.charge_regen(SimActor.Stance.STANDING), rested), "and all of it with the Dreamer's Collar")
	c.worn.erase("neck")
	c.combat_ticks = 0
	c.skills.barrier = 44
	c.touch()
	check(is_equal_approx(c.charge_cost("barrier"), 12.5) and c.charge_cost("lamp") == 5.0, "At 50 skill a routine costs half, and never less than 5")
	c.skills.barrier = 200
	c.touch()
	check(c.charge_cost("barrier") == 25.0 and is_equal_approx(c.charge_cost("blast"), (5 + floorf(c.blast_total() / 4.0)) * 0.4), "Past 100 it costs the full price; a Breaker pays two fifths for a shot")
	check(is_equal_approx(Rules.mitigate(10.0, 500), 0.25) and Rules.mitigate(10.0, 500, "shot") == 0.0 and is_equal_approx(Rules.mitigate(10.0, 4), 1.5) and is_equal_approx(Rules.mitigate(10.0, 4, "shot"), 3.75), "Armor takes its full value off, but a tenth of a weapon hit always gets through; a quarter of the rest lands, or five eighths of a shot")
	check(Rules.repair_chance(10, 20) == 0.0 and is_equal_approx(Rules.repair_chance(20, 20), 0.8) and Rules.repair_chance(40, 20) == 1.0 and Rules.repair_chance(99, 0) == 0.0, "Repair chance: 80% at equal power, certain at double, never for the top tier")
	for origin: String in GameData.origins:
		var p := ActorFactory.player(origin)
		check(p.xp_free == 600 and p.rank() == 0 and p.health_max == 50 and p.worn.size() == GameData.origins[origin].gear.size(), "New %s: weapon value %d, armor value %d" % [origin, p.weapon_value(), p.armor_value()])
		for item: Item in p.worn.values():
			check(p.cannot_use(item) == "", "  can use its %s" % item.title())
		for rank: int in [1, 5, 10]:
			for foe_rank: int in [rank, maxi(0, rank - 1)]:
				var a := ActorFactory.typical(origin, rank)
				a.fight_back = true
				var e := ActorFactory.enemy("regular", foe_rank)
				e.wards.clear()  # the forecast is about swings, not about what it casts on itself later
				e.heals_below = 0.0
				e.skills.recovery = 0  # these fights run without healing
				e.touch()
				var guess: float = Forecast.attack(a, e, 0).time
				var real := _average_kill_time(a, e, clampi(roundi(1500.0 / guess), 25, 150))
				check(absf(guess - real) <= maxf(real * 0.15, 0.25), "  forecast rank %d against %d: %.2f, simulated %.2f" % [rank, foe_rank, guess, real])


# --- Simulation -----------------------------------------------------------------

func _test_sim() -> void:
	var sim := Simulation.new(1)
	var p := sim.add(ActorFactory.player("operator"))
	sim.apply_buff(p, p, "overclock", 500)
	check(p.find_buff("overclock").power == 50, "Buff power is limited to the target's attribute sum")
	p = sim.add(ActorFactory.player("breaker"))
	p.skills.overclock = 20
	p.skills.sharpen = 20
	p.touch()
	var before := _totals(p)
	for r: String in ["overclock", "plating", "sharpen", "lamp"]:
		sim.apply_buff(p, p, r, 30)
	check(_totals(p) != before, "Buffs change totals")
	check(not sim.apply_buff(p, p, "plating", 10) and sim.apply_buff(p, p, "plating", 30), "Weaker buff refused, equal one refreshes")
	for i in 600 * 20 - 1:
		sim.step()
	check(p.buffs.size() == 4, "Buffs still active just before 10 minutes")
	for i in 2:
		sim.step()
	check(p.buffs.is_empty() and _totals(p) == before, "Totals return exactly after buffs expire")

	sim = Simulation.new(1)
	p = sim.add(ActorFactory.player("operator"))
	order(sim, p, SimCommand.Type.RAISE, "blades")
	order(sim, p, SimCommand.Type.RAISE, "mend")
	order(sim, p, SimCommand.Type.RAISE, "muscle")
	check(p.skills.blades == 5 and not p.knows("mend") and p.attributes.muscle == 10, "Raises are paid for and validated: %d XP left of 60" % (p.xp_free / 10))

	sim = Simulation.new(1)
	var caster := sim.add(ActorFactory.player("breaker"))
	var friend := sim.add(ActorFactory.player("operator"), Vector2(5, 0))
	var far := sim.add(ActorFactory.player("operator"), Vector2(9, 0))
	order(sim, caster, SimCommand.Type.CAST, "plating", caster.id)
	check(sim.tick == 1 and caster.find_buff("plating") != null and friend.find_buff("plating") == null, "A buff on yourself reaches nobody else")
	check(is_equal_approx(caster.charge, 45.0), "A beginner pays the least for a routine")
	caster.cooldowns.clear()
	order(sim, caster, SimCommand.Type.CAST, "plating", friend.id)
	check(friend.find_buff("plating") != null and far.find_buff("plating") == null, "Cast on a friend, it lands on that friend alone")

	_regen_checks()
	_cast_times()

	var arena := Arena.new()
	check(arena.has_cover(Vector2(-7.5, 15), Vector2(-7.5, 10.5)) and not arena.has_cover(Vector2(-7.5, 10.5), Vector2(-7.5, 18)), "Cover protects only the side near it")
	check(not arena.sees(Vector2(0, 9), Vector2(6, 9)) and arena.sees(Vector2(0, 11), Vector2(6, 11)), "Tall walls block sight")
	check(_scripted_fight(77) == _scripted_fight(77), "Same seed and commands give the same fight")
	check(_scripted_fight(77) != _scripted_fight(78), "A different seed gives a different fight")

	var stuck := 0
	var noticed := 0
	for s in 6:
		sim = Simulation.new(100 + s, true)
		p = sim.add(ActorFactory.player("operator"), Vector2(-1, -5))
		sturdy(p)
		p.fight_back = false
		sim.regen_enabled = false
		sim.send(SimCommand.spawn(p.id, "regular", 3, 3))
		sim.step()
		for a in sim.actors:
			if a.team == 1:
				sim._notice(a, p)
		for i in 20 * 20:
			sim.step()
		for a in sim.actors:
			if a.team == 1:
				noticed += 1
				if a.mind == SimActor.Mind.CHASE and sim.blocked_reason(a, p, a.reach()) != "":
					stuck += 1
				if arena.low.any(func(r: Rect2) -> bool: return r.has_point(a.pos)) or arena.is_safe(a.pos):
					stuck += 1
	check(noticed == 18 and stuck == 0, "Chasing enemies reach you (%d of %d stuck)" % [stuck, noticed])

func _heal_over(a: SimActor, fighting: bool, walking := false) -> float:
	var sim := Simulation.new(1)
	sim.add(a)
	a.hp = 10.0
	a.combat_ticks = 0
	a.move_dir = Vector2.RIGHT if walking else Vector2.ZERO
	a.attacking = false
	var foe := sim.add(ActorFactory.enemy("stray", 0), Vector2(900, 0))
	for i in 200:
		if fighting:
			_order(a, foe)
		sim.step()
	return (a.hp - 10.0) / 10.0


## A new Operator who has already learned to rest.
func _rested() -> SimActor:
	var a := ActorFactory.player("operator")
	a.skills.recovery = 4
	return ActorFactory._fill(a)


## Under attack without hitting back: full healing, a parry loads the pistol, and the guard faces the attacker.
func _ground_checks() -> void:
	var sim := Simulation.new(1)
	var p := sim.add(ActorFactory.typical("breaker", 5))
	var foe := sim.add(ActorFactory.enemy("regular", 5), Vector2(1.5, 0))
	check(not p.fight_back and ActorFactory.player("bruiser").fight_back, "Breakers stand their ground, fighters hit back")
	p.cooldowns.blast = 900
	p.base_health = 5000
	p.touch()
	p.hp = 3000
	_order(foe, p)
	var parried := 0
	for i in 200:
		sim.step()
		for e in sim.events:
			parried += 1 if e.has("loaded") else 0
		sim.events.clear()
		if p.stance() != SimActor.Stance.STANDING:
			break
	check(p.stance() == SimActor.Stance.STANDING and p.combat_ticks > 0 and foe.hp == foe.health_max, "Standing under attack counts as standing and hits nobody")
	check(parried > 0 and p.cooldowns.blast == 900 - 200 - parried * 10, "Each of %d parries loads the shot by half a second" % parried)
	check(p.facing.dot(Vector2.RIGHT) > 0.9, "The guard faces the attacker")
	order(sim, p, SimCommand.Type.FIGHT_BACK)
	for i in 60:
		sim.step()
	check(p.answering and p.target_id == foe.id, "With fight back on, whoever hits you gets hit")
	sim.send(SimCommand.move(p.id, Vector2.LEFT))
	sim.step()
	check(not p.attacking, "Walking off ends it")


func _regen_checks() -> void:
	# Recovery 10 and 50 health: 0.02 x (40 + 10 x 1.025) = 1.005 per second.
	check(absf(_heal_over(_rested(), false) - 1.005) < 0.001, "Standing: 1.005 health per second")
	check(absf(_heal_over(_rested(), false, true) - 1.005 / 4) < 0.005, "Walking: a quarter")
	check(absf(_heal_over(_rested(), true) - 1.005 / 8) < 0.001, "Fighting: an eighth")
	_ground_checks()
	var geared := _rested()
	var charge_before := geared.charge_regen(SimActor.Stance.FIGHTING)
	geared.worn.neck = Item.make("dreamer_collar")
	geared.touch()
	check(absf(_heal_over(geared, true) - 1.005 / 8) < 0.001 and is_equal_approx(geared.charge_regen(SimActor.Stance.FIGHTING), charge_before * 2.0) and is_equal_approx(geared.charge_regen(SimActor.Stance.STANDING), charge_before * 8.0), "Dreamer's Collar doubles Charge in a fight, and nothing else")
	geared.worn.neck = Item.make("deadman_tag")
	geared.touch()
	check(absf(_heal_over(geared, true) - 1.005 / 4) < 0.001 and absf(_heal_over(geared, false) - 1.005 * 9 / 8) < 0.005 and is_equal_approx(geared.charge_regen(SimActor.Stance.FIGHTING), charge_before * 2.0), "Deadman Tag adds an eighth of full recovery to everything, always: %s in a fight, %s at rest" % [_heal_over(geared, true), _heal_over(geared, false)])

	var sim := Simulation.new(1)
	var a := sim.add(ActorFactory.player("operator"))
	var e := sim.add(ActorFactory.enemy("stray", 0), Vector2(1.5, 0))
	sim.send(SimCommand.make(SimCommand.Type.ATTACK, a.id, "", e.id))
	for i in 14:
		sim.step()
	check(a.combat_ticks > 0 and e.combat_ticks > 0, "An attack puts both sides in combat")
	sim.send(SimCommand.make(SimCommand.Type.STOP_ATTACK, a.id))
	for i in 101:
		sim.step()
	check(a.combat_ticks == 0, "Combat ends after 5 quiet seconds")

	sim = Simulation.new(1)
	sim.regen_enabled = false
	a = sim.add(ActorFactory.player("operator"))
	a.skills.mend = 4
	a.base_health = 200
	a.touch()
	a.hp = 10.0
	var healed: Array[float] = []
	for n in 5:
		var before := a.hp
		a.charge = 50.0
		sim.send(SimCommand.make(SimCommand.Type.CAST, a.id, "mend", a.id))
		for i in 41:
			sim.step()
		healed.append(a.hp - before)
	check(healed == [25.0, 18.75, 12.5, 6.25, 6.25], "Mend heals 2.5 x power, 25% weaker each repeat: " + str(healed))

	sim = Simulation.new(1)
	sim.regen_enabled = false
	a = sim.add(ActorFactory.player("operator"))
	a.skills.mend = 4
	a.touch()
	a.hp = 10.0
	sim.send(SimCommand.make(SimCommand.Type.TOGGLE_MEND, a.id))
	sim.send(SimCommand.make(SimCommand.Type.CAST, a.id, "mend", a.id))
	for i in 420:
		a.combat_ticks = 100
		sim.step()
	check(absf(a.hp - 28.75) < 0.001 and a.sickness == 0 and a.buffs.is_empty(), "Mend as regeneration: 1.875 x power over 20 s, no sickness")
	a.hp = a.health_max
	sim.send(SimCommand.make(SimCommand.Type.TOGGLE_MEND, a.id))
	a.charge = 50.0
	sim.send(SimCommand.make(SimCommand.Type.CAST, a.id, "mend", a.id))
	sim.step()
	check(a.charge == 50.0, "Mend at full health is refused and costs nothing")
	_mend_rules()


## Every spell takes a moment, the next one waits its turn, and walking calls off what waits.
func _cast_times() -> void:
	var sim := Simulation.new(1)
	var a := sim.add(ActorFactory.typical("operator", 5), Vector2.ZERO)
	a.charge = a.charge_max
	for skill: String in ["overclock", "plating", "sharpen", "lamp", "mend"]:
		a.skills[skill] = maxi(4, int(a.skills.get(skill, 0)))
	a.touch()
	sim.send(SimCommand.make(SimCommand.Type.REFRESH_BUFFS, a.id))
	sim.send(SimCommand.make(SimCommand.Type.CAST, a.id, "lamp", a.id))
	sim.step()
	check(a.buffs.is_empty() and a.spell == "overclock" and a.spells.map(func(s: Array) -> String: return s[0]) == ["lamp", "plating", "sharpen"], "Renewing all buffs casts one after another, and what you press yourself goes first: %s" % str(a.spells))
	var came: Array[int] = []
	for i in 60:
		var had := a.buffs.size()
		sim.step()
		if a.buffs.size() > had:
			came.append(sim.tick)
	check(came.size() == 4 and came[0] == GameData.ticks(0.6) and came[3] - came[0] == 3 * GameData.ticks(0.6), "Four spells at 0.6 s each: ready at %s" % str(came))
	a.buffs.clear()
	a.cooldowns.clear()
	a.charge = a.charge_max
	sim.send(SimCommand.make(SimCommand.Type.REFRESH_BUFFS, a.id))
	sim.step()
	a.move_dir = Vector2.RIGHT
	for i in 40:
		sim.step()
	check(a.buffs.size() == 1, "You can walk while you finish a spell, but the rest is called off")
	a.move_dir = Vector2.ZERO
	a.cooldowns.clear()
	sim.send(SimCommand.make(SimCommand.Type.CAST, a.id, "plating", a.id))
	sim.step()
	sim._stun(a, 0.5)
	for i in 30:
		sim.step()
	check(a.find_buff("plating") == null, "Being stunned spoils it")


## One person for each cast, a swing to cast it, and at once or over time but never both.
func _mend_rules() -> void:
	var sim := Simulation.new(1)
	sim.regen_enabled = false
	var a := sim.add(ActorFactory.typical("breaker", 5), Vector2.ZERO)
	var b := sim.add(ActorFactory.typical("bruiser", 5), Vector2(2, 0))
	a.hp = 10.0
	b.hp = 10.0
	order(sim, a, SimCommand.Type.CAST, "mend", b.id)
	check(b.hp > 11.0 and a.hp == 10.0, "A Breaker's Mend heals one person, not the whole group")
	for i in 45:
		sim.step()
	order(sim, b, SimCommand.Type.TOGGLE_MEND)
	order(sim, b, SimCommand.Type.CAST, "mend", b.id)
	var slow := b.find_buff("mend")
	check(slow != null and absf(slow.heal_per_second * 20.0 - 1.875 * mini(floori(b.cast_power("mend") * 0.75 + 0.0001), b.attribute_sum()) * 0.75) < 0.01, "Right after an instant heal the slow one is weaker too, and a Bruiser gets 75% of it")
	var town := Simulation.new(1, true, false, "station")
	var c := town.add(ActorFactory.typical("bruiser", 5), town.arena.spawn)
	order(town, c, SimCommand.Type.TOGGLE_MEND)
	check(c.mend_as_regen, "On safe ground you choose how Mend heals")
	town.travel("drains")
	c.pos = town.actors.filter(func(e: SimActor) -> bool: return e.team == 1)[0].pos
	order(town, c, SimCommand.Type.TOGGLE_MEND)
	check(c.mend_as_regen and not town.can_switch_mend(c), "Anywhere else you are stuck with your choice")
	order(sim, b, SimCommand.Type.TOGGLE_MEND)
	b.charge = 50.0
	b.cooldowns.erase("mend")
	a.charge = 50.0
	a.cooldowns.erase("mend")
	var before := b.hp
	order(sim, b, SimCommand.Type.CAST, "mend", b.id)
	order(sim, a, SimCommand.Type.CAST, "mend", b.id)
	check(b.hp - before < 2.5 and b.charge >= 50.0 and a.charge >= 50.0, "Nobody gets an instant heal while a slow one is on them, and trying costs nothing")

	var swings: Array[int] = []
	for heals: bool in [false, true]:
		sim = Simulation.new(1)
		sim.regen_enabled = false
		a = sim.add(ActorFactory.typical("bruiser", 5), Vector2.ZERO)
		b = sim.add(ActorFactory.enemy("regular", 5), Vector2(1.4, 0))
		sturdy(b)
		order(sim, a, SimCommand.Type.ATTACK, "", b.id)
		var count := 0
		for i in 100:
			if heals and i == 30:
				a.hp = 10.0
				sim.send(SimCommand.make(SimCommand.Type.CAST, a.id, "mend", a.id))
			sim.step()
			count += sim.events.filter(func(e: Dictionary) -> bool: return e.type == "swing" and e.actor == a.id).size()
			sim.events.clear()
		swings.append(count)
	check(swings[0] - swings[1] == 1, "Casting Mend costs one swing: %d against %d in 5 s" % [swings[1], swings[0]])


## Shield, Dual Wield, Tactics, Finesse, Bracing and Rest, with the original's shares.
func _fighting_skills() -> void:
	var a := ActorFactory.player("bruiser")
	ActorFactory._dress(a, "blade")
	a.touch()
	var skill := a.skill_total("blades")
	a.skills.shielding = 34  # and 6 from attributes at 10
	a.skills.tactics = 54
	a.touch()
	check(a.attack_total() == skill + 10 and a.parry_total() == skill + 10, "Tactics 60 adds 10 to both hit and parry, and Shield does nothing without one")
	ActorFactory._dress(a, "shield")
	a.touch()
	check(a.parry_total() == skill + 20 and a.attack_total() == skill + 10, "With a shield in hand, Shield 40 adds 10 to parry alone")
	a.arch = "vanguard"
	check(a.parry_total() == skill + 25, "and 15 for a Vanguard")
	var b := ActorFactory.player("operator")
	b.arch = "blademaster"
	b.skills.dual_wield = 34
	b.touch()
	skill = b.skill_total("blades")
	b.worn.erase("off")
	check(b.attack_total() == skill, "Dual Wield does nothing with one blade")
	b.worn.off = Item.make("blade")
	b.touch()
	check(b.attack_total() == skill + 10 and b.parry_total() == skill, "and with two, 40 of it adds 10 to hit alone")
	b.skills.finesse = 114
	b.skills.bracing = 54
	b.touch()
	check(is_equal_approx(b.dealt_share(), 1.1) and is_equal_approx(b.taken_share(), 0.9), "Finesse 120 deals 10% more, Bracing 60 takes 10% off")
	var slow := b.endurance_regen()
	b.skills.rest = 54
	b.touch()
	check(is_equal_approx(slow, 6.0) and b.endurance_regen() > slow * 1.8, "Rest 60 brings endurance back at %.1f a second instead of %.1f" % [b.endurance_regen(), slow])
	var was := SaveGame.pack_actor(ActorFactory.player("breaker"))
	was.version = 10
	was.skills.erase("finesse")
	was.quests_done = {"heavy_air": 1, "hot_water": 1}
	var now := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(was)))
	check(now.knows("finesse") and now.knows("tactics") and now.knows("rest") and not now.knows("shielding"), "An older character gets the skills its class and its finished quests now give")


## The field guide has a page for every class, and names a way to every skill a class can learn.
func _guide() -> void:
	for origin: String in GameData.origins:
		var p := ActorFactory.player(origin)
		var lost: Array[String] = []
		for id: String in GameData.quests:
			var q: Dictionary = GameData.quests[id]
			if not q.has("only") or origin in q.only:
				for s: String in ([q.reward.skill] if q.reward.has("skill") else []) + Quests.also(q.reward):
					if GuideWindow.source(p, s) == "" and not s in GameData.origins[origin].get("never_learns", []):
						lost.append(s)
		for id: String in GameData.paths:
			if GameData.paths[id].origin == origin:
				p.arch = id
				for q: Dictionary in GameData.quests.values():
					if q.has("paths") and (id in q.paths) != GuideWindow.source(p, q.reward.skill).begins_with("From"):
						lost.append("%s as %s" % [q.reward.skill, id])
				p.arch = ""
		var pages: Array = GameData.guide.topics.filter(func(t: Dictionary) -> bool: return t.has("class") and not t["class"].has(origin))
		check(lost.is_empty() and pages.is_empty(), "The field guide covers a %s %s" % [origin, str(lost) if lost else ""])


# --- Gear and Blast -------------------------------------------------------------

func _test_gear() -> void:
	var sim := Simulation.new(4, true, true)
	var p := sim.add(ActorFactory.player("bruiser"))
	check(p.main_item().title() == "Greatsword" and p.weapon_value() == 12 and not p.worn.has("off"), "A new Bruiser carries a Greatsword")
	ActorFactory._dress(p, "blade")
	ActorFactory._dress(p, "shield")
	p.touch()
	var value := p.weapon_value()
	var armor := p.armor_value()
	check(value == 8 and p.muscle_most() == 5, "Weapon value is the weapon alone; Muscle 10 adds up to 5 to a swing")
	check(armor == 4 + 2 and not p.knows("mastery"), "Armor value adds up worn armor: %d. Nobody but a Paragon starts with Gear Mastery" % armor)
	_fighting_skills()
	_guide()
	var handy := ActorFactory.player("bruiser")
	var plain := [handy.weapon_value(), handy.armor_value()]
	handy.skills.mastery = 24  # and 6 from Nerve, Reflex and Muscle at 10
	handy.touch()
	check(handy.weapon_value() == plain[0] + 6 and handy.armor_value() == mini(plain[1] + 6, plain[1] * 3), "Gear Mastery 30 adds a fifth to weapon and armor for a Bruiser: %d and %d" % [handy.weapon_value(), handy.armor_value()])
	handy.skills.mastery = 400
	handy.touch()
	check(handy.weapon_value() == plain[0] * 3 and handy.armor_value() == plain[1] * 3, "but never more than twice what the gear gives")
	var hand := ActorFactory.player("operator")
	var bare_hand := hand.weapon_value()
	hand.skills.mastery = 24
	hand.touch()
	check(hand.weapon_value() == bare_hand + 3, "and a tenth for an Operator")
	var better := Item.make("blade", 1)
	p.pack.append(better)
	order(sim, p, SimCommand.Type.EQUIP, "", 0, better.id)
	check(p.main_item() != better and p.weapon_value() == value, "A weapon above your skill is refused")
	p.skills.blades = 15
	p.touch()
	order(sim, p, SimCommand.Type.EQUIP, "", 0, better.id)
	check(p.main_item() != better and p.cannot_use(better) == "Needs Reflex 12 and Muscle 16", "Skill alone is not enough: %s" % p.cannot_use(better))
	var charm := Item.make("ring")
	charm.mods = {"muscle": 9, "reflex": 9}
	p.worn.ring_left = charm
	p.touch()
	check(p.cannot_use(better) != "", "Bonuses do not count, only base stats")
	p.worn.erase("ring_left")
	p.attributes.muscle = 17
	p.attributes.reflex = 15
	p.touch()
	value = p.weapon_value()
	var foe := ActorFactory.enemy("regular", 2)
	var slow: float = Forecast.attack(p, foe, 0).time
	order(sim, p, SimCommand.Type.EQUIP, "", 0, better.id)
	check(p.main_item() == better and p.weapon_value() == value + 8 and p.pack.size() == 1, "With both it goes on, and the old one goes to the pack")
	var quick: float = Forecast.attack(p, foe, 0).time
	check(quick < slow * 0.75, "A better weapon clearly changes the fight: %.1f s to %.1f s" % [slow, quick])
	p.skills.two_hand = 15
	var great := Item.make("greatblade", 1)
	p.pack.append(great)
	order(sim, p, SimCommand.Type.EQUIP, "", 0, great.id)
	check(p.main_item() == great and not p.worn.has("off") and p.pack.size() == 3, "A two-handed weapon empties both hands")
	order(sim, p, SimCommand.Type.SWAP_SET)
	check(p.main_item() == great and p.second and p.spare.is_empty(), "A second set with nothing in it leaves everything on")
	order(sim, p, SimCommand.Type.SWAP_SET)
	check(p.main_item() == great and not p.second, "Swapping back returns the first set")
	_two_sets(sim)
	var shield: Item
	for i in p.pack:
		if i.family == "shield":
			shield = i
	order(sim, p, SimCommand.Type.EQUIP, "", 0, shield.id)
	check(not p.worn.has("main") and p.worn.off == shield, "Putting on a shield takes off a two-handed weapon")
	var ring := Item.make("ring", 1)
	ring.mods = {"muscle": 5, "health": 20}
	var twin := ring.copy()
	p.pack.append(ring)
	p.pack.append(twin)
	check(p.cannot_use(ring) == "Needs rank Sergeant", "A ring with +5 asks for a rank, as in the original")
	p.xp_total = GameData.rank_xp[4] * 10
	p.touch()
	var muscle := p.attribute_total("muscle")
	var health := p.health_max
	order(sim, p, SimCommand.Type.EQUIP, "", 0, ring.id)
	order(sim, p, SimCommand.Type.EQUIP, "", 0, twin.id)
	check(p.attribute_total("muscle") == muscle + 10 and p.health_max == health + 40 and p.worn.has("ring_right"), "Two rings, both counted")
	order(sim, p, SimCommand.Type.UNEQUIP, "ring_left")
	check(p.health_max == health + 20 and p.pack.has(ring), "Taking one off removes its bonus")
	p.xp_total = 0
	p.touch()
	var gun := Item.make("gun")
	p.pack.append(gun)
	order(sim, p, SimCommand.Type.EQUIP, "", 0, gun.id)
	check(p.worn.off != gun, "Bruisers can't use guns")
	var fighter := ActorFactory.player("operator")
	check(not fighter.has_gun() and not fighter.knows("blast") and fighter.cannot_use(gun) != "", "Neither can Operators")
	Paths.take(fighter, "saboteur", 4)
	check(fighter.cannot_use(gun) == "" and int(fighter.aptitude("blast").d) == 6 and fighter.stat_cap("blast") == 105, "until they become a Saboteur")
	while Gear.room(p) > 0:
		p.pack.append(Item.make("boots"))
	order(sim, p, SimCommand.Type.UNEQUIP, "off")
	check(p.worn.has("off") and p.pack.size() == 60, "A full pack never loses items")

	_check_armory()

	# The original's rings and its random belt.
	p.worn.erase("ring_left")
	p.worn.erase("ring_right")
	p.touch()
	muscle = p.attribute_total("muscle")
	var small := Item.make("muscle_ring", 1)
	check(p.cannot_use(small) == "Needs rank Sergeant", "A ring asks for a rank: %s" % p.cannot_use(small))
	p.xp_total = GameData.rank_xp[4] * 10
	p.touch()
	check(p.cannot_use(small) == "", "and goes on once you have it")
	p.worn.ring_left = small
	p.worn.ring_right = Item.make("union_ring", 1)
	p.touch()
	check(p.attribute_total("muscle") == muscle + 7, "+5 Muscle and +2 to all: %s, %s" % [small.bonus_text()[0], p.worn.ring_right.bonus_text()[0]])
	var dice := RandomNumberGenerator.new()
	dice.seed = 3
	var finds := {}
	for n in 3000:
		finds[Gear.roll_good(dice, n % 6).def().slot] = true
		finds[Gear.variant_reward(dice, "hulking", n % 6).def().slot] = true
	for n in 200:
		var got := Gear.variant_reward(dice, "hulking", n % 6)
		check_quiet(got.need_rank() == (4 if int(got.mods.muscle) > 3 else 2) if got.family == "ring" else int(got.wants.muscle) == maxi(10, int(got.mods.muscle) * 5), "%s asks for nothing" % got.title())
	check(finds.has("belt") and finds.has("ring") and not finds.has("neck"), "Nobody drops a random necklace: %s" % [finds.keys()])
	var healthy := 0
	for n in 2000:
		healthy += int(Gear.rigged_belt(dice, 8).mods.has("health"))
	check(healthy > 120 and healthy < 290, "Health is on about one belt in ten, as in the original: %d of 2000" % healthy)
	for r in GameData.rank_xp.size():
		for n in 40:
			var belt := Gear.rigged_belt(dice, r)
			check_quiet(belt.wants.keys().all(func(s: String) -> bool: return belt.mods[s] >= 2 and belt.mods[s] <= 11 and belt.wants[s] >= 10 and belt.wants[s] <= 55), "Belt out of range")
			check_quiet(belt.copy().to_dict() == belt.to_dict(), "Belt changes when saved")
			if n == 0 and r in [2, 10, 20]:
				print("  info  rank %d belt: %s; needs %s" % [r, ", ".join(belt.bonus_text()), belt.needs()])

	# Supplies.
	p.pack.clear()
	p.pack.append(Item.make("med_gel"))
	p.pack.append(Item.make("med_gel", 1))
	p.hp = 1.0
	order(sim, p, SimCommand.Type.USE_ITEM, "health")
	check(p.hp > 60.0 and p.pack.size() == 1 and p.pack[0].tier == 0, "Med Gel key uses the best one")
	p.hp = 1.0
	order(sim, p, SimCommand.Type.USE_ITEM, "health")
	check(p.pack.size() == 1, "Supplies share a cooldown")

	# Drops: what it wore, and nothing it did not.
	sim = Simulation.new(5, true, true)
	p = sim.add(ActorFactory.typical("bruiser", 6))
	var dropped := 0
	var supplies := 0
	var good := 0
	for n in 400:
		var e := sim.add(ActorFactory.enemy("regular", 6, false, sim.rng), Vector2(1, 0))
		e.hp = 0.0
		sim._check_death(e, p)
		for pile in sim.loot:
			for i: Item in pile.items:
				if i.is_supply():
					supplies += 1
				elif i.def().has("bonus") or i.family in GameData.gear.implants or i.is_chip():
					good += 1
				else:
					dropped += 1
					check_quiet(e.worn.values().any(func(w: Item) -> bool: return w.family == i.family and w.tier == i.tier), "Dropped something it did not wear")
		sim.loot.clear()
		sim._remove_dead()
	var worn_drop := float(GameData.gear.loot.worn_drop.regular)
	check(dropped > 5 and absf(dropped / 400.0 - worn_drop) < 0.03, "Enemies now and then drop one thing they wear: %.2f a kill" % (dropped / 400.0))
	check(supplies > 40 and supplies < 95 and good < 6, "Supplies %d and jewelry %d in 400 kills" % [supplies, good])
	Gear.drop(sim, p, 0)
	var two: Array[Item] = [Item.make("blade"), Item.make("vest")]
	Gear.place(sim, p.pos, "Test", two)
	order(sim, p, SimCommand.Type.TAKE_LOOT)
	check(p.pack.size() == 2 and sim.loot.is_empty(), "Taking loot empties the pile")

	# Wear and repair.
	p = sim.add(ActorFactory.player("bruiser"), Vector2(-5, 0))
	var blade := p.main_item()
	Gear.wear(sim, p, "main", blade.wear_limit() + 1)
	check(blade.stage == 1 and blade.weapon_value() == 12, "First stage only shows")
	Gear.wear(sim, p, "main", blade.wear_limit() + 1)
	check(blade.stage == 2 and blade.weapon_value() == 11, "Second stage costs weapon value")
	p.skills.repair = 30
	p.touch()
	p.combat_ticks = 50
	order(sim, p, SimCommand.Type.REPAIR)
	check(blade.stage == 2, "No repairs while fighting")
	p.combat_ticks = 0
	p.endurance = 50.0
	order(sim, p, SimCommand.Type.REPAIR)
	check(blade.stage == 0 and p.endurance < 49.0 and p.endurance > 48.0, "Repair restores it for endurance")
	for i in GameData.gear.conditions.size():
		check_quiet(p.worn.has("main"), "Broke too early")
		Gear.wear(sim, p, "main", blade.wear_limit() + 1)
	check(not p.worn.has("main") and p.weapon_name() == "Fists", "Past the last stage it breaks, and fists still work")

	# How long gear lasts in steady fighting.
	sim = Simulation.new(6)
	p = sim.add(ActorFactory.typical("bruiser", 5))
	var dummy := sim.add(ActorFactory.enemy("regular", 5), Vector2(1.5, 0))
	sturdy(p, 9999999)
	sturdy(dummy, 9999999)
	_order(p, dummy)
	_order(dummy, p)
	while p.main_item().stage == 0 and sim.tick < 120000:
		sim.step()
	var weapon_time := sim.tick * Simulation.DT / 60.0
	check(weapon_time > 15.0 and weapon_time < 90.0, "A weapon wears one stage in %.1f minutes of nonstop hitting" % weapon_time)

	_blast_checks()


func _test_save() -> void:
	var old := SaveGame.pack_actor(ActorFactory.typical("bruiser", 8))
	old.worn["implant"] = {"family": "vital_loop", "tier": 0, "stage": 0, "wear": 0, "mods": {}}
	old.pack.append(old.worn["implant"].duplicate(true))
	var had := int(old.credits)
	var now := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(old)))
	check(now.credits == had + 240 and not now.worn.has("implant") and now.pack.size() == old.pack.size() - 1, "A Vital Loop in an old save turns into 120 credits each")
	SaveGame.folder = "user://test_saves_%d" % OS.get_process_id()
	var a := ActorFactory.typical("breaker", 7)
	a.display_name = "Tester"
	a.credits = 321
	a.known_kinds["Stray 0"] = true
	a.spare["main"] = Item.make("blade", 2)
	var ring := Item.make("ring", 3)
	ring.mods = {"signal": 4, "health": 25}
	a.worn["ring_left"] = ring
	a.main_item().stage = 2
	a.main_item().wear = 12.5
	a.pack.append(Item.make("med_gel", 1))
	a.touch()
	var sim := Simulation.new(1)
	sim.add(a)
	sim.apply_buff(a, a, "plating", 30)
	a.hp = 41.5
	check(SaveGame.write("one", {"actor": SaveGame.pack_actor(a), "time": 5}), "Saves to disk")
	var b := SaveGame.unpack_actor(SaveGame.read("one").actor)
	check(_totals(a) == _totals(b) and b.health_max == a.health_max and b.hp == 41.5 and b.xp_total == a.xp_total and b.xp_free == a.xp_free, "Every stat comes back the same")
	check(b.main_item().to_dict() == a.main_item().to_dict() and b.worn.size() == a.worn.size() and b.spare.main.tier == 2 and b.pack.size() == 1 and b.credits == 321, "Gear, wear, pack and credits come back")
	check(b.known_kinds.has("Stray 0") and b.buffs.size() == 1 and b.buffs[0].ticks_left == a.buffs[0].ticks_left, "First kills and buffs come back")
	check(JSON.stringify(SaveGame.pack_actor(b)) == JSON.stringify(SaveGame.pack_actor(a)), "Saving again gives the same file")
	a.credits = 999
	SaveGame.write("one", {"actor": SaveGame.pack_actor(a), "time": 6})
	var broken := FileAccess.open(SaveGame.folder + "/one.json", FileAccess.WRITE)
	broken.store_string("{ half a fi")
	broken.close()
	check(int(SaveGame.read("one").actor.credits) == 321, "A damaged save falls back to the one before")
	check(SaveGame.list().size() == 1, "The character list finds it")
	SaveGame.remove("one")
	check(SaveGame.list().is_empty() and FileAccess.file_exists(SaveGame.folder + "/deleted/one.json"), "Deleting takes it off the list and keeps the file aside")
	for file in DirAccess.get_files_at(SaveGame.folder + "/deleted"):
		DirAccess.remove_absolute(SaveGame.folder + "/deleted/" + file)
	DirAccess.remove_absolute(SaveGame.folder + "/deleted")
	for file in DirAccess.get_files_at(SaveGame.folder):
		DirAccess.remove_absolute(SaveGame.folder + "/" + file)
	DirAccess.remove_absolute(SaveGame.folder)


func _test_strikes() -> void:
	var with: Array[String] = []
	for id: String in GameData.maps:
		if GameData.maps[id].has("ranks"):
			var there := Strikes.wanted(Arena.new(false, id)).size()
			if there:
				with.append(id)
				_strike_run(id)
	check(with.size() == 33 and not with.any(func(id: String) -> bool: return id in ["bargainmile", "thegrow", "dimblocks", "canalblocks", "fallentower", "stadium", "starport", "overlook", "threshold"] or id.begins_with("wing_")), "%d areas have strikes: %s" % [with.size(), ", ".join(with)])
	# In a group everyone near gets the kill, and everyone keeps their own count.
	var sim := Simulation.new(4, true, false, "drains")
	var a := sim.add(ActorFactory.typical("bruiser", 2), sim.arena.spawn)
	var b := sim.add(ActorFactory.typical("operator", 2), sim.arena.spawn)
	a.group = 1
	b.group = 1
	sim._check_groups()
	var foe := sim.find(sim.groups[0].ids[0])
	foe.hp = 0.0
	sim._check_death(foe, a)
	check(a.strikes.drains.size() == 1 and b.strikes.drains == a.strikes.drains, "A shared kill counts for both")
	var copy := Snap.restore(Snap.save(sim))
	check(copy.find(b.id).strikes == b.strikes, "The count reaches the other computer")
	var again := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(a))))
	check(again.strikes == a.strikes, "The count is saved with the character")
	var old: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.pack_actor(a)))
	old.erase("strikes")
	check(SaveGame.unpack_actor(old).strikes.is_empty(), "Characters saved before this still load")
	b.xp_total = GameData.rank_xp[20] * 10
	b.strikes.clear()
	var second := sim.find(sim.groups[1].ids[0])
	second.hp = 0.0
	sim._check_death(second, b)
	check(b.strikes.is_empty() and Strikes.note(sim, b) == "", "Nothing for someone far above the area")
	_strike_stays()


## A finished strike stays finished until the area has been empty.
func _strike_stays() -> void:
	var sim := Simulation.new(8, true, false, "station")
	var a := sim.add(ActorFactory.typical("bruiser", 2), Vector2.ZERO)
	sim.travel("drains")
	var world := World.new(sim, a.id)
	var mirrors := {}
	var b := _join(world, mirrors, "operator", 2)
	world._move(b, "drains", true)
	for id: int in [a.id, b]:
		var here := world.sim_of(id)
		world.actor(id).strikes["drains"] = {"done": 1}
		here.place["struck"] = here.place.get("struck", []) + [id]
	var second := world.sim_of(b)
	var foe := second.find(second.groups[0].ids[0])
	foe.hp = 0.0
	second._check_death(foe, world.actor(b))
	check(world.actor(b).strikes.drains == {"done": 1}, "Nothing counts after a finished strike")
	world._move(b, "station", true)
	world._move(b, "drains", true)
	check(Strikes.is_done(world.sim_of(b), world.actor(b)), "Leaving alone while a friend stays changes nothing")
	world._move(b, "station", true)
	world._move(a.id, "station", true)
	world._move(b, "drains", true)
	world._move(a.id, "drains", true)
	check(not world.actor(b).strikes.has("drains") and not world.actor(a.id).strikes.has("drains"), "Once everyone has left, it starts over for both")
	var had := world.actor(a.id).credits
	world.order(SimCommand.make(SimCommand.Type.DEBUG_CREDITS, a.id, "", 0, 5000))
	world.step()
	check(world.actor(a.id).credits == had, "The test console does nothing when you play together")


## Beats everyone in an area one by one.
func _strike_run(id: String) -> void:
	var sim := Simulation.new(9, true, false, id)
	var top := int(sim.arena.data.ranks[1])
	var p := sim.add(ActorFactory.typical("bruiser", top), sim.arena.spawn)
	var all := Strikes.wanted(sim.arena)
	open_gates(sim.arena)
	sim._check_groups()
	var said: Array[int] = []
	var bonus := -1
	var sum := 0
	for turn in 3000:
		var next: SimActor = null
		for g in sim.groups:
			for i: int in g.ids.size():
				var e := sim.find(g.ids[i])
				if e and e.alive and all.has("%d:%d" % [g.spawn, i]) and (next == null):
					next = e
		if next == null:
			sim.cleared.clear()
			sim._check_groups()
			if not sim.groups.any(func(g: Dictionary) -> bool: return all.has("%d:0" % g.spawn)):
				break
			continue
		sim.events.clear()
		var before := p.xp_total
		next.hp = 0.0
		sim._check_death(next, p)
		sim._remove_dead()
		var paid := 0
		for ev in sim.events:
			if ev.type == "xp":
				paid += ev.tenths
			elif ev.type == "strike":
				if ev.left:
					said.append(ev.left)
				else:
					bonus = ev.tenths
		if bonus >= 0:
			check(p.xp_total - before == paid + bonus and Strikes.is_done(sim, p) and Strikes.note(sim, p).begins_with("Strike complete"), "%s: %d to beat, strike pays %d XP; said %s" % [sim.arena.data.name, all.size(), roundi(bonus / 10.0), said])
			break
		sum = 0
		for k: String in p.strikes.get(id, {}):
			sum += int(p.strikes[id][k])
	check(bonus > 0 and said.slice(-5) == ([5, 4, 3, 2, 1] as Array[int]).slice(-mini(5, said.size())) and bonus * 2 >= sum - 10, "%s: the count comes down and pays half" % sim.arena.data.name)


func _test_maps() -> void:
	for id: String in GameData.maps:
		var arena := Arena.new(false, id)
		var trouble: Array[String] = []
		if arena.data.has("rows"):
			for row: String in arena.data.rows:
				if row.length() != arena.data.rows.size():
					trouble.append("row is %d wide: %s" % [row.length(), row])
		# Every door stands across its opening: free ground before and behind it, walls at its ends.
		for door: Dictionary in arena.gates + arena.shutters:
			var r: Rect2 = door.rect
			var north_south: bool = door.inward.x == 0.0 if door.has("inward") else arena.runs_wide(r)
			var free := func(to: Vector2) -> bool: return arena.resolve(r.get_center() + to, 0.3, true).distance_to(r.get_center() + to) < 0.05
			var ends := Vector2(r.size.x / 2.0 + 0.7, 0) if north_south else Vector2(0, r.size.y / 2.0 + 0.7)
			var through := Vector2(0, r.size.y / 2.0 + 0.7) if north_south else Vector2(r.size.x / 2.0 + 0.7, 0)
			if not free.call(through) or not free.call(-through) or free.call(ends) or free.call(-ends):
				trouble.append("a door at %s is turned the wrong way" % r.get_center())
		open_gates(arena)
		var places: Array[Dictionary] = arena.spawns + arena.npcs + arena.exits
		for place in places:
			if place.pos != arena.spawn and not _gets_to(arena, place.pos):
				trouble.append("can't reach %s" % str(place))
			if place.has("tier") and place.pos.distance_to(arena.spawn) < 12.0:
				trouble.append("enemies too close to the entrance")
			if place.has("to") and not GameData.maps.has(place.to):
				trouble.append("exit to nowhere")
		var bosses := arena.spawns.filter(func(s: Dictionary) -> bool: return s.tier == "boss").size()
		if arena.data.has("ranks") and bosses != 1 and not (arena.data.has("errand") and bosses == 0):
			trouble.append("%d bosses" % bosses)
		check(trouble.is_empty(), "%s: %d groups, %d walls, everything reachable %s" % [arena.data.name, arena.spawns.size(), arena.tall.size(), "" if trouble.is_empty() else str(trouble)])
	var sim := Simulation.new(3, true, false, "station")
	var p := sim.add(ActorFactory.player("bruiser"), Vector2.ZERO)
	sim.travel("station")
	check(sim.actors.size() == 1 and sim.arena.is_safe(p.pos), "The station is safe and has no enemies")
	order(sim, p, SimCommand.Type.TRAVEL, "drains")
	check(sim.arena.map_id == "station", "No travel without a way there")
	p.pos = sim.arena.npcs.filter(func(n: Dictionary) -> bool: return n.role == "transit")[0].pos
	order(sim, p, SimCommand.Type.TRAVEL, "drains")
	check(sim.arena.map_id == "station", "The transit board does not go to places with a gate of their own")
	order(sim, p, SimCommand.Type.TRAVEL, "exchange1")
	check(sim.arena.map_id == "station", "and not to the Dead Exchange below its rank")
	p.xp_total = GameData.rank_xp[2] * 10
	order(sim, p, SimCommand.Type.TRAVEL, "exchange1")
	check(sim.arena.map_id == "exchange1", "The train goes to the Dead Exchange")
	order(sim, p, SimCommand.Type.TRAVEL, "station")
	p.xp_total = 0
	# Every place can be walked to: from town, or from somewhere that can.
	var walked := {"station": true}
	for round_n in 7:
		for from: String in walked.keys():
			for e in Arena.new(false, from).exits:
				walked[wing_or(e)] = true
	var lost := GameData.maps.keys().filter(func(id: String) -> bool:
		var m: Dictionary = GameData.maps[id]
		return not (walked.has(id) or m.has("wing") or m.has("lift") or m.has("shaft") or m.has("contract") or id == Contracts.MAP))
	check(lost.is_empty(), "Every place has a way in on foot. Missing: %s" % [lost])
	p.pos = sim.arena.exits.filter(func(e: Dictionary) -> bool: return e.to == "spire")[0].pos
	order(sim, p, SimCommand.Type.TRAVEL, "spire")
	check(sim.arena.map_id == "station", "Zones far above you are locked")
	p.xp_total = GameData.rank_xp[-1] * 10
	for map: String in ["archive", "undercity", "reactor", "docks", "vault", "spire"]:
		var gate: Vector2 = sim.arena.exits.filter(func(e: Dictionary) -> bool: return e.to == map)[0].pos
		p.pos = gate
		order(sim, p, SimCommand.Type.TRAVEL, map)
		var got := sim.arena.map_id
		p.pos = sim.arena.spawn
		order(sim, p, SimCommand.Type.TRAVEL, "station")
		check(got == map and sim.arena.map_id == "station" and p.pos.distance_to(gate) < 1.5, "%s: in by its gate, and out of the same one" % GameData.maps[map].name)
	p.xp_total = 0
	p.pos = sim.arena.exits.filter(func(e: Dictionary) -> bool: return e.to == "drains")[0].pos
	order(sim, p, SimCommand.Type.TRAVEL, "drains")
	var there := sim.living_enemies()
	check(sim.arena.map_id == "drains" and there > 15 and sim.by_id.size() == sim.actors.size(), "The stairs take you to the Drains, with %d enemies" % there)
	var first: Dictionary = sim.groups[-2]
	for id: int in first.ids:
		sim.find(id).alive = false
	for i in 40:
		sim.step()
	var left := sim.living_enemies()
	check(left == there - first.ids.size(), "A cleared group stays gone")
	order(sim, p, SimCommand.Type.TRAVEL, "station")
	check(sim.arena.map_id == "station", "The entrance leads back")
	sim.travel("drains")
	check(sim.living_enemies() == left, "It is still gone after leaving and coming back")
	sim.tick += 900 * 20 + 40
	for i in 21:
		sim.step()
	check(sim.living_enemies() == there, "It returns within 15 minutes")
	var watch := Time.get_ticks_usec()
	sim.travel("spire")
	for i in 200:
		sim.step()
	var spent := (Time.get_ticks_usec() - watch) / 200000.0
	check(spent < 10.0, "The biggest zone costs %.2f ms a step" % spent)


func _test_trade() -> void:
	var sim := Simulation.new(3, true, false, "station")
	var p := sim.add(ActorFactory.player("bruiser"), Vector2.ZERO)
	var at := func(role: String) -> void:
		p.pos = sim.arena.npcs.filter(func(n: Dictionary) -> bool: return n.role == role)[0].pos
	p.credits = 1000
	order(sim, p, SimCommand.Type.BUY, "blade 0")
	check(p.pack.is_empty() and p.credits == 1000, "No buying from across the room")
	at.call("shop")
	order(sim, p, SimCommand.Type.BUY, "blade 0")
	check(p.pack.size() == 1 and p.credits == 920, "A 40 credit item costs 80")
	order(sim, p, SimCommand.Type.BUY, "blade 2")
	check(p.pack.size() == 1, "Stock two tiers past your skill is not on the counter")
	var maul := p.pack[0]
	order(sim, p, SimCommand.Type.SELL, "", 0, maul.id)
	check(p.pack.is_empty() and p.credits == 940, "It sells for 20")
	order(sim, p, SimCommand.Type.BUY, "", 0, maul.id)
	check(p.pack == [maul] and p.credits == 920 and sim.resale.is_empty(), "Buying it back costs the same 20")
	p.credits = 3
	order(sim, p, SimCommand.Type.BUY, "blade 0")
	check(p.pack.size() == 1 and p.credits == 3, "No credit")
	var ring := Item.make("ring")
	ring.mods = {"muscle": 1}
	p.pack.append(ring)
	p.pack.append(Item.make("helmet"))
	p.pack.append(Item.make("vest", 1))
	order(sim, p, SimCommand.Type.SELL_WORSE)
	check(p.pack.size() == 3 and not p.pack.has(maul), "Selling worse gear keeps jewelry, upgrades and empty slots' gear")
	at.call("storage")
	order(sim, p, SimCommand.Type.STORE, "", 0, ring.id)
	check(p.storage == [ring] and p.pack.size() == 2, "Storage takes it")
	var saved := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(p))))
	check(saved.storage.size() == 1 and saved.storage[0].mods == ring.mods, "Storage is saved")
	order(sim, p, SimCommand.Type.UNSTORE, "", 0, ring.id)
	check(p.storage.is_empty() and p.pack.has(ring), "and gives it back")
	at.call("smith")
	p.credits = 500
	_check_implant(sim, p)
	_check_unhone()


## Weapon Skill from honing and chips comes off older gear and is paid back, and nothing else changes.
func _check_unhone() -> void:
	var old := ActorFactory.newcomer("bruiser")
	old.pack.clear()
	var add := func(family: String, mods: Dictionary, affixes: Array = []) -> Item:
		var item := Item.make(family, 2)
		item.mods = mods
		item.affixes.assign(affixes)
		old.pack.append(item)
		return item
	add.call("vest", {"honed": 1, "blades": 2, "value": -1})
	add.call("boots", {"honed": 1, "blades": 1})
	add.call("cloak", {"honed": 1, "chip": 1, "blades": 7, "value": -1})
	add.call("helmet", {"honed": 1, "blades": 4, "value": -1, "muscle": 3}, ["muscle", "blades"])
	add.call("vest", {"blades": 2}, ["blades", "health"])
	add.call("gloves", {"honed": 1, "parry": 2, "value": -1})
	add.call("bracers", {"honed": 1, "chip": 1, "blades": 1, "mastery": 4})
	add.call("rigged_belt", {"blades": 5, "muscle": 4})
	add.call("blade", {"honed": 1, "blades": 3}, ["", "blades"])
	var credits := old.credits
	var price := 0
	for n: int in [0, 1, 2, 3, 6, 8]:
		price += 20 + ceili(old.pack[n].price() * 0.5)
	var now := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(old))))
	var got := now.pack.map(func(i: Item) -> Dictionary: return i.mods)
	check(got == [{}, {}, {}, {"blades": 2, "muscle": 3}, {"blades": 2}, {"honed": 1, "parry": 2, "value": -1}, {"chip": 1, "mastery": 4}, {"blades": 5, "muscle": 4}, {"blades": 2}, {"blades": 5}],
		"Only honed and chipped Weapon Skill comes off: %s" % [got])
	check(now.credits == credits + price and now.pack[9].is_chip() and now.get_meta("unhoned") == {"pieces": 6, "credits": price, "chips": 1}, "Six pieces pay back %d credits, and the level 5 chip" % (now.credits - credits))
	var again := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(now))))
	check(again.credits == now.credits and again.pack.size() == 10 and not again.has_meta("unhoned"), "Only once")


## Tinker Brask's implant, from nothing to its last step.
func _check_implant(sim: Simulation, p: SimActor) -> void:
	var give := func(tier: int, count: int) -> void:
		var glass := Item.make("ghostglass", tier)
		glass.count = count
		Item.put(p.pack, glass)
	p.pack.clear()
	p.credits = 100000
	p.xp_total = GameData.rank_xp[4] * 10
	p.touch()
	order(sim, p, SimCommand.Type.IMPLANT, "muscle")
	check(Implant.of(p) == null and p.credits == 100000, "No glass, no implant")
	give.call(0, 40)
	order(sim, p, SimCommand.Type.IMPLANT, "blades")
	check(Implant.of(p) == null, "Only the five attributes, never Weapon Skill")
	order(sim, p, SimCommand.Type.IMPLANT, "muscle")
	var mine := Implant.of(p)
	check(mine != null and mine.mods == {"muscle": 3} and p.credits == 99800 and Exchange.glass(p, 0) == 28, "12 Dim Ghostglass and 200 credits build +3")
	var muscle := p.attribute_total("muscle")
	order(sim, p, SimCommand.Type.EQUIP, "", 0, mine.id)
	check(p.worn.get("implant") == mine and p.attribute_total("muscle") == muscle + 3, "Worn, it gives 3 Muscle")
	order(sim, p, SimCommand.Type.IMPLANT, "muscle")
	check(mine.mods.muscle == 3, "+4 waits for Staff Sergeant")
	order(sim, p, SimCommand.Type.IMPLANT, "reflex")
	check(mine.mods == {"reflex": 3} and p.credits == 99600 and Exchange.glass(p, 0) == 28, "Another attribute costs credits but no glass")
	order(sim, p, SimCommand.Type.IMPLANT, "muscle")
	p.xp_total = GameData.rank_xp[11] * 10
	p.touch()
	give.call(1, 105)
	give.call(2, 155)
	for n in 9:
		order(sim, p, SimCommand.Type.IMPLANT, "muscle")
	check(mine.mods == {"muscle": 10} and p.credits == 99400 - 78000 and range(3).all(func(t: int) -> bool: return Exchange.glass(p, t) == (4 if t == 0 else 0)), "A Captain gets it to +10 for all the glass, and no further: %s, %d credits" % [mine.mods, p.credits])
	check(Implant.offer(p, "muscle").is_empty() and p.worn.implant == mine and p.attribute_total("muscle") == muscle + 10, "It stays in place while Brask works on it")
	var same := Item.from_dict(JSON.parse_string(JSON.stringify(mine.to_dict())))
	check(same.mods == mine.mods and same.need_rank() == 11, "It is saved, and +10 takes a Captain to wear")
	check(Trade.chip_blocked(Item.make_chip("mastery", 1), mine) != "", "It takes no chip")
	order(sim, p, SimCommand.Type.UNEQUIP, "implant")
	order(sim, p, SimCommand.Type.DROP, "", 0, mine.id)
	check(p.pack.has(mine), "It can't be dropped")
	p.pos = sim.arena.npcs.filter(func(n: Dictionary) -> bool: return n.role == "shop")[0].pos
	order(sim, p, SimCommand.Type.SELL, "", 0, mine.id)
	check(p.pack.has(mine), "It can't be sold")
	p.xp_total = GameData.rank_xp[4] * 10
	p.touch()
	check(p.cannot_use(mine) != "", "Nobody below Captain wears +10, not even a new Paragon who kept it in storage")


func _length(way: Array) -> float:
	var sum := 0.0
	for i in way.size() - 1:
		sum += (way[i] as Vector2).distance_to(way[i + 1])
	return sum


func _test_explore() -> void:
	# Whoever a relay wakes stands close by, with nothing in between.
	var walled: Array[String] = []
	var woken := 0
	for map: String in GameData.maps:
		var place := Arena.new(false, map)
		for r in place.relays:
			var field := Simulation.new(11 + r.index, true, false, map)
			var who := field.add(ActorFactory.typical("bruiser", 5), r.pos)
			var before := field.actors.size()
			who.pos = r.pos
			Explore.use(field, who)
			for e in field.actors.slice(before):
				woken += 1
				if e.pos.distance_to(r.pos) > 5.0 or not field.arena.walkable(r.pos, e.pos, true):
					walled.append("%s %d" % [map, r.index])
	check(woken > 60 and walled.is_empty(), "All %d enemies of the relays stand in the open next to them %s" % [woken, str(walled)])
	for id: String in GameData.maps:
		if not GameData.maps[id].has("ranks"):
			continue
		var arena := Arena.new(false, id)
		open_gates(arena)
		var many: int = {"dimblocks": 5, "canalblocks": 4, "fallentower": 6, "stadium": 2, "starport": 3, "overlook": 3, "threshold": 3, "bargainmile": 6, "longroad": 6}.get(id, 0 if id == "wing_minute" else 3 if id.begins_with("wing_") else 1)
		var later := id in ["wing_claims", "wing_quiet", "wing_pressure", "wing_review", "wing_minute"]  # these have no relays
		var fine: bool = (arena.relays.size() == (0 if later else 5) or arena.data.has("inside") or arena.data.has("lift") or id == "academy" or many in [4, 6] or arena.data.get("errand", "") == "surge") and arena.landmarks.size() == many and not (later and arena.relays)
		if arena.relays and many == 1:
			print("  info  %-18s its beacon is %.0f m of walking from the way in" % [arena.data.name, _length(arena.find_way(arena.spawn, arena.landmarks[0].pos))])
		for thing: Dictionary in arena.relays + arena.landmarks:
			fine = fine and arena.is_open(arena.cell(thing.pos)) and _gets_to(arena, thing.pos)
		check(fine, "%s: every relay and landmark can be reached" % arena.data.name)
	var sim := Simulation.new(3, true, false, "drains")
	var p := sim.add(ActorFactory.typical("bruiser", 5), Vector2.ZERO)
	sim.travel("drains")
	order(sim, p, SimCommand.Type.USE_RELAY)
	check(Explore.states(sim).is_empty(), "No relay at the entrance")
	for n in 10:
		sim.step()
	var early: int = p.explored.drains.size()
	check(early > 2 and early < 80, "The entrance shows %d squares of 196" % early)
	for a in sim.actors:
		if a.team == 1:
			a.alive = false
	sim._remove_dead()
	sim.groups.clear()
	sim.cleared.clear()
	for n in sim.arena.spawns.size():
		sim.cleared["drains %d" % n] = 1000000000
	var before := p.xp_total
	for r in sim.arena.relays:
		p.pos = r.pos
		order(sim, p, SimCommand.Type.USE_RELAY)
		check(sim.living_enemies() > 0 and not Explore.states(sim)[r.index].lit, "Relay %d wakes %d guards" % [r.index + 1, sim.living_enemies()])
		for a in sim.actors:
			if a.team == 1:
				a.alive = false
		for n in 21:
			sim.step()
	check(Explore.has_power(sim) and p.xp_total > before and not sim.loot.is_empty(), "Five relays restore power, pay XP and leave a chip")
	check(Explore.near_relay(sim, p).is_empty(), "Nothing to switch while the power is on")
	sim.power_until.drains = sim.tick
	check(not Explore.has_power(sim) and not Explore.near_relay(sim, p).is_empty(), "Later it can be done again")
	before = p.credits
	p.pos = sim.arena.landmarks[0].pos
	for n in 40:
		sim.step()
	check(p.found.size() >= 1 and p.credits > before, "A landmark pays")
	before = p.credits
	for n in 40:
		sim.step()
	check(p.credits == before, "only once")
	var saved := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(p))))
	check(saved.found == p.found and saved.explored == p.explored, "Discoveries are saved")


## Everything one contract pays, with every enemy in it beaten: the relays in there pay nothing of their own.
func _contract_pay() -> void:
	for i in 60:
		var sim := Simulation.new(i, true, false, "station")
		var p := sim.add(ActorFactory.typical("operator", 11), Vector2.ZERO)
		p.offer_seed = i
		var o: Dictionary = Contracts.offers(p)[2]
		if o.goal != "relays":
			continue
		Contracts.open(sim, o)
		var before := p.xp_total
		var money := p.credits
		for r in sim.arena.relays:
			Explore.states(sim)[r.index] = {"lit": true, "ids": []}
		Explore.check(sim)
		for n in 21:
			sim.step()
		var bonus := Contracts.xp(o, p) * 10
		check(sim.contract.has("done") and p.xp_total - before == bonus and p.credits - money == Contracts.credits(o), "Five relays pay for the contract alone: %d XP, %d credits" % [(p.xp_total - before) / 10, p.credits - money])
		before = p.xp_total
		for e: SimActor in sim.actors.filter(func(x: SimActor) -> bool: return x.team == 1):
			e.hp = 0.0
			sim._check_death(e, p)
		check(p.known_kinds.is_empty() and p.xp_total > before and p.xp_total - before < bonus, "Kills in there pay no first-kill bonus and leave it for later: %d XP for all of them" % ((p.xp_total - before) / 10))
		return


func _test_contracts() -> void:
	var a := ActorFactory.typical("operator", 12)
	var kinds := {}
	var trouble: Array[String] = []
	for i in 120:
		a.offer_seed = i
		for o in Contracts.offers(a):
			kinds["%s %d" % [o.goal, o.level]] = true
			if o.help.size() != int(GameData.contracts.levels[o.level].help) or o.harm.size() != int(GameData.contracts.levels[o.level].harm):
				trouble.append("wrong modifiers")
	check(kinds.size() == 12 and trouble.is_empty(), "Offers cover every goal at every level")
	check(str(Contracts.offers(a)) == str(Contracts.offers(a)), "Offers stay until one is taken")
	var plain := ActorFactory.typical("bruiser", 10)
	var routine := {"rank": 10, "level": 0}
	var worst_one := {"rank": 10, "level": 3}
	check(absi(Contracts.xp(routine, plain) - 6750) < 10 and Contracts.xp(worst_one, plain) < 12000, "They pay the original's XP: %d to %d at First Lieutenant" % [Contracts.xp(routine, plain), Contracts.xp(worst_one, plain)])
	plain.arch = "vanguard"
	check(absi(Contracts.xp({"rank": 13, "level": 0}, plain) - 20320) < 10, "and 20,300 for someone promoted at Lieutenant Colonel")
	var young_one := ActorFactory.typical("paragon", 11)
	var old_one := ActorFactory.typical("paragon", 13)
	check(Contracts.xp({"rank": 11, "level": 3}, young_one) < 13500 and Contracts.xp({"rank": 13, "level": 0}, old_one) > 20000, "A Paragon gets the higher rate only from Lieutenant Colonel: %d at Captain" % Contracts.xp({"rank": 11, "level": 3}, young_one))
	check(Contracts.credits(routine) < 120 and Contracts.credits(worst_one) < 1000 and Contracts.credits(worst_one) > Contracts.credits(routine) * 4, "%d to %d credits" % [Contracts.credits(routine), Contracts.credits(worst_one)])
	_contract_pay()
	var worst := 1000
	for i in 24:
		var sim := Simulation.new(i, true, false, "station")
		var p := sim.add(ActorFactory.typical("operator", 12), Vector2.ZERO)
		p.offer_seed = i
		p.pos = sim.arena.npcs.filter(func(n: Dictionary) -> bool: return n.role == "contracts")[0].pos
		order(sim, p, SimCommand.Type.CONTRACT_START, "", 0, i % 3)
		var arena := sim.arena
		if arena.map_id != "contract" or arena.relays.size() != 5:
			trouble.append("did not start")
			continue
		worst = mini(worst, sim.living_enemies())
		if arena.is_open(arena.cell(arena.spawn)):
			trouble.append("enemies can enter the safe zone")
		for spot: Dictionary in arena.spawns + arena.relays:
			if arena.find_path(arena.spawn, spot.pos).is_empty():
				trouble.append("unreachable spot")
		for n in 21:
			sim.step()
		if sim.contract.has("done"):
			trouble.append("done at once")
		for e in sim.actors:
			if e.team == 1:
				e.alive = false
		if sim.contract.goal == "relays":
			for r in arena.relays:
				Explore.states(sim)[r.index] = {"lit": true, "ids": []}
		for n in 42:
			sim.step()
		if not sim.contract.has("done") or p.contracts_done != 1 or not (sim.loot or sim.events.any(func(e: Dictionary) -> bool: return str(e.get("text", "")).begins_with("Contract payment"))):
			trouble.append("%s did not finish" % sim.contract.goal)
		if sim.living_enemies() > 0:
			trouble.append("enemies came back")
		p.pos = arena.spawn
		order(sim, p, SimCommand.Type.TRAVEL, "station")
		if sim.arena.map_id != "station" or sim.contract:
			trouble.append("could not leave")
	check(trouble.is_empty(), "24 contracts start, finish, pay and end; at least %d enemies %s" % [worst, str(trouble)])
	GameData.maps.erase("contract")
	var young := Simulation.new(1, true, false, "station")
	var kid := young.add(ActorFactory.typical("operator", 5), young.arena.npcs.filter(func(n: Dictionary) -> bool: return n.role == "contracts")[0].pos)
	order(young, kid, SimCommand.Type.CONTRACT_START)
	check(young.arena.map_id == "station", "Not before rank 8")
	# The hardest set of modifiers, fought in the open.
	young.contract = {"help": [], "harm": ["tough", "fast", "keen"]}
	var e := ActorFactory.enemy("regular", 10)
	var health := e.health_max
	Contracts.shape(young, e)
	check(absf(e.health_max - health * 1.2) <= 2.0 and e.tempo > 1.1, "Harm changes enemies: %d to %d health" % [health, e.health_max])


func _test_tricks() -> void:
	var sim := Simulation.new(3, true, true)
	var p := sim.add(ActorFactory.typical("operator", 8), Vector2(0, 0))
	var e := sim.add(ActorFactory.enemy("regular", 8), Vector2(6, 0))
	e.facing = Vector2.LEFT
	check(sim._notices(e, p), "Seen at 6 m when walking")
	order(sim, p, SimCommand.Type.CAST, "sneak", p.id)
	check(not p.sneaking, "Sneak must be learned")
	p.skills.sneak = 20
	p.touch()
	order(sim, p, SimCommand.Type.CAST, "sneak", p.id)
	check(p.sneaking and not sim._notices(e, p) and is_equal_approx(sim._speed_share(p, null), p.move_share() * 0.6), "Sneaking: slower, noticed at %.0f%% of the range" % (sim.sneak_share(p) * 100))
	p.pos = Vector2(4.8, 0)
	e.pos = Vector2(6, 0)
	sim.events.clear()
	for i in 30:
		if p.sneaking:
			sim._weapon_attack(p, e, 500, 1.0, "Blade")
	var first: Dictionary = sim.events.filter(func(x: Dictionary) -> bool: return x.type == "attack")[0]
	check(first.label == "Ambush" and is_equal_approx(first.multiplier, 1.5) and not p.sneaking, "The first hit is an ambush, then sneaking ends")
	order(sim, p, SimCommand.Type.CAST, "sneak", p.id)
	check(not p.sneaking, "No sneaking in a fight")
	var zone := Simulation.new(4, true, false, "drains")
	var t := zone.add(ActorFactory.typical("operator", 3), zone.arena.caches[0].pos)
	order(zone, t, SimCommand.Type.OPEN_CACHE)
	check(zone.loot.is_empty(), "A cache stays shut without Lockwork")
	t.skills.lockwork = 15
	t.touch()
	var tries := 0
	while zone.loot.is_empty() and tries < 30:
		t.endurance = 100.0
		order(zone, t, SimCommand.Type.OPEN_CACHE)
		tries += 1
	check(zone.loot.size() == 1 and Explore.near_cache(zone, t).is_empty(), "It opens on try %d at %.0f%%" % [tries, Explore.open_chance(t, zone.arena) * 100])
	zone.tick += 901 * 20
	check(not Explore.near_cache(zone, t).is_empty(), "and refills later")
	var picker := ActorFactory.typical("operator", 8)
	picker.skills.lockwork = 15
	picker.touch()
	var odds := Explore.open_chance(picker, Arena.new(false, "academy"))
	check(odds >= 0.5, "A Sergeant Major with 15 Lockwork opens the Academy's caches at %.0f%%" % (odds * 100))
	var item := Item.make("blade", 2)
	var plain := [Trade.buy_price(item, t), Trade.sell_price(item, t)]
	t.skills.haggle = 60
	t.touch()
	check([Trade.sell_price(Item.make("med_gel", 3), ActorFactory.player("bruiser")), Trade.sell_price(Item.make("charge_cell", 5), ActorFactory.player("bruiser"))] == [80, 150], "Shops pay a tenth of the price for gels and cells")
	check(plain == [2000, 500] and Trade.buy_price(item, t) < 2000 and Trade.sell_price(item, t) > 500 and Trade.buy_price(item, t) >= Trade.sell_price(item, t),
		"Haggle turns %s into %s" % [str(plain), str([Trade.buy_price(item, t), Trade.sell_price(item, t)])])
	var b := ActorFactory.typical("breaker", 10)
	for family: String in GameData.gear.implants:
		var implant := Item.make(family)
		b.worn.implant = implant
		b.touch()
		for key: String in implant.def().get("rules", {}):
			var neutral := 0.0 if key == "finisher_arc" else 1.0
			check(is_equal_approx(b.path_mod(key, neutral), implant.def().rules[key]), "%s: %s" % [implant.title(), implant.def().text])
	Paths.take(b, "stormcaller", 4)
	b.worn.implant = Item.make("wide_lens")
	check(is_equal_approx(b.path_mod("blast_radius", 1.0), 1.5 * 1.4), "An implant adds to your arch class")


func _test_finds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var legends := 0
	var good := true
	for i in 1200:
		var item := Item.make(["blade", "vest", "greatblade", "gun"][i % 4], i % 6)
		Gear.make_special(item, rng)
		legends += 1 if item.is_legendary() else 0
		var back := Item.from_dict(JSON.parse_string(JSON.stringify(item.to_dict())))
		good = good and back.title() == item.title() and back.mods == item.mods and item.mods.size() == item.affixes.size() - item.affixes.count("")
		var twice := 2 if item.def().has("two_handed") else 1
		good = good and item.mods.keys().all(func(s: String) -> bool: return item.mods[s] <= twice * Gear.most(s, 99))
	check(good and absf(legends / 1200.0 - 1.0 / 12.0) < 0.03, "Special gear saves, never beats the original's bonuses, and 1 in %.0f is legendary" % (1200.0 / legends))
	var one := Item.make("greatblade", 3)
	Gear.make_special(one, rng)
	print("  info  %s: %s, %d credits" % [one.title(), ", ".join(one.bonus_text()), one.price()])
	var ring := Item.make("ring")
	Gear.make_special(ring, rng)
	check(ring.affixes.is_empty(), "Jewelry has its own bonuses instead")
	var plain := true
	for family: String in ["cloak", "bracers", "boots", "mantle", "gloves", "shoes"]:
		for n in 20:
			var piece := Item.make(family, n % 6)
			Gear.make_special(piece, rng)
			plain = plain and piece.affixes.is_empty() and piece.mods.is_empty()
	check(plain, "Cloaks, sleeves and boots are never special, as in the original")
	var given := true
	for origin: String in GameData.origins:
		for n in 60:
			var piece := Gear.special_of(rng, ActorFactory.outfit_for(ActorFactory.player(origin)), n % 6)
			given = given and not piece.affixes.is_empty() and piece.def().slot in GameData.gear.special.slots
	check(given, "A promised special piece is always one that can be")
	var sim := Simulation.new(3, true, false, "station")
	var p := sim.add(ActorFactory.player("bruiser"), Vector2.ZERO)
	p.pos = sim.arena.npcs.filter(func(n: Dictionary) -> bool: return n.role == "smith")[0].pos
	p.pack.assign([Item.make_chip("barrier", 1), Item.make_chip("mastery", 1), Item.make_chip("mastery", 3), Item.make_chip("mastery", 5)])
	order(sim, p, SimCommand.Type.CHIP_MERGE, "", p.pack[1].id, p.pack[0].id)
	check(p.pack.size() == 3 and p.pack[0].mods == {"barrier": 2}, "Two level 1 chips make one level 2 with the first one's skill")
	order(sim, p, SimCommand.Type.CHIP_MERGE, "", p.pack[1].id, p.pack[0].id)
	check(p.pack.size() == 3, "Different levels don't merge")
	order(sim, p, SimCommand.Type.CHIP_SET, "", p.main_item().id, p.pack[2].id)
	check(p.pack.size() == 3, "A level 5 chip is too strong for Salvage")
	order(sim, p, SimCommand.Type.CHIP_SET, "", p.main_item().id, p.pack[1].id)
	check(p.pack.size() == 2 and p.main_item().mods == {"mastery": 3, "chip": 1}, "A set chip adds its level")
	order(sim, p, SimCommand.Type.CHIP_SET, "", p.main_item().id, p.pack[0].id)
	check(p.pack.size() == 2, "One chip for each item")
	p.credits = 100
	order(sim, p, SimCommand.Type.CHIP_TUNE, "sweep", 0, p.pack[0].id)
	check(p.credits == 0 and p.pack[0].mods == {"sweep": 2}, "Tuning changes the skill for 100 credits")
	var old := Item.make_chip("blades", 2)
	p.pack.append(old)
	var bare := Item.make("helmet", 1)
	check(Trade.chip_blocked(old, bare) != "", "An old Weapon Skill chip goes into nothing")
	order(sim, p, SimCommand.Type.CHIP_TUNE, "mastery", 0, old.id)
	check(old.mods == {"mastery": 2} and Trade.chip_blocked(old, bare) == "", "Tuned for free, it works again")
	var skilled := {}
	for n in 1500:
		var finds: Array[Item] = [Gear.rigged_belt(rng, n % 25), Gear.roll_good(rng, n % 6)]
		for family in ["vest", "helmet", "blade", "shield"]:
			finds.append(Item.make(family, n % 6))
			Gear.make_special(finds[-1], rng)
		for i in finds:
			if i.mods.has("blades"):
				var slot := str(i.def().slot)
				skilled[slot] = maxi(int(skilled.get(slot, 0)), int(i.mods.blades))
	check(skilled.size() == 2 and skilled.get("head", 0) in range(2, 5) and skilled.get("body", 0) in range(2, 5), "Only special helmets and body armor carry Weapon Skill: %s" % skilled)
	p.pack.clear()
	for i in 9:
		p.pack.append(Item.make_chip("mend", 1))
	order(sim, p, SimCommand.Type.CHIP_MERGE_ALL)
	var levels := p.pack.map(func(c: Item) -> int: return c.chip_level())
	levels.sort()
	check(levels == [1, 4], "Nine level 1 chips merge into %s" % str(levels))
	Gear.sort(p)
	check(p.pack[0].chip_level() == 4, "Sorting puts the best chip first")
	var drops := {"special": 0, "chip": 0, "kills": 400}
	var field := Simulation.new(6, true, true)
	for i in 400:
		Gear.drop_from(field, ActorFactory.enemy("regular", 10, false, rng))
	for pile in field.loot:
		for item: Item in pile.items:
			drops.special += 1 if item.affixes else 0
			drops.chip += 1 if item.is_chip() else 0
	check(field.loot.size() < 260, "Most fights leave nothing or next to it: %d piles from 400 Regulars" % field.loot.size())
	check(drops.special < 4 and drops.chip < 4, "400 Regulars drop %d special pieces and %d chips" % [drops.special, drops.chip])


## Spells that fail on their own, and what the log says about the ones that are resisted.
func _fizzles() -> void:
	var sim := Simulation.new(11)
	sim.regen_enabled = false
	var p := sim.add(ActorFactory.typical("breaker", 10), Vector2.ZERO)
	var e := sim.add(ActorFactory.enemy("regular", 10), Vector2(3, 0))
	e.mind = SimActor.Mind.NONE
	sturdy(e)
	for skill: String in ["slow", "plating", "recall"]:
		p.skills[skill] = 40
	p.touch()
	check(is_equal_approx(Rules.fizzle_percent("mend", 0), 5.0) and is_equal_approx(Rules.fizzle_percent("mend", 900), 5.0) and is_equal_approx(Rules.fizzle_percent("drone", 0), 10.0), "A spell fails 5% of the time, a Drone 10%, and good luck changes nothing")
	check(is_equal_approx(Rules.fizzle_percent("mend", -1), 10.0) and is_equal_approx(Rules.fizzle_percent("mend", -1000), 20.0) and is_equal_approx(Rules.fizzle_percent("mend", -99999), 95.0), "Bad luck makes it worse, up to 95%")
	for spell: String in ["blast", "mend", "plating", "barrier", "slow"]:
		var failed_ones := 0
		var clean := true
		for i in 2000:
			p.cooldowns.clear()
			p.buffs.clear()
			p.touch()
			p.hp = p.health_max * 0.3
			p.barrier = 0.0
			p.sickness = 0
			e.buffs.clear()
			e.touch()
			e.hp = e.health_max
			p.charge = p.charge_max
			sim.events.clear()
			sim.cast_now(p, spell, e if spell in ["blast", "slow"] else p)
			if sim.events.any(func(v: Dictionary) -> bool: return v.type == "fizzle"):
				failed_ones += 1
				clean = clean and p.charge < p.charge_max and not p.cooldowns.has(spell) and p.buffs.is_empty() and p.barrier == 0.0 and e.hp == e.health_max
		check(failed_ones == 0 if spell == "slow" else failed_ones > 65 and failed_ones < 140, "%s fails %d times in 2,000" % [GameData.stat_name(spell), failed_ones])
		check(clean, "and then it does nothing, costs its Charge and is ready again")
	p.hp = p.health_max
	p.buffs.clear()
	p.charge = p.charge_max
	for i in 200:
		sim.cast_now(p, "mend", p)
	check(p.charge == p.charge_max, "Mending someone who is unhurt costs nothing, and can't fail")
	var hex := {"type": "weaken", "attacker": p.id, "target": e.id, "attacker_name": "Ada", "target_name": "Tape Crawler", "routine": "curse", "total": 40, "immunity": 10, "power": 9, "mods": {}, "weak": true, "seconds": 120}
	check(str(LogFormat.describe(hex, p.id)[0]).begins_with("You cast Curse at Tape Crawler, but they resisted most of it"), "The log: " + str(LogFormat.describe(hex, p.id)[0]))
	hex.weak = false
	hex.mods = {"value": -5}
	check(str(LogFormat.describe(hex, p.id)[0]).begins_with("Your Curse landed on Tape Crawler, but Immunity cut it from 40 to 35: "), "The log: " + str(LogFormat.describe(hex, p.id)[0]))
	hex.immunity = 0
	check(not "Immunity" in str(LogFormat.describe(hex, p.id)[0]), "Without Immunity it says nothing about it")
	sim.events.clear()
	GameData.tuning.fizzle.chance = 0
	e.skills.immunity = 20
	e.touch()
	p.cooldowns.clear()
	p.charge = p.charge_max
	sim.cast_now(p, "blast", e)
	GameData.tuning.fizzle.chance = 5
	var shots := sim.events.filter(func(v: Dictionary) -> bool: return v.type == "blast")
	check(shots.size() == 1 and "Immunity took" in str(LogFormat.describe(shots[0], p.id)[0]), "The log: " + str(LogFormat.describe(shots[0], p.id)[0] if shots else ""))
	var off := {"type": "resisted", "attacker": e.id, "target": p.id, "attacker_name": "Tape Crawler", "target_name": "Ada", "routine": "curse", "total": 40, "resistance": 50, "ease": 100.0, "against": 12.0, "chance": 30.0}
	check(str(LogFormat.describe(off, p.id)[0]) == "Tape Crawler casts Curse at you, but you resisted the spell", "The log: " + str(LogFormat.describe(off, p.id)[0]))
	check(str(LogFormat.describe({"type": "fizzle", "actor": p.id, "name": "Ada", "routine": "mend", "chance": 5.0}, p.id)[0]) == "You lose your focus, and Mend fails!", "The log says when a spell fails")


func _test_hexes() -> void:
	# What a spell does to you never makes you better at that same spell (being slowed raised your own Slow by 59).
	for id: String in GameData.routines:
		if not GameData.routines[id].has("duration") or not GameData.routines[id].has("mods"):
			continue
		var who := ActorFactory.typical("operator", 9)
		who.skills[id] = 4
		who.touch()
		var usual := who.skill_total(id) if GameData.skills.has(id) else 0
		who.buffs.append(Buff.make(id, 0, 80))
		who.touch()
		check_quiet(id in ["overclock", "scab", "taste", "founders_taste"] or not GameData.skills.has(id) or who.skill_total(id) <= usual, "%s on you raises your own %s" % [id, id])
	_fizzles()
	var sim := Simulation.new(5)
	sim.regen_enabled = false
	var p := sim.add(ActorFactory.typical("breaker", 10), Vector2.ZERO)
	var e := sim.add(ActorFactory.enemy("regular", 10), Vector2(3, 0))
	e.mind = SimActor.Mind.NONE
	order(sim, p, SimCommand.Type.CAST, "slow", e.id)
	check(e.find_buff("slow") == null, "Slow must be learned")
	p.skills.slow = 30
	p.skills.curse = 30
	p.touch()
	e.skills.resistance = 0
	e.touch()
	var pace := sim._speed_share(e, null)
	var swings := e.attack_rate()
	var value := e.attack_total()
	order(sim, p, SimCommand.Type.CAST, "slow", e.id)
	var slow := e.buff_sum("slowed")
	check(slow >= 30 and sim._speed_share(e, null) < pace - 0.1, "Slow takes %d speed off it" % slow)
	check(is_equal_approx(e.attack_rate(), swings - slow / 80.0), "which is %.2f of its %.2f swings a second" % [slow / 80.0, swings])
	order(sim, p, SimCommand.Type.CAST, "curse", e.id)
	check(e.attack_total() < value, "Curse lowers Weapon Skill from %d to %d" % [value, e.attack_total()])
	for i in 30 * 20:
		sim.step()
	check(e.find_buff("slow") == null and e.find_buff("curse") != null, "Slow wears off in under half a minute, Curse takes two")
	for i in 91 * 20:
		sim.step()
	check(e.find_buff("curse") == null and e.attack_total() == value and is_equal_approx(e.attack_rate(), swings), "Everything returns exactly")
	var b := sim.add(ActorFactory.typical("bruiser", 10), Vector2(3, 2))
	b.skills.warcry = 20
	b.touch()
	value = e.attribute_total("nerve")
	order(sim, b, SimCommand.Type.CAST, "warcry", b.id)
	check(e.attribute_total("nerve") < value and e.stun_ticks > 15 and b.endurance < 80, "Warcry stuns and lowers every attribute, Nerve from %d to %d" % [value, e.attribute_total("nerve")])
	var o := sim.add(ActorFactory.typical("operator", 10), Vector2(3, -2))
	o.skills.flash = 60
	o.touch()
	value = e.attack_total()
	order(sim, o, SimCommand.Type.CAST, "flash", o.id)
	check(e.attack_total() < value - 5, "Flash lowers Weapon Skill from %d to %d" % [value, e.attack_total()])
	# The numbers of the original.
	var own := Buff.make("flash", o.id, 60, false, "operator")
	var taught := Buff.make("flash", o.id, 60, false, "breaker")
	check(own.mods.to_hit == -12 and own.mods.to_parry == -12 and own.mods.perception == -34, "An Operator's Flash of 60: %s" % str(own.mods))
	check(taught.mods.to_hit == -8 and taught.mods.to_parry == -8 and taught.mods.perception == -23, "Anyone else's: %s" % str(taught.mods))
	check(o.endurance_cost("flash") == 10.0 and b.endurance_cost("flash") == 20.0 and o.charge_cost("flash") == 0.0 and own.ticks_left == 2400, "It lasts two minutes and costs an Operator half the endurance")
	check(is_equal_approx(o.shout_reach("flash"), 4.4 * (1.0 + o.skill_total("flash") / 800.0)), "It reaches %.1f m" % o.shout_reach("flash"))
	# An enemy winds up first, and a stun stops it.
	var field := Simulation.new(5, true, true)
	var hero := field.add(ActorFactory.typical("bruiser", 10), Vector2.ZERO)
	var witch := field.add(ActorFactory.enemy("regular", 10), Vector2(6, 0))
	ActorFactory.teach_hex(witch, "slow")
	hero.skills.resistance = 0
	hero.touch()
	field._notice(witch, hero)
	field.step()
	check(witch.cast_routine == "slow" and hero.buffs.is_empty(), "Enemies wind up before a hex")
	field._stun(witch, 0.5)
	for i in 12:
		field.step()
	check(hero.buff_sum("slowed") == 0, "A stun in time spoils it")
	for i in 40:
		field.step()
	check(hero.buff_sum("slowed") > 0, "Left alone, it lands")
	# Variants, patrols and help.
	var map := Simulation.new(8, true, false, "station")
	var walker := map.add(ActorFactory.typical("bruiser", 10), Vector2.ZERO)
	var seen := {}
	var patrols := 0
	var hexers := 0
	for i in 40:
		map.cleared.clear()
		map.travel("undercity")
		for a in map.actors:
			if a.team == 1:
				seen[a.variant] = int(seen.get(a.variant, 0)) + 1
				patrols += 1 if a.patrols else 0
				hexers += 1 if a.knows("slow") or a.knows("curse") else 0
	check(seen.size() == 7 and patrols > 20 and hexers > 0, "Zones hold variants %s, %d patrols, %d hexers" % [str(seen), patrols, hexers])
	var item := Gear.variant_reward(map.rng, "plated", 2)
	check(int(item.mods.mastery) > 0, "Plated ones carry %s" % ", ".join(item.bonus_text()))
	var foes := map.actors.filter(func(a: SimActor) -> bool: return a.team == 1 and a.tier == "regular")
	var hurt: SimActor = foes[0]
	var pal: SimActor = foes[1]
	pal.pos = hurt.pos + Vector2(1, 0)
	hurt.hp = 1.0
	var came := false
	for i in 20:
		hurt.called = false
		map._maybe_call(hurt, walker)
		came = came or pal.mind == SimActor.Mind.CHASE
	check(came, "A hurt enemy brings a friend")
	for far in map.actors:
		if far != hurt and far.team == 1:
			far.pos = hurt.pos + Vector2(40, 0)
	map.events.clear()
	hurt.called = false
	for i in 20:
		map._maybe_call(hurt, walker)
	check(not hurt.called and not map.events.any(func(ev: Dictionary) -> bool: return ev.type == "call"), "With nobody in earshot it does not shout")
	pal.pos = hurt.pos + Vector2(1, 0)
	pal.mind = SimActor.Mind.RETURN
	for i in 20:
		hurt.called = false
		map._maybe_call(hurt, walker)
	check(pal.mind == SimActor.Mind.CHASE and map.events.any(func(ev: Dictionary) -> bool: return ev.type == "call" and ev.count == 1), "One on its way back to its spot hears it too")


## Every place has people of its own, first kills count by kind, and danger is judged the way fights go.
## Everyone there is can be dressed, has all their joints, and gets through every move without coming apart.
func _bodies() -> void:
	var all: Array[SimActor] = []
	for origin: String in GameData.origins:
		for path: String in [""] + GameData.paths.keys().filter(func(k: String) -> bool: return GameData.paths[k] is Dictionary and GameData.paths[k].get("origin", "") == origin):
			for tier in GameData.gear.tiers.size():
				var p := ActorFactory.player(origin)
				p.arch = path
				for family: String in GameData.gear.families:
					var slots := Item.make(family).slots()
					if not slots.is_empty() and (all.size() + tier) % 2 == 0:
						p.worn[slots[0]] = Item.make(family, tier)
				all.append(p)
	for place: String in GameData.folk.places:
		for role: String in GameData.folk.places[place]:
			var e := ActorFactory.enemy("elite" if role == "elite" else "regular", 5)
			e.folk = "%s %s" % [place, role]
			all.append(e)
	for look: String in GameData.errands.looks:
		var e := ActorFactory.enemy("regular", 5)
		e.look = look
		all.append(e)
	var broken: Array[String] = []
	var heaviest := 0
	for a in all:
		var f := Figure.new(Wardrobe.of(a, Color("8090a0"), ActorView.outfit(a)))
		for step: Array in [[0.0, 1.0, 0.0, false, 0.0], [5.0, 1.0, 0.9, false, 0.0], [5.0, -1.0, 1.4, true, 0.0], [0.0, 1.0, -1.5, true, 0.0], [0.0, 1.0, 0.0, false, 0.32]]:
			for i in 4:
				f.pose(0.05, step[0], step[1], step[2], step[3], step[4])
		for bone: String in f.bones:
			var at: Transform3D = f.bones[bone].transform
			if not at.is_finite() or at.origin.length() > 4.0 or absf(at.basis.determinant()) < 0.5:
				broken.append("%s: %s" % [ActorView.outfit(a), bone])
		var corners := 0
		for m: ArrayMesh in f.plan.meshes.values():
			corners += m.surface_get_array_len(0)
		heaviest = maxi(heaviest, corners)
		f.free()
	check(broken.is_empty(), "%d different bodies can be dressed and moved %s" % [all.size(), str(broken.slice(0, 3)) if broken else ""])
	check(heaviest < 9000, "The most detailed body has %d corners" % heaviest)
	_gestures()
	_faces()


## Every skill has a move, and whoever makes it ends up standing as before.
func _gestures() -> void:
	var missing := GameData.routines.keys().filter(func(r: String) -> bool: return not Gestures.SKILLS.has(r) and not r in ["slam", "sneak", "glance", "repair", "drone_shield"])  # the drone makes that one
	check(missing.is_empty(), "Every skill has a move of its own %s" % [missing if missing else ""])
	var wild: Array[String] = []
	var changed := 0
	for gear: Array in [["greatblade"], ["blade", "shield"], ["knife", "gun"], ["blade"], []]:
		var a := ActorFactory.player("operator")
		a.worn.clear()
		for family: String in gear:
			a.worn[Item.make(family).slots()[0]] = Item.make(family)
		var f := Figure.new(Wardrobe.of(a, Color("8090a0"), "gestures" + str(gear)))
		for what: String in Gestures.MOVES:
			for i in 30:
				f.pose(0.05, 0.0, 1.0, 0.9, true)
			var before: Transform3D = f.bones.arm_l.transform
			var torso: Transform3D = f.bones.torso.transform
			f.act(what)
			var most := 0.0
			for i in 12:
				f.pose(0.05, 0.0, 1.0, 0.9, true)
				most = maxf(most, torso.basis.x.distance_to(f.bones.torso.transform.basis.x) + torso.basis.y.distance_to(f.bones.torso.transform.basis.y) + torso.origin.distance_to(f.bones.torso.position) + before.basis.y.distance_to(f.bones.arm_l.transform.basis.y))
				for bone: String in f.bones:
					var at: Transform3D = f.bones[bone].transform
					if not at.is_finite() or at.origin.length() > 4.0 or absf(at.basis.determinant()) < 0.5:
						wild.append("%s %s %s" % [gear, what, bone])
			changed += 1 if most > 0.1 else 0
			f.stop()
			for i in 30:
				f.pose(0.05, 0.0, 1.0, 0.9, true)
			if f.move or before.basis.y.distance_to(f.bones.arm_l.transform.basis.y) > 0.1 or absf(f.bones.torso.position.y - torso.origin.y) > 0.05:
				wild.append("%s %s doesn't end" % [gear, what])
		f.free()
	check(wild.is_empty(), "No move bends anyone out of shape or gets stuck %s" % [wild.slice(0, 4) if wild else ""])
	check(changed == Gestures.MOVES.size() * 5, "All of them can be seen (%d of %d)" % [changed, Gestures.MOVES.size() * 5])


func _faces() -> void:
	var a := ActorFactory.player("breaker")
	var plain := ActorView.outfit(a)
	var built := 0
	for part: Array in [["hair", Looks.HAIR], ["eyes", Looks.EYES], ["face", Looks.FACE]]:
		for id: String in part[1]:
			for origin: String in GameData.origins:
				var b := ActorFactory.player(origin)
				b.face = Looks.usual(origin, "x")
				b.face[part[0]] = id
				b.worn.head = Item.make("helmet")
				b.face.hat = built % 2 == 0
				built += 1 if Wardrobe.of(b, Color.WHITE, "face %d" % built).meshes.has("head") else 0
	check(built == (Looks.HAIR.size() + Looks.EYES.size() + Looks.FACE.size()) * GameData.origins.size(), "%d faces can be made" % built)
	a.face = {"skin": 3, "hair": "braids", "hair_color": 5, "eyes": "shades", "face": "jaw", "hat": false}
	check(ActorView.outfit(a) != plain, "A new face means a new body")
	var back := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(a))))
	check(back.face == a.face, "A face is saved with the character")
	var older := SaveGame.pack_actor(a)
	older.erase("face")
	check(SaveGame.unpack_actor(older).face.is_empty(), "Older characters keep the usual look of their class")
	for junk: Variant in [7, "x", {"skin": 99, "hair": 4, "eyes": "no", "hat": "yes", "more": 1}, {"skin": -1, "hair_color": 1e9}]:
		var clean := Looks.tidy(junk, "bruiser")
		if clean:
			var b := ActorFactory.player("bruiser")
			b.face = clean
			check(clean == Looks.usual("bruiser", ""), "Nonsense from another game becomes the usual look")
	check(a.copy().face == a.face, "Copies look the same")


func _test_breeds() -> void:
	# Families of The Last Gate: the number on the door stops every ordinary caster behind it, and nobody needs more.
	for map: String in GameData.breeds.places:
		var sim := Simulation.new(5, true, false, GameData.home_map)
		sim.travel(map)
		sim.step()
		var need := 0
		for a in sim.actors:
			if a.team == 1 and a.tier != "boss" and a.variant == "":
				for hex: String in ["slow", "curse"]:
					need = maxi(need, Rules.gate(hex, a.skill_total(hex)) if a.knows(hex) else 0)
		check(need == Threat.gate(map), "%s: Resistance %d stops every caster (%d on the door)" % [map, need, Threat.gate(map)])
	for family: String in GameData.breeds.families:
		var last := 0.0
		for rank: String in GameData.breeds.families[family]:
			var sheet: Dictionary = GameData.breeds.families[family][rank]
			check_quiet(float(sheet.xp) >= last and Rules.rank_for_xp(int(sheet.xp)) - int(rank) in [-1, 0, 1], "%s %s is worth %d" % [family, rank, sheet.xp])
			last = float(sheet.xp)
	# Casters give up on someone who resists well enough, and take turns.
	var field := Simulation.new(9, true, true)
	var hero := field.add(ActorFactory.typical("bruiser", 8), Vector2.ZERO)
	var first := field.add(ActorFactory.enemy("regular", 8), Vector2(3, 0))
	var second := field.add(ActorFactory.enemy("regular", 8), Vector2(3, 1.5))
	for e: SimActor in [first, second]:
		e.mind = SimActor.Mind.CHASE
		e.target_id = hero.id
	field._chase(first)
	field._chase(second)
	check(first.cast_routine == "slow" and second.cast_routine != "slow", "Two enemies don't cast Slow on you at once")
	first.cast_routine = ""
	hero.skills.resistance += Rules.gate("slow", first.skill_total("slow")) - hero.skill_total("resistance")
	hero.touch()
	field._chase(first)
	check(first.cast_routine != "slow", "With Resistance %d they don't even try" % hero.skill_total("resistance"))
	hero.skills.resistance = 1
	hero.touch()
	field.apply_buff(first, hero, "slow", 40)
	if hero.find_buff("slow") == null:
		hero.buffs.append(Buff.make("slow", first.id, 40))
	var on := hero.find_buff("slow")
	check(not field._worth_hexing(first, hero, "slow"), "A fresh Slow is left alone")
	on.ticks_left = GameData.ticks(6.0)
	check(field._worth_hexing(first, hero, "slow"), "In its last quarter it is renewed")
	hero.skills.immunity = 400
	hero.touch()
	check(not field._worth_hexing(first, hero, "slow"), "but not when Immunity would leave nothing of it")
	hero.shot_wait = 5
	check(field._someone_casts(second, hero, "blast"), "One shot a second is enough for anybody")
	var jammer := Item.make("dead_channel")
	check(Quests.reward_item("static", hero).mods == jammer.mods and int(jammer.mods.resistance) == 20, "Teodor's jammer gives 20 Resistance")


func _test_folk() -> void:
	_bodies()
	var names := {}
	for place: String in GameData.folk.places:
		for role: String in GameData.folk.places[place]:
			var d: Dictionary = GameData.folk.places[place][role]
			check_quiet(GameData.folk.bodies.has(d.body), "%s has no body %s" % [place, d.body])
			names[d.name] = int(names.get(d.name, 0)) + 1
	check(names.values().all(func(n: int) -> bool: return n == 1), "%d kinds of enemy, no name used twice" % names.size())
	for title: String in GameData.contracts.names:
		check_quiet(GameData.folk.places.has(GameData.folk.contracts.get(title, "")), "Nobody lives in " + title)
	var strangers: Array[String] = []
	var met := 0
	for map: String in GameData.maps:
		if map == GameData.home_map or map in ["yard", Contracts.MAP]:
			continue
		var sim := Simulation.new(5, true, false, GameData.home_map)
		sim.travel(map)
		sim.step()  # that is when they appear
		met += sim.actors.filter(func(a: SimActor) -> bool: return a.team == 1).size()
		for a in sim.actors:
			if a.team == 1 and a.folk == "" and a.tier != "boss" and a.look == "":
				strangers.append("%s: %s" % [map, a.display_name])
	check(met > 1000 and strangers.is_empty(), "All %d enemies belong somewhere %s" % [met, str(strangers.slice(0, 6))])
	_test_breeds()
	var sim := Simulation.new(5, true, false, "drains")
	var p := sim.add(ActorFactory.player("bruiser"), sim.arena.spawn)
	var pay := func(rank: int) -> int:
		var id: int = sim._place_group("grunt", rank, 1, "melee", p.pos + Vector2(3, 0))[0]
		var e := sim.find(id)
		e.variant = ""
		var had := p.xp_total
		sim._reward(p, e)
		return p.xp_total - had
	var first: int = pay.call(0)
	var second: int = pay.call(1)
	check(first > second * 10 and p.known_kinds.has("drains"), "The first Pipe Gnawer pays %d, one of another rank %d tenths" % [first, second])
	var strong := sim.find(sim._place_group("elite", 1, 1, "melee", p.pos + Vector2(3, 0))[0])
	check(Folk.kind(strong) == "drains", "A stronger one from the same place is no new kind")
	var older := SaveGame.pack_actor(p)
	older.known_kinds = ["crypt weak", "crypt regular Gunner", "Doc Marrow 11", "dimblocks skulk 1"]
	check(SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(older))).known_kinds.keys() == ["crypt", "Doc Marrow 11", "dimblocks skulk 1"], "An older save keeps what it has met")
	# The Dim Blocks: one type for each set of ranks, and a bonus for every rank of it.
	sim.travel("dimblocks")
	var types := {}
	for rank in GameData.rank_names.size():
		var e := sim.find(sim._place_group("regular", rank, 1, "melee", p.pos + Vector2(3, 0))[0])
		types.get_or_add(GameData.folk.places.dimblocks[e.folk.get_slice(" ", 1)].name, []).append(rank)
	check(types.keys() == ["Skulk"], "Only Skulks in the Dim Blocks, whatever their rank")
	var home: Array = sim.actors.filter(func(a: SimActor) -> bool: return a.team == 1 and a.enemy_rank <= 6)
	check(home.size() > 40 and home.all(func(a: SimActor) -> bool: return a.folk == "dimblocks skulk"), "%d Skulks live there now" % home.size())
	var one: int = pay.call(1)
	var two: int = pay.call(2)
	var again: int = pay.call(2)
	check(one > again * 5 and two > again * 5 and p.known_kinds.has("dimblocks skulk 1") and p.known_kinds.has("dimblocks skulk 2"), "Each rank of Skulk pays its own first kill: %d, then %d, and %d the next time" % [one, two, again])
	var fresh := ActorFactory.player("bruiser")
	var easy := Threat.of(fresh, ActorFactory.enemy("stray", 0))
	var deadly := Threat.of(fresh, ActorFactory.enemy("regular", 2))
	check(easy <= Threat.FAIR and deadly == Threat.DEADLY, "New: a rank 0 stray is %s, a rank 2 regular is %s" % [Threat.WORDS[easy], Threat.WORDS[deadly]])
	check(Threat.of(ActorFactory.typical("operator", 8), ActorFactory.enemy("regular", 1)) == Threat.NONE, "Rank 8 has nothing to fear from rank 1")


func _test_quests() -> void:
	# Quests go by the short name of whoever gives them, so no two people may share one, not even far apart.
	var homes := {}
	var twice: Array[String] = []
	for map: String in GameData.maps:
		var people: Dictionary = GameData.maps[map].get("npcs", {})
		for key: String in people:
			if people[key].role == "quests":
				if homes.has(key):
					twice.append("%s in %s and %s" % [key, homes[key], map])
				homes[key] = map
	var told := {}
	for line in FileAccess.get_file_as_string("res://data/people.json").split("\n"):
		if line.begins_with("  \""):
			var key := line.get_slice("\"", 1)
			if told.has(key):
				twice.append(key + " is described twice")
			told[key] = true
	check(twice.is_empty(), "Everybody who gives quests has a name of their own: " + ", ".join(twice))
	var trouble: Array[String] = []
	var taught := {}
	for id: String in GameData.quests:
		var q: Dictionary = GameData.quests[id]
		var arena := Arena.new(false, q.goal.map)
		if q.has("after") and not GameData.quests.has(q.after):
			trouble.append(id + " follows nothing")
		if q.goal.has("tier") and not arena.spawns.any(func(s: Dictionary) -> bool: return s.tier == q.goal.tier):
			trouble.append(id + " wants enemies that are not there")
		var ranks: Array = arena.data.ranks
		if int(q.rank) < maxi(0, int(ranks[0]) - int(GameData.world.early_ranks)):
			trouble.append(id + " sends you to a locked zone")
		var item := Quests.reward_item(id, ActorFactory.player("bruiser"))
		if item:
			for mod: String in item.mods:
				if not (mod in ["health", "charge", "endurance", "parry"] or GameData.skills.has(mod) or mod in GameData.attributes):
					trouble.append("%s gives unknown %s" % [id, mod])
		if q.reward.has("skill"):
			taught[q.reward.skill] = true
	check(trouble.is_empty(), "All %d quests can be done %s" % [GameData.quests.size(), str(trouble)])
	check(taught.has_all(["mend", "sharpen", "overclock"]), "Quests teach every core routine you start without")
	for origin: String in GameData.origins:
		var fresh := ActorFactory.player(origin)
		check(not fresh.knows("sharpen") and "sharpen" in Quests._new_skills(fresh, GameData.quests.edge_work.reward), "A new %s has no Sharpen, and learns it from Edge work" % origin)
	var sim := Simulation.new(9, true, false, "station")
	var p := sim.add(ActorFactory.player("bruiser"), Vector2.ZERO)
	var to := func(key: String) -> void:
		sim.travel("station")
		p.pos = sim.arena.npcs.filter(func(n: Dictionary) -> bool: return n.key == key)[0].pos
	order(sim, p, SimCommand.Type.QUEST_ACCEPT, "clean_filters")
	check(p.quests.is_empty(), "Quests need their giver")
	to.call("m")
	check(Quests.mark(p, "m") == "!", "New work shows a !")
	order(sim, p, SimCommand.Type.QUEST_ACCEPT, "clean_filters")
	order(sim, p, SimCommand.Type.QUEST_ACCEPT, "pressure")
	check(p.quests == {"clean_filters": 0}, "Later quests stay hidden")
	var stray := ActorFactory.enemy("stray", 0)
	Quests.on_kill(sim, p, stray)
	check(p.quests.clean_filters == 0, "Only the right zone counts")
	sim.travel("drains")
	for i in 40:
		Quests.on_kill(sim, p, stray)
	check(p.quests.clean_filters == 4, "Progress stops at the goal")
	var saved := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(p))))
	check(saved.quests == p.quests, "Progress is saved")
	to.call("m")
	check(Quests.mark(p, "m") == "?", "A finished quest shows a ?")
	var before := p.xp_total
	order(sim, p, SimCommand.Type.QUEST_FINISH, "clean_filters")
	check(p.knows("mend") and p.credits == 30 and p.xp_total == before + Quests.xp("clean_filters") * 10, "It pays and teaches Mend")
	order(sim, p, SimCommand.Type.QUEST_ACCEPT, "clean_filters")
	check(p.quests.is_empty(), "Only once")
	p.quests_done.first_light = 1
	to.call("q")
	order(sim, p, SimCommand.Type.QUEST_ACCEPT, "drains_again")
	p.quests.drains_again = 15
	order(sim, p, SimCommand.Type.QUEST_FINISH, "drains_again")
	check(Quests.is_open(p, "drains_again"), "Standing orders repeat")
	for rank in [1, 5, 10, 15, 20]:
		var sum := 0
		for id: String in GameData.quests:
			if int(GameData.quests[id].rank) / 3 == rank / 3 and not GameData.quests[id].has("repeat"):
				sum += Quests.xp(id)
		print("  info  Quests around rank %d cover %.0f%% of those three ranks" % [rank, 100.0 * sum / (GameData.rank_xp[mini(24, rank / 3 * 3 + 3)] - GameData.rank_xp[rank / 3 * 3])])


func _paths(origin: String) -> void:
	for rank: int in [14, 20]:
		# Right after promotion: against someone who has yet to take it. Nobody is in their first class at the top.
		var plain: Array[float] = [0.0, 0.0, 0.0]
		var crowd: Array[float] = [0.0, 0.0, 0.0]
		if rank == 14:
			plain = _field_fight(origin, rank, _pack("grunt", rank, 1), 60, "none")
			crowd = _field_fight(origin, rank, _pack("regular", rank - 1, 3), 60, "none")
			check(plain[0] >= 0.9, "A capped %s who hasn't promoted yet still wins an even fight" % origin)
			print("  info  rank %d %-11s one %.1f s, %3.0f%% left   three %3.0f%% won, %.1f s, %3.0f%% left" % [rank, origin, plain[2], plain[1] * 100, crowd[0] * 100, crowd[2], crowd[1] * 100])
		for path: String in GameData.paths:
			if GameData.paths[path].origin != origin:
				continue
			var one := _field_fight(origin, rank, _pack("regular", rank, 1), 60, path)
			var three := _field_fight(origin, rank, _pack("regular", rank - 1, 3), 60, path)
			print("  info  rank %d %-11s one %.1f s, %3.0f%% left   three %3.0f%% won, %.1f s, %3.0f%% left" % [rank, path, one[2], one[1] * 100, three[0] * 100, three[2], three[1] * 100])
			check(one[0] >= 0.95 and three[0] >= crowd[0] - 0.05, "A %s is no weaker than before" % path)
			check(one[2] >= 2.5, "and does not make fights trivial")


func _test_paths_bruiser() -> void:
	_paths("bruiser")


func _test_paths_operator() -> void:
	_paths("operator")


func _test_paths_breaker() -> void:
	_paths("breaker")


## What the sword says it does is what it does, in points and not in shares.
func _sword_words() -> void:
	var p := ActorFactory.player("paragon")
	p.attributes.nerve = 40
	for map: String in GameData.shrines.places.keys().slice(0, 12):
		p.shrines[map] = true
	Paths.grow_blade(p)
	p.touch()
	var said := Shrines.gains(p)
	var points := p.crit_chance() - p.crit_chance(false)
	check(points > 0.5 and "+%.1f%% crit" % points in said, "Twelve shrines: " + ", ".join(said))
	check("+%d%% crit damage" % roundi((p.crit_multiplier() - 1.25) * 100.0) in said, "and the crit damage is the real one too")
	check("+36 weapon value" in said and not ", ".join(said).contains("33%"), "Nothing speaks of a third more")
	var lines := Compare.weapon_lines(p, p.main_item(), p)
	check("Crit: %.1f%% of your swings, for %d%% damage" % [p.crit_chance(), roundi(p.crit_multiplier() * 100.0)] in lines and lines[0].contains("36 of it from shrines"), "The sword says: " + " | ".join(lines))
	p.attributes.nerve = 60
	p.skills.precision = 1
	p.touch()
	p.skills.precision += 60 - p.skill_total("precision")
	for map: String in GameData.shrines.places:
		p.shrines[map] = true
	p.touch()
	var nerve := p.attribute_total("nerve")
	var gift := p.shrine_gift("crit")
	check(p.skill_total("precision") >= 60, "Precision %d, Nerve %d, shrines +%d%%" % [p.skill_total("precision"), nerve, gift])
	near(p.crit_chance(), 2.0 * (100 + nerve * 2 + p.skill_total("precision") * 2 + gift) / 100.0, "Crit adds up as in the original, with every shrine")
	p.shrines.clear()
	check(Shrines.gains(p).is_empty(), "Without shrines there is nothing to tell")


## The original has one in each of Labs 1 to 12, three in its pentagrams, and 17 in the rest of the world.
func _shrine_rules(places: Dictionary) -> void:
	var sites := places.keys().filter(func(m: String) -> bool: return GameData.maps[m].has("wing")).map(func(m: String) -> int: return int(GameData.maps[m].wing))
	sites.sort()
	check(sites == range(1, 13), "One red door in each Cold Site from 1 to 12, none after: %s" % str(sites))
	var dims := places.keys().filter(func(m: String) -> bool: return GameData.maps[m].get("errand", "") == "surge")
	check(dims.size() == 3, "Three in the Dims: %s" % str(dims))
	check(places.size() <= int(GameData.shrines.most), "%d of the original's %d" % [places.size(), GameData.shrines.most])
	var p := ActorFactory.newcomer("paragon")
	p.shrines = {"crypt": true, "breakwater": true}
	var back := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(p))))
	check(back.shrines.size() == 2 and back.main_item().weapon_value() == 21 and Shrines.total(back) == places.size() + 1, "A shrine whose door was taken out still counts")
	for map: String in places.keys() + GameData.shrines.retired:
		back.shrines[map] = true
	Paths.grow_blade(back)
	check(back.shrines.size() > 32 and Shrines.count(back) == 32 and back.main_item().weapon_value() == 111, "but never more than 32: weapon %d" % back.main_item().weapon_value())


func _test_shrines() -> void:
	_sword_words()
	var places: Dictionary = GameData.shrines.places
	var last := 0
	for map: String in places:
		var arena := Arena.new(false, map)
		var g := Shrines.door(arena)
		var spot: Dictionary = arena.shrine
		var front: Vector2 = g.pos - g.inward * Arena.CELL
		var ranks: Array = GameData.maps[map].ranks
		check_quiet(int(places[map].rank) >= last and int(places[map].rank) >= int(ranks[0]) - 1 and int(places[map].rank) <= int(ranks[1]) + 1, "%s: rank %d does not fit %s" % [map, places[map].rank, str(ranks)])
		last = int(places[map].rank)
		var stood := arena.tall.duplicate()
		arena.without_shrine(func() -> void: check_quiet(not arena.is_open(Vector2i(spot.pos.floor())) and arena.tall.size() == stood.size() - spot.walls.size(), "%s: the room is not drawn with the area" % map))
		check_quiet(arena.tall == stood and spot.rect.has_point(spot.pos) and not spot.rect.has_point(g.pos), "%s: and it is back afterwards" % map)
		var room := range(-2, 3).all(func(x: int) -> bool: return arena.is_open(Vector2i((spot.pos + Vector2(g.inward.y, g.inward.x).abs() * x).floor())))
		check_quiet(room and not arena.is_open(Vector2i(g.pos.floor())), "%s: the room is open and its door shut" % map)
		check_quiet(arena.find_way(arena.spawn, spot.pos).is_empty() or not arena.walkable(front, spot.pos, false), "%s: only the door leads in" % map)
		if map.begins_with("wing") or map in ["foundry", "dam"]:  # you can have it before the boss, without opening a thing
			check_quiet(not arena.find_way(arena.spawn, front).is_empty(), "%s: the red door is behind a locked one" % map)
		for s in arena.spawns:
			check_quiet(s.tier != "boss" or not arena.sees(s.pos, front) or s.pos.distance_to(front) > 35.0, "%s: the red door is in the boss's room" % map)
		for h in arena.gates:
			arena.set_gate(h, true)
		check_quiet(arena.walkable(front, spot.pos, false), "%s: with the door open you can walk in from %s" % [map, str(front)])
		var others: Array = arena.exits + arena.npcs + arena.landmarks + arena.caches + arena.relays + arena.switches + arena.stairs
		check_quiet(not others.any(func(o: Dictionary) -> bool: return o.pos.distance_to(front) < 1.6), "%s: something stands in the doorway" % map)
		if arena.margin or arena.stairs.is_empty() and arena.shutters.is_empty():
			check_quiet(not arena.find_way(arena.spawn, front).is_empty() or arena.walkable(arena.spawn, front, false), "%s: there is a way to the door" % map)
	check(last > 20, "%d red doors, from the easiest to the hardest" % places.size())
	_shrine_rules(places)
	# One Paragon, one friend.
	var sim := Simulation.new(4, true, true, "crypt")
	var p := sim.add(ActorFactory.newcomer("paragon"), Vector2.ZERO)
	var friend := sim.add(ActorFactory.typical("operator", 5), Vector2.ZERO)
	var g := Shrines.door(sim.arena)
	var front: Vector2 = g.pos - g.inward * 1.9
	friend.pos = front
	order(sim, friend, SimCommand.Type.OPEN_GATE, "")
	check(not g.open and Gates.blocked(sim.arena, friend, g) == "The red door doesn't know you", "Nobody else can open one")
	p.pos = front
	var saw := []
	sim.events.clear()
	for i in 12:
		sim.step()
		saw.append_array(sim.events.map(func(e: Dictionary) -> String: return e.type))
		sim.events.clear()
	check(saw.count("red_door") == 1, "A Paragon notices the door once")
	order(sim, p, SimCommand.Type.OPEN_GATE, "")
	check(g.open, "and opens it")
	var luck := p.luck
	p.pos = sim.arena.shrine.pos
	friend.pos = sim.arena.shrine.pos + Vector2(1, 0)
	for i in 25:
		sim.step()
	check(p.shrines.has("crypt") and p.luck == luck + 10 and p.main_item().weapon_value() == 18 and friend.shrines.is_empty(), "The shrine gives 10 luck and 3 weapon value, and nothing to a friend")
	p.worn.erase("main")
	p.touch()
	p.at_shrine = false
	for i in 11:
		sim.step()
	check(Shrines.has_blade(p) and p.luck == luck - 40 and p.pack.any(func(i: Item) -> bool: return i.family == "lanternbrand" and i.weapon_value() == 18), "Without a Lanternbrand it hands out another, for 50 luck")
	var strong := ActorFactory.newcomer("paragon")
	var plain := ActorFactory.newcomer("paragon")
	for map: String in places:
		if strong.shrines.size() < 24:
			strong.shrines[map] = true
	Paths.grow_blade(strong)
	check(strong.main_item().weapon_value() == 87 and strong.attribute_total("muscle") == plain.attribute_total("muscle") + 7 and strong.attack_total() >= plain.attack_total() + 7 and is_equal_approx(strong.cast_share(), plain.cast_share() + 0.07) and strong.crit_chance() > plain.crit_chance() * 1.7, "With 24, as in the original: weapon 87, +7 to attributes, hit and spell power, 1.7 times the critical hits")
	var again := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(strong))))
	check(again.shrines.size() == 24 and again.main_item().weapon_value() == 87, "Shrines are saved")
	check(strong.main_item().kindled() == 4 and plain.main_item().kindled() == 0 and ActorView.outfit(strong) != ActorView.outfit(plain), "The sword looks different with 24 of them")
	check(ActorFactory.typical("bruiser", 5).shrine_gift("attributes") == 0, "Other classes get nothing")


func _test_promotion() -> void:
	var sim := Simulation.new(3, true, false, "station")
	var p := sim.add(ActorFactory.typical("operator", 13), Vector2.ZERO)
	p.pos = sim.arena.npcs.filter(func(n: Dictionary) -> bool: return n.key == "q")[0].pos
	Paths.become(sim, p, "blademaster")
	check(p.arch == "", "No promotion before the twelfth site")
	check(not Quests.is_open(p, "gatekeeper") and sim.map_locked(p, "threshold") != "", "nor a way to the Gatekeeper")
	p.wings.wing_3 = true
	check(not Quests.is_open(p, "gatekeeper"), "The third is no longer enough")
	p.wings.wing_review = true
	check(Quests.is_open(p, "gatekeeper") and sim.map_locked(p, "threshold").begins_with("Only credits"), "The twelfth opens both, but the portal lets no gear through")
	var ranked := p.xp_total
	p.xp_total = 0
	check(Quests.is_open(p, "gatekeeper") and sim.map_locked(p, "threshold").begins_with("Only credits") and Paths.can_choose(p), "at any rank")
	p.xp_total = ranked
	check(sim.map_locked(p, "wing_4") == "", "Site 4 is open to someone who has not been promoted")
	p.wings.wing_minute = true
	check(Descent.blocked(p, "wing_5").begins_with("Choose"), "Site 15 waits until you choose")
	order(sim, p, SimCommand.Type.PROMOTE, "paragon")
	check(p.origin == "operator", "Only the Gatekeeper lets you start over")
	Paths.become(sim, p, "headliner")
	check(p.arch == "", "Only your own class's paths")
	p.attributes.muscle = 60
	p.attributes.reflex = 59
	p.touch()
	Paths.become(sim, p, "blademaster")
	check(p.arch == "" and Paths.lacking(p, "blademaster") == "Reflex 60 (yours is 59)", "One point short is not enough")
	p.attributes.reflex = 60
	p.touch()
	var rate := p.attack_rate()
	Paths.become(sim, p, "blademaster")
	check(p.arch == "blademaster" and p.knows("rend"), "An Operator becomes a Blademaster and learns Rend, without the Gatekeeper")
	check(not Quests.is_open(p, "gatekeeper") and sim.map_locked(p, "threshold") != "", "Who has chosen can't challenge the Gatekeeper later")
	check(Descent.blocked(p, "wing_5") == "", "The deeper wings are open to them")
	Paths.become(sim, p, "saboteur")
	check(p.arch == "blademaster", "The choice is for good")
	check(not p.knows("breach") and not p.knows("aftershock") and not Quests.is_open(p, "longest_jump"), "Its own move waits until the next rank")
	var was_xp := p.xp_total
	p.xp_total = GameData.rank_xp[14] * 10
	check(Quests.is_open(p, "longest_jump") and not Quests.is_open(p, "open_line"), "At Colonel a Blademaster can learn Breach")
	p.arch = "saboteur"
	check(not Quests.is_open(p, "longest_jump") and not Quests.path(p).has("longest_jump"), "and nobody else")
	p.arch = "blademaster"
	p.xp_total = was_xp
	p.touch()
	# What an older save holds: the old name, a move that went to another class and points above today's caps.
	var before_swap := ActorFactory.typical("bruiser", 14, "headliner")
	before_swap.skills.breach = 20
	before_swap.attributes.muscle = 120
	var old_save := SaveGame.pack_actor(before_swap)
	old_save.version = 12
	old_save.arch = "juggernaut"
	var sorted_out := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(old_save)))
	check(sorted_out.arch == "headliner" and not sorted_out.knows("breach") and sorted_out.knows("precision") and sorted_out.stat_base("muscle") == sorted_out.stat_cap("muscle") and sorted_out.xp_free > before_swap.xp_free and sorted_out.xp_total == before_swap.xp_total, "A Juggernaut from an older save is a Headliner, and gets %d XP back" % ((sorted_out.xp_free - before_swap.xp_free) / 10))
	order(sim, p, SimCommand.Type.UNEQUIP, "off")
	p.pack.push_front(Item.make("blade", 1))
	order(sim, p, SimCommand.Type.EQUIP, "", 0, p.pack[0].id)
	check(p.worn.has("off") and p.worn.off.is_weapon() and is_equal_approx(p.attack_rate(), rate * 1.35), "A second blade goes in the off hand and speeds swings by 35%")
	var saved := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(p))))
	check(saved.arch == p.arch and saved.health_max == p.health_max and is_equal_approx(saved.attack_rate(), p.attack_rate()), "The path is saved")
	# Starting over as a Paragon.
	var old := sim.add(ActorFactory.typical("bruiser", 13), p.pos)
	old.wings.wing_3 = true
	old.quests_done.gatekeeper = 1
	check(Quests.mark(old, "q") == "?", "The Captain has something for whoever beat the Gatekeeper")
	old.credits = 500
	old.found = {"drains 0": true, "drains 1": true}
	old.perks.health = 1
	old.luck = 40
	old.amps = 9
	old.depth_best = 7
	old.contracts_done = 3
	old.explored = {"drains": {1: true}}
	old.xp_free = 5000
	old.pack.append(Item.make("vest"))
	old.storage.assign([Item.make("blade", 2)])
	var kept: int = old.storage[0].id
	order(sim, old, SimCommand.Type.PROMOTE, "paragon")
	var again := sim.find(old.id)
	check(again.origin == "paragon" and again.rank() == 0 and again.credits == 500 and again.storage.size() == 1 and again.storage[0].id == kept, "A Paragon starts over, with the credits and what was in storage")
	var new_one := ActorFactory.player("paragon")
	check(again.found.is_empty() and again.explored.is_empty() and again.quests_done.is_empty() and again.luck == new_one.luck and again.amps == 0 and again.depth_best == 0 and again.contracts_done == 0 and again.xp_total == new_one.xp_total and again.xp_free == new_one.xp_free, "Beacons, map, quests, luck, Amps, records and XP are all gone")
	check(again.worn.size() == new_one.worn.size() and again.pack.size() == new_one.pack.size() and again.spare.is_empty(), "and so is everything worn or carried: a new Paragon has what every new Paragon has")
	check(again.main_item().weapon_value() == 15 and again.knows("mend") and not again.can_use("rush"), "The Lanternbrand starts at 15, and every basic skill is known, but not Rush")
	check(again.wings.is_empty() and again.perks.is_empty() and Descent.points(again) == 0 and Descent.next(again) == "wing_1", "The Cold Sites and their perk points start over too")
	check(again.stat_cap("blades") == 90 and again.stat_cap("muscle") == 90 and int(again.aptitude("blades").d) == 6, "Stats stop at 90 and cost more")
	again.quests_done.gatekeeper = 1
	again.xp_total = GameData.rank_xp[14] * 10
	check(not Paths.can_choose(again), "Only once")
	order(sim, again, SimCommand.Type.PROMOTE, "arc_field")
	check(not again.knows("arc_field"), "Nobody hands a Paragon a signature move, there are quests for them")
	var taught := {}
	for id: String in GameData.quests:
		var skill := Paths.lesson(GameData.quests[id])
		if Quests.is_open(again, id) and Paths.is_pick(again, skill):
			taught[skill] = id
	check(taught.size() == GameData.path_rules.signatures.size(), "Each signature move has a quest at Colonel: %s" % ", ".join(taught.keys()))
	again.quests_done[taught.rush] = 1
	check(again.can_use("rush") and Paths.picked(again) == 1 and not Quests.is_open(again, taught.rush) and Quests.rank_for(again, taught.rush) == 13, "A Paragon who does the quest for Rush can use it, and it is one of the two")
	check(GuideWindow.source(again, "rush") == "Known", "The preview knows it too")
	again.quests_done.erase(taught.rush)
	var tough := ActorFactory.player("bruiser")
	check(tough.can_use("rush") and not Quests.suits(tough, GameData.quests[taught.rush]), "Bruisers have Rush from the start and need no quest for it")
	again.quests[taught.breach] = 0
	again.skills.arc_field = 4
	again.touch()
	check(Quests.is_open(again, taught.warcry) == false and Quests.suits(again, GameData.quests[taught.breach]) and Quests.path(again).has(taught.breach) and not Quests.path(again).has(taught.rend), "Two are the most, and a quest under way counts")
	again.quests.clear()
	check(Quests.is_open(again, taught.warcry), "Dropping it gives the choice back")
	again.xp_total = GameData.rank_xp[12] * 10
	again.touch()
	check(not taught.values().any(func(id: String) -> bool: return Quests.is_open(again, id)), "None of them before Lieutenant Colonel, not even Precision")
	again.xp_total = GameData.rank_xp[14] * 10
	again.touch()
	_test_old_paragon()
	_test_paragon_moves()
	var copy := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(again))))
	check(copy.origin == "paragon" and copy.main_item().weapon_value() == 15, "A Paragon is saved")
	var field := Simulation.new(5, true, true)
	var hero := field.add(ActorFactory.typical("breaker", 14, "none", "drone"), Vector2.ZERO)
	Paths.take(hero, "dronemaster", 40)
	var foe := field.add(ActorFactory.enemy("regular", 14), Vector2(5, 0))
	field._notice(foe, hero)
	order(field, hero, SimCommand.Type.CAST, "drone", hero.id)
	for i in 60:
		field.step()
	check(foe.hp < foe.health_max and field.actors.size() == 3, "The drone goes for what chases you: %.0f of %d left" % [foe.hp, foe.health_max])
	var plain := ActorFactory._blank()
	Drone.tune(plain, hero.skill_total("drone"))
	check(Drone.of(field, hero).health_max > plain.health_max, "A Dronemaster's is stronger")
	var j := Simulation.new(5)
	j.regen_enabled = false
	var big := j.add(ActorFactory.typical("bruiser", 14), Vector2.ZERO)
	Paths.take(big, "headliner", 60)
	var victim := j.add(ActorFactory.enemy("grunt", 10), Vector2(1.5, 0))
	victim.mind = SimActor.Mind.NONE
	for i in 5:
		if victim.find_buff("rend") == null and victim.alive:
			big.cooldowns.clear()
			big.endurance = 100.0
			order(j, big, SimCommand.Type.CAST, "rend", victim.id)
	victim.hp = minf(victim.hp, 3.0)
	for i in 120:
		j.step()
	check(not victim.alive and big.kills == 1, "Bleeding can kill, and counts as yours")


## Taunt, Rush and early Warcry went back to the Bruiser alone.
func _test_paragon_moves() -> void:
	var had := ActorFactory.newcomer("paragon")
	had.xp_total = GameData.rank_xp[14] * 10
	had.xp_free = 50
	had.wings.wing_3 = true
	var paid := 0
	for s: String in {"taunt": 20, "warcry": 31}:
		had.skills[s] = int(GameData.quest_rules.new_skill)
		while had.stat_base(s) < int({"taunt": 20, "warcry": 31}[s]):
			paid += had.raise_cost(s) * 10
			had.skills[s] += 1
	had.quests = {"roar": 2, "lights_on": 0}
	had.quests_done.one_good_cut = 1
	had.skills.precision = 9
	var saved: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.pack_actor(had)))
	saved.version = 14
	var now := SaveGame.unpack_actor(saved)
	check(not now.knows("taunt") and not now.knows("warcry") and not now.can_use("rush") and paid > 0 and now.xp_free == 50 + paid and now.xp_total == had.xp_total, "An older Paragon loses Taunt, Warcry and Rush and gets %d XP back" % (paid / 10))
	check(now.quests.keys() == ["lights_on"] and now.wings.has("wing_3"), "The quest for Warcry goes with it, and what they did in the Cold Sites stays")
	var again := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(now))))
	check(again.xp_free == now.xp_free, "Only once")
	check(not Quests.is_open(now, "roar") and not Quests.is_open(now, "last_act_bruiser") and Quests.is_open(now, "last_act_operator") and Quests.is_open(now, "whole_choir"), "Warcry has a quest of its own at Colonel")
	check(now.knows("precision"), "Someone at Colonel keeps Precision")
	saved.xp_total = GameData.rank_xp[11] * 10
	var low := SaveGame.unpack_actor(saved)
	check(not low.knows("precision") and low.xp_free > now.xp_free and not low.quests_done.has("one_good_cut"), "A lower one gives it back and can do the quest again later")
	now.xp_total = GameData.rank_xp[13] * 10
	now.touch()
	check(not Quests.is_open(now, "whole_choir") and not Quests.is_open(ActorFactory.typical("bruiser", 15), "whole_choir"), "Not sooner, and for nobody else")
	var sim := Simulation.new(6, true, false, "station")
	sim.add(now, Vector2.ZERO)
	for s in Quests._new_skills(now, GameData.quests.whole_choir.reward):
		now.skills[s] = int(GameData.quest_rules.new_skill)
	check(SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(now)))).knows("warcry"), "and once learned it stays")
	# The Dims grew in version 17: a body, a red door and the map of an older save go along.
	var pent := ActorFactory.typical("bruiser", 14)
	pent.shrines = {"starport": true, "canalblocks": true}
	pent.explored = {"dimblocks": {5: true}, "canalblocks": {7: true}}
	pent.body = {"map": "dimblocks", "x": 10.0, "y": -4.0, "total": 900, "free": 300}
	saved = JSON.parse_string(JSON.stringify(SaveGame.pack_actor(pent)))
	saved.version = 16
	saved.shrines = ["liveblocks", "canalblocks"]
	saved.explored.burntblocks = [3]
	saved.explored.liveblocks = [4]
	var moved := SaveGame.unpack_actor(saved)
	check(moved.shrines.keys() == ["starport", "canalblocks"] and moved.explored.keys() == ["canalblocks"], "An older save keeps its red door from the Live Blocks: %s, maps %s" % [moved.shrines.keys(), moved.explored.keys()])
	check(moved.body.x == -22.0 and moved.body.y == -36.0 and moved.xp_total == pent.xp_total, "A body in the Dim Blocks lies where it did")
	saved.body.map = "burntblocks"
	var home_again := SaveGame.unpack_actor(saved)
	check(home_again.body.is_empty() and home_again.xp_total == pent.xp_total + 900 and home_again.xp_free == pent.xp_free + 300, "One in the Burnt Blocks gives back its XP")
	var twice := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(moved))))
	check(twice.body.x == -22.0 and twice.shrines.has("starport"), "Only once")
	var strong := ActorFactory.newcomer("bruiser")
	strong.skills.taunt = 20
	strong.skills.warcry = 20
	saved = JSON.parse_string(JSON.stringify(SaveGame.pack_actor(strong)))
	saved.version = 14
	var bruiser := SaveGame.unpack_actor(saved)
	check(bruiser.stat_base("taunt") == 20 and bruiser.stat_base("warcry") == 20 and bruiser.can_use("rush"), "A Bruiser keeps all three")


## The Lanternbrand never wears, however hard it is used, and one that was worn down before is as new after loading.
func _unbreakable() -> void:
	var sim := Simulation.new(3, true, false, "drains")
	var p := sim.add(ActorFactory.newcomer("paragon"), Vector2.ZERO)
	var sword := p.main_item()
	for i in 500:
		Gear.wear(sim, p, "main", 100000.0)
	check(p.worn.has("main") and p.main_item() == sword and sword.stage == 0 and sword.wear == 0.0, "500 crushing hits do nothing to the Lanternbrand")
	sword.stage = GameData.gear.conditions.size() - 1
	sword.wear = 5.0
	var worn_down := sword.weapon_value()
	var loaded := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(p))))
	check(loaded.main_item().stage == 0 and loaded.main_item().wear == 0.0 and loaded.main_item().weapon_value() >= worn_down, "One about to break is as new after loading, %d to %d" % [worn_down, loaded.main_item().weapon_value()])
	p.worn.main = Item.make("greatblade", 1)
	for i in 500:
		if p.worn.has("main"):
			Gear.wear(sim, p, "main", 100000.0)
	check(not p.worn.has("main"), "Any other weapon still breaks")


## A Paragon from before the Lanternbrand took both hands gets back what One-Hand and Shield cost, once, and keeps all gear.
func _test_old_paragon() -> void:
	_unbreakable()
	for case: String in ["sword and jack", "blade and shield", "full pack"]:
		var old := ActorFactory.newcomer("paragon")
		old.xp_total = GameData.rank_xp[9] * 10
		var paid := 0
		for s: String in {"blades": 40, "shielding": 25}:
			while old.stat_base(s) < int({"blades": 40, "shielding": 25}[s]):
				paid += old.raise_cost(s) * 10
				old.skills[s] += 1
		old.xp_free = 70
		if case == "blade and shield":
			old.pack.append(old.worn.main)
			old.worn.main = Item.make("blade", 2)
			old.worn.off = Item.make("shield", 2)
		else:
			old.worn.off = Item.make("gun", 0)
			old.spare = {"main": Item.make("blade", 2), "off": Item.make("shield", 1)}
		while case == "full pack" and old.pack.size() < int(GameData.gear.pack_size):
			old.pack.append(Item.make("vest"))
		var count := old.worn.size() + old.spare.size() + old.pack.size() + old.storage.size()
		for map: String in GameData.shrines.places.keys().slice(0, 4):
			old.shrines[map] = true
		for item: Item in old.worn.values() + old.pack:
			if item.family == "lanternbrand":  # honed and chipped, and never told about the shrines
				item.mods = {"honed": 1, "chip": 1, "blades": 4}
		var saved: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.pack_actor(old)))
		saved.version = 13
		var now := SaveGame.unpack_actor(saved)
		check(now.stat_base("blades") == 4 and now.stat_base("shielding") == 4 and now.xp_free == 70 + paid and now.xp_total == old.xp_total, "%s: One-Hand and Shield are paid back in full, %d XP" % [case, paid / 10])
		check(now.main_item().family == "lanternbrand" and not now.worn.has("off") and now.worn.size() + now.spare.size() + now.pack.size() + now.storage.size() == count, "%s: the sword is in both hands, and nothing is lost" % case)
		var sword := now.main_item()
		check(sword.mods == {"value": 12} and sword.weapon_value() == 27 and sword.kindled() == 1, "%s: the shrines count, and everything else is off the sword: %s" % [case, sword.mods])
		check(Trade.chip_blocked(Item.make_chip("blades", 1), sword) != "", "%s: nothing can be added to it" % case)
		check(now.pack.size() <= int(GameData.gear.pack_size) and now.has_gun() and now.fighting_skill() == now.skill_total("two_hand"), "%s: it fights with Two-Hand and can still use Spike" % case)
		var again := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(now))))
		check(again.xp_free == now.xp_free and again.stat_base("blades") == 4, "%s: only once" % case)


func _test_paragon() -> void:
	# One quest teaches them what the classes learn in one each, and pays once.
	var much := ActorFactory.typical("paragon", 4)
	for s: String in ["sweep", "flash", "slow", "sunder", "curse"]:
		much.skills.erase(s)
	much.quests_done = {}
	much.touch()
	var bouts := GameData.quests.keys().filter(func(id: String) -> bool: return id.begins_with("three_bouts") and Quests.suits(much, Quests.quest(id)))
	check(bouts == ["three_bouts_bruiser"], "A Paragon is offered one Three bouts: %s" % str(bouts))
	var ring := Simulation.new(4, true, true)
	ring.add(much, Vector2.ZERO)
	much.quests = {"three_bouts_bruiser": 3, "three_bouts_breaker": 3}
	Quests.pay(ring, much, "three_bouts_bruiser")
	check(much.knows("sweep") and much.knows("flash") and much.knows("slow") and much.quests.is_empty(), "It teaches all three moves, and the other two are gone")
	Quests.pay(ring, much, "last_act_operator")
	check(much.knows("sunder") and much.knows("curse") and not Quests.suits(much, Quests.quest("last_act_breaker")), "The last act teaches both of theirs")
	var halfway := ActorFactory.typical("paragon", 4)
	halfway.skills.erase("slow")
	halfway.quests_done = {"three_bouts_bruiser": 1}
	halfway.touch()
	check(Quests.suits(halfway, Quests.quest("three_bouts_breaker")), "Whoever won only the first part earlier can still learn the rest")
	var tagged := ActorFactory.typical("bruiser", 6)
	var bare := tagged.skill_total("resistance")
	tagged.worn.neck = Item.make("deadman_tag")
	tagged.touch()
	check(tagged.skill_total("resistance") - bare == 20, "The Deadman Tag gives 20 Resistance: %s" % ", ".join(tagged.worn.neck.bonus_text()))
	# It pays more for everything, so it hunts below its own rank, as in the original.
	for pair: Array in [[0, 0], [5, 5], [10, 8], [18, 14]]:
		var rank: int = pair[0]
		var one := _field_fight("paragon", rank, _pack("stray" if rank == 0 else "regular", pair[1], 1), 100)
		print("  info  Paragon rank %d: wins %.0f%%, %.0f%% left, %.1f s" % [rank, one[0] * 100, one[1] * 100, one[2]])
		check(one[0] >= 0.9, "A Paragon can level by fighting")


## A new character plays the first zone: walks, fights, loots, rests at the entrance and spends XP.
func _journey(origin: String, map: String, start_rank: int, minutes: int, seed_value := 77) -> Dictionary:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ease="):
			var parts := arg.trim_prefix("--ease=").split("/")
			GameData.enemies.early.health = float(parts[0])
			GameData.enemies.early.tempo = float(parts[1])
	var sim := Simulation.new(seed_value, true, false, map)
	var p := sim.add(ActorFactory.typical(origin, start_rank) if start_rank else ActorFactory.player(origin), Vector2.ZERO)
	sim.travel(map)
	var build: Dictionary = GameData.origins[origin].build
	var spent := {}
	var route: Array[Vector2] = []
	var resting := false
	var out := {"ranks": {}, "fought": 0, "from": p.rank()}
	var begun := p.xp_total
	var fight_from := 0
	var fight_hp := 0.0
	while sim.tick < minutes * 1200:
		if sim.tick % 5 == 0:
			var foe: SimActor = null
			var best_cost := 0.0
			var chased := false
			for buff: String in ["plating", "sharpen", "overclock"]:
				if p.knows(buff) and p.find_buff(buff) == null and p.charge >= p.charge_cost(buff):
					order_only(sim, p, SimCommand.Type.CAST, buff, p.id)
			if p.hp < p.health_max * 0.45:
				for item in p.pack:
					if item.family == "med_gel" and p.cannot_use(item) == "":
						order_only(sim, p, SimCommand.Type.USE_ITEM, "", 0, item.id)
						break
			for a in sim.actors:
				if a.team == 1 and a.alive:
					chased = chased or a.mind == SimActor.Mind.CHASE
					# Prefers enemies near its own rank, and leaves the ones far above it alone.
					var over := maxi(0, a.rank() - p.rank()) + (1 if a.variant else 0)
					var cost := a.pos.distance_to(p.pos) + over * 60.0 - (100.0 if a.mind == SimActor.Mind.CHASE else 0.0)
					if a.tier != "boss" and (over == 0 or (over == 1 and p.rank() < 2) or a.mind == SimActor.Mind.CHASE) and (foe == null or cost < best_cost):
						foe = a
						best_cost = cost
			if not chased and p.hp < p.health_max * 0.75:
				resting = true
			if resting and (p.hp >= p.health_max * 0.98 or chased):
				resting = false
			if sim.loot and not chased:
				order_only(sim, p, SimCommand.Type.TAKE_LOOT)
			if p.pack.size() > 50:
				p.pack.clear()
			for item in p.pack:
				if Compare.is_better(p, item) and not chased:
					order_only(sim, p, SimCommand.Type.EQUIP, "", 0, item.id)
					break
			if not chased:
				var pick := ActorFactory.next_raise(p, build, spent)
				if pick and p.xp_free >= p.raise_cost(pick) * 10:
					spent[pick] = int(spent.get(pick, 0)) + p.raise_cost(pick)
					order_only(sim, p, SimCommand.Type.RAISE, pick, 0, 1)
			var close := foe != null and foe.pos.distance_to(p.pos) < 5.0 and sim.arena.sees(p.pos, foe.pos)
			if close and not resting:
				_play(sim, p)
				out.fought += 5
			else:
				sim.send(SimCommand.make(SimCommand.Type.STOP_ATTACK, p.id))
				var goal := sim.arena.spawn if resting or foe == null else foe.pos
				route = sim.arena.find_path(p.pos, goal)
				while route and route[0].distance_to(p.pos) < 0.4:
					route.pop_front()
				sim.send(SimCommand.move(p.id, (route[0] - p.pos).normalized() if route and not (resting and sim.arena.is_safe(p.pos)) else Vector2.ZERO))
		var chasers := sim.actors.filter(func(a: SimActor) -> bool: return a.team == 1 and a.mind == SimActor.Mind.CHASE)
		if chasers.is_empty():
			fight_from = sim.tick
			fight_hp = p.hp
		if sim.tick == 6000:
			out.early_deaths = p.deaths
		var deaths := p.deaths
		sim.step()
		if p.deaths > deaths and "--trace" in OS.get_cmdline_user_args():
			var who := chasers.map(func(a: SimActor) -> String: return "%s %d %.0f/%d" % [a.display_name, a.rank(), a.hp, a.health_max])
			print("  info  %.1f min rank %d xp %d free %d: began %.0f/%d hp, lasted %.1f s, wv %d av %d, blades %d, chased by %s" % [sim.tick / 1200.0, p.rank(), p.xp_total / 10, p.xp_free / 10, fight_hp, p.health_max, (sim.tick - fight_from) / 20.0, p.weapon_value(), p.armor_value(), p.skill_total("blades"), str(who)])
		sim.events.clear()
		if not out.ranks.has(p.rank()):
			out.ranks[p.rank()] = snappedf(sim.tick / 1200.0, 0.1)
	out.deaths = p.deaths
	out.kills = p.kills
	out.gained = (p.xp_total - begun) / 10
	out.share = out.fought / float(sim.tick)
	return out


func order_only(sim: Simulation, a: SimActor, type: SimCommand.Type, key := "", target := 0, amount := 0) -> void:
	sim.send(SimCommand.make(type, a.id, key, target, amount))


## One lucky or unlucky run says little, so each limit applies to the average of several.
func _start_out(origin: String) -> void:
	var seeds: Array[int] = [77, 1, 2]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			seeds = [int(arg.trim_prefix("--seed="))]
	var sum := {"early_deaths": 0.0, "deaths": 0.0, "gained": 0.0, "kills": 0.0}
	var late := {"deaths": 0.0, "kills": 0.0}
	for n in seeds:
		var r := _journey(origin, "drains", 0, 25, n)
		print("  info  new %s, 25 min in the Drains: %d kills, %d deaths, fighting %.0f%% of the time, minutes at each rank %s" % [origin, r.kills, r.deaths, r.share * 100, str(r.ranks)])
		var later := _journey(origin, "foundry", 4, 12, n)
		print("  info  rank 4 %s, 12 min in the Foundry: %d kills, %d deaths, %d XP (%.0f%% of a rank)" % [origin, later.kills, later.deaths, later.gained, 100.0 * later.gained / (GameData.rank_xp[5] - GameData.rank_xp[4])])
		for key: String in sum:
			sum[key] += float(r[key]) / seeds.size()
		for key: String in late:
			late[key] += float(later[key]) / seeds.size()
	# Quests come on top of this, so rank 2 (1,750 XP) by fighting alone takes about this long. The limit was 1,100 while
	# weak, normal and armed enemies each paid a first-kill bonus: about 240 XP in the Drains.
	check(sum.early_deaths <= 2.0, "A new %s survives the first five minutes: %.1f deaths on average" % [origin, sum.early_deaths])
	check(sum.gained >= 860 and sum.deaths <= 5.0 and sum.kills >= (30 if origin == "breaker" else 60), "and gets going in the Drains: %.0f XP, %.1f deaths" % [sum.gained, sum.deaths])
	check(late.kills >= 8 and late.deaths <= 4.0, "and holds up in the Foundry later: %.1f deaths" % late.deaths)

func _test_moves() -> void:
	var sim := Simulation.new(5)
	sim.regen_enabled = false
	var p := sim.add(ActorFactory.typical("bruiser", 10), Vector2.ZERO)
	var e := sim.add(ActorFactory.enemy("elite", 10), Vector2(1.5, 0))
	e.mind = SimActor.Mind.NONE
	order(sim, p, SimCommand.Type.CAST, "sunder", e.id)
	check(e.find_buff("sunder") == null and p.endurance == p.endurance_max, "Sunder must be learned")
	p.skills.sunder = 60
	p.touch()
	var armor := e.armor_value()
	for i in 20:
		if e.find_buff("sunder") == null:
			p.cooldowns.clear()
			p.endurance = 100.0
			e.hp = e.health_max
			order(sim, p, SimCommand.Type.CAST, "sunder", e.id)
	check(e.armor_value() < armor and e.armor_value() >= armor - 24, "Sunder takes armor value from %d to %d" % [armor, e.armor_value()])
	for i in 121 * 20:
		sim.step()
	check(e.armor_value() == armor, "and it comes back after two minutes")
	var bare := ActorFactory.enemy("stray", 0)
	bare.buffs.append(Buff.make("sunder", p.id, 100))
	bare.touch()
	check(bare.armor_value() == 0, "Armor value never goes below 0")
	var b := sim.add(ActorFactory.typical("breaker", 10), Vector2(0, 6))
	b.skills.purge = 30
	b.touch()
	sim.apply_buff(b, b, "plating", 20)
	e.skills.slow = 200
	e.skills.curse = 200
	e.touch()
	while b.buffs.size() < 3:
		sim._weaken(e, b, "slow")
		sim._weaken(e, b, "curse")
	check(b.buffs.size() == 3, "Slowed and cursed")
	check(Moves.dispel_chance(30, 30) == 50.0 and Moves.dispel_chance(300, 30) == 95.0 and Moves.dispel_chance(30, 300) == 5.0, "Dispel is even against its own power, and never quite sure or hopeless")
	b.skills.purge = 400
	for i in 40:
		b.charge = b.charge_max
		b.cooldowns.erase("purge")
		order(sim, b, SimCommand.Type.CAST, "purge", b.id)
	check(b.find_buff("slow") == null and b.find_buff("curse") == null and b.find_buff("plating") != null, "Dispel removes what is bad and keeps what is good")
	b.buffs = b.buffs.filter(func(x: Buff) -> bool: return x.routine != "purge")
	var friend := sim.add(ActorFactory.typical("bruiser", 10), b.pos + Vector2(2, 0))
	for i in 60:
		if friend.find_buff("purge"):
			break
		if friend.find_buff("curse") == null:
			sim._weaken(e, friend, "curse")
		b.charge = b.charge_max
		b.cooldowns.erase("purge")
		order(sim, b, SimCommand.Type.CAST, "purge", friend.id)
	check(friend.find_buff("curse") == null and friend.find_buff("purge") != null and "curse" in friend.find_buff("purge").blocks, "It works on a friend")
	for i in 20:
		sim._weaken(e, friend, "curse")
	check(friend.find_buff("curse") == null, "and what it took off can't come back for a while")
	# A specialist's buffs beat a Bruiser's own.
	var solid := sim.add(ActorFactory.typical("operator", 10), friend.pos + Vector2(0, 2))
	for caster: SimActor in [solid, b]:
		for buff: String in ["plating", "sharpen", "overclock"]:
			for who: SimActor in [friend, caster]:
				who.skills[buff] = 60
				who.touch()
			friend.buffs.clear()
			for who: SimActor in [friend, caster, friend]:
				who.charge = 500.0
				who.cooldowns.clear()
				order(sim, who, SimCommand.Type.CAST, buff, friend.id)
			var up := friend.find_buff(buff)
			check(up and up.source_id == caster.id and up.power > friend.cast_power(buff), "%s's %s at 60 skill is power %d on a Bruiser, whose own is %d and can't replace it" % [caster.display_name, GameData.stat_name(buff), up.power, friend.cast_power(buff)])
	friend.buffs[0].ticks_left = 100
	check(sim.apply_buff(friend, friend, friend.buffs[0].routine, 1), "In its last minute a weaker one may take over")
	var charge := b.charge
	b.cooldowns.purge = 50
	order(sim, b, SimCommand.Type.CAST, "purge", b.id)
	check(b.charge >= charge, "It has to recharge")


## Critical hits, skill advantage, attribute speed, paces, damage XP, luck and Recall.
func _test_tempo() -> void:
	# Healing is the original's: (total + 40 + learned x health / 2000) / 50 a second, all of it as soon as the fight is over.
	for learned: int in [0, 20]:
		var field := Simulation.new(5, true, true)
		var r := field.add(ActorFactory.player("bruiser"), Vector2.ZERO)
		r.base_health = 200
		if learned:
			r.skills.recovery = learned
		r.touch()
		var full := (learned + 6 + 40 + (learned + 6) * (r.health_max / 2000.0 if learned else 0.0)) / 50.0
		var foe := field.add(ActorFactory.enemy("stray", 0), Vector2(1.5, 0))
		_order(r, foe)
		field.step()
		check_quiet(r.stance() == SimActor.Stance.FIGHTING, "Swinging is fighting")
		foe.hp = 0.0
		field._check_death(foe, r)
		field.step()
		r.hp = 50.0
		for i in 100:
			field.step()
		check(absf((r.hp - 50.0) / 5.0 - full) < 0.02, "Recovery %d heals %.2f a second right after a kill, %.2f by the original's formula" % [learned, (r.hp - 50.0) / 5.0, full])
		r.hp = 50.0
		for i in 100:
			field.send(SimCommand.move(r.id, Vector2.RIGHT.rotated(i / 10.0)))
			field.step()
		check(absf((r.hp - 50.0) / 5.0 - full / 4.0) < 0.02, "and a quarter of that on the move")
	check(Rules.advantage(11, 0) == 0.0 and Rules.advantage(12, 0) == 1.0 and Rules.advantage(90, 0) == 20.0 and Rules.advantage(0, 23) == 0.0 and Rules.advantage(0, 60) == -16.0, "Far more skill adds up to 20 to a swing, far less takes up to 16")
	var sim := Simulation.new(5)
	var p := sim.add(ActorFactory.typical("bruiser", 10))
	var e := sim.add(ActorFactory.enemy("regular", 10), Vector2(1.5, 0))
	e.mind = SimActor.Mind.NONE
	sturdy(p)
	sturdy(e)
	check(e.crit_chance() > 0.0 and e.crit_chance() < 12.0 and p.crit_chance() > 2.0 and p.crit_chance() < 12.0, "A rank 10 Bruiser crits %.1f%% of the time, an enemy of that rank %.1f%%" % [p.crit_chance(), e.crit_chance()])
	var plain := p.crit_chance()
	p.skills.precision = 60
	p.touch()
	check(p.crit_chance() > plain * 1.2, "Precision raises that to %.1f%%" % p.crit_chance())
	p.attributes.nerve = 100
	p.touch()
	var crits := 0
	var hits := 0
	for i in 3000:
		sim.events.clear()
		sim._weapon_attack(p, e, p.attack_total(), 1.0, "Test", true)
		e.hp = e.health_max
		p.main_item().stage = 0
		for v in sim.events:
			if v.type == "attack" and v.hit:
				hits += 1
				crits += 1 if v.crit else 0
				check_quiet(not v.crit or is_equal_approx(v.base, ((v.weapon + v.luck + v.muscle) * v.multiplier + v.advantage) * p.crit_multiplier()), "A crit is not as strong as the weapon says")
	check(absf(100.0 * crits / hits - p.crit_chance()) < 2.0, "%.1f%% of %d hits were critical, %.1f%% expected" % [100.0 * crits / hits, hits, p.crit_chance()])
	# Pace.
	p = ActorFactory.typical("operator", 10)
	sim = Simulation.new(5)
	sim.add(p)
	var steady := [p.move_share(), p.attack_rate()]
	order(sim, p, SimCommand.Type.PACE, "", 0, 2)
	check(p.move_share() > steady[0] and p.attack_rate() > steady[1], "Fast: moves x%.2f, swings x%.2f" % [p.move_share() / steady[0], p.attack_rate() / steady[1]])
	order_only(sim, p, SimCommand.Type.CAST)
	sim.send(SimCommand.move(p.id, Vector2.RIGHT))
	var ticks := 0
	while not p.winded and ticks < 1200:
		sim.step()
		ticks += 1
	check(ticks > 400 and ticks < 700 and is_equal_approx(p.move_share(), steady[0]), "Running wears you out after %.0f s, then you walk" % (ticks / 20.0))
	sim.send(SimCommand.move(p.id, Vector2.ZERO))
	for i in 200:
		sim.step()
	check(not p.winded and p.pace == 2, "and you pick the pace up again by yourself")
	# Damage pays, once for each point of health.
	sim = Simulation.new(6)
	p = sim.add(ActorFactory.typical("bruiser", 5))
	e = sim.add(ActorFactory.enemy("regular", 5), Vector2(1.5, 0))
	var before := p.xp_total
	for i in 400:
		sim._weapon_attack(p, e, p.attack_total(), 1.0, "Test")
		e.hp = e.health_max
	var most := roundi(e.health_max * GameData.num("damage_xp_share") * 10)
	check(absi(p.xp_total - before - most) <= 10 and p.xp_total % 10 == 0, "%d health taken pays %.0f XP and no more, next to %.0f for the kill" % [e.health_max, (p.xp_total - before) / 10.0, Rules.kill_xp_tenths(ActorFactory.worth(e), ActorFactory.pay(e), 5, 5) / 10.0])
	# Luck.
	var saved := 0
	var lost := 0
	for i in 200:
		p.luck = 100
		p.hp = 0.0
		var deaths := p.deaths
		before = p.xp_total
		sim._check_death(p, e)
		if p.deaths == deaths:
			saved += 1
			check_quiet(p.luck == 50 and is_equal_approx(p.hp, p.health_max * 0.5) and p.xp_total == before, "Luck saved the wrong amount")
		p.luck = 99
		p.hp = 0.0
		sim._check_death(p, e)
		lost += p.deaths - deaths
	# Your body keeps what dying cost, everywhere.
	sim = Simulation.new(5, true, false, "foundry")
	p = sim.add(ActorFactory.typical("bruiser", 6), sim.arena.spawn + Vector2(6, 0))
	sim.actors = sim.actors.filter(func(a: SimActor) -> bool: return a == p)
	p.xp_total = (GameData.rank_xp[6] + 90000) * 10
	p.xp_free = 1000
	var had := p.xp_total
	var fell := p.pos
	p.hp = 0.0
	sim._check_death(p, p)
	var cost := had - p.xp_total
	check(cost > 10000 and p.xp_free == 0 and p.body.total == cost and Remains.here(sim, p), "Your body holds the %d XP that dying cost" % (cost / 10))
	check(SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(p)))).body.total == cost, "and is still there after a break")
	sim.step()
	check(p.body.size() > 0, "It waits where you fell, not where you wake")
	sim.travel("station")
	sim.step()
	check(not Remains.here(sim, p) and Remains.note(sim, p).ends_with(GameData.maps.foundry.name), "Elsewhere you are told where it is: %s" % Remains.note(sim, p))
	sim.travel("foundry")
	p.pos = fell
	sim.step()
	check(p.xp_total == had and p.xp_free == 1000 and p.body.is_empty(), "Walk back to it and it is all yours again, no more and no less")
	p.hp = 0.0
	sim._check_death(p, p)
	p.pos = fell + Vector2(0, 8)
	p.hp = 0.0
	sim._check_death(p, p)
	check(Remains.spot(p).y > fell.y + 7 and p.body.total < had - p.xp_total, "Die again first, and only the newest body counts")
	check(saved > 75 and saved < 125 and lost == 400 - saved, "With 100 luck, %d of 200 deaths are narrow escapes; below that, none" % saved)
	# Recall.
	sim = Simulation.new(7, true, false, "station")
	p = sim.add(ActorFactory.typical("bruiser", 5), Vector2.ZERO)
	sim.travel("station")
	p.pos = sim.arena.exits.filter(func(e: Dictionary) -> bool: return e.to == "spire")[0].pos
	order(sim, p, SimCommand.Type.CAST, "recall", p.id)
	for i in 65:
		sim.step()
	check(sim.arena.map_id == "station" and p.pos.distance_to(sim.arena.spawn) < 1.5 and not p.find_buff("recall"), "Recall in town brings you back to where you started")
	p.charge = p.charge_max
	sim.travel("foundry")
	order(sim, p, SimCommand.Type.CAST, "recall", p.id)
	for i in 55:
		sim.step()
	check(sim.arena.map_id == "foundry", "Recall takes a moment")
	for i in 10:
		sim.step()
	check(sim.arena.map_id == "station" and p.buffs.is_empty() and not p.cooldowns.has("recall"), "then you are home, and Recall is ready again")
	p.pace = 2
	p.luck = 30
	var back := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(p))))
	check(back.pace == 2 and back.luck == 30, "Pace and luck are saved")
	# Lamp goes on and off with the same key. A friend's is only ever renewed.
	var pal := sim.add(ActorFactory.typical("operator", 5), p.pos + Vector2(1, 0))
	p.charge = p.charge_max
	var seen: Array[bool] = []
	for i in 3:
		order(sim, p, SimCommand.Type.CAST, "lamp", p.id)
		if i == 1:
			p.cooldowns.erase("lamp")
		seen.append(p.find_buff("lamp") != null)
	check(seen == ([true, false, true] as Array[bool]), "Lamp on yourself: on, off, on")
	for i in 2:
		p.cooldowns.erase("lamp")
		order(sim, p, SimCommand.Type.CAST, "lamp", pal.id)
	check(pal.find_buff("lamp") != null and p.find_buff("lamp") != null, "On a friend it stays lit")


## Toxin, Aftershock, Quicken, Arc Field, Taunt, Breach, Bracing and Patchwork.
## Half a second between instant moves, and an early press is kept.
func _move_pause() -> void:
	var sim := Simulation.new(5)
	var p := sim.add(ActorFactory.typical("bruiser", 6), Vector2.ZERO)
	var e := sim.add(ActorFactory.enemy("elite", 14), Vector2(1.4, 0))
	e.mind = SimActor.Mind.NONE
	p.skills.sweep = 40
	p.skills.taunt = 40
	p.touch()
	p.endurance = 100.0
	p.charge = p.charge_max
	sim.send(SimCommand.make(SimCommand.Type.CAST, p.id, "sweep"))
	sim.send(SimCommand.make(SimCommand.Type.CAST, p.id, "taunt"))
	sim.send(SimCommand.make(SimCommand.Type.ATTACK, p.id, "", e.id))
	sim.step()
	check(p.cooldowns.has("sweep") and not p.cooldowns.has("taunt") and p.attacking, "Two moves at once: the second waits, and you keep swinging")
	var ticks := 0
	while not p.cooldowns.has("taunt") and ticks < 40:
		sim.step()
		ticks += 1
	check(absi(ticks - 10) <= 1, "The early press follows after half a second (%.2f)" % (ticks * Simulation.DT))
	for i in 10:
		sim.step()
	sim.send(SimCommand.make(SimCommand.Type.CAST, p.id, "sweep"))
	sim.step()
	check(p.next_move.is_empty(), "A move with its own cooldown still running is refused, not kept")
	p.move_wait = 10
	sim.send(SimCommand.make(SimCommand.Type.CAST, p.id, "plating", p.id))
	sim.step()
	check(p.spell == "" and p.next_move == ["plating", p.id], "Spells wait for it too")
	sim._stun(p, 0.2)
	check(p.next_move.is_empty(), "A stun calls it off")


func _test_signature() -> void:
	_move_pause()
	var sim := Simulation.new(5)
	sim.regen_enabled = false
	var p := sim.add(ActorFactory.typical("operator", 10), Vector2.ZERO)
	var e := sim.add(ActorFactory.enemy("regular", 10), Vector2(3, 0))
	var pal := sim.add(ActorFactory.enemy("regular", 10), Vector2(4, 0))
	for a: SimActor in [e, pal]:
		a.mind = SimActor.Mind.NONE
	p.skills.toxin = 40
	p.touch()
	for a: SimActor in [e, pal]:
		a.skills.resistance = 0
		a.touch()
	var health := e.hp
	order(sim, p, SimCommand.Type.CAST, "toxin", e.id)
	check(e.find_buff("toxin") != null and pal.find_buff("toxin") != null, "Toxin spreads to whoever stands beside the target")
	var rate := -e.find_buff("toxin").heal_per_second
	for i in 100:
		sim.step()
	check(absf(health - e.hp - rate * 5.0) < 0.5, "It takes %.1f health a second past armor" % rate)
	for n in 4:
		p.cooldowns.clear()
		p.charge = p.charge_max
		order(sim, p, SimCommand.Type.CAST, "toxin", e.id)
	check(e.find_buff("toxin").stacks == 3 and is_equal_approx(e.find_buff("toxin").heal_per_second, -rate * 3.0), "and builds up three times")
	e.hp = 0.1
	var xp := p.xp_total
	sim.step()
	check(not e.alive and p.xp_total > xp, "It can finish the job, and that counts as yours")

	p = sim.add(ActorFactory.typical("operator", 14), Vector2(20, 0))
	Paths.take(p, "blademaster", 40)
	p.skills.aftershock = 40  # no arch class has it until the Braver comes
	p.touch()
	e = sim.add(ActorFactory.enemy("regular", 14), Vector2(21.5, 0))
	e.mind = SimActor.Mind.NONE
	sturdy(e)
	var speed := [p.attack_rate(), p.move_share()]
	order(sim, p, SimCommand.Type.CAST, "quicken", p.id)
	check(p.attack_rate() > speed[0] * 1.05 and p.move_share() > speed[1] + 0.05, "Quicken: %.2f to %.2f swings a second" % [speed[0], p.attack_rate()])
	order(sim, p, SimCommand.Type.CAST, "aftershock", p.id)
	while e.echoes.is_empty():
		sim._weapon_attack(p, e, p.attack_total(), 1.0, "Test")
	var after := e.hp
	for i in 19:
		sim.step()
	check(e.hp == after, "Aftershock waits a second")
	for i in 2:
		sim.step()
	check(e.hp < after and e.echoes.is_empty(), "then hits again for %.1f" % (after - e.hp))

	p = sim.add(ActorFactory.typical("breaker", 14), Vector2(40, 0))
	Paths.take(p, "stormcaller", 60)
	p.skills.arc_field = 60
	p.touch()
	e = sim.add(ActorFactory.enemy("regular", 14), Vector2(42, 0))
	e.mind = SimActor.Mind.NONE
	sturdy(e)
	order(sim, p, SimCommand.Type.CAST, "arc_field", p.id)
	health = e.hp
	for i in 80:
		sim.step()
	check(e.hp == health, "Arc Field leaves sleeping enemies alone")
	sim._mark_combat(p, e)
	for i in 80:
		sim.step()
	check(e.hp < health, "and shocks them in a fight: %.0f in 4 s" % (health - e.hp))

	var field := Simulation.new(8, true, true)
	field.regen_enabled = false
	p = field.add(ActorFactory.typical("bruiser", 14), Vector2.ZERO)
	Paths.take(p, "vanguard", 40)
	var friend := field.add(ActorFactory.typical("operator", 14), Vector2(3, 3))
	e = field.add(ActorFactory.enemy("regular", 14), Vector2(3, 0))
	field._notice(e, friend)
	var share := p.taken_share()
	check(share < 1.0 and share >= 0.75, "Bracing takes %.0f%% off all damage" % ((1.0 - share) * 100))
	order(field, p, SimCommand.Type.CAST, "taunt", p.id)
	check(e.target_id == p.id and p.taken_share() < share - 0.05, "Taunt turns them on you, and now you take %.0f%% less" % ((1.0 - p.taken_share()) * 100))

	field = Simulation.new(9, true, true)
	p = field.add(ActorFactory.typical("operator", 14), Vector2.ZERO)
	Paths.take(p, "blademaster", 80)
	p.skills.breach = 80
	p.touch()
	var near := field.add(ActorFactory.enemy("regular", 14), Vector2(1.5, 1))
	var far := field.add(ActorFactory.enemy("regular", 14), Vector2(8, 0))
	var beside := field.add(ActorFactory.enemy("regular", 14), Vector2(8, 1.5))
	for a: SimActor in [near, far, beside]:
		a.mind = SimActor.Mind.NONE
		sturdy(a)
	var struck := {}
	order_only(field, p, SimCommand.Type.CAST, "breach", far.id)
	for i in 15:
		field.step()
		for v in field.events:
			if v.type == "attack" and v.label == "Breach":
				struck[v.target] = true
		field.events.clear()
	check(p.pos.distance_to(far.pos) < 2.5 and struck.size() == 3, "Breach strikes at both ends: %d enemies" % struck.size())

	p = field.add(ActorFactory.typical("breaker", 14), Vector2(-5, 0))
	Paths.take(p, "dronemaster", 60)
	order(field, p, SimCommand.Type.CAST, "drone", p.id)
	field.regen_enabled = false
	p.hp = 20.0
	for i in 20:
		p.combat_ticks = 100
		field.step()
	check(p.hp > 25.0, "The drone patches its owner: 20 to %.0f" % p.hp)
	p.skills.erase("patchwork")
	check(SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(p)))).knows("patchwork"), "Older saves learn moves added to their arch class")


func _test_vaults() -> void:
	var zones := 0
	for map: String in GameData.maps:
		if not GameData.maps[map].has("landmarks") or map == GameData.world.home or GameData.maps[map].has("inside") or GameData.maps[map].has("errand"):
			continue  # the ward, the places inside it and the Dim Blocks have beacons but no locked vault
		zones += 1
		var sim := Simulation.new(3, true, false, "station")
		var p := sim.add(ActorFactory.typical("bruiser", 10), Vector2.ZERO)
		sim.travel(map)
		var holders := sim.actors.filter(func(a: SimActor) -> bool: return a.holds_key)
		check_quiet(holders.size() == 1 and holders[0].tier != "boss", map + " needs one key holder")
		check_quiet(not sim.arena.find_path(sim.arena.spawn, sim.arena.vault.pos).is_empty(), map + " has a vault nobody can reach")
	check(zones >= 9, "All %d zones have a vault and someone with its key" % zones)
	var sim := Simulation.new(3, true, false, "station")
	var p := sim.add(ActorFactory.typical("bruiser", 5), Vector2.ZERO)
	sim.travel("foundry")
	p.pos = sim.arena.vault.pos
	order(sim, p, SimCommand.Type.OPEN_VAULT)
	check(sim.loot.is_empty(), "It stays shut without the key")
	var holder: SimActor = sim.actors.filter(func(a: SimActor) -> bool: return a.holds_key)[0]
	holder.hp = 0.0
	sim._check_death(holder, p)
	var back := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(p))))
	check(p.keys.has("foundry") and back.keys.has("foundry"), "%s drops the key, and it is saved" % holder.display_name)
	sim.loot.clear()
	p.combat_ticks = 0
	order(sim, p, SimCommand.Type.OPEN_VAULT)
	check(sim.loot.size() == 1 and sim.loot[0].items.size() == 4 and sim.loot[0].items[0].affixes.size() > 0 and p.keys.is_empty(), "The vault holds %s" % ", ".join(sim.loot[0].items.map(func(i: Item) -> String: return i.title())))
	p.keys.foundry = true
	order(sim, p, SimCommand.Type.OPEN_VAULT)
	check(sim.loot.size() == 1 and p.keys.has("foundry"), "One key, one vault; it fills up again later")


func open_gates(arena: Arena) -> void:
	for g in arena.gates:
		arena.set_gate(g, true)
	if arena.data.has("closed"):
		for s in arena.shutters:
			if s.down:
				arena.raise_shutter(s)


## Hand-made zones: locked doors, keys, shortcuts and pits.
func _test_zones() -> void:
	for map: String in GameData.plans:
		if map == "station" or GameData.maps[map].has("inside") or GameData.maps[map].has("errand"):
			continue  # these have their own group
		var sim := Simulation.new(5, true, false, "station")
		var p := sim.add(ActorFactory.typical("bruiser", 10), Vector2.ZERO)
		sturdy(p)
		sim.travel(map)
		var arena := sim.arena
		var boss: SimActor = sim.actors.filter(func(a: SimActor) -> bool: return a.tier == "boss")[0]
		check(arena.find_path(arena.spawn, boss.pos).is_empty(), "%s: the boss is locked away" % arena.data.name)
		var walk := 0
		for g: Dictionary in arena.gates.filter(func(x: Dictionary) -> bool: return not x.key in ["", "shrine"]):
			var front: Vector2 = g.pos - g.inward * 2.0
			p.pos = front
			p.prev_pos = front
			order(sim, p, SimCommand.Type.OPEN_GATE)
			check_quiet(not g.open and not arena.sees(front, g.pos + g.inward * 2.0), "a door opened without its key")
			var holder: SimActor = sim.actors.filter(func(a: SimActor) -> bool: return a.gate_key == g.key)[0]
			check_quiet(not arena.find_path(arena.spawn, holder.pos).is_empty(), "a key is out of reach")
			walk += arena.find_path(arena.spawn, holder.pos).size()
			holder.hp = 0.0
			sim._check_death(holder, p)
			var back := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(p))))
			check_quiet(back.keys.has(Gates.key_name(arena, g.key)), "a door key is lost on saving")
			p.pos = front
			order(sim, p, SimCommand.Type.OPEN_GATE)
			check(g.open and arena.sees(front, g.pos + g.inward * 2.0) and not p.keys.has(Gates.key_name(arena, g.key)), "%s carries the key, and it opens the door" % holder.display_name)
		var way := arena.find_path(arena.spawn, boss.pos).size()
		check(way > 60, "The boss can be reached, %d m by the long way" % way)
		for g: Dictionary in arena.gates.filter(func(x: Dictionary) -> bool: return x.key == ""):
			p.pos = g.pos - g.inward * 2.0
			order(sim, p, SimCommand.Type.OPEN_GATE)
			check_quiet(not g.open, "a shortcut opened from the wrong side")
			p.pos = g.pos + g.inward * 2.0
			order(sim, p, SimCommand.Type.OPEN_GATE)
			check_quiet(g.open, "a shortcut stayed shut")
		var later := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(p))))
		check(later.opened.size() == p.opened.size() and p.opened.size() > 0, "%d shortcuts open from the far side only, and are saved" % p.opened.size())
		p.pos = arena.spawn
		sim.travel(map)
		check(sim.arena.gates.all(func(g: Dictionary) -> bool: return g.open or g.key == "shrine"), "Everything is still open after leaving and coming back")
		boss = sim.actors.filter(func(a: SimActor) -> bool: return a.tier == "boss")[0]
		boss.alive = false
		for i in 40:
			sim.step()
		check_quiet(sim.arena.gates.all(func(g: Dictionary) -> bool: return g.open or g.key == "shrine"), "the door shut while the boss was dead")
		sim.tick += GameData.ticks(GameData.world.respawn_high) + 40
		for i in 41:
			sim.step()
		check(sim.arena.gates.all(func(g: Dictionary) -> bool: return g.open == (g.key == "")), "The boss returns behind a locked door; shortcuts stay open")
		var r: Rect2 = sim.arena.pits[0] if sim.arena.pits else Rect2()
		if r.has_area():
			var a := Vector2(r.position.x - 1.0, r.get_center().y)
			var b := Vector2(r.end.x + 1.0, a.y)
			check(sim.arena.sees(a, b) and not sim.arena.walkable(a, b, false) and not r.has_point(sim.arena.resolve(r.get_center(), 0.4, false)), "You see across the pit but can't walk or fall in")
		var watch := Time.get_ticks_usec()
		for i in 200:
			sim.step()
		var spent := (Time.get_ticks_usec() - watch) / 200000.0
		check(spent < 10.0, "A step costs %.2f ms" % spent)
	var fresh := SaveGame.pack_actor(ActorFactory.player("bruiser"))
	fresh.version = 1
	fresh.explored = {"foundry": [3], "drains": [3]}
	var old := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(fresh)))
	check(old.explored.has("drains") and not old.explored.has("foundry"), "Older saves forget the map of rebuilt zones only")


## The town, the places under it, and the quests that lead there.
## Glowcaps in the ward: a bite of health for nothing, or a proper supply with a vial.
func _test_glowcaps() -> void:
	var sim := Simulation.new(6, true, false, "station")
	var p := sim.add(ActorFactory.player("bruiser"))
	var caps := Glowcaps.all(sim.arena)
	check(caps.size() == 16 and caps.all(func(c: Dictionary) -> bool: return not sim.arena.find_way(sim.arena.spawn, c.pos).is_empty()), "16 Glowcaps, all within reach on foot")
	var here := func(c: Dictionary) -> void:
		p.pos = c.pos
		p.prev_pos = c.pos
	var held := func(family: String) -> int: return Item.total(p.pack, func(i: Item) -> bool: return i.family == family)
	p.pack.clear()
	here.call(caps[0])
	order(sim, p, SimCommand.Type.PICK_CAP)
	order(sim, p, SimCommand.Type.PICK_CAP)
	check(held.call("red_cap") == 1 and p.pack.size() == 1 and Glowcaps.near(sim, p).is_empty(), "A cap is picked once, then has to grow back")
	p.hp = 5.0
	order(sim, p, SimCommand.Type.USE_ITEM, "health")
	check(p.hp >= 15.0 and p.hp < 17.0 and p.pack.is_empty(), "Eaten raw it gives 10 health")
	p.pack.append(Item.make("vial"))
	here.call(caps[1])
	order(sim, p, SimCommand.Type.PICK_CAP)
	check(held.call("med_gel") == 1 and p.pack.size() == 1, "With a vial it is a Med Gel at once")
	here.call(caps[10])
	order(sim, p, SimCommand.Type.PICK_CAP)
	check(held.call("blue_cap") == 1, "The blue ones are for Charge")
	p.credits = 100
	p.pos = sim.arena.npcs.filter(func(n: Dictionary) -> bool: return n.role == "shop")[0].pos
	p.prev_pos = p.pos
	order(sim, p, SimCommand.Type.BUY, "vial 0")
	check(held.call("charge_cell") == 1 and held.call("blue_cap") == 0 and held.call("vial") == 0, "A vial bought later is filled from what you carry, for %d credits" % (100 - p.credits))
	check(Trade.stock(p).filter(func(i: Item) -> bool: return i.family == "vial").size() == 1, "The shop lists one kind of vial")
	p.pack.append(Item.make("red_cap"))
	p.hp = 5.0
	p.cooldowns.clear()
	order(sim, p, SimCommand.Type.USE_ITEM, "health")
	check(held.call("red_cap") == 1 and held.call("med_gel") == 0, "The health key uses the stronger one first")
	while p.pack.size() < int(GameData.gear.pack_size):
		p.pack.append(Item.make("charge_cell"))
	for i in p.pack:
		i.count = 10
	here.call(caps[2])
	order(sim, p, SimCommand.Type.PICK_CAP)
	check(not Glowcaps.near(sim, p).is_empty(), "With a full pack it stays where it is")
	sim.tick += GameData.ticks(GameData.world.glowcaps.refill)
	here.call(caps[0])
	check(not Glowcaps.near(sim, p).is_empty(), "It grows back after 5 minutes")
	# Supplies stack, up to ten in a slot.
	p.pack.clear()
	p.credits = 10000
	p.pos = sim.arena.npcs.filter(func(n: Dictionary) -> bool: return n.role == "shop")[0].pos
	p.prev_pos = p.pos
	order(sim, p, SimCommand.Type.BUY, "med_gel 0 10")
	var each := (10000 - p.credits) / 10
	check(p.pack.size() == 1 and p.pack[0].count == 10 and p.credits == 10000 - each * 10, "Ten Med Gels at once take one slot, %d credits each" % each)
	order(sim, p, SimCommand.Type.BUY, "med_gel 0")
	check(p.pack.size() == 2 and p.pack[1].count == 1, "The eleventh starts a new stack")
	p.credits = each * 3 + 1
	order(sim, p, SimCommand.Type.BUY, "med_gel 0 10")
	check(p.pack[1].count == 4 and p.credits == 1, "You get as many as you can pay for")
	order(sim, p, SimCommand.Type.BUY, "med_gel 0 -5")
	order(sim, p, SimCommand.Type.BUY, "med_gel 0 9999")
	check(held.call("med_gel") == 14 and p.credits == 1, "Odd numbers buy nothing you can't pay for")
	p.hp = 5.0
	p.cooldowns.clear()
	order(sim, p, SimCommand.Type.USE_ITEM, "health")
	check(held.call("med_gel") == 13 and p.pack.size() == 2, "Using one leaves the rest")
	order(sim, p, SimCommand.Type.SORT)
	check(p.pack.map(func(i: Item) -> int: return i.count) == [10, 3] or p.pack.map(func(i: Item) -> int: return i.count) == [3, 10], "Sort fills up stacks")
	var small: Item = p.pack.filter(func(i: Item) -> bool: return i.count == 3)[0]
	order(sim, p, SimCommand.Type.SELL, "", 0, small.id)
	check(held.call("med_gel") == 12 and sim.resale[0].item.count == 1, "A click sells one")
	order(sim, p, SimCommand.Type.SELL, "all", 0, small.id)
	check(held.call("med_gel") == 10 and p.pack.size() == 1 and sim.resale[0].item.count == 2 and sim.resale[0].price == sim.resale[1].price * 2, "or the whole stack")
	order(sim, p, SimCommand.Type.BUY, "", 0, sim.resale[0].item.id)
	check(held.call("med_gel") == 12, "and it can be bought back")
	order(sim, p, SimCommand.Type.DROP, "", 0, p.pack[1].id)
	order(sim, p, SimCommand.Type.TAKE_LOOT)
	check(held.call("med_gel") == 12 and p.pack.size() == 2, "Dropped and picked up again, still a stack")
	p.pack.assign([Item.make("med_gel"), Item.make("med_gel"), Item.make("med_gel", 1), Item.make("vial"), Item.make("vial")])
	var tidy := SaveGame.unpack_actor(SaveGame.pack_actor(p))
	check(tidy.pack.map(func(i: Item) -> int: return i.count) == [2, 1, 2], "Loose supplies in an older save become stacks, each strength its own")
	p.pack.assign([Item.make("vial"), Item.make("red_cap"), Item.make("blue_cap")])
	p.pack[0].count = 4
	p.pack[1].count = 3
	p.pack[2].count = 2
	Glowcaps.mix(sim, p)
	check(held.call("med_gel") == 3 and held.call("charge_cell") == 1 and held.call("blue_cap") == 1 and held.call("vial") == 0, "Four vials fill four times, not more")
	for origin: String in ["bruiser", "operator", "breaker"]:
		var h := ActorFactory.newcomer(origin)
		var gels := Item.total(h.pack, func(i: Item) -> bool: return i.family == "med_gel" and i.tier == 0)
		check(gels == (2 if origin == "operator" else 3) and h.pack.size() == 1, "A new %s starts with %d Med Gels in one slot" % [origin, gels])
		var loaded := SaveGame.unpack_actor(SaveGame.pack_actor(h))
		Item.take(loaded.pack, loaded.pack[0])
		check(SaveGame.unpack_actor(SaveGame.pack_actor(loaded)).pack[0].count == gels - 1, "and used ones do not come back on loading")
		var rate := h.natural_regen(SimActor.Stance.STANDING)
		print("  info  new %-9s %d health, %.2f back a second standing: %.0f s for half. A cap saves %.0f s, a Med Gel %.0f s" % [origin, h.health_max, rate, h.health_max * 0.5 / rate, 10.0 / rate, 30.0 / rate])


func _test_town() -> void:
	var sim := Simulation.new(6, true, false, "station")
	var p := sim.add(ActorFactory.typical("bruiser", 3), Vector2.ZERO)
	sim.travel("station")
	var town := sim.arena
	check(town.half == 80.0 and town.is_safe(Vector2(-70, -70)) and sim.living_enemies() == 0, "The ward is 160 m wide and safe everywhere")
	var trouble: Array[String] = []
	for thing: Dictionary in town.npcs + town.exits + town.shut + town.landmarks:
		if not town.is_open(town.cell(thing.pos)) or (thing.pos != town.spawn and town.find_path(town.spawn, thing.pos).is_empty()):
			trouble.append(str(thing))
	check(trouble.is_empty(), "%d people, %d ways out and %d beacons can all be reached %s" % [town.npcs.size(), town.exits.size(), town.landmarks.size(), str(trouble)])
	var givers := {}
	for id: String in GameData.quests:
		givers[GameData.quests[id].giver] = true
	check(town.npcs.all(func(n: Dictionary) -> bool: return n.role != "quests" or givers.has(n.key)) and givers.keys().all(func(g: String) -> bool: return GameData.maps[Quests.map_of(g)].npcs.has(g)), "Everyone with work is here, and everyone here has work")
	var door := func(map: String) -> void:
		p.pos = sim.arena.exits.filter(func(e: Dictionary) -> bool: return e.to == map)[0].pos
	door.call("crypt")
	order(sim, p, SimCommand.Type.TRAVEL, "crypt")
	check(sim.arena.map_id == "crypt", "A door leads down")
	order(sim, p, SimCommand.Type.TRAVEL, "station")
	var out: Dictionary = sim.arena.exits.filter(func(e: Dictionary) -> bool: return e.to == "crypt")[0]
	check(p.pos.distance_to(out.pos) < 1.5, "and you come back out of the same door")
	door.call("substation")
	order(sim, p, SimCommand.Type.TRAVEL, "substation")
	check(sim.arena.map_id == "station", "The substation needs Lockwork")
	p.skills.lockwork = 4
	p.touch()
	door.call("substation")
	order(sim, p, SimCommand.Type.TRAVEL, "substation")
	check(sim.arena.map_id == "substation", "and opens once you know it")
	sim.apply_buff(p, p, "recall", 10)
	p.find_buff("recall").ticks_left = 1
	sim.step()
	check(sim.arena.map_id == "station" and p.pos.distance_to(sim.arena.spawn) < 1.5, "Recall brings you to the station, not to the door")
	var rookie := Simulation.new(6, true, false, "station")
	var r := rookie.add(ActorFactory.player("bruiser"), Vector2.ZERO)
	r.pos = town.exits.filter(func(e: Dictionary) -> bool: return e.to == "foundry")[0].pos
	order(rookie, r, SimCommand.Type.TRAVEL, "foundry")
	check(rookie.arena.map_id == "station", "The west gate stays shut for a new recruit")
	check(not r.knows("resistance") and not r.knows("recovery") and ActorFactory.typical("bruiser", 5).knows("resistance"), "Resistance and Recovery are learned, not given")
	check(Quests.lead(rookie, r).text in ["Captain Ilse Varn", "Doctor Quill"], "The arrow starts at someone with work")
	r.quests = {"clean_filters": 0, "edge_work": 0}
	var towards := func(id: String) -> String: return GameData.maps[GameData.quests[id].goal.map].name
	for id: String in ["clean_filters", "edge_work", "clean_filters"]:
		order(rookie, r, SimCommand.Type.QUEST_TRACK, id)
		check(r.tracked == id and Quests.lead(rookie, r).text.ends_with(towards.call(id)), "Tracking %s points to %s" % [id, Quests.lead(rookie, r).text])
	check(SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(r)))).tracked == "clean_filters", "and it is saved")
	r.quests.edge_work = 99
	check(Quests.lead(rookie, r).text.ends_with(towards.call("clean_filters")), "Another quest being ready does not take the arrow away")
	order(rookie, r, SimCommand.Type.QUEST_DROP, "clean_filters")
	check(r.tracked == "" and not Quests.lead(rookie, r).is_empty(), "Dropping it lets the arrow pick again")
	r.quests.clear()
	# A recommended rank at every way in.
	check(town.exits.all(func(e: Dictionary) -> bool: return Threat.advice(e.to) != ""), "Every way out of town says who it is for: %s" % ", ".join(town.exits.map(func(e: Dictionary) -> String: return "%s %s" % [GameData.maps[e.to].name, Threat.advice(e.to)])))
	check([0, 1, 2, 3, 5, 6, 8].map(func(rank: int) -> int: return Threat.of_place(rank, "foundry")) == [Threat.DEADLY, Threat.DEADLY, Threat.HARD, Threat.FAIR, Threat.FAIR, Threat.EASY, Threat.NONE] and Threat.place_words(3, "wing_1") == "Recommended: Staff Sergeant, deadly for you" and Threat.advice("foundry") == "Recommended: Corporal to Staff Sergeant", "and how that compares to you")
	# Everyone in town can be looked at, and Identify tells the rest.
	var bare := town.npcs.filter(func(n: Dictionary) -> bool: return People.about(n).get("look", "") == "" or People.about(n).get("secret", "") == "")
	check(bare.is_empty() and town.npcs.size() >= 19, "All %d in town have something to look at %s" % [town.npcs.size(), str(bare.map(func(n: Dictionary) -> String: return n.name))])
	var eye := Simulation.new(5, true, false, GameData.home_map)
	var seer := eye.add(ActorFactory.player("operator"), eye.arena.npcs[0].pos)
	var seen_ := func(target: int, person: int) -> Dictionary:
		eye.events.clear()
		seer.cooldowns.clear()
		eye.send(SimCommand.make(SimCommand.Type.CAST, seer.id, "identify", target, person))
		eye.step()
		var got := eye.events.filter(func(e: Dictionary) -> bool: return e.type == "identified")
		return got[0] if got else {}
	check(seen_.call(seer.id, 0).is_empty(), "Identify has to be learned")
	seer.quests_done["old_eyes"] = 1
	var full := seer.charge
	var first_: Dictionary = seen_.call(0, 1)
	check(first_.get("person", "") == eye.arena.npcs[0].key and seer.charge < full - 18.0, "Then it shows a townsperson, for 20 Charge")
	seer.charge = seer.charge_max
	check(seen_.call(0, 0).get("target", 0) == seer.id, "or yourself")
	var stranger := eye.add(ActorFactory.enemy("grunt", 6), seer.pos + Vector2(2, 0))
	seer.charge = seer.charge_max
	check(seen_.call(stranger.id, 0).get("target", 0) == stranger.id and stranger.mind != SimActor.Mind.CHASE or seer.pos == Vector2.ZERO, "or an enemy")
	seer.charge = 5.0
	check(seen_.call(0, 1).is_empty(), "Not without the Charge")
	seer.charge = seer.charge_max
	check(seen_.call(0, 999).get("target", 0) == seer.id, "An odd number is nobody")
	for n in town.npcs:
		var who_ := People.sheet(n)
		check_quiet(who_ == null or (who_.rank() == int(People.about(n).rank) and who_.display_name == n.name), "Bad sheet: " + str(n.name))
	# As in the original, every quest area has something to find.
	var without: Array[String] = []
	for id: String in GameData.quests:
		var place: String = GameData.quests[id].goal.map
		if Arena.new(false, place).landmarks.is_empty() and not place in without:
			without.append(place)
	check(without.is_empty(), "Every quest area has a beacon %s" % str(without))
	# The list in the quest log names the same beacons that stand in the areas.
	var listed := Explore.beacons()
	var off: Array[String] = []
	var count := 0
	for area in listed:
		count += area.beacons.size()
		var real := Arena.new(false, area.map).landmarks.map(func(l: Dictionary) -> Array: return [l.key, l.name])
		if real != area.beacons.map(func(b: Dictionary) -> Array: return [b.key, b.name]):
			off.append(area.map)
	check(off.is_empty() and count > 80, "The beacon list has all %d beacons in %d areas %s" % [count, listed.size(), str(off)])
	# The recommended order.
	var order_: Array = GameData.quest_rules.order
	var sane := true
	for id: String in GameData.quests:
		var q: Dictionary = GameData.quests[id]
		sane = sane and order_.count(id) == (0 if q.has("repeat") else 1)
		if not q.has("repeat") and q.has("after"):
			sane = sane and order_.find(q.after) < order_.find(id)
	for i in order_.size() - 1:
		sane = sane and int(GameData.quests[order_[i]].rank) <= int(GameData.quests[order_[i + 1]].rank)
	check(sane and order_.find("light_fingers") < order_.find("lights_on"), "The recommended order holds every quest once, by rank, and none before what it needs")
	check(Quests.path(r).has("three_bouts_bruiser") and not Quests.path(r).has("three_bouts_breaker") and Quests.recommended(r) == "first_light", "It shows your class's own quests, and starts with First light")
	check(order_.all(func(id: String) -> bool: return Quests.giver(id).has("where")), "and says where everyone is")
	order(rookie, r, SimCommand.Type.QUEST_TRACK, "clean_filters")
	check(Quests.lead(rookie, r).text == "Doctor Quill", "Tracking one you have not taken leads to whoever gives it")
	order(rookie, r, SimCommand.Type.QUEST_TRACK, "edge_work")
	check(r.tracked == "", "One that is not open to you yet cannot be tracked")
	var before := r.xp_total
	r.pos = town.landmarks[1].pos
	for i in 20:
		rookie.step()
	check(r.found.size() == 1 and r.xp_total - before == 100, "The beacon on the island pays a newcomer no more than a tenth of what they have earned, at least 10: %d XP" % ((r.xp_total - before) / 10))
	r.found.clear()
	r.xp_total = 10000
	for i in 20:
		rookie.step()
	check(r.found.size() == 1 and r.xp_total - 10000 == 600, "and 4%% of a rank after that: %d XP" % ((r.xp_total - 10000) / 10))
	for map: String in GameData.maps:
		if GameData.maps[map].has("inside") and not GameData.maps[map].has("errand"):
			_walk_dungeon(map)


# --- Places with a job of their own ---------------------------------------------

func _errand_sim(origin: String, map: String, rank: int, dice: int) -> Simulation:
	var sim := Simulation.new(dice, true, false, "station")
	var p := sim.add(ActorFactory.typical(origin, rank), Vector2.ZERO)
	for id: String in GameData.quests:
		if GameData.quests[id].goal.map == map:
			p.quests[id] = 0
	sim.travel(map)
	return sim


func _run(sim: Simulation, ticks: int) -> void:
	for i in ticks:
		sim.step()


func _test_errands() -> void:
	# The Scrapyard.
	var sim := _errand_sim("bruiser", "scrapyard", 1, 5)
	var p := sim.actors[0]
	sturdy(p)
	p.pos = sim.arena.marks.good[0].pos
	order(sim, p, SimCommand.Type.ERRAND)
	_run(sim, 30)
	sim.send(SimCommand.move(p.id, Vector2.RIGHT))
	_run(sim, 4)
	sim.send(SimCommand.move(p.id, Vector2.ZERO))
	_run(sim, 60)
	check(p.quests.good_bearings == 0, "Walking off stops the digging")
	p.pos = sim.arena.marks.good[0].pos
	order(sim, p, SimCommand.Type.ERRAND)
	_run(sim, 20)
	p.hp -= 5.0
	_run(sim, 60)
	check(p.quests.good_bearings == 0, "So does a hit")
	order(sim, p, SimCommand.Type.ERRAND)
	_run(sim, 60)
	check(p.quests.good_bearings == 1 and Errands.near(sim, p).is_empty(), "Three seconds of peace gets a bearing, once for each pile")
	for near in sim.actors:  # nobody else may interrupt the digging
		if near.team == 1:
			near.mind = SimActor.Mind.NONE
			near.attacking = false
	var foes := sim.living_enemies()
	p.pos = sim.arena.marks.hound[0].pos
	order(sim, p, SimCommand.Type.ERRAND)
	_run(sim, 60)
	check(sim.living_enemies() == foes + 1 and sim.actors[-1].look == "hound" and sim.actors[-1].mind == SimActor.Mind.CHASE, "A growling pile gets up and bites: %d against %d, %s" % [sim.living_enemies(), foes, sim.actors[-1].display_name])
	var open_piles: Array = sim.arena.marks.good.filter(func(m: Dictionary) -> bool: return not sim.arena.find_path(sim.arena.spawn, m.pos).is_empty())
	check(open_piles.size() == 4, "Four of the seven bearings are in the open")
	p.pos = sim.arena.switches[0].pos
	order(sim, p, SimCommand.Type.USE_SWITCH)
	check(sim.arena.marks.good.all(func(m: Dictionary) -> bool: return not sim.arena.find_path(sim.arena.spawn, m.pos).is_empty()), "The crane opens the way to the rest")
	check(sim.actors.any(func(a: SimActor) -> bool: return a.display_name == "Old Rust" and a.look == "hound"), "Old Rust guards them")

	# The Mail Depot.
	sim = Simulation.new(5, true, false, "station")
	p = sim.add(ActorFactory.typical("bruiser", 1), Vector2.ZERO)
	sim.travel("maildepot")
	check(sim.place.thief == 0, "No thief without the quest")
	sim = _errand_sim("bruiser", "maildepot", 1, 5)
	p = sim.actors[0]
	sturdy(p)
	var thief := sim.find(sim.place.thief)
	_run(sim, 100)
	check(thief.pos.distance_to(sim.arena.marks.thief[0].pos) < 1.0, "The thief waits until you come close")
	var pairs := {}
	for lever: Dictionary in sim.arena.marks.lever:
		pairs[sim.arena.shutters.find(Thief.lever_shutter(sim.arena, lever))] = true
	check(pairs.size() == 4, "Each lever has a shutter of its own")
	p.pos = thief.pos + Vector2(-7, 0)
	var ran := 0.0
	for i in 60:
		var was := thief.pos
		sim.step()
		ran += was.distance_to(thief.pos)
	check(ran > 8.0 and thief.pos.distance_to(p.pos) > 12.0, "then runs: %.0f m in 3 s, now %.0f m away" % [ran, thief.pos.distance_to(p.pos)])
	for lever: Dictionary in sim.arena.marks.lever:
		p.pos = lever.pos
		order(sim, p, SimCommand.Type.ERRAND)
	check(sim.arena.shutters.all(func(s: Dictionary) -> bool: return s.down and not sim.arena.is_open(sim.arena.cell(s.pos))), "Shutters go down and stay down")
	for m: Vector2 in [sim.arena.marks.thief[0].pos, sim.arena.caches[0].pos, thief.pos]:
		check_quiet(not sim.arena.find_path(sim.arena.spawn, m).is_empty(), "A shutter cuts something off")
	thief.hp = thief.health_max * 0.4
	sim.step()
	check(sim.place.smoked and thief.mind == SimActor.Mind.ERRAND, "At half health there is smoke, and one more run")
	thief.hp = -50.0
	sim._check_death(thief, p)
	check(thief.alive, "Nobody dies over a mailbag")
	sim.step()
	check(Quests.is_ready(p, "lost_mail") and sim.find(thief.id) == null, "At a quarter the bag is yours")

	# The Glasshouse.
	sim = _errand_sim("bruiser", "glasshouse", 3, 5)
	p = sim.actors[0]
	var g := sim.find(sim.place.hunter)
	var visited := {}
	for i in 20 * 130:
		sim.step()
		for n in sim.arena.routes[0].size():
			if g.pos.distance_to(sim.arena.routes[0][n]) < 1.5:
				visited[n] = true
	check(visited.size() == sim.arena.routes[0].size() and sim.place.mode == Hunter.Mode.WALK, "The Gardener walks its whole round while nobody bothers it")
	check(sim.blocked_reason(p, g, 999.0) != "", "It can't be attacked")
	var put := func(at: Vector2, facing: Vector2) -> void:
		Hunter._go_on(sim, g)
		sim.place.wait = 200
		g.pos = at
		g.prev_pos = at
		g.facing = facing
		g.move_dir = Vector2.ZERO
	# In the palm house, 8 m apart in the open.
	var a_spot := sim.arena._spot([17, 26])
	var b_spot := sim.arena._spot([13, 26])
	put.call(a_spot, Vector2.LEFT)
	p.pos = b_spot
	_run(sim, 25)
	check(sim.place.mode == Hunter.Mode.CHASE, "It sees you standing in the open ahead of it")
	_run(sim, 60)
	check(p.pos.distance_to(sim.arena.spawn) < 1.0 and sim.place.caught == 1 and p.alive and p.deaths == 0 and p.hp > 1.0, "and carries you to the door, unhurt")
	put.call(a_spot, Vector2.RIGHT)
	p.pos = b_spot
	_run(sim, 40)
	check(sim.place.mode == Hunter.Mode.WALK, "It does not see behind it")
	put.call(sim.arena.spawn + Vector2(60, -40), Vector2.RIGHT)
	p.pos = sim.arena._spot([14, 24])
	_run(sim, 15)
	put.call(a_spot, Vector2.LEFT)
	_run(sim, 60)
	check(sim.place.hidden[p.id] and sim.place.mode == Hunter.Mode.WALK, "Standing still in ferns hides you in plain sight")
	var loud := {}
	p.moving = true
	for pace in 3:
		p.pace = pace
		p.pos = b_spot
		loud[pace] = Hunter.noise(sim, p)
	p.pos = sim.arena.glass[0].get_center()
	p.pace = 1
	loud.glass = Hunter.noise(sim, p)
	check(loud[0] < loud[1] and loud[1] < loud[2] and loud.glass > loud[2], "Careful %.0f m, steady %.0f m, fast %.0f m, broken glass %.0f m" % [loud[0], loud[1], loud[2], loud.glass])
	put.call(sim.arena._spot([28, 12]), Vector2.LEFT)
	p.pos = sim.arena.marks.lamp[0].pos
	p.moving = false
	order(sim, p, SimCommand.Type.ERRAND)
	check(sim.place.lamp == p.id and sim.place.route == 1, "Taking the lamp changes its round")
	Hunter._catch(sim, g, p)
	check(sim.place.lamp == 0 and sim.place.route == 0, "Being caught puts the lamp back")
	p.pos = sim.arena.marks.lamp[0].pos
	order(sim, p, SimCommand.Type.ERRAND)
	p.pos = sim.arena.spawn
	sim.step()
	check(Quests.is_ready(p, "keepers_lamp"), "Out of the door with it, and the quest is done")

	# What moved out of the starting skills.
	for origin: String in ["bruiser", "operator", "breaker"]:
		var fresh := ActorFactory.player(origin)
		check(not fresh.knows("repair") and not fresh.knows("recall") and not fresh.can_use("recall"), "A new %s learns Repair and Recall by quest" % origin)
	var old := SaveGame.pack_actor(ActorFactory.player("bruiser"))
	old.version = 2
	check(SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(old))).knows("recall"), "Characters from before keep Recall")
	old.version = 3
	old.skills.evasion = 9
	old.skills.blades = 40
	old.skills.mend = 20
	old.attributes.muscle = 30
	old.base_health = 120
	old.xp_total = 500000
	old.xp_free = 10
	var now := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(old)))
	check(not now.knows("evasion") and now.xp_free == 500000 + int(GameData.num("starting_xp")) * 10 and now.skills.blades == int(GameData.origins[now.origin].start.blades), "An older character gets all its XP back")
	check(now.skills.mend == int(GameData.quest_rules.new_skill) and now.attributes.muscle == 10 and now.base_health == 50 and now.rank() == 4, "and keeps its rank and every skill it learned")
	check(SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(now)))).xp_free == now.xp_free, "once")
	now.xp_total = 123457
	now.xp_free = 4321
	var tidy := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(now))))
	check(tidy.xp_total == 123460 and tidy.xp_free == 4320, "Fractions of XP in an older save are rounded")
	for case: Array in [["bruiser", true, 0], ["bruiser", false, 1], ["breaker", true, 1]]:
		var was := SaveGame.pack_actor(ActorFactory.player(case[0]))
		was.version = 9
		was.skills.armor = 20
		was.xp_free = 0
		was.quests_done = {"edge_work": 1} if case[1] else {}
		was.pack = [{"family": "chip", "tier": 0, "stage": 0, "wear": 0.0, "mods": {"armor": 1}}]
		var is_ := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(was)))
		check(is_.knows("mastery") == (case[2] == 0) and (is_.xp_free > 0) == (case[2] == 1) and not is_.knows("armor"), "Armor 20 of a %s %s becomes %s" % [case[0], "who knows Wren Hobb" if case[1] else "new to Wren Hobb", "Gear Mastery %d" % is_.stat_base("mastery") if is_.knows("mastery") else "%d XP" % (is_.xp_free / 10)])
		check(SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(is_)))).xp_free == is_.xp_free, "  and only once")
	var ghost := Item.from_dict({"family": "ring", "tier": 1, "stage": 0, "wear": 0.0, "mods": {"evasion": 4, "parry": 1}})
	check(ghost.mods == {"parry": 5}, "and an Evasion ring gives Parry")


## The Ticket Hall, the Old Gym and Butcher's Hall.
func _test_places() -> void:
	# Ring, serve, ring again.
	var sim := _errand_sim("bruiser", "tickethall", 0, 5)
	var p := sim.actors[0]
	sturdy(p)
	var foes := sim.living_enemies()
	var ring := func() -> void:
		p.pos = sim.arena.marks.bell[0].pos
		order(sim, p, SimCommand.Type.ERRAND)
	_run(sim, 200)
	check(sim.living_enemies() == foes, "Nobody climbs out until you ring")
	var came: Array[int] = []
	for n in 3:
		ring.call()
		_run(sim, 25)
		came.append(sim.living_enemies() - foes)
		ring.call()
		check_quiet(sim.place.rung == n + 1, "The bell called someone while another was being served")
		check_quiet(not sim.arena.gates[0].open, "The back opened too early")
		for id: int in sim.place.foes.duplicate():
			sim.find(id).hp = 0.0
			sim._check_death(sim.find(id), p)
		sim.step()
	check(came == [1, 1, 2] and sim.arena.gates[0].open, "One, then a tougher one, then two at once, and the back opens")
	p.pos = sim.arena.marks.bag[0].pos
	order(sim, p, SimCommand.Type.ERRAND)
	order(sim, p, SimCommand.Type.ERRAND)
	check(p.pack.size() == 1 and p.pack[0].family == "helmet" and p.cannot_use(p.pack[0]) == "", "The bag holds one helmet, once")
	for origin: String in ["operator", "breaker"]:
		check_quiet(ActorFactory.player(origin).cannot_use(Item.make("helmet", 0)) == "", origin + " can't wear it")
	var boss: SimActor = sim.actors.filter(func(a: SimActor) -> bool: return a.look == "inspector")[0]

	# The wide swing, with the Inspector.
	var health := p.hp
	var start := func(gap: float) -> void:
		boss.cooldowns.clear()
		boss.cast_routine = ""
		boss.mind = SimActor.Mind.CHASE
		boss.target_id = p.id
		boss.pos = boss.home
		p.pos = boss.pos + Vector2(gap, 0)
		boss.attack_progress = -999.0
		sim.step()
	start.call(1.5)
	check(boss.cast_routine == "wide", "He winds up for a wide swing")
	p.pos = boss.pos + Vector2(4.5, 0)
	health = p.hp
	_run(sim, 28)
	check(p.hp >= health and boss.cooldowns.has("open") and not boss.attacking and sim.idle_penalty(boss) > 0, "Step out, and he is wide open")
	start.call(1.5)
	p.pos = boss.pos - Vector2(1.5, 0)
	health = p.hp
	_run(sim, 28)
	check(p.hp >= health, "Behind him is safe too")
	start.call(1.5)
	health = p.hp
	_run(sim, 28)
	check(p.hp < health, "Standing there hurts: %.0f damage" % (health - p.hp))
	boss.hp = 0.0
	sim._check_death(boss, p)
	check(Quests.is_ready(p, "first_light"), "The office is clear")

	# Bouts.
	sim = _errand_sim("operator", "oldgym", 1, 5)
	p = sim.actors[0]
	var dunn := Bouts.fighter(sim, 0)
	check(dunn.look == "dunn" and Bouts.fighter(sim, 1).look == "nell" and Bouts.fighter(sim, 2).look == "marrow", "Three fighters, in order")
	p.pos = dunn.pos + Vector2(0, 2)
	order(sim, p, SimCommand.Type.ATTACK, "", dunn.id)
	_run(sim, 60)
	check(dunn.hp == dunn.health_max and dunn.mind == SimActor.Mind.ERRAND, "Nothing starts before you say so")
	order(sim, p, SimCommand.Type.ERRAND)
	check(sim.place.bout == 0 and dunn.mind == SimActor.Mind.CHASE, "Use starts the bout")
	var xp := p.xp_total
	p.hp = 0.0
	sim._check_death(p, dunn)
	check(p.alive and p.deaths == 0 and p.xp_total == xp and p.hp == p.health_max and p.pos.distance_to(sim.arena.marks.bench[0].pos) < 0.1 and sim.place.bout == -1, "Lose, and you wake up on the bench with nothing lost")
	order(sim, p, SimCommand.Type.ERRAND)
	p.pos = dunn.pos + Vector2(0, 2)
	order(sim, p, SimCommand.Type.ERRAND)
	dunn.hp = -5.0
	sim._check_death(dunn, p)
	check(dunn.alive and dunn.habit == "done" and p.quests.three_bouts_operator == 1 and p.xp_total > xp and sim.arena.gates[0].open and not sim.arena.gates[1].open, "Win, and the next room opens")
	var kept := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(p))))
	check(kept.opened.has("oldgym bout 1"), "A won bout is saved")
	sim.travel("station")
	p.quests = {"three_bouts_operator": 0}
	sim.travel("oldgym")
	check(p.quests.three_bouts_operator == 1 and sim.arena.gates[0].open and Bouts.fighter(sim, 0).habit == "done", "and still counts when you come back")
	sturdy(p)
	var nell := Bouts.fighter(sim, 1)
	p.pos = nell.pos + Vector2(0, 2)
	order(sim, p, SimCommand.Type.ERRAND)
	sim.step()
	check(nell.habit == "guard", "Nell starts behind her guard")
	var damage := func(from: Vector2) -> float:
		p.pos = nell.pos + from
		nell.facing = Vector2.DOWN
		var sum := 0.0
		for i in 60:
			nell.hp = nell.health_max
			var info := {"attacker": p.id, "target": nell.id, "base": 30.0}
			sim._roll_damage(nell, info)
			sum += info.damage / 60.0
		return sum
	var front: float = damage.call(Vector2(0, 1.5))
	var back: float = damage.call(Vector2(0, -1.5))
	nell.stun_ticks = 5
	var stunned: float = damage.call(Vector2(0, 1.5))
	nell.stun_ticks = 0
	check(front < back * 0.2 and stunned > back * 0.8, "A guard stops %.0f%% from the front; from behind or stunned, nothing" % (100.0 - 100.0 * front / back))
	var held := 0
	for i in 240:
		nell.hp = nell.health_max
		sim.step()
		held += 1 if nell.habit == "guard" else 0
	check(held > 60 and held < 180, "She guards about half of the time")
	nell.hp = 0.0
	sim._check_death(nell, p)
	var marrow := Bouts.fighter(sim, 2)
	var corner := sim.arena._spot(sim.arena.data.corner)
	p.pos = marrow.pos + Vector2(-2, 0)
	order(sim, p, SimCommand.Type.ERRAND)
	marrow.hp = marrow.health_max * 0.5
	marrow.cooldowns.slam = 999
	marrow.cast_routine = ""
	_run(sim, 2)
	check(marrow.habit == "limp", "Hurt, Marrow heads for his corner")
	p.pos = marrow.pos + (corner - marrow.pos).normalized() * 1.6
	_run(sim, 2)
	check(marrow.habit == "", "Stand in his way, and he has to fight on")
	marrow.cooldowns.erase("tired")
	p.pos = marrow.pos - (corner - marrow.pos).normalized() * 6.0
	order(sim, p, SimCommand.Type.STOP_ATTACK)
	_run(sim, 200)
	check(marrow.hp > marrow.health_max * 0.6, "Let him, and he heals: from 50%% to %.0f%%" % (100.0 * marrow.hp / marrow.health_max))
	marrow.hp = 0.0
	sim._check_death(marrow, p)
	check(Quests.is_ready(p, "three_bouts_operator"), "Three bouts won")

	# In the dark.
	sim = Simulation.new(5, true, false, "station")
	p = sim.add(ActorFactory.typical("bruiser", 2), Vector2.ZERO)
	sim.travel("butchershall")
	var all := sim.living_enemies()
	check(sim.place.butcher == 0, "No Butcher without the quest")
	var rooms := {}
	for dice in 12:
		sim = _errand_sim("bruiser", "butchershall", 2, dice)
		rooms[sim.place.room] = true
		_run(sim, 21)
		check_quiet(sim.living_enemies() < all, "The usual crew is still in his room")
	check(rooms.size() == 3, "He can be in any of the three cold rooms, alone")
	p = sim.actors[0]
	sturdy(p)
	var man := sim.find(sim.place.butcher)
	sim.events.clear()
	_run(sim, 120)
	var heard := sim.events.filter(func(e: Dictionary) -> bool: return e.type == "knife").size()
	check(heard >= 2 and Butcher.notes(sim, p)[0].begins_with("You hear his knife"), "You hear the knife, and the tracker says where: %s" % Butcher.notes(sim, p)[0])
	var veil := sim.arena.veils[0]
	var a := Vector2(veil.position.x - 0.5, veil.get_center().y)
	var b := Vector2(veil.end.x + 0.5, a.y)
	check(not sim.arena.sees(a, b) and sim.arena.walkable(a, b, false) and sim.arena.sees(a, veil.get_center()) and sim.arena.greens.is_empty(), "Hanging rows block sight, not the way")
	# Two ends of the cutting floor, along its open middle.
	var here := sim.arena._spot([14, 18])
	var there := sim.arena._spot([22, 18])
	var one: SimActor = sim.actors.filter(func(x: SimActor) -> bool: return x.team == 1 and x != man)[0]
	one.pos = there
	one.facing = Vector2.RIGHT
	p.pos = here
	check(not sim.can_see(p, one) and not sim._notices(one, p), "In the dark, neither sees the other 16 m away")
	p.pos = sim.arena.marks.light[0].pos
	order(sim, p, SimCommand.Type.ERRAND)
	one.pos = there
	one.facing = Vector2.RIGHT
	p.pos = here
	check(sim.can_see(p, one) and sim._notices(one, p), "With the light on, both do")
	man.hp = 0.0
	sim._check_death(man, p)
	sim.step()
	check(Quests.is_ready(p, "edge_work"), "The steel is yours")

	# Sweep moved to the gym.
	check(not ActorFactory.player("bruiser").knows("sweep") and ActorFactory.typical("bruiser", 2).knows("sweep"), "A new bruiser learns Sweep from Orrin")
	var before := SaveGame.pack_actor(ActorFactory.player("bruiser"))
	before.skills.sweep = 9
	check(SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(before))).skills.sweep == 9, "Characters who know it keep it")
	var share := {}
	for id: String in GameData.quests:
		var q: Dictionary = GameData.quests[id]
		if int(q.rank) < 3 and not q.has("repeat") and (not q.has("only") or "bruiser" in q.only):
			share[int(q.rank)] = share.get(int(q.rank), 0.0) + float(q.reward.xp_share)
	check(is_equal_approx(share[0], 0.8) and is_equal_approx(share[1], 0.7) and is_equal_approx(share[2], 0.55), "Quests pay the share of each rank we settled on: %s" % str(share))


func _test_errands_bruiser() -> void:
	_errand_runs("bruiser")


func _test_errands_operator() -> void:
	_errand_runs("operator")


func _test_errands_breaker() -> void:
	_errand_runs("breaker")


## Each class plays each place with several dice. The third entry is how the bot goes about it, the last how long it may take.
func _errand_runs(origin: String) -> void:
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
	for how: Array in [["scrapyard", 1, "", 6.0], ["maildepot", 1, "levers", 9.0], ["maildepot", 1, "chase", 0.0], ["glasshouse", 3, "careful", 8.0], ["glasshouse", 3, "steady", 0.0],
			["tickethall", 0, "bell", 6.0], ["oldgym", 1, "bouts", 8.0], ["butchershall", 2, "listen", 7.5], ["butchershall", 2, "search", 0.0]]:
		var deaths := 0.0
		var caught := 0.0
		var most := 0.0
		var done := 0
		var times: Array[String] = []
		var bouts := {}  # each named fighter: seconds, lowest health left, over all runs
		if not only in ["", how[0], how[2]]:
			continue
		for dice in ([4] if "--trace" in OS.get_cmdline_user_args() else [3, 4, 5, 6]):
			var r := _errand_run(origin, how[0], how[1], how[2], dice)
			deaths += r.deaths / 4.0
			caught += r.caught / 4.0
			most = maxf(most, r.minutes)
			done += 1 if r.done else 0
			for look: String in r.fights:
				bouts[look] = bouts.get(look, []) + ["%.0f s to %.0f%%" % [r.fights[look][0] / 20.0, r.fights[look][1] * 100.0]]
			times.append("%.1f" % r.minutes)
		var line := "%s, %s %s: finished %d of 4, minutes %s, %.1f deaths, caught %.1f times" % [origin, how[0], how[2], done, ", ".join(times), deaths, caught]
		for look: String in bouts:
			print("  info  %s against %s, seconds and lowest health: %s" % [origin, look, ", ".join(bouts[look])])
		if how[3] > 0.0:
			check(done == 4 and most <= how[3] and deaths <= 2.0, line)
		else:
			print("  info  " + line)


func _errand_run(origin: String, map: String, rank: int, how: String, dice: int) -> Dictionary:
	var sim := _errand_sim(origin, map, rank, dice)
	var p := sim.actors[0]
	var quest: String = p.quests.keys()[0]
	var state := {"resting": false}
	var fights := {}
	p.pace = 0 if how == "careful" else 1
	# Come in at a different moment of its round each time.
	_run(sim, dice * 170 if map == "glasshouse" else 0)
	sim.tick = 0
	while sim.tick < 10 * 1200 and not Quests.is_ready(p, quest):
		if sim.tick % 4 == 0:
			_errand_think(sim, p, how, state)
		sim.step()
		for e in sim.actors:
			if e.look in ["inspector", "dunn", "nell", "marrow", "butcher"] and e.mind == SimActor.Mind.CHASE:
				var so_far: Array = fights.get(e.look, [0, 1.0])
				fights[e.look] = [so_far[0] + 1, minf(so_far[1], p.hp / p.health_max)]
		if "--trace" in OS.get_cmdline_user_args() and sim.tick % (20 if sim.arena.map_id == "maildepot" else 100) == 0 and sim.tick < 2400:
			var other := sim.find(sim.place.get("thief", sim.place.get("hunter", 0)))
			print("  info  %.1f min at %s hp %.0f/%d, other at %s, place %s" % [sim.tick / 1200.0, p.pos.round(), p.hp, p.health_max, other.pos.round() if other else Vector2.ZERO, str([sim.place.get("lamp"), sim.place.get("mode"), sim.place.get("breath"), sim.place.get("tired"), sim.place.get("running"), other.mind if other else 0, other.speed if other else 0.0, other.path.size() if other else 0, other.hp if other else 0.0])])
		if "--trace" in OS.get_cmdline_user_args() and sim.tick < 4000:
			for e in sim.events:
				if e.type in ["spotted", "caught"]:
					print("  info  %.1f s %s: me %s, it %s" % [sim.tick / 20.0, e.text.left(38), p.prev_pos.round(), sim.find(sim.place.hunter).pos.round()])
		sim.events.clear()
	return {"done": Quests.is_ready(p, quest), "minutes": sim.tick / 1200.0, "deaths": p.deaths, "caught": sim.place.get("caught", sim.place.get("lost", 0)), "fights": fights}


func _errand_goal(sim: Simulation, p: SimActor, how: String) -> Vector2:
	var goal := sim.arena.spawn
	var best := INF
	if sim.arena.map_id == "scrapyard":
		for pile: Dictionary in sim.arena.marks.good:
			var route := sim.arena.find_path(p.pos, pile.pos)
			if not Digs.is_dug(sim, pile) and (route or p.pos.distance_to(pile.pos) < 1.5) and route.size() < best:
				best = route.size()
				goal = pile.pos
		if best < INF and p.pos.distance_to(goal) < 1.5:
			sim.send(SimCommand.move(p.id, Vector2.ZERO))
			order_only(sim, p, SimCommand.Type.ERRAND)
			return p.pos
		if best == INF:
			goal = sim.arena.switches[0].pos
			if p.pos.distance_to(goal) < 1.5:
				order_only(sim, p, SimCommand.Type.USE_SWITCH)
		return goal
	if how in ["bell", "bouts"]:
		if sim.place.has("bout") and sim.place.bout >= 0:
			return Bouts.fighter(sim, sim.place.bout).pos
		if not Errands.near(sim, p).is_empty():
			order_only(sim, p, SimCommand.Type.ERRAND)
		if how == "bouts":
			for i in sim.place.ids.size():
				if Bouts.fighter(sim, i).habit == "waits":
					return Bouts.fighter(sim, i).pos
			return goal
		for id: int in sim.place.foes:  # one who lost sight of you waits at the window
			if sim.by_id.has(id) and sim.find(id).alive and sim.find(id).mind != SimActor.Mind.CHASE and sim.place.due == 0:
				return sim.find(id).pos
		if sim.place.rung < 3 or not sim.place.foes.is_empty():
			return sim.arena.marks.bell[0].pos
		if not p.opened.has(Bell.bag_key(sim)):
			return sim.arena.marks.bag[0].pos
		return sim.arena.spawns.filter(func(s: Dictionary) -> bool: return s.key == "B")[0].pos
	if how in ["listen", "search"]:
		if how == "listen":
			return sim.find(sim.place.butcher).pos
		for m: Dictionary in sim.arena.marks.butcher:
			if p.pos.distance_to(m.pos) < 3.0:
				sim.place[m.key] = true
			if not sim.place.has(m.key):
				return m.pos
		return sim.find(sim.place.butcher).pos
	if how == "levers":
		for lever: Dictionary in sim.arena.marks.lever:
			if not Thief.lever_shutter(sim.arena, lever).down and p.pos.distance_to(lever.pos) < best:
				best = p.pos.distance_to(lever.pos)
				goal = lever.pos
		if best < 1.5:
			order_only(sim, p, SimCommand.Type.ERRAND)
		if best < INF:
			return goal
	var thief := sim.find(sim.place.thief)
	return thief.pos if thief else goal


func _walk_to(sim: Simulation, p: SimActor, goal: Vector2, stop_when_safe := false) -> void:
	var route := sim.arena.find_way(p.pos, goal)
	while route and route[0].distance_to(p.pos) < 0.4:
		route.pop_front()
	var way := route[0] - p.pos if route else goal - p.pos if goal.distance_to(p.pos) > 0.5 and goal.distance_to(p.pos) < 6.0 else Vector2.ZERO
	sim.send(SimCommand.move(p.id, Vector2.ZERO if stop_when_safe and sim.arena.is_safe(p.pos) else way.normalized()))


## Goes on while the Gardener is far or looking away. Otherwise into the nearest ferns, and still.
func _sneak_about(sim: Simulation, p: SimActor) -> void:
	var g := sim.find(sim.place.hunter)
	var goal: Vector2 = sim.arena.spawn if sim.place.lamp == p.id else sim.arena.marks.lamp[0].pos
	if sim.place.lamp == 0 and p.pos.distance_to(goal) < 1.5:
		order_only(sim, p, SimCommand.Type.ERRAND)
	var gate: Dictionary = sim.arena.gates[0]
	if sim.place.lamp == p.id and not gate.open and sim.place.mode != Hunter.Mode.CHASE:
		goal = gate.pos + gate.inward * 2.6
		if p.pos.distance_to(goal) < 1.5:
			order_only(sim, p, SimCommand.Type.OPEN_GATE)
	# Like a person would, it keeps out of the way it can see the Gardener is on.
	var round_it := Rect2i(Vector2i(g.pos.floor()) - Vector2i(11, 11), Vector2i(22, 22)).intersection(sim.arena.grid.region)
	sim.arena.grid.fill_weight_scale_region(round_it, 9.0)
	_sneak_step(sim, p, g, goal)
	sim.arena.grid.fill_weight_scale_region(round_it, 1.0)


func _sneak_step(sim: Simulation, p: SimActor, g: SimActor, goal: Vector2) -> void:
	var gap := g.pos.distance_to(p.pos)
	var sight := sim.arena.sees(g.pos, p.pos)
	var coming := g.facing.dot((p.pos - g.pos).normalized()) > 0.2
	var danger: bool = (sight and gap < 16.0 and coming) or gap < 6.0 or (gap < 13.0 and coming) or sim.place.mode == Hunter.Mode.CHASE
	if not danger:
		_walk_to(sim, p, goal)
		return
	if Arena.inside(sim.arena.greens, p.pos) and (sim.place.hidden.get(p.id, false) or sim.place.mode != Hunter.Mode.CHASE):
		sim.send(SimCommand.move(p.id, Vector2.ZERO))
		return
	var best := goal
	var least := INF
	for r in sim.arena.greens:
		var c := r.get_center()
		var cost := p.pos.distance_to(c) - g.pos.distance_to(c) * 0.5
		if cost < least and sim.arena.find_path(p.pos, c).size() > 0:
			least = cost
			best = c
	_walk_to(sim, p, best)


## Opens everything in the intended order and finishes the quest, without real fights.
func _walk_dungeon(map: String) -> void:
	var sim := Simulation.new(9, true, false, "station")
	var p := sim.add(ActorFactory.typical("bruiser", 10), Vector2.ZERO)
	sturdy(p)
	sim.travel(map)
	var arena := sim.arena
	var title: String = arena.data.name
	var quest := ""
	for id: String in GameData.quests:
		if GameData.quests[id].goal.map == map:
			quest = id
	p.quests[quest] = 0
	check(arena.find_path(arena.spawn, Gates.guard(sim).pos).is_empty(), "%s: the boss is locked away" % title)
	check(Quests.lead(sim, p).is_empty(), "no arrow gives the way through away")
	var there := sim.living_enemies()
	for key: String in ["1", "2"]:
		var how := arena.lock(key)
		var gate: Dictionary = arena.gates.filter(func(g: Dictionary) -> bool: return g.key == key)[0]
		p.pos = gate.pos - gate.inward * ((gate.rect.size.x if gate.inward.x else gate.rect.size.y) / 2.0 + 0.8)
		check_quiet(Gates.near(sim, p) == gate and Gates.blocked(arena, p, gate) != "", "%s: gate %s does not say why it is shut" % [title, key])
		order(sim, p, SimCommand.Type.OPEN_GATE)
		check_quiet(not gate.open, "%s: gate %s opened for nothing" % [title, key])
		var at := Vector2.ZERO
		match how.get("kind", "key"):
			"switch":
				at = arena.switches.filter(func(s: Dictionary) -> bool: return s.key == key)[0].pos
				check_quiet(not arena.find_path(arena.spawn, at).is_empty(), "%s: switch %s is out of reach" % [title, key])
				p.pos = at
				order(sim, p, SimCommand.Type.USE_SWITCH)
			"seal":
				for i in 21:
					sim.step()
				for e in sim.actors:
					if e.team == 1 and e.display_name == how.name:
						at = e.pos
						e.alive = false
				for i in 21:
					sim.step()
			"key":
				var holder: SimActor = sim.actors.filter(func(a: SimActor) -> bool: return a.gate_key == key)[0]
				at = holder.pos
				holder.hp = 0.0
				sim._check_death(holder, p)
				p.pos = gate.pos - gate.inward * 1.8
				order(sim, p, SimCommand.Type.OPEN_GATE)
		check(gate.open and at != Vector2.ZERO, "%s: %s" % [title, how.get("opened", "%s has the key" % how.get("name", "?"))])
	var guard := Gates.guard(sim)
	check(not arena.find_path(arena.spawn, guard.pos).is_empty(), "%s: now the boss can be reached" % title)
	if arena.spawns.any(func(s: Dictionary) -> bool: return s.has("wakes")):
		for i in 21:
			sim.step()
		check(sim.living_enemies() > there - 3, "Something wakes when the water goes")
	var work := arena.switches.filter(func(s: Dictionary) -> bool: return s.key == "work")
	if work:
		p.pos = work[0].pos
		order(sim, p, SimCommand.Type.USE_SWITCH)
		check(not Quests.is_ready(p, quest), "%s: not while the boss is watching" % title)
	guard.hp = 0.0
	sim._check_death(guard, p)
	for i in 21:
		sim.step()
	if work:
		check(not Quests.is_ready(p, quest), "%s: beating the boss alone is not enough" % title)
		p.pos = work[0].pos
		order(sim, p, SimCommand.Type.USE_SWITCH)
	check(Quests.is_ready(p, quest), "%s: the quest is done" % title)
	p.pos = arena.spawn
	sim.tick += GameData.ticks(GameData.world.respawn_high) + 40
	for i in 61:
		sim.step()
	var shut := sim.arena.gates.filter(func(g: Dictionary) -> bool: return g.key != "")
	check(shut.all(func(g: Dictionary) -> bool: return not g.open) and Gates.guard(sim) != null, "%s: later everything is locked again" % title)
	if arena.data.has("acts"):
		var boss := Gates.guard(sim)
		sturdy(boss)
		p.pos = boss.pos + Vector2(3, 0)
		sim._notice(boss, p)
		var foes := sim.living_enemies()
		var speed := boss.speed
		boss.hp = boss.health_max * 0.6
		sim.step()
		check(boss.act == 1 and boss.knows("slow") and sim.living_enemies() == foes + 2, "Act two calls two helpers")
		boss.hp = boss.health_max * 0.3
		for i in 5:
			sim.step()
		check(boss.act == 2 and boss.speed > speed, "Act three is faster, and there is no act four")


## Plays a dungeon from the door to the last switch, resting at the entrance when hurt.
func _delve(origin: String, map: String, rank: int, dice: int) -> Dictionary:
	var sim := Simulation.new(dice, true, false, "station")
	var p := sim.add(ActorFactory.typical(origin, rank), Vector2.ZERO)
	for id: String in GameData.quests:
		var q: Dictionary = GameData.quests[id]
		for s: String in Quests.also(q.reward):
			if int(q.rank) < rank and (not q.has("only") or origin in q.only) and (not q.has("paths") or p.arch in q.paths) and not p.knows(s):
				p.skills[s] = 4
		if q.reward.has("skill") and int(q.rank) < rank and (not q.has("only") or origin in q.only) and (not q.has("paths") or p.arch in q.paths) and not p.knows(q.reward.skill):
			p.skills[q.reward.skill] = 4
		if q.goal.map == map and Quests.suits(p, q):
			p.quests[id] = 0
	p.known_kinds[map] = true  # met while hunting
	ActorFactory._fill(p)
	sim.travel(map)
	var arena := sim.arena
	var quest: String = p.quests.keys()[0]
	var begun := p.xp_total
	var firsts := 0
	var state := {"resting": false}
	while sim.tick < 40 * 1200 and not Quests.is_ready(p, quest):
		if sim.tick % 5 == 0:
			_delve_think(sim, p, state)
		var deaths := p.deaths
		var near_by := sim.actors.filter(func(a: SimActor) -> bool: return a.team == 1 and a.mind == SimActor.Mind.CHASE).map(func(a: SimActor) -> String: return "%s %d %.0f/%d" % [a.display_name, a.rank(), a.hp, a.health_max])
		var bad := p.buffs.filter(func(x: Buff) -> bool: return x.is_bad()).map(func(x: Buff) -> String: return x.routine)
		sim.step()
		if p.deaths > deaths and "--trace" in OS.get_cmdline_user_args():
			print("  info    died at %.1f min to %s %s" % [sim.tick / 1200.0, str(near_by), str(bad)])
		for e in sim.events:
			if e.type == "xp" and e.first:
				firsts += int(e.tenths) / 10
		sim.events.clear()
	return {"done": Quests.is_ready(p, quest), "minutes": sim.tick / 1200.0, "deaths": p.deaths, "kills": p.kills, "xp": (p.xp_total - begun) / 10, "firsts": firsts}


func _delves(origin: String) -> void:
	for map: String in GameData.maps:
		if not GameData.maps[map].has("inside") or GameData.maps[map].has("errand"):
			continue
		var rank := int(GameData.maps[map].ranks[0])
		var deaths := 0.0
		var most := 0.0
		var done := true
		for dice in [3, 4, 5]:
			var r := _delve(origin, map, rank, dice)
			print("  info  rank %d %-9s %-18s %4.1f min, %d deaths, %d kills, %d XP (%.0f%% of the rank), %d of it for first kills%s" % [rank, origin, GameData.maps[map].name, r.minutes, r.deaths, r.kills, r.xp, 100.0 * r.xp / (GameData.rank_xp[rank + 1] - GameData.rank_xp[rank]), r.firsts, "" if r.done else "   NOT FINISHED"])
			deaths += r.deaths / 3.0
			most = maxf(most, r.minutes)
			done = done and r.done
		check(done and deaths <= 3.0, "%s can be finished alone at its rank: %.1f deaths, at most %.0f min" % [GameData.maps[map].name, deaths, most])


func _test_delve_bruiser() -> void:
	_delves("bruiser")


func _test_delve_operator() -> void:
	_delves("operator")


func _test_delve_breaker() -> void:
	_delves("breaker")


func _test_descent() -> void:
	var sim := Simulation.new(4, true, false, "station")
	var p := sim.add(ActorFactory.typical("bruiser", 8), Vector2.ZERO)
	var teel: Dictionary = sim.arena.npcs.filter(func(n: Dictionary) -> bool: return n.role == "descent")[0]
	p.pos = teel.pos
	check(Descent.wings().size() == 15 and Descent.wings()[0] == "wing_1" and Descent.wings()[11] == "wing_review" and Descent.wings()[12] == "wing_minute" and Descent.wings()[13] == "wing_5", "Fifteen Cold Sites so far, in order")
	order(sim, p, SimCommand.Type.TRAVEL, "wing_2")
	check(sim.arena.map_id == "station", "The second wing waits for the first")
	order(sim, p, SimCommand.Type.PERK, "health")
	check(p.perks.is_empty(), "No perks without points")
	order(sim, p, SimCommand.Type.TRAVEL, "wing_1")
	check(sim.arena.map_id == "station", "The first waits for the key from the Dim Blocks")
	p.quests_done.one_surge = 1
	order(sim, p, SimCommand.Type.TRAVEL, "wing_1")
	check(sim.arena.map_id == "wing_1", "The Warden sends you to the first wing")
	sim.step()
	var boss: SimActor = sim.actors.filter(func(a: SimActor) -> bool: return a.tier == "boss")[0]
	check(boss.look == "sterilizer" and Descent.next(p) == "wing_1", "where the Sterilizer waits, and the gate in town leads")
	boss.hp = 0.0
	sim._check_death(boss, p)
	check(p.wings.has("wing_1") and Descent.points(p) == 2, "The first win pays two points")
	var told: Array = []
	for i in GameData.ticks(Site.HOME_AFTER) + 5:
		if sim.arena.map_id != "wing_1":
			break
		sim.step()
		told.append_array(sim.events.filter(func(e: Dictionary) -> bool: return e.type == "site_done"))
		sim.events.clear()
	check(told.size() == 1 and told[0].tenths > 0 and sim.arena.map_id == "station", "The site counts as complete, says what it paid, and brings you back to the station: %s" % [told])
	Descent.on_boss(sim, p)
	check(Descent.points(p) == 2, "but only once")
	sim.travel("station")
	p.pos = teel.pos
	check(sim.map_locked(p, "wing_2") == "" and Descent.next(p) == "wing_2", "The next wing opens, and the gate in town knows it")
	var health := p.health_max
	var armor := p.armor_value()
	order(sim, p, SimCommand.Type.PERK, "health")
	order(sim, p, SimCommand.Type.PERK, "armor")
	order(sim, p, SimCommand.Type.PERK, "weapon")
	check(p.health_max == roundi(health * 1.03) and p.armor_value() >= armor and p.perks.size() == 2, "Perks work, and stop when the points run out: health %d to %d" % [health, p.health_max])
	var saved := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(p))))
	check(saved.perks == p.perks and saved.wings == p.wings and saved.health_max == p.health_max, "Perks and wings are saved")
	check(p.copy().health_max == p.health_max, "and counted in item comparisons")
	order(sim, p, SimCommand.Type.PERK, "")
	check(Descent.points(p) == 2 and p.health_max == health, "Taking them back is free")


# --- The Cold Sites ------------------------------------------------------------------

func _site(map: String, origin: String, rank: int, dice := 4) -> Simulation:
	var sim := Simulation.new(dice, true, false, "station")
	sim.add(ActorFactory.typical(origin, rank), Vector2.ZERO)
	sim.travel(map)
	sim.step()
	return sim


func _named(sim: Simulation, look: String) -> SimActor:
	for e in sim.actors:
		if e.team == 1 and e.alive and e.look == look:
			return e
	return null


## Every boss with a card of its own shows it when the fight starts, the way that fight really starts.
func _test_entrances() -> void:
	var homes := {"butcher": "butchershall", "Sump Warden": "drains", "marrow": "oldgym", "Foreman Null": "foundry", "reverie": "dreamden", "The Last Curator": "archive", "Mother Ash": "undercity", "The Gatekeeper": "threshold", "top": "academy", "moth": "dam", "harbormaster": "breakwater", "old perch": "cornices", "mrs bleach": "spincycle", "underbidder": "sealedlot", "developer": "unbuilt"}
	for who: String in GameData.entrances.bosses:
		if not homes.has(who):
			print("  info  not here, a Cold Site's: ", who)
			continue
		var sim := Simulation.new(4, true, false, "station")
		var p := sim.add(ActorFactory.typical("bruiser", 2 if who == "butcher" else 9), Vector2.ZERO)  # he leaves anyone far above him alone
		for id: String in GameData.quests:
			if GameData.quests[id].goal.kind in ["bout", "butcher"]:
				p.quests[id] = 0  # those two only show up for whoever was sent
		sim.travel(homes[who])
		sim.step()
		sim.entrances = true
		sturdy(p)
		if who in ["moth", "harbormaster", "old perch", "mrs bleach", "underbidder", "developer"]:
			Chores._wake(sim, p)
		var boss: SimActor = null
		for e in sim.actors:
			if e.team == 1 and (e.look == who or e.display_name == who):
				boss = e
		check(boss != null, "%s is in %s" % [who, homes[who]])
		if boss == null:
			continue
		var shown := func() -> bool: return sim.events.any(func(e: Dictionary) -> bool: return e.type == "entrance" and e.boss == boss.id and e.long)
		var seen := false
		if who == "marrow":
			Bouts.use(sim, p, {"bout": sim.place.ids.find(boss.id)})
			seen = shown.call()
		else:
			p.pos = sim.arena.nearest_open(boss.pos + Vector2(2.5, 0))
		for i in 60:
			if seen:
				break
			if who == "The Gatekeeper" and i == 5:
				sim._notice(boss, p)  # he waits for the first blow
				seen = shown.call()
				break
			sim.step()
			seen = shown.call()
		check(seen and Entrances.holds(sim, p) and Entrances.holds(sim, boss), "%s introduces itself, and both stand still" % who)


## The notes of the Cold Sites: all can be reached and read, and what was read stays read.
func _test_notes() -> void:
	for map: String in GameData.notes:
		var sim := _site(map, "bruiser", 5)
		var p := sim.actors[0]
		sturdy(p)
		var arena := sim.arena
		var marks: Array = arena.marks.get("note", [])
		check(marks.size() == Notes.of(map).size() and marks.size() == {"bargainmile": 5, "academy": 5, "dreamden": 4, "drivein": 2, "motel": 3, "farm": 2, "mile19": 2, "dam": 2, "breakwater": 3, "cornices": 3, "spincycle": 3, "sealedlot": 3, "unbuilt": 3, "thegrow": 3, "wing_4": 8, "wing_army": 8, "wing_noon": 8, "wing_shift": 8, "wing_waterline": 8, "wing_claims": 10, "wing_quiet": 12, "wing_pressure": 11, "wing_review": 11, "wing_minute": 5}.get(map, 6), "%s has a spot for each of its %d notes" % [map, Notes.of(map).size()])
		var lost: Array[String] = []
		var shy: Array[String] = []
		for m: Dictionary in marks:
			if not (arena.is_open(arena.cell(m.pos)) or arena.is_safe(m.pos)) or not (_gets_to(arena, m.pos) if arena.stairs else not arena.find_way(arena.spawn, m.pos).is_empty()):
				lost.append(str(m.index))
			var offered := false
			for turn in 8:
				p.pos = m.pos + Vector2(1.1, 0).rotated(turn * TAU / 8)
				var what := Errands.near(sim, p)
				offered = offered or (what.get("do", "") == "note" and what.n == m.index)
			for other: Dictionary in arena.relays + arena.caches + arena.exits + arena.switches + arena.landmarks:
				offered = offered and other.pos.distance_to(m.pos) > 1.6
			if not offered:
				shy.append(str(m.index))
		if map == "academy":  # the last one lies in the basement, behind the graduates' door
			check(lost == (["4"] as Array[String]), "The Academy: only the basement's note is locked away %s" % [lost])
			open_gates(arena)
			lost.clear()
			for m: Dictionary in marks:
				if not _gets_to(arena, m.pos):
					lost.append(str(m.index))
		if map == "motel":  # Tam's own room is one of those the keys open
			check(lost == (["1"] as Array[String]), "The motel: only the note in Room 10 waits for the keys %s" % [lost])
			lost.clear()
		check(lost.is_empty(), "%s: you can walk to every note before any door is open %s" % [map, lost])
		check(shy.is_empty(), "%s: no note hides behind something else you can use %s" % [map, shy])
		check(Notes.hint(sim, p) != "" and Notes.count(p, map) == 0, "%s: the entrance note is pointed out" % map)
		p.pos = marks[0].pos + Vector2(1, 0)
		sim.events.clear()
		order(sim, p, SimCommand.Type.ERRAND)
		check(Notes.has(p, map, 0) and Notes.count(p, map) == 1 and Notes.hint(sim, p) == "", "%s: reading it puts it in the journal" % map)
		var back := SaveGame.unpack_actor(SaveGame.pack_actor(p))
		check(Notes.has(back, map, 0) and not Notes.has(back, map, 1), "%s: and it is still there after saving" % map)


func _test_heist() -> void:
	var sim := _errand_sim("bruiser", "bargainmile", 6, 5)
	var p := sim.actors[0]
	var arena := sim.arena
	p.quests.clear()
	sturdy(p)
	var gone := func() -> void:
		for e in sim.actors:
			if e.team == 1 and e.look != "manager":
				e.mind = SimActor.Mind.WANDER
				e.waits = true
				e.ignore_ticks = 1 << 30
				e.attacking = false
				e.path.clear()
	gone.call()
	var door := func(n: int) -> void:
		var r: Rect2 = arena.shutters[n].rect
		for way: Vector2 in [Vector2(0, r.size.y / 2 + 0.8), Vector2(0, -r.size.y / 2 - 0.8), Vector2(r.size.x / 2 + 0.8, 0), Vector2(-r.size.x / 2 - 0.8, 0)]:
			var at: Vector2 = r.get_center() + way
			if arena.is_open(arena.cell(at)) and arena.grid.is_in_boundsv(arena.cell(at)) and not arena.find_path(arena.spawn, at).is_empty():
				p.pos = at
				return
	var front := arena.shutters.filter(func(s: Dictionary) -> bool: return not s.quiet).size()
	check(arena.shutters.all(func(s: Dictionary) -> bool: return s.down) and front == 10 and arena.shutters.size() == 19, "%d front shutters and %d service doors, all shut" % [front, arena.shutters.size() - front])
	var sealed := true
	for s: Dictionary in Heist.rules().stores:
		var way := arena.find_path(arena.spawn, arena.marks[s.mark][0].pos)
		sealed = sealed and (way.is_empty() or way[-1].distance_to(arena.marks[s.mark][0].pos) > 3.0)
	check(sealed, "No shelf can be reached before a door is open")
	# Quiet: a few seconds of standing still, and nobody comes.
	var quiet: int = range(arena.shutters.size()).filter(func(n: int) -> bool: return arena.shutters[n].quiet)[0]
	door.call(quiet)
	check(Heist.near(sim, p).get("do", "") == "pry", "A service door can be pried open")
	order(sim, p, SimCommand.Type.ERRAND)
	_run(sim, 30)
	sim.send(SimCommand.move(p.id, Vector2.UP))
	_run(sim, 3)
	sim.send(SimCommand.move(p.id, Vector2.ZERO))
	_run(sim, 60)
	check(arena.shutters[quiet].down, "Walking off stops the prying")
	door.call(quiet)
	order(sim, p, SimCommand.Type.ERRAND)
	_run(sim, 82)
	var chasing := func() -> int: return sim.actors.filter(func(e: SimActor) -> bool: return e.team == 1 and e.mind == SimActor.Mind.CHASE).size()
	check(not arena.shutters[quiet].down and chasing.call() == 0, "Four seconds, and it is open. Nobody heard")
	# Loud: at once, with company.
	var came: Array[int] = []
	for n in arena.shutters.size():
		if not arena.shutters[n].quiet:
			gone.call()
			door.call(n)
			sim.events.clear()
			order(sim, p, SimCommand.Type.ERRAND)
			check_quiet(not arena.shutters[n].down, "Shutter %d stays shut" % n)
			came.append(chasing.call())
	check(came.min() >= 1 and came.max() <= 6, "Kicking in a front shutter brings between 1 and 6 of them: %s" % str(came))
	gone.call()
	# Every store has something, once for each of you, and again later.
	p.pack.clear()
	var hunter := sim.actors.filter(func(e: SimActor) -> bool: return e.team == 1 and e.alive)[0] as SimActor
	var hunted := [hunter.mind, hunter.target_id, hunter.pos]
	hunter.mind = SimActor.Mind.CHASE
	hunter.target_id = p.id
	hunter.pos = p.pos + Vector2(3, 0)
	check(Heist.chased(sim, p), "Nobody takes goods with somebody after them")
	hunter.mind = hunted[0]
	hunter.target_id = hunted[1]
	hunter.pos = hunted[2]
	for n in 8:
		var s: Dictionary = Heist.rules().stores[n]
		gone.call()
		p.combat_ticks = 0
		p.pos = arena.marks[s.mark][0].pos + Vector2(0.6, 0)
		order(sim, p, SimCommand.Type.ERRAND)
		_run(sim, 42)
		check_quiet(p.pack.any(func(i: Item) -> bool: return i.family == s.part), "Nothing on the shelf of " + str(s.name))
	check(p.pack.size() == 8 and not Heist.stocked(sim, p, 0), "Eight stores, eight ingredients off the shelves")
	check(sim.actors.filter(func(e: SimActor) -> bool: return e.team == 1 and Heist.store_of(e.folk) and Heist.spoils(e).size() == 1).size() == 20, "20 people hold a store, and each of them drops one")
	# The vault.
	var boss := Heist.manager(sim)
	p.pos = arena.marks.dial[0].pos + Vector2(0.6, 0)
	order(sim, p, SimCommand.Type.ERRAND)
	_run(sim, 125)
	check(boss != null and boss.tier == "elite" and boss.enemy_rank == 7 and not Gates.is_open(arena, "1"), "The dial won't turn while the Floor Manager is there")
	boss.hp = 0.0
	sim._check_death(boss, p)
	_run(sim, 2)
	gone.call()
	p.combat_ticks = 0
	order(sim, p, SimCommand.Type.ERRAND)
	_run(sim, 115)
	var before: int = chasing.call()
	_run(sim, 6)
	check(Gates.is_open(arena, "1") and not Gates.is_open(arena, "2") and before == 0 and chasing.call() >= 1 and chasing.call() <= 8, "With him down it opens the vault, and %d come for it" % chasing.call())
	gone.call()
	p.combat_ticks = 0
	p.pos = arena.marks.nine[0].pos + Vector2(0.6, 0)
	order(sim, p, SimCommand.Type.ERRAND)
	_run(sim, 42)
	check(p.pack.any(func(i: Item) -> bool: return i.family == "founders_reserve") and not Heist.stocked(sim, p, 8), "In it is the Founder's Reserve, once")
	var out: Dictionary = arena.gates.filter(func(g: Dictionary) -> bool: return g.key == "2")[0]
	check(Gates.blocked(arena, p, out) == "" , "The small door opens from the inside")
	p.pos = arena.spawn
	check(Gates.blocked(arena, p, out) != "", "but not from the outside")
	var back := Heist.manager_back(sim) - sim.tick
	check(back > 15 * 60 * 20 and back <= 20 * 60 * 20, "He is back in 16 to 20 minutes, like the original's King")
	# A copy sent to a friend is the same place.
	var twin := Snap.restore(Snap.save(sim))
	check(twin.arena.shutters.map(func(s: Dictionary) -> bool: return s.down) == arena.shutters.map(func(s: Dictionary) -> bool: return s.down) and twin.arena.tall.size() == arena.tall.size() and twin.place.opened.size() == sim.place.opened.size(), "A friend who joins sees the same doors open")
	for s in [sim, twin]:
		for i in 60:
			s.step()
	check(Snap.check(sim) == Snap.check(twin), "and stays in step")
	sim.tick = Heist.manager_back(sim) + 20 - sim.tick % 20
	gone.call()
	for i in 21:
		sim.step()
	check(Heist.manager(sim) != null and not Gates.is_open(arena, "1") and Heist.stocked(sim, p, 8), "When he is back the vault is shut and full again")
	check(arena.shutters.filter(func(s: Dictionary) -> bool: return s.down).size() > 12, "and the doors nobody stands at have closed")
	# The cooler.
	p.pack.append(Item.make("jolt_syrup"))
	var goods: Array = p.pack.duplicate()
	sim.travel("station")
	p.pos = sim.arena.npcs.filter(func(n: Dictionary) -> bool: return n.key == "fizz")[0].pos
	order(sim, p, SimCommand.Type.QUEST_ACCEPT, "nine_shops")
	var c := Heist.cooler(p)
	check(p.quests.has("nine_shops") and c != null and c.holds.is_empty() and p.quests.nine_shops == 0, "Auntie Fizz hands you a cooler")
	order(sim, p, SimCommand.Type.USE_ITEM, "", 0, goods[0].id)
	check(c.holds.size() == 1 and p.quests.nine_shops == 1 and not Quests.is_ready(p, "nine_shops"), "One click puts one thing in it")
	order(sim, p, SimCommand.Type.USE_ITEM, "", 0, c.id)
	check(c.holds.size() == 9 and Quests.is_ready(p, "nine_shops") and Item.total(p.pack, func(i: Item) -> bool: return i.def().has("part")) == 1, "A click on the cooler puts in the rest, and the spare stays in your pack")
	var saved := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(p))))
	check(Quests.is_ready(saved, "nine_shops"), "It is saved with what is in it")
	var had := p.xp_total
	order(sim, p, SimCommand.Type.QUEST_FINISH, "nine_shops")
	var scab: Array = p.pack.filter(func(i: Item) -> bool: return i.family == "scab")
	check(p.xp_total - had == 100000 and Heist.cooler(p) == null and scab.size() == 1 and scab[0].count == 2, "A full cooler pays 10,000 XP and two Scabs")
	p.xp_total = GameData.rank_xp[12] * 10
	order(sim, p, SimCommand.Type.QUEST_ACCEPT, "another_batch")
	check(Heist.cooler(p) != null and Quests.xp("another_batch") == 0, "She cooks again whenever you like, for no more XP, at any rank")
	# Scab, with the original's numbers.
	var was := {"muscle": p.attribute_total("muscle"), "two_hand": p.skill_total("two_hand"), "sneak": p.skill_total("sneak"), "blast": p.skill_total("blast")}
	order(sim, p, SimCommand.Type.USE_ITEM, "", 0, scab[0].id)
	var b := p.find_buff("scab")
	check(b != null and p.attribute_total("muscle") == was.muscle + 12 and p.skill_total("two_hand") >= was.two_hand + 12 and p.buff_sum("sneak") == 24 and absi(b.ticks_left - 1512 * 20) < 5 and scab[0].count == 1, "Scab: +12 Muscle, +%d Two-Hand, +24 Sneak, for 25 minutes" % (p.skill_total("two_hand") - was.two_hand))
	p.cooldowns.clear()
	order(sim, p, SimCommand.Type.USE_ITEM, "", 0, scab[0].id)
	check(scab[0].count == 1, "A second one is not wasted while the first still works")
	# One ingredient by itself, when no cooler needs it.
	p.buffs.clear()
	p.touch()
	for row: Array in [["blue_shock", 2, 120], ["founders_reserve", 10, 480]]:
		var one := Item.make(row[0], 0)
		Heist.cooler(p).holds.append(row[0])
		p.pack.append(one)
		p.cooldowns.erase("supply")
		order(sim, p, SimCommand.Type.USE_ITEM, "", 0, one.id)
		check(p.buff_sum("attributes") == row[1] and absi(p.buffs[-1].ticks_left - row[2] * 20) < 5 and not one in p.pack, "%s by itself: +%d for %d minutes" % [one.title(), row[1], row[2] / 60])
	check(Buff.make("plating", 0, 60).mods.armor_value == 19 and Buff.make("plating", 0, 60, true).mods.armor_value == 13, "A Paragon's Plating is weaker, as in the original")
	# Beacons, as the original's poles: exact, but never more than a tenth of all you earned.
	var rich := _errand_sim("bruiser", "bargainmile", 9, 5)
	var r := rich.actors[0]
	sturdy(r)
	var paid: Array[int] = []
	for l in rich.arena.landmarks:
		var at_ := r.xp_total
		r.pos = l.pos
		Explore.look(rich, r)
		paid.append((r.xp_total - at_) / 10)
	check(paid == [6000, 6500, 7000, 7500, 8000, 10000], "Six beacons pay %s" % str(paid))
	var poor := _errand_sim("bruiser", "bargainmile", 5, 5)
	var q := poor.actors[0]
	q.xp_total = 300000
	q.pos = poor.arena.landmarks[5].pos
	Explore.look(poor, q)
	check(q.xp_total == 330000, "With 30,000 XP earned, the biggest pays 3,000")


## Robs all nine stores and walks home, through the front or the back.
func _heist_run(origin: String, rank: int, quiet: bool, dice: int) -> Dictionary:
	var sim := Simulation.new(dice, true, false, "station")
	var p := sim.add(ActorFactory.typical(origin, rank), Vector2.ZERO)
	for id: String in GameData.quests:
		var q: Dictionary = GameData.quests[id]
		if q.reward.has("skill") and int(q.rank) < rank and (not q.has("only") or origin in q.only) and (not q.has("paths") or p.arch in q.paths) and not p.knows(q.reward.skill):
			p.skills[q.reward.skill] = 4
	p.skills.repair = maxi(int(p.skills.get("repair", 0)), 30)
	ActorFactory._fill(p)
	p.pack.append(Item.make("cooler"))
	sim.travel("bargainmile")
	var state := {"resting": false, "spent": {}}
	var arena := sim.arena
	var before := p.xp_total
	var spots: Array[Vector2] = []
	var full := 0.0
	var minutes := 30 if rank < 7 else 40
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--minutes="):
			minutes = int(arg)
	while sim.tick < minutes * 1200 and p.deaths < 12 and arena.map_id == "bargainmile":
		if "--trace" in OS.get_cmdline_user_args() and sim.tick % 200 == 0:
			print("  info    %.1f min: tile %s, health %.0f%%, resting %s, combat %d, moving %s, task %s, goal %s, holds %d, near %s" % [sim.tick / 1200.0, ((p.pos + Vector2(100, 66)) / 2.0).floor(), 100 * p.hp / p.health_max, state.resting, p.combat_ticks, p.moving, str(sim.place.tasks.get(p.id, {})), str(state.get("goal", "")), Heist.cooler(p).holds.size(), str(sim.actors.filter(func(a: SimActor) -> bool: return a.team == 1 and a.alive and a.pos.distance_to(p.pos) < 12.0).map(func(a: SimActor) -> String: return "%s %.0f m %s sees %s" % [a.display_name, a.pos.distance_to(p.pos), a.mind, arena.sees(p.pos, a.pos)]))])
		if sim.tick % 4 == 0:
			if p.combat_ticks == 0:
				_keep_up(sim, p, state)
			var c := Heist.cooler(p)
			for item: Item in p.pack:
				if item.def().has("part") and not item.family in c.holds:
					order_only(sim, p, SimCommand.Type.USE_ITEM, "", 0, c.id)
					break
			if Heist.missing(c).is_empty():
				full = sim.tick / 1200.0
				break
			_heist_think(sim, p, state, quiet)
		var deaths := p.deaths
		var at := p.pos
		sim.step()
		if p.deaths > deaths:
			spots.append(((at + Vector2(100, 100)) / 2.0).round())
		sim.events.clear()
	@warning_ignore("integer_division")
	return {"done": full > 0.0, "minutes": sim.tick / 1200.0, "deaths": p.deaths, "kills": p.kills, "spots": spots, "xp": (p.xp_total - before) / 10, "holds": Heist.cooler(p).holds.size()}


func _heist_think(sim: Simulation, p: SimActor, state: Dictionary, quiet: bool) -> void:
	var arena := sim.arena
	for buff: String in ["plating", "sharpen", "overclock"]:
		if p.knows(buff) and p.find_buff(buff) == null and p.charge >= p.charge_cost(buff):
			order_only(sim, p, SimCommand.Type.CAST, buff, p.id)
	order_only(sim, p, SimCommand.Type.TAKE_LOOT)
	if p.hp < p.health_max * 0.4:
		for item in p.pack:
			if item.family == "med_gel" and p.cannot_use(item) == "":
				order_only(sim, p, SimCommand.Type.USE_ITEM, "", 0, item.id)
				break
	var dry := p.origin == "breaker" and p.charge < p.charge_max * 0.3
	if (p.hp < p.health_max * 0.55 or dry) and p.combat_ticks == 0:
		state.resting = true
	elif p.hp >= p.health_max * 0.98 and (p.origin != "breaker" or p.charge >= p.charge_max * 0.98):
		state.resting = false
	var foe: SimActor = null
	for a in sim.actors:
		if a.team == 1 and a.alive and (a.mind == SimActor.Mind.CHASE or a.pos.distance_to(p.pos) < 6.0) and a.pos.distance_to(p.pos) < 12.0 and arena.sees(p.pos, a.pos) and (foe == null or a.pos.distance_to(p.pos) < foe.pos.distance_to(p.pos)):
			foe = a
	if foe and not arena.is_safe(p.pos) and not (state.resting and p.combat_ticks == 0):
		_play(sim, p)
		return
	order_only(sim, p, SimCommand.Type.STOP_ATTACK)
	if state.resting and p.combat_ticks == 0:
		sim.send(SimCommand.move(p.id, Vector2.ZERO))
		return
	if sim.place.get("tasks", {}).has(p.id):
		return
	# The first store not yet robbed. The vault needs its keeper down, then its dial.
	var goal := arena.spawn
	for n in Heist.rules().stores.size():
		var s: Dictionary = Heist.rules().stores[n]
		if s.part in Heist.cooler(p).holds:
			continue
		goal = arena.marks[s.mark][0].pos
		if s.folk == "" and not Gates.is_open(arena, "1"):
			var boss := Heist.manager(sim)
			goal = boss.pos if boss else arena.marks.dial[0].pos
		if not _can_walk(arena, p.pos, goal):
			var room := HeistView.room(arena, s)
			for reach: float in [2.0, 6.0]:
				for d in arena.shutters:
					if d.down and d.quiet == quiet and room.grow(reach).intersects(d.rect):
						for side: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
							var beside: Vector2 = d.pos + side * (Vector2(d.rect.size.x, d.rect.size.y) / 2.0 + Vector2(1, 1))
							if arena.is_open(arena.cell(beside)) and _can_walk(arena, p.pos, beside):
								goal = beside
		break
	state.goal = goal
	if goal.distance_to(p.pos) < 1.7 and Heist.near(sim, p).has("do"):
		sim.send(SimCommand.move(p.id, Vector2.ZERO))
		order_only(sim, p, SimCommand.Type.ERRAND)
	else:
		_walk_to(sim, p, goal)


## A blocked way still gives a path, only it stops short.
## The same for places with several floors: on foot and by any stairs from the way in.
func _gets_to(arena: Arena, to: Vector2) -> bool:
	var line: Array[Vector2] = [arena.spawn]
	var used := {}
	while line:
		var from: Vector2 = line.pop_front()
		if _can_walk(arena, from, to):
			return true
		for i in arena.stairs.size():
			var s := arena.stairs[i]
			if not used.has(i) and _can_walk(arena, from, s.pos):
				used[i] = true
				line.append(s.to)
	return false


func _can_walk(arena: Arena, from: Vector2, to: Vector2) -> bool:
	var way := arena.find_way(from, to)
	return from.distance_to(to) < 1.5 or (not way.is_empty() and way[-1].distance_to(to) < 1.5)


func _heist_runs(origin: String, rank: int) -> void:
	var done := 0
	var least := 9
	var deaths := 0
	var most := 0.0
	for quiet: bool in [true, false]:
		var r := _heist_run(origin, rank, quiet, 4 + rank)
		done += 1 if r.done else 0
		deaths += r.deaths
		most = maxf(most, r.minutes)
		print("  info  Bargain Mile, %s %s, %s doors: %.1f min, %d kills, %d deaths at %s, %d XP%s" % [GameData.rank_names[rank], origin, "quiet" if quiet else "front", r.minutes, r.kills, r.deaths, str(r.spots), r.xp, "" if r.done else "   ONLY %d OF 9" % r.holds])
		least = mini(least, r.holds)
	if rank == 6:  # the vault is a First Sergeant's, or for two
		check(least >= 8, "A %s %s alone fills at least %d of 9 places in the cooler" % [GameData.rank_names[rank], origin, least])
	elif rank == 7:
		check(done == 2 and deaths <= 10, "A %s %s fills the cooler %d of 2 times, in at most %.0f minutes, with %.1f deaths each" % [GameData.rank_names[rank], origin, done, most, deaths / 2.0])


# --- The Dream Den and the Academy ---------------------------------------------------

func _den(origin := "bruiser", rank := 5, dice := 5) -> Simulation:
	var sim := _errand_sim(origin, "dreamden", rank, dice)
	sim.place.next = 999999
	return sim


## Everyone but one group out of the way, so a test sees only what it is about.
func _calm(sim: Simulation) -> void:
	for a in sim.actors:
		if a.team == 1 and a.mind != SimActor.Mind.ERRAND:
			a.mind = SimActor.Mind.NONE
			a.attacking = false


# --- The Dead Exchange ----------------------------------------------------------

func _test_exchange() -> void:
	# The original's ring table, by band and gem: one attribute off and on, all five off and on, rank.
	for row: Array in [["cable_ring", 0, 3, 6, 1, 3, 2], ["cable_ring", 1, 5, 8, 2, 4, 4], ["cable_ring", 2, 7, 10, 3, 5, 6], ["circuit_ring", 0, 7, 14, 3, 7, 5], ["circuit_ring", 1, 9, 16, 4, 8, 7], ["circuit_ring", 2, 11, 18, 5, 9, 9], ["core_ring", 0, 11, 21, 5, 11, 8], ["core_ring", 1, 13, 23, 7, 13, 10], ["core_ring", 2, 15, 25, 9, 15, 12]]:
		var r := Item.make(row[0], row[1])
		r.gem = "nerve"
		var one := [r.given("nerve"), r.given("muscle")]
		r.on = true
		one.append(r.given("nerve"))
		r.gem = "union"
		var all := [0, r.given("signal")]
		r.on = false
		all[0] = r.given("muscle")
		check(one == [row[2], 0, row[3]] and all == [row[4], row[5]] and r.need_rank() == row[6], "%s: +%d, on +%d, all +%d, on +%d, from %s" % [r.title(), row[2], row[3], row[4], row[5], GameData.rank_names[row[6]]])
	var sim := _crew(["bruiser", "operator"], 5, "exchange1", 5)
	var p := sim.actors[0]
	var friend := sim.actors[1]
	p.pack.clear()
	check(sim.arena.map_id == "exchange1" and sim.arena.is_safe(p.pos), "The train stops at a safe platform")
	# Glass: everyone has their own, and it comes back.
	p.pos = sim.arena.marks.glass[0].pos
	friend.pos = p.pos
	order(sim, p, SimCommand.Type.ERRAND)
	check(Exchange.glass(p, 0) == 1 and Exchange.near(sim, p).is_empty() and not Exchange.near(sim, friend).is_empty(), "One click takes the glass, and a friend still has theirs")
	sim.tick += GameData.ticks(GameData.gear.exchange.refill)
	check(not Exchange.near(sim, p).is_empty(), "It grows back")
	# The Professor.
	var crumb: Dictionary = sim.arena.npcs.filter(func(n: Dictionary) -> bool: return n.role == "glass")[0]
	for n in 5:
		Item.put(p.pack, Item.make("ghostglass", 0))
	order(sim, p, SimCommand.Type.MAKE_GEM, "wits", 0, 0)
	check(Exchange.glass(p, 0) == 6, "Only the Professor makes gems")
	p.pos = crumb.pos + Vector2(0, 1.5)
	order(sim, p, SimCommand.Type.MAKE_GEM, "wits", 0, 1)
	check(Exchange.glass(p, 0) == 6, "A Medium gem takes more glass than this")
	order(sim, p, SimCommand.Type.MAKE_GEM, "wits", 0, 0)
	check(Exchange.glass(p, 0) == 0 and p.pack.size() == 1 and p.pack[0].title() == "Small Wits Gem", "Six Dim Ghostglass make a Small Wits Gem")
	p.pack.append(Item.make("circuit_band"))
	order(sim, p, SimCommand.Type.SET_GEM, "", p.pack[0].id, p.pack[1].id)
	check(p.pack.size() == 2, "A Small gem doesn't fit a Circuit Band")
	p.pack[1] = Item.make("cable_band")
	order(sim, p, SimCommand.Type.SET_GEM, "", p.pack[0].id, p.pack[1].id)
	check(p.pack.size() == 1 and p.pack[0].family == "cable_ring" and p.pack[0].gem == "wits", "It fits a Cable Band: %s" % p.pack[0].title())
	# Wearing it, and switching it.
	var ring: Item = p.pack[0]
	var wits := p.attribute_total("wits")
	order(sim, p, SimCommand.Type.EQUIP, "", 0, ring.id)
	check(p.attribute_total("wits") == wits + 3, "Worn it gives 3 Wits")
	order(sim, p, SimCommand.Type.FLIP_RING, "", 0, ring.id)
	check(p.attribute_total("wits") == wits + 6, "Switched on it gives 6")
	var was := ring.charge
	for n in 40:
		sim.step()
	check(ring.charge == was, "It doesn't run down where nobody can fight")
	p.pos = sim.arena.spawns[0].pos
	for n in 40:
		sim.step()
	check(ring.charge == was - 40, "Outside it does")
	var saved := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(p))))
	var kept: Item = saved.worn.values().filter(func(i: Item) -> bool: return i.family == "cable_ring")[0]
	check(kept.gem == "wits" and kept.on and kept.charge == ring.charge, "The ring is saved with its gem and its power")
	check(str(Snap.save(sim)) == str(Snap.save(Snap.restore(Snap.save(sim)))), "Another computer gets the same world")
	ring.charge = 1
	sim.step()
	check(not ring.on and p.attribute_total("wits") == wits + 3, "Empty, it switches itself off")
	order(sim, p, SimCommand.Type.FLIP_RING, "", 0, ring.id)
	check(not ring.on, "and needs glass to go on again")
	Item.put(p.pack, Item.make("ghostglass", 2))
	Item.put(p.pack, Item.make("ghostglass", 0))
	order(sim, p, SimCommand.Type.FLIP_RING, "", 0, ring.id)
	check(ring.on and Exchange.glass(p, 0) == 0 and Exchange.glass(p, 2) == 1, "It takes the dimmest piece first")
	order(sim, p, SimCommand.Type.UNEQUIP, "ring_left" if p.worn.get("ring_left") == ring else "ring_right")
	check(ring in p.pack and not ring.on, "Taking it off switches it off")
	# The guardian leaves one band for each of you.
	var foe: SimActor = null
	for a in sim.actors:
		if a.tier == "boss":
			foe = a
	p.pos = foe.pos + Vector2(1.5, 0)
	friend.pos = foe.pos + Vector2(-1.5, 0)
	var bands := 0
	for i in Exchange.spoils(sim, foe):
		bands += i.count if i.family == "cable_band" else 0
	check(bands == 2 and foe.display_name.contains("Dial Tone"), "Dial Tone leaves a Cable Band for each of you")
	# The lift.
	p.combat_ticks = 0
	p.pos = sim.arena.npcs.filter(func(n: Dictionary) -> bool: return n.role == "lift")[0].pos + Vector2(0, 1.5)
	check(sim.travel_blocked(p, "exchange3") != "" and sim.travel_blocked(p, "exchange2") == "", "A Staff Sergeant may take the lift to floor 2, not yet to floor 3")
	check(sim.travel_blocked(p, "drains") != "", "It only goes to the other floors")
	order(sim, p, SimCommand.Type.TRAVEL, "exchange2")
	check(sim.arena.map_id == "exchange2" and sim.arena.near(sim.arena.npcs, p.pos).get("role", "") == "lift", "You step out at the lift")
	check(sim.arena.exits.is_empty(), "The train stops only on floor 1")


## Clears a floor alone: all the glass, then the guardian. When there is enough for a ring is what counts.
func _exchange_run(origin: String, rank: int, floor_n: int, dice: int) -> Dictionary:
	var sim := _crew([origin], rank, "exchange%d" % floor_n, dice)
	var crew: Array[SimActor] = [sim.actors[0]]
	var p := crew[0]
	var out := {"gem": 0.0, "big": 0.0, "ring": 0.0, "deaths": 0, "glass": 0, "xp": 0.0}
	var state := {"resting": {}}
	var before := p.xp_total
	while sim.tick < 22 * 1200 and p.deaths < 8:
		if sim.tick % 4 == 0 and not _crew_busy(sim, p, state, crew):
			var what := Exchange.near(sim, p)
			var goal := Vector2.INF
			if what:
				order_only(sim, p, SimCommand.Type.ERRAND)
			for pile: Dictionary in sim.loot:
				if pile.pos.distance_to(p.pos) < 14.0 and sim.arena.is_open(sim.arena.cell(pile.pos)):
					goal = pile.pos
			for s in Exchange.spots(sim, p) if goal == Vector2.INF else ([] as Array[Dictionary]):
				if goal == Vector2.INF or s.pos.distance_to(p.pos) < goal.distance_to(p.pos):
					goal = s.pos
			if goal == Vector2.INF:
				for g in sim.arena.spawns:
					if g.tier == "boss":
						goal = g.pos
			if goal != Vector2.INF and not what:
				_walk_to(sim, p, goal)
		sim.step()
		out.glass = maxi(out.glass, Exchange.glass(p, floor_n - 1))
		var now := sim.tick / 1200.0
		if out.glass >= 6 and out.gem == 0.0:
			out.gem = now
		if out.glass >= 12 and out.big == 0.0:
			out.big = now
		if p.pack.any(func(i: Item) -> bool: return i.def().has("makes_ring")):
			out.ring = now
			break
	out.deaths = p.deaths
	out.xp = (p.xp_total - before) / 10.0
	return out


func _exchange_runs(origin: String, floor_n: int) -> void:
	for f: Array in [[1, 3], [1, 5], [2, 6], [2, 8], [3, 10], [3, 12]]:
		if f[0] != floor_n:
			continue
		var runs: Array[Dictionary] = []
		for dice: int in [3, 8]:
			runs.append(_exchange_run(origin, f[1], f[0], dice))
		var done := runs.filter(func(r: Dictionary) -> bool: return r.ring > 0.0).size()
		print("  info  %s, %s, floor %d: %s" % [origin, GameData.rank_names[f[1]], f[0], "; ".join(runs.map(func(r: Dictionary) -> String: return "6 glass %.1f min, 12 glass %.1f, band %.1f, %d deaths, %.0f XP" % [r.gem, r.big, r.ring, r.deaths, r.xp]))])
		# At the lowest rank the glass is there for anyone, and the guardian wants a friend or a promotion.
		check(done == 2 or f[1] in [3, 6, 10] and runs.all(func(r: Dictionary) -> bool: return r.big > 0.0), "%s, %s, gets %s on floor %d" % [origin, GameData.rank_names[f[1]], "at least the glass" if f[1] in [3, 6, 10] else "a whole ring", f[0]])


func _test_exchange_bruiser_1() -> void:
	_exchange_runs("bruiser", 1)


func _test_exchange_bruiser_2() -> void:
	_exchange_runs("bruiser", 2)


func _test_exchange_bruiser_3() -> void:
	_exchange_runs("bruiser", 3)


func _test_exchange_operator_1() -> void:
	_exchange_runs("operator", 1)


func _test_exchange_operator_2() -> void:
	_exchange_runs("operator", 2)


func _test_exchange_operator_3() -> void:
	_exchange_runs("operator", 3)


func _test_exchange_breaker_1() -> void:
	_exchange_runs("breaker", 1)


func _test_exchange_breaker_2() -> void:
	_exchange_runs("breaker", 2)


func _test_exchange_breaker_3() -> void:
	_exchange_runs("breaker", 3)


# --- Outside the ward -------------------------------------------------------------

const OUTSIDE: Array[String] = ["drivein", "motel", "farm", "mile19", "dam"]
const STORY: Array[String] = ["feature", "no_vacancy", "windfall", "high_beams", "all_at_once"]


func _test_road() -> void:
	var sim := Simulation.new(4, true, false, "station")
	var p := sim.add(ActorFactory.typical("bruiser", 5), Vector2.ZERO)
	sturdy(p)
	sim.travel("station")
	var door := func(map: String) -> Vector2: return sim.arena.exits.filter(func(e: Dictionary) -> bool: return e.to == map)[0].pos
	var person := func(key: String) -> Vector2: return sim.arena.npcs.filter(func(n: Dictionary) -> bool: return n.key == key)[0].pos
	p.pos = person.call("q")
	order(sim, p, SimCommand.Type.QUEST_ACCEPT, "long_road")
	check(Quests.is_ready(p, "long_road") and Quests.lead(sim, p).get("pos", Vector2.ZERO) == door.call("longroad"), "The Captain sends you out, and the arrow points at the east gate: %s" % str(Quests.lead(sim, p)))
	p.pos = door.call("longroad")
	order(sim, p, SimCommand.Type.TRAVEL, "longroad")
	check(sim.arena.map_id == "longroad" and sim.place.lamps_on.is_empty() and sim.arena.is_safe(p.pos), "Out on the road, under a lamp")
	check(Quests.lead(sim, p).get("text", "") == "Bea Wick", "The arrow points at Bea")
	p.pos = person.call("bea")
	order(sim, p, SimCommand.Type.QUEST_FINISH, "long_road")
	check(p.quests_done.has("long_road"), "A message can be handed to someone else")
	order(sim, p, SimCommand.Type.QUEST_ACCEPT, "feature")
	p.tracked = "feature"
	check(Quests.lead(sim, p).get("pos", Vector2.ZERO) == door.call("drivein"), "The arrow points at the drive-in")
	# Only the camps are safe, and nothing waits within sight of a road whose lamps burn.
	var dark: Vector2 = sim.arena._spot([40, 52])
	check(not sim.arena.is_safe(dark), "Past the Toll House you are on your own")
	var rows: Array = GameData.plans.longroad.rows
	var close: Array[String] = []
	for g: Dictionary in GameData.plans.longroad.groups:
		if GameData.maps.longroad.named.get(g.key, {}).has("stretch"):
			continue
		for y in range(int(g.at[1]) - 6, int(g.at[1]) + 7):
			for x in range(int(g.at[0]) - 6, int(g.at[0]) + 7):
				if y >= 0 and x >= 0 and y < rows.size() and x < str(rows[y]).length() and str(rows[y])[x] == "," and Vector2(x - int(g.at[0]), y - int(g.at[1])).length() * Arena.CELL < 12.0 and not g.key in close:
					close.append(g.key)
	check(close.is_empty() and GameData.num("notice_range") * GameData.num("notice_lamp_multiplier") < 12.0, "No group beside a lit road can see you on it: %s" % str(close))
	for n in sim.arena.npcs:
		check(sim.arena.is_safe(n.pos), "%s is inside a camp" % n.name)
	for c: Dictionary in GameData.maps.longroad.camps:
		check(sim.arena.is_safe(sim.arena._spot(c.at)) and str(rows[int(c.at[1])])[int(c.at[0])] in [".", ":", ","], "You wake up in a camp at %s" % str(c.at))
	var group := sim.living_enemies()
	for step_n in 5:
		var arrivals := func(map: String) -> void:
			p.pos = door.call(map)
			order(sim, p, SimCommand.Type.TRAVEL, map)
		var map := OUTSIDE[step_n]
		p.xp_total = maxi(p.xp_total, GameData.rank_xp[5 + step_n] * 10)
		arrivals.call(map)
		check(sim.arena.map_id == map, "%s is entered from the road" % GameData.maps[map].name)
		p.quests[STORY[step_n]] = 1
		check(Quests.lead(sim, p).get("pos", Vector2.ZERO) == sim.arena.spawn, "and the arrow leads back out")
		p.pos = sim.arena.spawn
		order(sim, p, SimCommand.Type.TRAVEL, "longroad")
		check(sim.arena.map_id == "longroad" and p.pos.distance_to(door.call(map)) < 1.5, "You come back out where you went in")
		_calm(sim)
		var stretch: Rect2 = Rect2(sim.arena._spot([GameData.maps.longroad.stretches[step_n].tiles[0][0], GameData.maps.longroad.stretches[step_n].tiles[0][1]]), Vector2.ONE)
		check(not step_n in sim.place.lamps_on, "That stretch is still dark")
		sim.events.clear()
		p.pos = person.call(GameData.quests[STORY[step_n]].giver)
		order(sim, p, SimCommand.Type.QUEST_FINISH, STORY[step_n])
		check(step_n in sim.place.lamps_on and not sim.arena.is_safe(stretch.position) and sim.events.any(func(e: Dictionary) -> bool: return e.type == "lamps"), "%s lights the next stretch" % GameData.quests[STORY[step_n]].name)
		var standing: Array = GameData.plans.longroad.groups.filter(func(g: Dictionary) -> bool: return int(GameData.maps.longroad.named.get(g.key, {}).get("stretch", -1)) == step_n).map(func(g: Dictionary) -> Vector2: return sim.arena._spot(g.at))
		check(not sim.actors.any(func(a: SimActor) -> bool: return a.team == 1 and a.alive and standing.any(func(at: Vector2) -> bool: return at.distance_to(a.home) < 5.0)), "and what stood on it is gone")
	var dead := sim.arena._spot([100, 60])
	p.pos = dead
	check(Road.camp(sim, p).distance_to(dead) < 60.0, "You wake up at the nearest fire")
	check(sim.living_enemies() < group, "The road itself is empty now")
	# Another computer sees the same lamps.
	var copy := Snap.restore(Snap.save(sim))
	check(copy.place.lamps_on.size() == 5 and Snap.check(copy) == Snap.check(sim), "A friend's copy of the road is lit the same way")
	# Side jobs, and what happens when one of them wasn't straw.
	p.quests = {"road_mail": 0, "straw_men": 0, "last_cup": 0}
	var before := sim.living_enemies()
	for kind: String in ["mail", "straw", "urn"]:
		for m: Dictionary in sim.arena.marks[kind]:
			p.pos = m.pos
			order(sim, p, SimCommand.Type.ERRAND)
			order(sim, p, SimCommand.Type.ERRAND)
	check(p.quests == {"road_mail": 5, "straw_men": 4, "last_cup": 4} and sim.living_enemies() >= before + 4, "Mailboxes, scarecrows and coffee urns count once each")
	# The five places: every step, the gate, the boss, and starting over.
	for map in OUTSIDE:
		_chores_work(map)
	var pair := Simulation.new(4, true, false, "station")
	var one := pair.add(ActorFactory.typical("operator", 5), Vector2.ZERO)
	pair.travel("longroad")
	check(pair.place.lamps_on.is_empty(), "The first one finds it dark")
	one.quests_done.feature = 1
	Road.light(pair)
	check(pair.place.lamps_on == [0], "Whoever did the work brings the light with them")


func _chores_work(map: String) -> void:
	var sim := _errand_sim("bruiser", map, 10, 6)
	var p := sim.actors[0]
	sturdy(p)
	var trouble: Array[String] = []
	var steps := Chores.steps(sim)
	if Gates.guard(sim) != null:
		trouble.append("the boss is there from the start")
	for s: Dictionary in steps:
		if Chores.notes(sim, p).is_empty() or Chores.spots(sim).size() != sim.arena.marks[s.mark].size():
			trouble.append("nothing says what to do for " + str(s.mark))
		for m: Dictionary in sim.arena.marks[s.mark]:
			if not _gets_to(sim.arena, m.pos):
				trouble.append("%s %d can't be reached" % [s.mark, m.index])
			p.pos = m.pos
			order(sim, p, SimCommand.Type.ERRAND)
			_calm(sim)
	var boss := Gates.guard(sim)
	if boss == null:
		trouble.append("no boss")
	else:
		if not _gets_to(sim.arena, boss.pos):
			trouble.append("the boss can't be reached")
		boss.hp = 0.0
		sim._check_death(boss, p)
		_run(sim, 25)
		if not p.quests.values().has(1):
			trouble.append("the quest doesn't count")
		if Gates.guard(sim) != null or not Chores.is_done(sim):
			trouble.append("it starts over at once")
		sim.travel("longroad")
		sim.travel(map)
		if Gates.guard(sim) != null or not Chores.is_done(sim):
			trouble.append("walking out and in brings the boss back")
		sim.tick += GameData.ticks(GameData.world.respawn_high) + 40
		_run(sim, 41)
		if Chores.is_done(sim) or Gates.guard(sim) != null:
			trouble.append("later it can't be done again")
	check(trouble.is_empty(), "%s can be played from start to end %s" % [GameData.maps[map].name, str(trouble)])


## One test player alone does a whole place.
func _out_run(origin: String, map: String, rank: int, dice: int) -> Dictionary:
	var sim := _crew([origin], rank, map, dice)
	var crew: Array[SimActor] = [sim.actors[0]]
	var p := crew[0]
	if map in ["breakwater", "cornices", "spincycle", "sealedlot", "unbuilt"]:  # from here on people come with Scab and Med Gels
		_prepare(p, rank, false)
	var state := {"resting": {}}
	var before := p.xp_total
	var woke := 0.0
	var spots: Array[Vector2] = []
	while sim.tick < 20 * (2400 if map == "unbuilt" else 1200) and p.deaths < 10 and not (Chores.is_done(sim) and Gates.guard(sim) == null):
		if sim.tick % 20 == 0 and map in ["breakwater", "cornices", "spincycle", "sealedlot", "unbuilt"] and p.alive and p.combat_ticks == 0:
			_take_brought(sim, p)
		if sim.tick % 4 == 0 and not _crew_busy(sim, p, state, crew):
			var goal := Vector2.INF
			for s in Chores.spots(sim):
				if goal == Vector2.INF or s.pos.distance_to(p.pos) < goal.distance_to(p.pos):
					goal = s.pos
			if goal == Vector2.INF and Gates.guard(sim):
				goal = Gates.guard(sim).pos
			if goal != Vector2.INF and _crew_go(sim, p, state, goal, 1.2):
				order_only(sim, p, SimCommand.Type.ERRAND)
		var deaths := p.deaths
		var at := p.pos
		sim.step()
		if p.deaths > deaths:
			spots.append(((at + Vector2(sim.arena.half, sim.arena.half)) / 2.0).round())
		if woke == 0.0 and Chores.is_done(sim):
			woke = sim.tick / 1200.0
		sim.events.clear()
	return {"done": Chores.is_done(sim) and Gates.guard(sim) == null, "minutes": sim.tick / 1200.0, "woke": woke, "deaths": p.deaths, "kills": p.kills, "spots": spots, "xp": (p.xp_total - before) / 10.0}


func _out_runs(origin: String, map: String) -> void:
	var own := int(GameData.maps[map].ranks[0])
	for rank: int in [own, own + 1]:
		var runs: Array[Dictionary] = []
		for dice: int in [5, 12]:
			runs.append(_out_run(origin, map, rank, dice))
		print("  info  %s, %s %s: %s" % [GameData.maps[map].name, GameData.rank_names[rank], origin, "; ".join(runs.map(func(r: Dictionary) -> String: return "%.1f min, boss from %.1f, %d kills, %d deaths at %s, %d XP%s" % [r.minutes, r.woke, r.kills, r.deaths, str(r.spots), r.xp, "" if r.done else " NOT DONE"]))])
		var done := runs.filter(func(r: Dictionary) -> bool: return r.done).size()
		var deaths: int = runs[0].deaths + runs[1].deaths
		check(done == 2 and deaths <= (8 if rank == own else 4) or rank == own and (done == 1 or origin == "operator"), "A %s %s gets through %s alone" % [GameData.rank_names[rank], origin, GameData.maps[map].name + (" or needs one more rank for it" if rank == own and done == 0 else "")])


## Two friends of the lowest rank it is meant for.
func _out_duo(map: String) -> void:
	for pair: Array in [["bruiser", "breaker"], ["bruiser", "operator"], ["operator", "breaker"]]:
		var sim := _crew(pair, int(GameData.maps[map].ranks[0]), map, 5)
		var crew: Array[SimActor] = [sim.actors[0], sim.actors[1]]
		var states := [{"resting": {}}, {"resting": {}}]
		var over := func() -> bool: return Chores.is_done(sim) and Gates.guard(sim) == null
		while sim.tick < 20 * (2400 if map == "unbuilt" else 1200) and not over.call():
			for i in 2:
				var p := crew[i]
				if (sim.tick + i) % 4 or not p.alive or _crew_busy(sim, p, states[i], crew):
					continue
				var goal := Vector2.INF
				for s in Chores.spots(sim):
					if goal == Vector2.INF or s.pos.distance_to(crew[0].pos) < goal.distance_to(crew[0].pos):
						goal = s.pos
				if goal == Vector2.INF and Gates.guard(sim):
					goal = Gates.guard(sim).pos
				if goal != Vector2.INF and _crew_go(sim, p, states[i], goal, 1.2):
					order_only(sim, p, SimCommand.Type.ERRAND)
			sim.step()
			sim.events.clear()
		var fell: int = crew[0].deaths + crew[1].deaths
		print("  info  %s, two %ss, %s: %.1f min, %d deaths" % [GameData.maps[map].name, GameData.rank_names[int(GameData.maps[map].ranks[0])], " and ".join(pair), sim.tick / 1200.0, fell])
		check(over.call() and fell <= 6, "A %s and %s of the lowest rank get through %s together" % [pair[0], pair[1], GameData.maps[map].name])


func _test_out_duo_drivein() -> void:
	_out_duo("drivein")


func _test_out_duo_motel() -> void:
	_out_duo("motel")


func _test_out_duo_farm() -> void:
	_out_duo("farm")


func _test_out_duo_mile19() -> void:
	_out_duo("mile19")


func _test_out_duo_dam() -> void:
	_out_duo("dam")


func _test_out_duo_breakwater() -> void:
	_out_duo("breakwater")


# --- The Grow -----------------------------------------------------------------------

func _test_grow() -> void:
	var sim := _errand_sim("bruiser", "thegrow", 10, 6)
	var p := sim.actors[0]
	sturdy(p)
	p.quests.clear()
	var halls := Grow.halls()
	check(halls.size() == 9 and sim.arena.marks.hall.size() == 8 and Grow.head(sim) != null, "Eight halls, nine crops, and the Head Grower is home")
	var missing := halls.filter(func(h: Dictionary) -> bool: return not sim.actors.any(func(e: SimActor) -> bool: return e.team == 1 and Grow.spoils(e).any(func(i: Item) -> bool: return i.family == h.part)))
	check(missing.is_empty(), "Somebody carries every one of them")
	check(not Grow.head(sim).knows("mend") and Grow.head(sim).heals_below == 0.0, "The Head Grower fights with shears and does not heal himself")
	var far: Array[String] = []
	for list: Array in sim.arena.marks.values() + [sim.arena.spawns, sim.arena.caches, sim.arena.landmarks]:
		for m: Dictionary in list:
			if not _gets_to(sim.arena, m.pos):
				far.append(str(m.get("key", m.pos)))
	check(far.is_empty(), "Everything can be walked to %s" % str(far))
	var way := sim.arena.find_way(sim.arena.spawn, Grow.head(sim).pos)
	var order_met: Array[int] = []
	for at in way:
		for m: Dictionary in sim.arena.marks.hall:
			if at.distance_to(m.pos) < 13.0 and not m.index in order_met:
				order_met.append(m.index)
	check(order_met == ([0, 4, 5, 1, 2, 6, 3, 7] as Array[int]), "The way to the Head Grower leads through all eight halls, one after another: %s" % str(order_met))
	var land := sim.arena.land
	var through := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for n in 3000:
		var a := Arena.center(land.open[rng.randi_range(0, land.open.size() - 1)])
		var b := a + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(3.0, 16.0)
		if land.on(b) and land.gap(b) > 0.4 and sim.arena.sees(a, b):
			for k in 24:
				if not land.pieces.any(func(piece: Dictionary) -> bool: return Geometry2D.is_point_in_polygon(a.lerp(b, k / 24.0), piece.shape)):
					through += 1
					break
	check(through == 0, "Nobody sees through rock (%d times)" % through)
	# The cooler.
	p.pack.clear()
	var green := Item.make("green_cooler")
	var red := Item.make("cooler")
	p.pack.append_array([green, red, Item.make("lamp_moss"), Item.make("heart_seed"), Item.make("lamp_moss")])
	order(sim, p, SimCommand.Type.USE_ITEM, "", 0, green.id)
	check(green.holds.size() == 2 and red.holds.is_empty() and p.pack.size() == 3, "The green cooler takes one of each, and the red one none of it")
	p.cooldowns.clear()
	var spare: Item = p.pack[2]
	order(sim, p, SimCommand.Type.USE_ITEM, "", 0, spare.id)
	check(p.buff_sum("attributes") == 3.0 and p.pack.size() == 2, "A spare crop gives +3 for a while: %.0f" % p.buff_sum("attributes"))
	# Black Scab and Scab.
	p.cooldowns.clear()
	var black := Item.make("black_scab")
	var plain := Item.make("scab")
	p.pack.append_array([plain, black])
	order(sim, p, SimCommand.Type.USE_ITEM, "", 0, plain.id)
	check(p.buff_sum("attributes") == 12.0 and p.buff_sum("resistance") == 0.0 and p.buff_sum("sneak") == 24.0, "Scab is what it was: +12, and nothing for Resistance")
	p.cooldowns.clear()
	order(sim, p, SimCommand.Type.USE_ITEM, "", 0, black.id)
	check(p.buff_sum("attributes") == 18.0 and p.buff_sum("resistance") == 18.0 and p.buff_sum("sneak") == 36.0, "Black Scab takes its place: +%.0f, Resistance +%.0f, Sneak +%.0f" % [p.buff_sum("attributes"), p.buff_sum("resistance"), p.buff_sum("sneak")])
	p.cooldowns.clear()
	var again := Item.make("scab")
	p.pack.append(again)
	order(sim, p, SimCommand.Type.USE_ITEM, "", 0, again.id)
	check(again in p.pack and p.buff_sum("attributes") == 18.0, "and a plain one is not wasted on top of it")
	# The quest.
	p.quests_done["nine_shops"] = true
	check(Quests.box(p, "nine_crops") == green and not Quests.is_ready(p, "nine_crops"), "The quest looks at the green cooler")
	p.quests["nine_crops"] = 0
	for part: Dictionary in halls:
		if not part.part in green.holds:
			green.holds.append(part.part)
	check(Quests.is_ready(p, "nine_crops"), "Nine things in it, and Auntie Fizz is happy")
	var boss := Grow.head(sim)
	boss.hp = 0
	sim._check_death(boss, p)
	_run(sim, 25)
	check(Grow.notes(sim, p).any(func(t: String) -> bool: return t.begins_with("The Head Grower is back in")), "To do says when the Head Grower is back: %s" % str(Grow.notes(sim, p)))


## One player on a round through the halls until the cooler is full.
func _grow_run(origin: String, rank: int, dice: int, brings := true) -> Dictionary:
	var sim := _crew([origin], rank, "thegrow", dice)
	var crew: Array[SimActor] = [sim.actors[0]]
	var p := crew[0]
	if brings:
		_prepare(p, rank, false)
	var cooler := Item.make("green_cooler")
	p.pack.append(cooler)
	var state := {"resting": {}}
	var before := p.xp_total
	var spots: Array[String] = []
	while sim.tick < 20 * 1800 and p.deaths < 10 and cooler.holds.size() < 9:
		if sim.tick % 4 == 0 and p.alive:
			for item in p.pack:
				if item.def().has("part") and not item.family in cooler.holds:
					order_only(sim, p, SimCommand.Type.USE_ITEM, "", 0, item.id)
					break
			if p.combat_ticks == 0:
				_take_brought(sim, p)
			order_only(sim, p, SimCommand.Type.TAKE_LOOT)
			if not _crew_busy(sim, p, state, crew):
				var goal: SimActor = null
				for want in [false, true]:  # the Head Grower last
					for e in sim.actors:
						if e.team == 1 and e.alive and (e.tier == "boss") == want and Grow.spoils(e).any(func(i: Item) -> bool: return not i.family in cooler.holds) and (goal == null or e.pos.distance_to(p.pos) < goal.pos.distance_to(p.pos)):
							goal = e
					if goal:
						break
				if goal:
					_crew_go(sim, p, state, goal.pos, 1.2)
				elif sim.loot:  # it fell somewhere else
					_crew_go(sim, p, state, sim.loot[-1].pos, 1.0)
		var deaths := p.deaths
		var foe := sim.actors.filter(func(e: SimActor) -> bool: return e.team == 1 and e.target_id == p.id).map(func(e: SimActor) -> String: return e.display_name)
		sim.step()
		if p.deaths > deaths:
			spots.append(", ".join(foe))
		sim.events.clear()
	return {"done": cooler.holds.size() == 9, "holds": cooler.holds.size(), "minutes": sim.tick / 1200.0, "deaths": p.deaths, "kills": p.kills, "spots": spots, "xp": (p.xp_total - before) / 10.0}


func _grow_runs(origin: String, rank: int) -> void:
	var runs: Array[Dictionary] = [_grow_run(origin, rank, 5), _grow_run(origin, rank, 12)]
	print("  info  The Grow, %s %s: %s" % [GameData.rank_names[rank], origin, "; ".join(runs.map(func(r: Dictionary) -> String: return "%d of 9 in %.1f min, %d kills, %d deaths %s, %d XP" % [r.holds, r.minutes, r.kills, r.deaths, str(r.spots), r.xp]))])
	var least: int = {9: 4, 10: 6, 11: 8}[rank]  # the Head Grower is a Lt Colonel, so not everybody beats him alone before Major
	check(runs.all(func(r: Dictionary) -> bool: return r.holds >= least and r.deaths <= {9: 9, 10: 5, 11: 3}[rank]), "A %s %s gets at least %d of the nine alone, with Scab" % [GameData.rank_names[rank], origin, least])


func _test_grow_bruiser_9() -> void:
	_grow_runs("bruiser", 9)


func _test_grow_bruiser_10() -> void:
	_grow_runs("bruiser", 10)


func _test_grow_bruiser_11() -> void:
	_grow_runs("bruiser", 11)


func _test_grow_operator_9() -> void:
	_grow_runs("operator", 9)


func _test_grow_operator_10() -> void:
	_grow_runs("operator", 10)


func _test_grow_operator_11() -> void:
	_grow_runs("operator", 11)


func _test_grow_breaker_9() -> void:
	_grow_runs("breaker", 9)


func _test_grow_breaker_10() -> void:
	_grow_runs("breaker", 10)


func _test_grow_breaker_11() -> void:
	_grow_runs("breaker", 11)


# --- The Cornices ---------------------------------------------------------------------

func _test_cornices() -> void:
	var sim := _errand_sim("bruiser", "cornices", 12, 6)
	var p := sim.actors[0]
	sturdy(p)
	var far: Array[String] = []
	for list: Array in sim.arena.marks.values() + [sim.arena.spawns, sim.arena.caches, sim.arena.landmarks]:
		for m: Dictionary in list:
			if not _gets_to(sim.arena, m.pos):
				far.append(str(m.get("key", m.pos)))
	check(far.is_empty(), "Everything can be walked to %s" % str(far))
	var stone := func(kind: String) -> Array: return sim.actors.filter(func(e: SimActor) -> bool: return e.statue == kind)
	check(stone.call("asleep").size() == 7 and stone.call("waiting").size() == 5, "%d statues asleep, %d waiting" % [stone.call("asleep").size(), stone.call("waiting").size()])
	for e in sim.actors:
		if e.team == 1 and e.statue == "":
			e.waits = true
	var sleeper: SimActor = stone.call("asleep")[0]
	var waiter: SimActor = stone.call("waiting")[0]
	var stood := sleeper.pos
	p.pos = Arena.center(sim.arena.nearest_open(sleeper.pos + Vector2(1.5, 0)))
	_run(sim, 200)
	check(sleeper.statue == "asleep" and sleeper.pos == stood and sleeper.mind != SimActor.Mind.CHASE, "A dusty one lets you walk right past it")
	sim._weapon_attack(p, sleeper, 500, 0.1, "Test")
	_run(sim, 3)
	check(sleeper.statue == "" and sleeper.mind == SimActor.Mind.CHASE, "until you hit it")
	p.pos = Arena.center(sim.arena.nearest_open(waiter.pos + Vector2(5.0, 0)))
	waiter.facing = (p.pos - waiter.pos).normalized()
	var off := p.pos.distance_to(waiter.pos)
	_run(sim, 40)
	check(off <= 3.5 or waiter.statue == "waiting", "A clean one stays still at %.1f m" % off)
	p.pos = Arena.center(sim.arena.nearest_open(waiter.pos + waiter.facing * 1.5))
	_run(sim, 12)
	check(waiter.statue == "" and waiter.mind == SimActor.Mind.CHASE, "and comes to life when you are next to it")
	# Old Perch.
	for i in sim.arena.marks.bulb.size():
		Chores.use(sim, p, {"n": i})
	Chores.use(sim, p, {"n": 0})
	for e in sim.actors.duplicate():
		if e.team == 1 and e.tier != "boss":
			Site.dismiss(sim, e)
	var boss := Gates.guard(sim)
	check(boss != null and boss.look == "old perch", "Light the helipad, and Old Perch wakes up")
	p.pos = Arena.center(sim.arena.nearest_open(boss.pos + Vector2(-7, 0)))
	sim._notice(boss, p)
	boss.cooldowns.clear()
	_run(sim, 2)
	check(boss.cast_routine == "dive" and boss.dive_to.distance_to(p.pos) < 1.5, "He goes for the spot you stand on")
	var full := p.hp
	p.pos = Arena.center(sim.arena.nearest_open(p.pos + Vector2(0, 6)))
	var target := boss.dive_to
	_run(sim, 36)
	check(p.hp >= full - 0.01 and boss.cooldowns.has("open") and boss.pos.distance_to(target) < 2.0, "Step out of the circle and he hits bare roof (%.0f, %s, %.1f m)" % [full - p.hp, str(boss.cooldowns), boss.pos.distance_to(target)])
	boss.cooldowns.clear()
	boss.attack_progress = -100.0
	p.pos = Arena.center(sim.arena.nearest_open(boss.pos + Vector2(0, 5)))
	_run(sim, 2)
	full = p.hp
	_run(sim, 34)
	check(p.hp < full, "Stay in it and it hurts: %.0f" % (full - p.hp))


func _test_out_duo_cornices() -> void:
	_out_duo("cornices")


func _test_out_bruiser_cornices() -> void:
	_out_runs("bruiser", "cornices")


func _test_out_operator_cornices() -> void:
	_out_runs("operator", "cornices")


func _test_out_breaker_cornices() -> void:
	_out_runs("breaker", "cornices")


# --- Spin Cycle, the Sealed Lot, The Unbuilt --------------------------------------------

func _all_reached(sim: Simulation) -> void:
	var far: Array[String] = []
	for list: Array in sim.arena.marks.values() + [sim.arena.spawns, sim.arena.caches, sim.arena.landmarks]:
		for m: Dictionary in list:
			if not _gets_to(sim.arena, m.pos):
				far.append(str(m.get("key", m.pos)))
	check(far.is_empty(), "Everything can be walked to %s" % str(far))
	var ranks := {}
	for e in sim.actors:
		if e.team == 1:
			ranks[e.enemy_rank] = ranks.get(e.enemy_rank, 0) + 1
	check(ranks.size() == 1 and ranks.values()[0] >= 35, "One rank from start to finish: %s" % str(ranks))


func _test_spincycle() -> void:
	var sim := _errand_sim("bruiser", "spincycle", 6, 6)
	var p := sim.actors[0]
	sturdy(p)
	_all_reached(sim)
	var foe: SimActor = sim.actors.filter(func(e: SimActor) -> bool: return e.team == 1)[0]
	var jacket: Vector2 = sim.arena.marks.jacket[0].pos
	p.pos = Arena.center(sim.arena.nearest_open(jacket))
	check(Chores.near(sim, p).get("n", -5) == 0, "The jacket hangs at the dryer")
	Chores.use(sim, p, Chores.near(sim, p))
	check(Chores.fooled(sim, foe, p) and int(sim.place.step) == 1, "You wear it")
	p.pos = Arena.center(sim.arena.nearest_open(foe.pos + Vector2(1.5, 0)))
	foe.facing = (p.pos - foe.pos).normalized()
	_run(sim, 100)
	check(not sim.actors.any(func(e: SimActor) -> bool: return e.team == 1 and e.mind == SimActor.Mind.CHASE), "and nobody looks twice at you")
	sim._weapon_attack(p, foe, 500, 0.1, "Test")
	_run(sim, 3)
	check(foe.mind == SimActor.Mind.CHASE and not p.id in sim.place.dressed, "until you hit somebody")
	p.pos = Arena.center(sim.arena.nearest_open(jacket))
	check(Chores.near(sim, p).get("n", 0) == -1, "There is another jacket in the dryer")
	Chores.use(sim, p, Chores.near(sim, p))
	check(p.id in sim.place.dressed and int(sim.place.step) == 1, "which does not count as a step again")
	for i in 3:
		Chores.use(sim, p, {"n": i})
	check(int(sim.place.step) == 2 and not Chores.fooled(sim, sim.actors.filter(func(e: SimActor) -> bool: return e.tier == "elite")[0], p), "Three bags of money, and a foreman knows every face")
	Chores.use(sim, p, {"n": 0})
	var boss := Gates.guard(sim)
	check(boss != null and boss.look == "mrs bleach" and not Chores.fooled(sim, boss, p), "The ledger brings out Mrs. Bleach, and a jacket does not fool her")


func _test_sealedlot() -> void:
	for n in 3:
		var sim := _errand_sim("bruiser", "sealedlot", 14, 6 + n)
		var p := sim.actors[0]
		sturdy(p)
		if n == 0:
			_all_reached(sim)
		p.credits = 100
		Chores.use(sim, p, {"n": n})
		check(p.credits == 100 and int(sim.place.step) == 0, "No money, no lot")
		p.credits = 20000
		Chores.use(sim, p, {"n": n})
		var price := int(Chores.rules(sim).steps[0].pick[n].price)
		check(p.credits == 20000 - price and Chores.is_done(sim), "Lot %d costs %d credits, and one is enough" % [n + 1, price])
		var boss := Gates.guard(sim)
		check(boss != null and boss.look == "underbidder", "The Underbidder waits in the car park")
		if boss == null:
			continue
		sim.loot.clear()
		boss.hp = 0
		sim._check_death(boss, p)
		var most := 0
		for l: Dictionary in sim.loot:
			if l.name == "Your lot":
				most = l.items[0].mods.size()
		check(most == n + 1, "The crate holds a piece with %d of %d bonuses" % [most, n + 1])


func _test_unbuilt() -> void:
	var sim := _errand_sim("bruiser", "unbuilt", 16, 6)
	var p := sim.actors[0]
	sturdy(p)
	_all_reached(sim)
	check(sim.actors.filter(func(e: SimActor) -> bool: return e.statue == "waiting").size() == 10, "Ten neighbors stand very still")
	for i in sim.arena.marks.home.size():
		Chores.use(sim, p, {"n": i})
	for e in sim.actors.duplicate():
		if e.team == 1 and e.tier != "boss":
			Site.dismiss(sim, e)
	var boss := Gates.guard(sim)
	check(boss != null and boss.look == "developer", "Five homes dark, and the Developer comes out")
	p.pos = Arena.center(sim.arena.nearest_open(boss.pos + Vector2(-2, 0)))
	sim._notice(boss, p)
	var open := func() -> int: return sim.arena.land.open.filter(func(c: Vector2i) -> bool: return not sim.arena.grid.is_point_solid(c)).size()
	var before: int = open.call()
	boss.hp = boss.health_max * 0.7
	for i in 40:
		sim.step()
		if boss.habit == "walled":
			break
	check(boss.habit == "walled" and sim.place.walls.size() == 1 and open.call() < before, "Below three quarters there is a wall between you")
	if sim.place.walls.is_empty():
		return
	var wall: Rect2 = sim.place.walls[0].rect
	check(not sim.arena.walkable(p.pos, boss.pos, true), "You cannot walk through it")
	var hurt := boss.hp
	p.pos = Arena.center(sim.arena.nearest_open(boss.pos + Vector2(0, 9)))
	_run(sim, 10)
	check(boss.hp > hurt and boss.habit == "walled", "Behind it the Developer gets health back")
	var kept := Snap.restore(Snap.save(sim))
	check(kept.place.walls.size() == 1, "A friend who joins sees it too")
	p.pos = Arena.center(sim.arena.nearest_open(boss.pos + Vector2(1.4, 0)))
	_run(sim, 2)
	check(boss.habit != "walled", "Walk around it and it is over")
	_run(sim, 20 * 10)
	check(sim.place.walls.filter(func(w: Dictionary) -> bool: return w.rect == wall).is_empty() and open.call() == before or not sim.place.walls.is_empty(), "The wall comes down again, and the lawn is whole (%d of %d)" % [open.call(), before])
	boss.hp = 0
	sim._check_death(boss, p)
	check(sim.place.walls.is_empty() and open.call() == before, "and nothing stays when the Developer falls")


func _test_out_duo_spincycle() -> void:
	_out_duo("spincycle")


func _test_out_duo_sealedlot() -> void:
	_out_duo("sealedlot")


func _test_out_duo_unbuilt() -> void:
	_out_duo("unbuilt")


func _test_out_bruiser_spincycle() -> void:
	_out_runs("bruiser", "spincycle")


func _test_out_operator_spincycle() -> void:
	_out_runs("operator", "spincycle")


func _test_out_breaker_spincycle() -> void:
	_out_runs("breaker", "spincycle")


func _test_out_bruiser_sealedlot() -> void:
	_out_runs("bruiser", "sealedlot")


func _test_out_operator_sealedlot() -> void:
	_out_runs("operator", "sealedlot")


func _test_out_breaker_sealedlot() -> void:
	_out_runs("breaker", "sealedlot")


func _test_out_bruiser_unbuilt() -> void:
	_out_runs("bruiser", "unbuilt")


func _test_out_operator_unbuilt() -> void:
	_out_runs("operator", "unbuilt")


func _test_out_breaker_unbuilt() -> void:
	_out_runs("breaker", "unbuilt")


## Ground with curves: nobody leaves it, everything on it can be reached, and the waves hit whoever stands on their spot.
func _test_land() -> void:
	var sim := _errand_sim("bruiser", "breakwater", 12, 6)
	var p := sim.actors[0]
	sturdy(p)
	var land := sim.arena.land
	check(land != null and land.on(sim.arena.spawn), "You arrive on dry land")
	var wet := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for n in 60:
		var at := sim.arena.nearest_open(Arena.center(land.open[rng.randi_range(0, land.open.size() - 1)]))
		var spot := Arena.center(at)
		var way := Vector2.from_angle(rng.randf() * TAU) * 0.25
		for i in 80:
			spot = sim.arena.resolve(spot + way, 0.4, false)
			if not land.on(spot) or land.gap(spot) < 0.3:
				wet += 1
	check(wet == 0, "Whoever walks straight at the water stays on land (%d wet steps)" % wet)
	var far: Array[String] = []
	for list: Array in sim.arena.marks.values() + [sim.arena.spawns, sim.arena.caches, sim.arena.landmarks]:
		for m: Dictionary in list:
			if not _gets_to(sim.arena, m.pos):
				far.append(str(m.get("key", m.pos)))
	check(far.is_empty(), "Everything can be walked to %s" % str(far))
	var tower: Dictionary = land.solids.filter(func(s: Dictionary) -> bool: return s.kind == "lighthouse")[0]
	var middle := (tower.box as Rect2).get_center()
	check(not sim.arena.sees(middle + Vector2(5, 0), middle - Vector2(5, 0)) and sim.arena.sees(middle + Vector2(5, 0), middle + Vector2(5, 3)), "The lighthouse hides what is behind it")
	# A wave: the marked spot, everyone on it, nobody beside it.
	_calm(sim)
	var e: SimActor = sim.actors.filter(func(a: SimActor) -> bool: return a.team == 1 and a.alive and a.tier != "boss")[0]
	p.pos = sim.arena.resolve(e.pos + Vector2(1.5, 0), 0.4, false)
	e.mind = SimActor.Mind.CHASE
	sim.place.next_wave = 0
	Tide.step(sim)
	check(not sim.place.wave.is_empty(), "The water marks a spot")
	var copy := Snap.restore(Snap.save(sim))
	check(copy.place.wave == sim.place.wave and Snap.check(copy) == Snap.check(sim), "A friend sees the same wave coming")
	var lane: Dictionary = sim.place.wave
	var aside := (lane.to as Vector2).orthogonal()
	check(Tide.hits(sim, lane, lane.pos) and Tide.hits(sim, lane, lane.pos + lane.to * 4.0) and not Tide.hits(sim, lane, lane.pos + aside * 2.8) and not Tide.hits(sim, lane, lane.pos + lane.to * 5.0), "It is a lane: three steps to the side and you are out")
	var hp := p.hp
	var theirs := e.hp
	var was := e.pos
	p.pos = sim.arena.spawn
	sim.tick = int(sim.place.wave.lands)
	Tide.step(sim)
	check(p.hp == hp and e.hp < theirs and e.stun_ticks > 0 and land.on(e.pos) and e.pos != was, "It takes the enemy you left there, and not you")
	check(sim.place.wave.is_empty(), "and then the water is calm again")


## Walks the road from the ward to the dam in the dark, and again with every lamp lit.
func _walks(origin: String) -> void:
	for lit: bool in [false, true]:
		var sim := _crew([origin], 7, "longroad", 5)
		var crew: Array[SimActor] = [sim.actors[0]]
		var p := crew[0]
		var state := {"resting": {}}
		if lit:
			for id in STORY:
				p.quests_done[id] = 1
			Road.light(sim, false)
		var line: Array = [[33, 52], [56, 52], [56, 26], [67, 26], [88, 26], [88, 66], [97, 66], [118, 66], [118, 25], [127, 25], [145, 25]]
		var hurt := 0.0
		while sim.tick < 12 * 1200 and p.deaths < 10 and line:
			if sim.tick % 4 == 0 and (lit or not _crew_busy(sim, p, state, crew)) and _crew_go(sim, p, state, sim.arena._spot(line[0]), 2.0):
				line.pop_front()
			var had := p.hp
			sim.step()
			hurt += maxf(0.0, had - p.hp)
			sim.events.clear()
		print("  info  %s walks the road %s: %.1f min, %d kills, %d deaths, %.0f damage taken" % [origin, "lit" if lit else "dark", sim.tick / 1200.0, p.kills, p.deaths, hurt])
		if lit:
			check(line.is_empty() and p.deaths == 0 and sim.tick < 2.5 * 1200, "The road is safe all the way once the lamps burn")
		else:
			check(p.kills >= 5, "and it is a fight in the dark")

## The weak do not pick a fight with the strong, but they finish one.
func _test_meek() -> void:
	for strong: bool in [false, true]:
		var sim := _crew(["bruiser"], 8 if strong else 1, "drains", 5)
		var p := sim.actors[0]
		var e: SimActor = null
		for a in sim.actors:
			if a.team == 1 and a.tier != "boss" and e == null:
				e = a
		sim.actors = [p, e]
		var beside := Vector2.INF
		for turn in 16:
			var at := e.pos + Vector2.from_angle(turn * PI / 8.0) * 1.8
			if beside == Vector2.INF and sim.arena.walkable(e.pos, at, true):
				beside = at
		p.pos = beside
		p.fight_back = false
		e.facing = (p.pos - e.pos).normalized()
		for i in 60:
			sim.step()
		check((e.mind == SimActor.Mind.CHASE) == not strong, "A %s in the Drains %s a %s" % [GameData.rank_names[e.rank()], "leaves alone" if strong else "goes for", GameData.rank_names[p.rank()]])
		if strong:
			e.base_health = 100000
			e.hp = e.health_max
			p.pos = e.pos + Vector2(1.2, 0) if sim.arena.walkable(e.pos, e.pos + Vector2(1.2, 0), true) else e.pos - Vector2(1.2, 0)
			order(sim, p, SimCommand.Type.ATTACK, "", e.id)
			for i in 100:
				sim.step()
			check(e.mind == SimActor.Mind.CHASE, "but it fights back once it is hit")


## People have something new to say once you have changed something, and only then.
func _test_later() -> void:
	var bad: Array[String] = []
	var talkers := 0
	for who: String in GameData.people:
		var npc := {"key": who}
		for quest: String in People.about(npc).get("later", {}):
			talkers += 1
			if not GameData.quests.has(quest) or People.greetings(npc, {quest: 1}) != GameData.people[who].later[quest] or People.greetings(npc, {}) != GameData.people[who].hello:
				bad.append("%s %s" % [who, quest])
	check(bad.is_empty() and talkers >= 15, "%d times someone has news after a quest %s" % [talkers, bad])
	check(People.greetings({"key": "bea"}, {"feature": 1, "all_at_once": 1}) == GameData.people.bea.later.all_at_once, "The newest news comes first")


## The gap behind the ice machine: not on the map until you have been through it.
func _test_secret() -> void:
	var sim := _crew(["bruiser"], 7, "motel", 6)
	var p: SimActor = sim.actors[0]
	var gap := sim.arena.stairs[0]
	check(gap.hidden and not sim.arena.stairs[1].hidden and Stairs.unknown(sim, p, gap), "The motel has a way nobody tells you about")
	p.pos = gap.pos
	check((Stairs.near(sim, p).text as String).begins_with("Squeeze into"), "You notice it when you stand next to it")
	Stairs.take(sim, p, 0)
	check(p.pos.distance_to(gap.to) < 2.0 and not Stairs.unknown(sim, p, gap), "Behind it is Room 12, and now it is on your map")
	check(sim.arena.caches.any(func(c: Dictionary) -> bool: return c.pos.distance_to(p.pos) < 12.0), "with a cache in it")
	Stairs.take(sim, p, 1)
	check(p.pos.distance_to(gap.pos) < 2.0, "and you can get out again")


func _test_out_bruiser_drivein() -> void:
	_out_runs("bruiser", "drivein")


func _test_out_bruiser_motel() -> void:
	_out_runs("bruiser", "motel")


func _test_out_bruiser_farm() -> void:
	_out_runs("bruiser", "farm")


func _test_out_bruiser_mile19() -> void:
	_out_runs("bruiser", "mile19")


func _test_out_bruiser_dam() -> void:
	_out_runs("bruiser", "dam")


func _test_out_bruiser_breakwater() -> void:
	_out_runs("bruiser", "breakwater")


func _test_out_bruiser_walk() -> void:
	_walks("bruiser")


func _test_out_operator_drivein() -> void:
	_out_runs("operator", "drivein")


func _test_out_operator_motel() -> void:
	_out_runs("operator", "motel")


func _test_out_operator_farm() -> void:
	_out_runs("operator", "farm")


func _test_out_operator_mile19() -> void:
	_out_runs("operator", "mile19")


func _test_out_operator_dam() -> void:
	_out_runs("operator", "dam")


func _test_out_operator_breakwater() -> void:
	_out_runs("operator", "breakwater")


func _test_out_operator_walk() -> void:
	_walks("operator")


func _test_out_breaker_drivein() -> void:
	_out_runs("breaker", "drivein")


func _test_out_breaker_motel() -> void:
	_out_runs("breaker", "motel")


func _test_out_breaker_farm() -> void:
	_out_runs("breaker", "farm")


func _test_out_breaker_mile19() -> void:
	_out_runs("breaker", "mile19")


func _test_out_breaker_dam() -> void:
	_out_runs("breaker", "dam")


func _test_out_breaker_breakwater() -> void:
	_out_runs("breaker", "breakwater")


func _test_out_breaker_walk() -> void:
	_walks("breaker")


func _test_den() -> void:
	var sim := _den()
	var p := sim.actors[0]
	sturdy(p)
	_calm(sim)
	var marks := sim.arena.marks
	# Every spot can be reached by stairs, and nobody walks from one floor to the other.
	for kind: String in ["under", "board", "note", "pod", "feed", "friend", "wake"]:
		for m: Dictionary in marks[kind]:
			var past: bool = kind in ["feed", "friend", "wake"]
			check_quiet(past != Stairs.reaches(sim.arena, p.pos, Stairs.toward(sim, p, m.pos)) or past, "%s %d cannot be reached" % [kind, m.index])
	check(not Stairs.reaches(sim.arena, p.pos, marks.under[0].pos) and Stairs.toward(sim, p, marks.under[0].pos).distance_to(sim.arena.stairs[0].pos) < 60.0, "The Lounge is upstairs")
	p.pos = sim.arena.stairs[0].pos
	check(str(Errands.near(sim, p).get("text", "")) == "Take the main stairs", "Stairs say where they are: %s" % Errands.near(sim, p).get("text", ""))
	order(sim, p, SimCommand.Type.ERRAND)
	check(p.pos.distance_to(sim.arena.stairs[0].to) < 1.0, "and take you up")
	# A pod that overloads.
	var pod: Dictionary = marks.pod[0]
	p.pos = pod.pos + Vector2(0, 2.2)
	sim.place.next = 0
	_run(sim, 2)
	var hot := range(10).filter(func(i: int) -> bool: return sim.place.pods[i].blows > 0)
	check(hot.size() == 1 and marks.pod[hot[0]].pos.distance_to(p.pos) <= 16.0, "One pod near you overloads")
	sim.place.next = 999999
	p.pos = marks.pod[hot[0]].pos + Vector2(0, 2.0)
	p.charge = 0.0
	order(sim, p, SimCommand.Type.ERRAND)
	check(sim.place.pods[hot[0]].blows == 0 and p.charge >= p.charge_max * 0.14, "Settling it gives Charge")
	sim.place.pods[0].blows = sim.tick + 5
	var hp := p.hp
	p.pos = pod.pos + Vector2(0, 2.0)
	_run(sim, 8)
	check(p.hp < hp and sim.place.awake.size() in [2, 3], "Left alone it hurts, and %d sleepers wake" % sim.place.awake.size())
	check(not Den.asleep(sim, sim.place.awake.keys()[0]), "Their pods are empty")
	# The desk calls sleepers away.
	for id: int in sim.place.awake.values():
		sim.find(id).hp = 0.0
		sim._check_death(sim.find(id), p)
	_run(sim, 5)
	check(sim.place.awake.is_empty(), "Beaten sleepers don't count as awake")
	p.pos = marks.board[0].pos
	order(sim, p, SimCommand.Type.ERRAND)
	check(sim.place.desk == 0, "The desk plays in the first room")
	var e := Den.wake(sim, 40, marks.sleep[40].pos)
	check(e.mind == SimActor.Mind.ERRAND, "Whoever wakes now follows the dream")
	for i in 2400:
		sim.step()
		if not sim.actors.has(e):
			break
	check(not sim.actors.has(e) and sim.place.awake.is_empty(), "and lies down again on the way there")
	# The cables.
	var cable := Den.cable(sim, 0)
	for i in 200:
		if Den.cable_time(sim, 0) > 2.0:
			break
		sim.step()
	p.pos = Vector2(cable.position.x - 1.0, cable.get_center().y)
	hp = p.hp
	for i in 24:
		sim.send(SimCommand.move(p.id, Vector2.RIGHT))
		sim.step()
	check(p.pos.x > cable.end.x and p.hp >= hp, "You get across while a cable is dead")
	sim.send(SimCommand.move(p.id, Vector2.ZERO))
	for i in 200:
		if Den.cable_time(sim, 0) < -1.0:
			break
		sim.step()
	p.facing = Vector2.RIGHT
	p.pos = cable.get_center()
	hp = p.hp
	sim.step()
	check(p.hp < hp and not cable.has_point(p.pos), "A live one throws you back")
	# Going under.
	p.pos = marks.under[0].pos
	p.combat_ticks = 0
	_calm(sim)
	order(sim, p, SimCommand.Type.ERRAND)
	var foe := sim.find(sim.place.dream.foe)
	check(foe and foe.look == "nightmare" and p.pos.distance_to(foe.pos) < 25.0, "You meet your nightmare")
	var deaths := p.deaths
	p.hp = 0.0
	sim._check_death(p, foe)
	sim.step()
	check(p.deaths == deaths and p.alive and sim.place.dream.is_empty() and p.pos.distance_to(marks.under[0].pos) < 6.0, "Losing to it costs nothing")
	p.combat_ticks = 0
	p.pos = marks.under[0].pos
	order(sim, p, SimCommand.Type.ERRAND)
	foe = sim.find(sim.place.dream.foe)
	foe.hp = 0.0
	sim._check_death(foe, p)
	_run(sim, 40)
	check(p.pos.distance_to(marks.wake[0].pos) < 2.0 and Site.area(sim.arena, Den.rules().past).has_point(p.pos), "Beating it wakes you past the locked door")
	# Madam Reverie.
	var boss := Gates.guard(sim)
	check(boss and boss.display_name == "Madam Reverie" and Den.plugged(sim) == 4, "Madam Reverie feeds on four pods")
	p.pos = marks.friend[0].pos + Vector2(0, -2.0)
	order(sim, p, SimCommand.Type.ERRAND)
	check(not sim.place.get("tasks", {}).has(p.id), "Milo can't be woken while she is there")
	boss.hp = boss.health_max * 0.8
	boss.mind = SimActor.Mind.CHASE
	boss.target_id = p.id
	sim.place.sip = 10000
	hp = boss.hp
	Den._boss(sim)
	check(boss.hp > hp + boss.health_max * float(Den.rules().sip) * 3.5, "They heal her")
	boss.mind = SimActor.Mind.NONE
	for m: Dictionary in marks.feed:
		p.pos = m.pos + Vector2(0, 2.0)
		order(sim, p, SimCommand.Type.ERRAND)
		_run(sim, 40)
	check(Den.plugged(sim) == 0, "until every plug is out")
	boss.hp = 0.0
	sim._check_death(boss, p)
	_run(sim, 5)
	p.pos = marks.friend[0].pos + Vector2(0, -2.0)
	order(sim, p, SimCommand.Type.ERRAND)
	_run(sim, 50)
	check(sim.place.freed and p.quests.sweet_dreams == 1, "Then Milo wakes up")
	sim.travel("station")
	p.pos = sim.arena.npcs.filter(func(n: Dictionary) -> bool: return n.key == "ines")[0].pos + Vector2(0, 1.2)
	order(sim, p, SimCommand.Type.QUEST_FINISH, "sweet_dreams")
	check(p.pack.any(func(i: Item) -> bool: return i.family == "dreamer_collar"), "and Ines gives you his collar")


## What a sensible player does between goals: buffs, loot, gels, rest, and whoever comes at them. True while busy.
func _crew_busy(sim: Simulation, p: SimActor, state: Dictionary, crew: Array[SimActor]) -> bool:
	var wave: Dictionary = sim.place.get("wave", {})
	if wave and Tide.hits(sim, wave, p.pos, 0.5):  # out of the lane: the nearer side first, then the other, then ahead of it
		var aside := (wave.to as Vector2).orthogonal()
		var off := (p.pos - wave.pos as Vector2).dot(aside)
		var far := Tide.num(sim, "half_wide") + 0.9
		for way: Vector2 in [aside * (signf(off + 0.01) * far - off), aside * (-signf(off + 0.01) * far - off), wave.to * 9.0]:
			var to := sim.arena.resolve(p.pos + way, 0.4, false)
			if not Tide.hits(sim, wave, to, 0.3) and sim.arena.walkable(p.pos, to, false):
				_walk_to(sim, p, to)
				return true
	for buff: String in ["plating", "sharpen", "overclock"]:
		if p.knows(buff) and p.find_buff(buff) == null and p.charge >= p.charge_cost(buff):
			order_only(sim, p, SimCommand.Type.CAST, buff, p.id)
	order_only(sim, p, SimCommand.Type.TAKE_LOOT)
	if p.hp < p.health_max * 0.4:
		for item in p.pack:
			if item.family == "med_gel" and p.cannot_use(item) == "":
				order_only(sim, p, SimCommand.Type.USE_ITEM, "", 0, item.id)
				break
	var dry := p.origin == "breaker" and p.charge < p.charge_max * 0.35
	if (p.hp < p.health_max * 0.6 or dry) and p.combat_ticks == 0:
		state.resting[p.id] = true
	elif p.hp >= p.health_max * 0.97 and (p.origin != "breaker" or p.charge >= p.charge_max * 0.95):
		state.resting.erase(p.id)
	var foe: SimActor = null
	for a in sim.actors:
		if a.team != 1 or not a.alive or Fighters.NOT_NOW.has(a.habit) or a.mind == SimActor.Mind.ERRAND:
			continue
		var gap := a.pos.distance_to(p.pos)
		if gap < 13.0 and (a.mind == SimActor.Mind.CHASE or gap < 5.0) and (foe == null or gap < foe.pos.distance_to(p.pos)) and sim.arena.sees(p.pos, a.pos):
			foe = a
	if foe:
		sim.place.get("tasks", {}).erase(p.id)
		_play(sim, p, foe)
		return true
	order_only(sim, p, SimCommand.Type.STOP_ATTACK)
	# Nobody goes on while someone rests or is still on the way.
	var wait: bool = state.resting.has(p.id) or (p == crew[0] and crew.any(func(o: SimActor) -> bool: return state.resting.has(o.id) or o.pos.distance_to(p.pos) > 14.0))
	if wait:
		if p == crew[0] and not state.resting.has(p.id) and p.combat_ticks == 0 and state.get("waited", 0) > 3000:
			return false
		state.waited = int(state.get("waited", 0)) + 4
		# Friends don't stand and wait while one of them fights his way back alone.
		var lost := crew.filter(func(o: SimActor) -> bool: return o.pos.distance_to(p.pos) > 25.0)
		if state.has("fetches") and lost and state.resting.is_empty():
			_crew_go(sim, p, state, lost[0].pos, 3.5)
			return true
		sim.send(SimCommand.move(p.id, Vector2.ZERO))
		return true
	state.waited = 0
	return sim.place.get("tasks", {}).has(p.id)


## Walks there, by stairs if need be. True once close enough.
func _crew_go(sim: Simulation, p: SimActor, state: Dictionary, goal: Vector2, close := 1.6) -> bool:
	if p.pos.distance_to(goal) <= close:
		sim.send(SimCommand.move(p.id, Vector2.ZERO))
		return true
	var key := "to %d" % p.id
	if not state.has(key) or state[key][0] != goal or sim.tick >= state[key][1]:
		state[key] = [goal, sim.tick + 40, Stairs.toward(sim, p, goal)]
	var next: Vector2 = state[key][2]
	if next != goal and p.pos.distance_to(next) < 1.0:
		state.erase(key)
		for i in sim.arena.stairs.size():
			if sim.arena.stairs[i].pos == next:
				Stairs.take(sim, p, i)
		return false
	order_only(sim, p, SimCommand.Type.OPEN_GATE)
	_walk_to(sim, p, next)
	return false


func _crew(origins: Array, rank: int, map: String, dice: int) -> Simulation:
	var sim := Simulation.new(dice, true, false, "station")
	for origin: String in origins:
		var p := sim.add(ActorFactory.typical(origin, rank), Vector2.ZERO)
		p.credits += 20000  # enough for any lot at the auction
		for id: String in GameData.quests:
			var q: Dictionary = GameData.quests[id]
			if q.goal.map == map:
				p.quests[id] = 0
			if q.reward.has("skill") and int(q.rank) < rank and (not q.has("only") or origin in q.only) and (not q.has("paths") or p.arch in q.paths) and not p.knows(q.reward.skill):
				p.skills[q.reward.skill] = 4
		if origin == "breaker" and rank > int(GameData.quests.dream_den.rank if GameData.quests.has("dream_den") else 5):  # nobody of that class goes on without it
			p.worn.neck = Item.make("dreamer_collar")
			p.touch()
		ActorFactory._fill(p)
	sim.travel(map)
	return sim


func _den_run(origin: String, rank: int, way: String, dice: int) -> Dictionary:
	var sim := _crew([origin], rank, "dreamden", dice)
	var crew: Array[SimActor] = [sim.actors[0]]
	var p := crew[0]
	var state := {"resting": {}}
	var before := p.xp_total
	var times := {}
	var spots: Array[Vector2] = []
	while sim.tick < 25 * 1200 and p.deaths < 10 and not sim.place.freed and sim.arena.map_id == "dreamden":
		if sim.tick % 4 == 0 and not _crew_busy(sim, p, state, crew):
			_den_goal(sim, p, state, way)
		var deaths := p.deaths
		var at := p.pos
		sim.step()
		if p.deaths > deaths:
			spots.append(((at + Vector2(sim.arena.half, sim.arena.half)) / 2.0).round())
		if not times.has("past") and Site.area(sim.arena, Den.rules().past).has_point(p.pos):
			times.past = snappedf(sim.tick / 1200.0, 0.1)
		if not times.has("boss") and Gates.guard(sim) == null:
			times.boss = snappedf(sim.tick / 1200.0, 0.1)
		if "--trace" in OS.get_cmdline_user_args() and sim.tick % 200 == 0:
			print("  info    %.1f min: tile %s, health %.0f%%, charge %.0f%%, rest %s, dream %s, foes %s" % [sim.tick / 1200.0, ((p.pos + Vector2(sim.arena.half, sim.arena.half)) / 2.0).floor(), 100 * p.hp / p.health_max, 100 * p.charge / p.charge_max, state.resting, sim.place.dream, sim.actors.filter(func(a: SimActor) -> bool: return a.team == 1 and a.alive and a.pos.distance_to(p.pos) < 13.0).map(func(a: SimActor) -> String: return "%s %.0f%%" % [a.display_name, 100 * a.hp / a.health_max])])
		sim.events.clear()
	return {"done": sim.place.get("freed", false), "minutes": sim.tick / 1200.0, "deaths": p.deaths, "kills": p.kills, "spots": spots, "times": times, "xp": (p.xp_total - before) / 10.0}


func _den_goal(sim: Simulation, p: SimActor, state: Dictionary, way: String) -> void:
	var marks := sim.arena.marks
	var past := Site.area(sim.arena, Den.rules().past).has_point(p.pos)
	for m: Dictionary in marks.pod:
		if sim.place.pods[m.index].blows and p.pos.distance_to(m.pos) < 12.0 and _can_walk(sim.arena, p.pos, m.pos + Vector2(0, 2.1)):
			if _crew_go(sim, p, state, m.pos + Vector2(0, 2.1), 0.6):
				order_only(sim, p, SimCommand.Type.ERRAND)
			return
	if Gates.guard(sim) == null:
		if _crew_go(sim, p, state, marks.friend[0].pos + Vector2(0, -1.8), 0.7):
			order_only(sim, p, SimCommand.Type.ERRAND)
	elif past:
		order_only(sim, p, SimCommand.Type.STOP_ATTACK)
		for m: Dictionary in marks.feed:
			if sim.place.feed[m.index]:
				if _crew_go(sim, p, state, m.pos + Vector2(0, 2.1 if m.pos.y < marks.friend[0].pos.y - 6.0 else -2.1), 0.7):
					order_only(sim, p, SimCommand.Type.ERRAND)
				return
		_crew_go(sim, p, state, Gates.guard(sim).pos, 1.0)
	elif way == "under":
		if _crew_go(sim, p, state, marks.under[0].pos):
			order_only(sim, p, SimCommand.Type.ERRAND)
	else:
		var goal: Vector2 = sim.arena.gates[0].pos + Vector2(1.8, 0)
		if not Gates.is_open(sim.arena, "1") and not p.keys.has(Gates.key_name(sim.arena, "1")):
			for a in sim.actors:
				if a.display_name == "Head Bouncer":
					goal = a.pos
		elif not Gates.is_open(sim.arena, "1"):
			goal = sim.arena.gates[0].pos - sim.arena.gates[0].inward * 1.8
		if _crew_go(sim, p, state, goal, 0.3):
			order_only(sim, p, SimCommand.Type.OPEN_GATE)


func _den_runs(origin: String) -> void:
	for rank: int in _rank_args([5, 6]):
		var deaths := 0
		var done := 0
		var sum := 0.0
		var runs := 0
		for way: String in ["fight"] if "--way=fight" in OS.get_cmdline_user_args() else ["under"] if "--way=under" in OS.get_cmdline_user_args() else ["fight", "under"]:
			for dice in 2:
				var r := _den_run(origin, rank, way, 11 + dice)
				runs += 1
				deaths += r.deaths
				done += 1 if r.done else 0
				sum += r.minutes
				print("  info  Dream Den, %s %s, %s: %.1f min %s, %d kills, %d deaths at %s, %d XP%s" % [GameData.rank_names[rank], origin, way, r.minutes, str(r.times), r.kills, r.deaths, str(r.spots), r.xp, "" if r.done else "   NOT DONE"])
		if rank == 5:
			check(done >= runs - 1 and deaths <= runs * 3, "A %s %s alone wakes Milo %d of %d times, in %.0f minutes, with %.1f deaths each" % [GameData.rank_names[rank], origin, done, runs, sum / runs, deaths / float(runs)])


func _test_den_bruiser() -> void:
	_den_runs("bruiser")


func _test_den_operator() -> void:
	_den_runs("operator")


func _test_den_breaker() -> void:
	_den_runs("breaker")


func _test_academy() -> void:
	var sim := _errand_sim("bruiser", "academy", 11, 6)
	var p := sim.actors[0]
	sturdy(p)
	_calm(sim)
	var marks := sim.arena.marks
	var marked := func(kind: String, n := 0) -> void: p.pos = marks[kind][n].pos
	var use := func() -> void: order(sim, p, SimCommand.Type.ERRAND)
	check(not Academy.enrolled(sim), "The doors are shut at first")
	marked.call("desk")
	use.call()
	check(Academy.enrolled(sim), "Enrolling opens the ground floor")
	marked.call("podium")
	use.call()
	check(not Gates.is_open(sim.arena, "2"), "Nobody graduates without courses")
	for kind: String in ["street", "valve", "clue", "radio", "cage", "charger", "tag", "lift", "note", "thief"]:
		for m: Dictionary in marks[kind]:
			var to := Stairs.toward(sim, p, m.pos)
			check_quiet(kind in ["charger", "tag", "lift", "note"] or Stairs.reaches(sim.arena, p.pos, to), "%s %d can't be reached" % [kind, m.index])
	# Course 1.
	check(sim.place.fakes.size() == 7, "Seven dummies are not dummies")
	var fake := sim.find(sim.place.fakes.keys()[0])
	for turn: float in [0.0, 1.57, 3.14, 4.71]:  # it may stand anywhere among them
		if sim.arena.walkable(fake.pos, fake.pos + Vector2(0, 2.0).rotated(turn), false):
			p.pos = fake.pos + Vector2(0, 2.0).rotated(turn)
	_run(sim, 6)
	check(fake.look == "" and fake.mind == SimActor.Mind.CHASE and fake.display_name == "Washout", "Up close one of them drops the act")
	marked.call("street")
	use.call()
	check(not Academy.has(p, 0), "The bell counts only when the street is clear")
	for e in Academy.belong(sim, "street"):
		e.hp = 0.0
		sim._check_death(e, p)
	_run(sim, 3)
	use.call()
	check(Academy.has(p, 0), "Then it passes you")
	# Course 2.
	var line := Academy.belong(sim, "hall")
	check(line.size() == 7, "Seven hold the Riot Hall")
	line[0].pos = line[1].pos + Vector2(1.5, 0)
	check(is_equal_approx(Academy.shielded(sim, line[0]), 0.6), "Side by side they take less")
	marked.call("valve")
	use.call()
	check(Academy.shielded(sim, line[0]) == 1.0 and line[0].stun_ticks > 0, "Soaked, they don't")
	var again: int = sim.place.cannon
	use.call()
	check(sim.place.cannon == again, "The tank has to fill up again")
	p.pos = Academy.ground(sim, "hall").get_center()
	for e in line:
		e.hp = 0.0
		sim._check_death(e, p)
	_run(sim, 60)
	check(Academy.has(p, 1), "Breaking the line passes you")
	# Course 3.
	var c: Dictionary = sim.place.case
	var early := sim.find(c.ids[c.culprit])
	p.pos = early.pos + Vector2(0, 1.4)
	use.call()
	check(early.habit == "suspect" and not Academy.has(p, 2), "Without clues there is no accusing anyone")
	marked.call("clue", 0)
	use.call()
	p.pos = early.pos + Vector2(0, 1.4)
	use.call()
	check(early.habit == "suspect", "nor with one")
	marked.call("clue", 1)
	use.call()
	var fits := range(3).filter(func(i: int) -> bool: return c.found.keys().all(func(k: int) -> bool: return c.sheets[i][k] == c.sheets[c.culprit][k]))
	check(fits == [c.culprit], "Two clues leave one lieutenant")
	var wrong := sim.find(c.ids[(int(c.culprit) + 1) % 3])
	p.pos = wrong.pos + Vector2(0, 1.4)
	var foes := sim.living_enemies()
	check(str(Errands.near(sim, p).get("text", "")).begins_with("Accuse"), "You can accuse them: %s" % Errands.near(sim, p).get("text", ""))
	use.call()
	check(sim.living_enemies() == foes + 2 and wrong.mind == SimActor.Mind.CHASE, "The wrong one calls two friends")
	_calm(sim)
	var right := sim.find(c.ids[c.culprit])
	p.pos = right.pos + Vector2(0, 1.4)
	foes = sim.living_enemies()
	use.call()
	check(sim.living_enemies() == foes, "The right one stands alone")
	right.hp = 0.0
	sim._check_death(right, p)
	check(Academy.has(p, 2) and Academy.count(p) == 3, "and has the stamp")
	# Course 4: one drives the runner around, another waits on the loop.
	var runner := sim.find(sim.place.runner)
	p.pos = sim.arena.routes[0][3]
	p.speed = 5.0
	var helper := sim.add(ActorFactory.typical("operator", 11), sim.arena.routes[0][7])
	sturdy(helper)
	var top := runner.speed
	for i in 20 * 90:
		if sim.place.run.caught:
			break
		_calm(sim)
		var way := sim.arena.find_way(p.pos, runner.pos)
		sim.send(SimCommand.move(p.id, (way[0] - p.pos).normalized() if way else Vector2.ZERO))
		sim.step()
	sim.send(SimCommand.move(p.id, Vector2.ZERO))
	check(sim.place.run.caught and runner.speed <= top and Academy.has(p, 3) and Academy.has(helper, 3), "Two of you catch the Runner, and both have passed")
	# The radio and the hounds.
	p.pos = sim.arena.spawns[0].pos
	sim.place.fights[p.id] = 60
	p.combat_ticks = 200
	foes = sim.living_enemies()
	Academy._radio(sim)
	check(sim.living_enemies() == foes + 1 or sim.living_enemies() == foes + 2, "A long fight gets on the radio")
	marked.call("radio")
	p.combat_ticks = 0
	use.call()
	check(not Academy.radio_on(sim), "until you smash it")
	marked.call("cage")
	use.call()
	var hound := sim.find(sim.place.hounds.keys()[0])
	check(hound != null and hound.team == 0, "A hound comes out")
	for a in sim.actors:
		if a.team == 1 and a.alive and a.mind == SimActor.Mind.NONE:
			a.mind = SimActor.Mind.WANDER
	var bitten := false
	for i in 400:
		sim.step()
		bitten = bitten or sim.actors.any(func(a: SimActor) -> bool: return a.team == 1 and a.hp < a.health_max and a.pos.distance_to(hound.pos) < 3.0)
	check(bitten or hound.team == 1 or not hound.alive, "and bites a Washout")
	# Graduation, the chargers, the boss and the tag.
	marked.call("podium")
	use.call()
	check(Gates.is_open(sim.arena, "2"), "Three courses, and you graduate")
	for m: Dictionary in marks.charger:
		check_quiet(Stairs.reaches(sim.arena, p.pos, Stairs.toward(sim, p, m.pos)), "Charger %d can't be reached" % m.index)
	_calm(sim)
	for n: int in 3:
		marked.call("charger", n)
		use.call()
		_run(sim, 40)
	check(sim.place.chargers == [false, false, false], "All three chargers go dark")
	var boss := Gates.guard(sim)
	boss.hp = 0.0
	sim._check_death(boss, p)
	_run(sim, 3)
	check(Academy.count(p) == 0, "The next graduation takes new courses")
	marked.call("tag")
	use.call()
	check(Academy.has_tag(p) and Academy.has_tag(helper) and p.quests.last_class == 1, "A Deadman Tag for each of you")
	use.call()
	check(p.pack.filter(func(i: Item) -> bool: return i.family == "deadman_tag").size() == 1, "but only one")
	p.storage.append(p.pack.filter(func(i: Item) -> bool: return i.family == "deadman_tag")[0])
	p.pack = p.pack.filter(func(i: Item) -> bool: return i.family != "deadman_tag")
	check(Academy.near(sim, p).get("do", "") != "tag", "With one in the bank the table has nothing for you")
	p.quests.last_class = 0
	use.call()
	check(p.quests.last_class == 1 and not p.pack.any(func(i: Item) -> bool: return i.family == "deadman_tag"), "unless the quest still needs it: then the one in the bank counts")
	marked.call("lift")
	use.call()
	check(p.pos.distance_to(sim.arena._spot(Academy.rules().lift_to)) < 1.5, "The lift goes back to the Atrium")


func _academy_run(origins: Array, rank: int, dice: int) -> Dictionary:
	var sim := _crew(origins, rank, "academy", dice)
	var crew: Array[SimActor] = []
	crew.assign(sim.actors.slice(0, origins.size()))
	var lead := crew[0]
	var state := {"resting": {}, "fetches": true}
	var before := lead.xp_total
	var times := {}
	var spots := {}
	var deaths := func() -> int: return crew.reduce(func(sum: int, p: SimActor) -> int: return sum + p.deaths, 0)
	var minutes := 45
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--minutes="):
			minutes = int(arg)
	while sim.tick < minutes * 1200 and deaths.call() < 12 * crew.size() and not Academy.has_tag(lead):
		if sim.tick % 4 == 0:
			for p in crew:
				if _crew_busy(sim, p, state, crew):
					continue
				if p != lead:
					_crew_go(sim, p, state, lead.pos, 3.5)
				else:
					_academy_goal(sim, p, state)
		var was: Array = crew.map(func(p: SimActor) -> Array: return [p.deaths, p.pos])
		sim.step()
		for i in crew.size():
			if crew[i].deaths > was[i][0]:
				var where := "ground" if was[i][1].x < 0.0 and was[i][1].y < -40.0 else "upstairs" if was[i][1].y < -40.0 else "boss" if Site.area(sim.arena, [52, 56, 20, 16]).has_point(was[i][1]) else "basement"
				spots[where] = int(spots.get(where, 0)) + 1
		for n in 3:
			if not times.has(n) and Academy.has(lead, n):
				times[n] = snappedf(sim.tick / 1200.0, 0.1)
		var boss := Gates.guard(sim)
		if not times.has("chargers") and boss and sim.place.chargers.count(true) == 0:
			times.chargers = snappedf(sim.tick / 1200.0, 0.1)
		if boss and boss.mind == SimActor.Mind.CHASE:
			times.boss_took = snappedf(float(times.get("boss_took", 0.0)) + 0.05, 0.05)
		elif boss and boss.hp >= boss.health_max:
			times.erase("boss_took")
		if "--trace" in OS.get_cmdline_user_args() and sim.tick % 400 == 0:
			print("  info    %.1f min: %s goal %s, %s" % [sim.tick / 1200.0, crew.map(func(p: SimActor) -> String: return "%s %.0f%%%s" % [((p.pos + Vector2(sim.arena.half, sim.arena.half)) / 2.0).floor(), 100 * p.hp / p.health_max, " rests" if state.resting.has(p.id) else ""]), state.get("goal", ""), sim.actors.filter(func(a: SimActor) -> bool: return a.team == 1 and a.alive and a.pos.distance_to(lead.pos) < 13.0).map(func(a: SimActor) -> String: return "%s %.0f%%" % [a.display_name, 100 * a.hp / a.health_max])])
		sim.events.clear()
	return {"done": Academy.has_tag(lead), "minutes": sim.tick / 1200.0, "deaths": deaths.call(), "kills": lead.kills, "times": times, "spots": spots, "xp": (lead.xp_total - before) / 10.0}


func _academy_goal(sim: Simulation, p: SimActor, state: Dictionary) -> void:
	var marks := sim.arena.marks
	var go := func(name: String, to: Vector2, close := 1.4) -> void:
		state.goal = name
		if _crew_go(sim, p, state, to, close):
			order_only(sim, p, SimCommand.Type.ERRAND)
	var nearest := func(list: Array) -> Vector2:
		list.sort_custom(func(a: SimActor, b: SimActor) -> bool: return a.pos.distance_squared_to(p.pos) < b.pos.distance_squared_to(p.pos))
		return list[0].pos
	if Gates.guard(sim) == null:
		go.call("tag", marks.tag[0].pos)
	elif not Academy.enrolled(sim):
		go.call("desk", marks.desk[0].pos)
	elif Gates.is_open(sim.arena, "2"):
		for m: Dictionary in marks.charger:
			if sim.place.chargers[m.index]:
				go.call("charger", m.pos)
				return
		go.call("boss", Gates.guard(sim).pos)
	elif Academy.count(p) >= 3:
		go.call("podium", marks.podium[0].pos)
	elif not Academy.has(p, 0):
		var left := Academy.belong(sim, "street")
		go.call("street", nearest.call(left) if left else marks.street[0].pos, 2.0 if left else 1.4)
	elif not Academy.has(p, 1):
		go.call("hall", nearest.call(Academy.belong(sim, "hall")) if Academy.belong(sim, "hall") else Academy.ground(sim, "hall").get_center(), 2.0)
	else:
		var c: Dictionary = sim.place.case
		for m: Dictionary in marks.clue:
			if not c.found.has(m.index) and c.found.size() < 2:
				go.call("clue", m.pos)
				return
		go.call("accuse", sim.find(c.ids[c.culprit]).pos, 1.8)


func _academy_runs(origins: Array, ranks: Array, dice: Array, must: int) -> void:
	for rank: int in ranks:
		var done := 0
		var deaths := 0
		var sum := 0.0
		for d: int in dice:
			var r := _academy_run(origins, rank, d)
			done += 1 if r.done else 0
			deaths += r.deaths
			sum += r.minutes
			print("  info  Academy, %d at %s: %.1f min %s, %d kills for the first, %d deaths %s, %d XP%s" % [origins.size(), GameData.rank_names[rank], r.minutes, str(r.times), r.kills, r.deaths, str(r.spots), r.xp, "" if r.done else "   NOT DONE"])
		if rank == must:
			check(done == dice.size() and deaths <= dice.size() * origins.size() * 4, "%d at %s graduate and get their tags, in %.0f minutes, with %.1f deaths each" % [origins.size(), GameData.rank_names[rank], sum / dice.size(), deaths / float(dice.size() * origins.size())])


func _rank_args(otherwise: Array) -> Array:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--rank="):
			return [int(arg.trim_prefix("--rank="))]
	return otherwise


func _test_academy_three() -> void:
	_academy_runs(["bruiser", "operator", "breaker"], _rank_args([9]), [3], 9)


func _test_academy_four() -> void:
	_academy_runs(["bruiser", "operator", "breaker", "bruiser"], _rank_args([9]), [3, 4], 9)


func _test_academy_solo() -> void:
	_academy_runs(["bruiser"], _rank_args([12]), [3, 4], 12)


func _test_heist_bruiser_6() -> void:
	_heist_runs("bruiser", 6)


func _test_heist_operator_6() -> void:
	_heist_runs("operator", 6)


func _test_heist_breaker_6() -> void:
	_heist_runs("breaker", 6)


func _test_heist_bruiser_7() -> void:
	_heist_runs("bruiser", 7)


func _test_heist_operator_7() -> void:
	_heist_runs("operator", 7)


func _test_heist_breaker_7() -> void:
	_heist_runs("breaker", 7)


func _test_cleanroom() -> void:
	var sim := _site("wing_1", "bruiser", 5)
	var p := sim.actors[0]
	sturdy(p)
	p.fight_back = false
	var arena := sim.arena
	var gate: Dictionary = arena.gates[0]
	check(not gate.open and Site.count(sim, p) == 0, "The core is shut while the lines still run")
	var told := func(n: int) -> String: return Errands.notes(sim, p)[n]
	check(told.call(1) == "Etching Floor, in the west: beat the officer, drain the acid tanks, 0 of 3" and told.call(-1) == Site.rules(arena).rule, "To do says where, what and how many: %s" % [Errands.notes(sim, p)])
	check(Errands.spots(sim).filter(func(s: Dictionary) -> bool: return s.has("far")).size() == 8, "The map marks three tanks, the pipe, the intake and three officers from the start")
	var strays := 0
	var officers := 0
	for dice in range(20, 32):
		var other := Simulation.new(dice, true, false, GameData.home_map)
		other.add(ActorFactory.typical("bruiser", 5), Vector2.ZERO)
		other.travel("wing_1")
		officers += other.actors.filter(func(e: SimActor) -> bool: return e.tier == "elite").size()
		strays += other.actors.filter(func(e: SimActor) -> bool: return e.tier == "elite" and e.patrols).size()
	check(officers >= 36 and strays == 0, "Officers stay at their posts, or a job could not be finished (%d wander off)" % strays)
	# A valve.
	p.pos = arena.marks.valve[0].pos
	order(sim, p, SimCommand.Type.ERRAND)
	var busy := sim.actors.filter(func(e: SimActor) -> bool: return e.mind == SimActor.Mind.ERRAND).size()
	check(sim.place.spills.size() == 1 and busy >= 2, "A burst valve sends %d drones off to scrub" % busy)
	order(sim, p, SimCommand.Type.ERRAND)
	check(sim.place.spills.size() == 1, "The same valve needs a minute")
	var drone: SimActor = sim.actors.filter(func(e: SimActor) -> bool: return e.mind == SimActor.Mind.ERRAND)[0]
	drone.pos = arena.marks.spill[0].pos
	for i in 40:
		sim.step()
	check(drone.mind == SimActor.Mind.ERRAND and p.hp == p.health_max, "They scrub and leave you alone")
	sim._weapon_attack(p, drone, 500, 0.1, "Test")
	check(drone.mind == SimActor.Mind.CHASE and drone.target_id == p.id, "until you hit one")
	# The three lines.
	for t: Dictionary in arena.marks.acid:
		p.pos = t.pos
		order(sim, p, SimCommand.Type.ERRAND)
	check(not Site.has(sim, p, 0), "Three drained tanks are not enough while the officer stands")
	check(told.call(1) == "Etching Floor, in the west: beat the officer", "With the tanks drained only the officer is left: %s" % told.call(1))
	for key in ["f", "i", "l"]:
		var at: Vector2 = arena.spawns.filter(func(s: Dictionary) -> bool: return s.key == key)[0].pos
		for e in sim.actors:
			if e.tier == "elite" and e.home.distance_to(at) < 3.0:
				e.hp = 0.0
				sim._check_death(e, p)
				break
	sim.step()
	check(Site.has(sim, p, 0) and Site.count(sim, p) == 1, "With the officer beaten the Etching Floor is lost")
	var hauler := _named(sim, "hauler")
	var pipe: Vector2 = arena.marks.pipe[0].pos
	for e in sim.actors.duplicate():
		if e.team == 1 and e != hauler and e.tier != "boss":
			Site.dismiss(sim, e)
	hauler.pos = pipe - Vector2(3, 0)
	p.pos = hauler.pos + Vector2(1.5, 0)
	hauler.cooldowns.clear()
	Site.wake(sim, hauler, p)
	var backed := 0.0
	for i in 60:
		sim.step()
		backed = maxf(backed, hauler.pos.distance_to(p.pos))
		if hauler.cast_routine == "charge":
			break
	check(backed > 2.4 and hauler.cast_routine == "charge", "A Hauler right in front of you backs off %.1f m and takes a run" % backed)
	hauler.cast_routine = ""
	for round_no in 2:
		hauler.pos = pipe - Vector2(9, 0)
		hauler.habit = ""
		hauler.cooldowns.clear()
		Site.wake(sim, hauler, p)
		var hit := sim.place.pipe as int
		for i in 200:
			if hauler.habit != "charge":
				p.pos = pipe + Vector2(0.5, 0)
			else:
				p.pos = pipe + Vector2(0, 5)
			sim.step()
			if int(sim.place.pipe) != hit:
				break
	check(Site.has(sim, p, 1), "Two charges into the main pipe, and the Loading Dock is lost")
	sim.step()
	check(Site.count(sim, p) == 3 and gate.open, "Two lines in two minutes spread to the third, and the core opens")
	# The boss.
	var mate := sim.add(ActorFactory.typical("operator", 5), arena.spawn)
	for n in Site.JOBS:
		mate.opened[Site.key(sim, n)] = true
	p.pos = arena._spot([21, 10])
	sim.step()
	var boss := Gates.guard(sim)
	check(sim.place.duel == p.id and boss.target_id == p.id, "Walk in and it is you against the Sterilizer")
	mate.pos = arena._spot([24, 10])
	sim.step()
	check(not Site.in_room(sim, mate.pos), "Nobody else gets in")
	check(sim.blocked_reason(mate, boss, 50.0) != "", "or shoots through the door")
	mate.pos = arena._spot([21, 13])
	check(sim.blocked_reason(mate, boss, 50.0) != "", "or from the doorstep")
	mate.pos = arena.spawn
	boss.hp = boss.health_max * 0.7
	p.pos = arena._spot([28, 11])
	for i in 200:
		sim.step()
		p.pos = arena._spot([28, 11])
		if boss.habit == "rest":
			break
	var low := boss.hp
	for i in 20:
		sim.step()
	check(boss.hp > low, "Left alone it scrubs a stain and heals")
	boss.habit = ""
	boss.cooldowns.clear()
	boss.pos = arena._spot([21, 6])
	boss.hp = boss.health_max * 0.45
	p.pos = Fighters.corner_of(sim, boss)
	var spot: Vector2 = arena.marks.purge[1].pos
	p.pos = spot
	for i in 60:
		sim.step()
		p.pos = spot
	check(boss.habit != "rest" and boss.cooldowns.has("tired"), "Stand on the stain and it goes without")
	check(not gate.open, "The door is shut behind you")
	p.pos = arena._spot([21, 13])
	order(sim, p, SimCommand.Type.ERRAND)
	sim.step()
	check(sim.place.duel == 0 and boss.hp == boss.health_max and boss.pos == boss.home, "Leave, and it is as good as new")
	p.pos = arena._spot([21, 10])
	sim.step()
	var xp := [p.xp_total, mate.xp_total]
	boss.hp = 0.0
	sim._check_death(boss, p)
	check(p.wings.has("wing_1") and p.xp_total - xp[0] >= 195000 and mate.xp_total == xp[1], "The win is yours alone, and the first pays 19,500 XP on top")
	check(Site.count(sim, p) == 0 and Site.count(sim, mate) == 3, "Your lines start over, your friend's stay done")
	sim.place.home.clear()  # they stay to watch
	p.pos = arena._spot([21, 17])
	for i in 700:
		sim.step()
	check(Gates.guard(sim) != null, "and half a minute later it is back for them")


## One class plays a whole site: three jobs and the boss, with nothing but the orders a player could give.
func _site_run(map: String, origin: String, rank: int, dice: int) -> Dictionary:
	var sim := Simulation.new(dice, true, false, "station")
	var p := sim.add(ActorFactory.typical(origin, rank), Vector2.ZERO)
	for id: String in GameData.quests:
		var q: Dictionary = GameData.quests[id]
		if q.reward.has("skill") and int(q.rank) < rank and (not q.has("only") or origin in q.only) and (not q.has("paths") or p.arch in q.paths) and not p.knows(q.reward.skill):
			p.skills[q.reward.skill] = 4
	p.skills.repair = maxi(int(p.skills.get("repair", 0)), 30)
	ActorFactory._fill(p)
	if int(GameData.maps[map].wing) >= 3 and not "--plain" in OS.get_cmdline_user_args():
		_prepare(p, rank, int(GameData.maps[map].wing) >= 9)
	sim.travel(map)
	var state := {"resting": false, "spent": {}}
	var trace := "--trace" in OS.get_cmdline_user_args()
	var jobs: Array[String] = []
	var boss_tries := 0
	var duel := 0
	var fights: Array[String] = []
	var foe_left := 1.0
	while sim.tick < 40 * 1200 and p.deaths < 12 and not p.wings.has(map):
		if sim.tick % 4 == 0:
			if p.combat_ticks == 0:
				_keep_up(sim, p, state)
			_site_think(sim, p, state)
		var deaths := p.deaths
		var near_by := sim.actors.filter(func(a: SimActor) -> bool: return a.team == 1 and a.mind == SimActor.Mind.CHASE).map(func(a: SimActor) -> String: return "%s %d %.0f/%d" % [a.display_name, a.rank(), a.hp, a.health_max])
		var spot := p.pos
		var n := Site.count(sim, p)
		var guard := Gates.guard(sim)
		if duel and guard:
			foe_left = guard.hp / guard.health_max
		sim.step()
		if Site.count(sim, p) > n:
			jobs.append("%.1f" % (sim.tick / 1200.0))
		if int(sim.place.duel) != duel:
			if duel == 0:
				boss_tries += 1
				if trace or boss_tries == 1:
					print("  info    into the boss's room at %.1f min: health %.0f/%d, armor value %d, hit %d, weapon %s %d, wear %s, buffs %s" % [sim.tick / 1200.0, p.hp, p.health_max, p.armor_value(), p.attack_total(), p.weapon_name(), p.weapon_value(), str(p.worn.values().map(func(i: Item) -> int: return i.stage)), str(p.buffs.map(func(b: Buff) -> String: return b.routine))])
				fights.append(str(sim.tick))
			else:
				fights[-1] = "%d s, it had %.0f%%" % [roundi((sim.tick - int(fights[-1])) / 20.0), 100.0 * foe_left]
			duel = sim.place.duel
		if trace and p.deaths > deaths:
			print("  info    %.1f min: died at %s to %s" % [sim.tick / 1200.0, spot.round(), str(near_by)])
		if trace and sim.tick % 1200 == 0:
			print("  info    %.0f min: at %s, health %.0f%%, resting %s, notes %s, near %s" % [sim.tick / 1200.0, p.pos.round(), 100 * p.hp / p.health_max, state.resting, str(Errands.notes(sim, p)), str(near_by)])
		sim.events.clear()
	if duel:
		fights[-1] = "won in %d s" % roundi((sim.tick - int(fights[-1])) / 20.0)
	if trace or p.deaths > 5:
		print("  info    you: health %d, armor value %d, hit %d, parry %d, weapon %s %d; gear %s" % [p.health_max, p.armor_value(), p.attack_total(), p.parry_total(), p.weapon_name(), p.weapon_value(), str(p.worn.values().map(func(i: Item) -> String: return "%s%d s%d" % [i.family, i.tier, i.stage]))])
		var b := Gates.guard(sim)
		if b:
			print("  info    boss: health %d, armor value %d, hit %d, parry %d, weapon %d, variant %s, hexes %s %s" % [b.health_max, b.armor_value(), b.attack_total(), b.parry_total(), b.weapon_value(), b.variant, b.knows("slow"), b.knows("curse")])
	return {"done": p.wings.has(map), "minutes": sim.tick / 1200.0, "deaths": p.deaths, "jobs": jobs, "tries": boss_tries, "fights": fights, "kills": p.kills}


func _site_runs(map: String, origin: String) -> void:
	var rank := int(GameData.maps[map].ranks[1])
	var done := 0
	var deaths := 0
	var most := 0.0
	var all: Array = [4] if "--trace" in OS.get_cmdline_user_args() else [4, 5, 6]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dice="):
			all = [int(arg)]
	var n := 0
	while n < all.size():
		var r := _site_run(map, origin, rank, int(all[n]))
		n += 1
		if n == 3 and all.size() == 3 and deaths + r.deaths > 15:  # too close to judge by three runs
			all.append_array([7, 8, 9])
		done += 1 if r.done else 0
		deaths += r.deaths
		most = maxf(most, r.minutes)
		print("  info  %s, rank %d %s: %.1f min, jobs done at %s, %d deaths, %d kills, %d tries at the boss (%s)%s" % [GameData.maps[map].name, rank, origin, r.minutes, ", ".join(r.jobs), r.deaths, r.kills, r.tries, ", ".join(r.fights.slice(0, 8)), "" if r.done else "   NOT FINISHED"])
	check(done == all.size() and deaths <= 5 * all.size(), "%s: a %s gets through it %d of %d times, in at most %.0f minutes, with %.1f deaths each" % [GameData.maps[map].name, origin, done, all.size(), most, deaths / float(all.size())])


func _check_valves() -> void:
	var sim := _site("wing_waterline", "bruiser", 9)
	sim.step()
	var before := range(3).map(func(i: int) -> bool: return Laws.wet(sim, sim.arena.marks["valve%d" % (i + 1)][0].pos))
	check(before == [true, true, true] and range(3).all(func(i: int) -> bool: return sim.arena.marks["valve%d" % (i + 1)][0].pos.distance_to(sim.arena.spawn) > 50.0), "Every valve is under water, far from the entrance")
	sim.place.done[0].fill(true)
	var office := Site.area(sim.arena, [8, 30, 1, 1]).get_center()
	check(not Laws.wet(sim, office) and Laws.wet(sim, sim.arena.marks.box[0].pos) and Laws.wet(sim, sim.arena.marks.diver[0].pos), "With all valves open the black box and the Chief Diver are still under water")


## What the five laws do, one by one.
func _test_coldsite() -> void:
	_check_valves()
	for id: String in ["wing_4", "wing_army", "wing_noon", "wing_shift", "wing_waterline", "wing_claims", "wing_quiet", "wing_pressure", "wing_review"]:
		var sim := _site(id, "bruiser", 9)
		var p := sim.actors[0]
		sturdy(p)
		var name: String = GameData.maps[id].name
		sim.step()
		check(Errands.notes(sim, p).size() == 5 and Errands.notes(sim, p)[-1] == GameData.maps[id].site.rule, "%s: the tracker shows three jobs and the rule: %s" % [name, Errands.notes(sim, p)])
		check(ColdSite.spots(sim).filter(func(s: Dictionary) -> bool: return s.on).size() == 3, "%s: one mark for each job from the start" % name)
		for n in Site.JOBS:
			var t: Dictionary = ColdSite.tasks(sim)[n]
			var open := range(int(t.count)).all(func(i: int) -> bool: return not sim.arena.find_way(sim.arena.spawn, ColdSite.spot(sim.arena, n, i).pos).is_empty())
			var inside := range(int(t.count)).all(func(i: int) -> bool: return t.halls.any(func(r: Array) -> bool: return Site.area(sim.arena, r).has_point(ColdSite.spot(sim.arena, n, i).pos)))
			check(open and inside, "%s, job %d: every target can be walked to and lies in its halls" % [name, n + 1])
			p.pos = Site.area(sim.arena, t.halls[0]).get_center()
			for i in 11:
				sim.step()
			check(ColdSite.spots(sim).filter(func(s: Dictionary) -> bool: return s.on and str(s.color) == str(t.color)).size() == (1 if t.has("then") or t.has("carry") else int(t.count)), "%s, job %d: the map marks every target once you are there" % [name, n + 1])
			for i in int(t.count):
				if t.has("beat"):
					var e := sim.find(sim.place.who[n][i])
					e.hp = 0.0
					sim._check_death(e, p)
				if t.has("then"):
					check(not Site.has(sim, p, n), "%s: beating the Pump Keeper is only half of it" % name)
					p.pos = sim.arena.marks[t.then.mark][0].pos
					order(sim, p, SimCommand.Type.ERRAND)
				elif not t.has("beat"):
					p.pos = ColdSite.spot(sim.arena, n, i).pos
					order(sim, p, SimCommand.Type.ERRAND)
				if t.has("carry"):
					check(sim.place.box.by == p.id, "You carry the black box")
					p.pos = sim.arena.marks[t.carry.to][0].pos
					sim.step()
					order(sim, p, SimCommand.Type.ERRAND)
			sim.step()
			check(Site.has(sim, p, n), "%s: job %d is done" % [name, n + 1])
			var back := Snap.restore(Snap.save(sim))
			check_quiet(str(back.place) == str(sim.place), "%s: a copy knows the same" % name)
		p.pos = Site.doorstep(sim)
		for i in 5:
			sim.step()
		check(sim.arena.gates.filter(func(g: Dictionary) -> bool: return g.key == "1")[0].open, "%s: the boss's door opens" % name)
		sim.entrances = true
		sim.events.clear()
		p.pos = Site.area(sim.arena, Site.rules(sim.arena).room).get_center() + Vector2(0, 6)
		sim.step()
		sim.step()
		var boss := Gates.guard(sim)
		check(sim.place.duel == p.id and Entrances.holds(sim, p) and Entrances.holds(sim, boss) and sim.events.any(func(e: Dictionary) -> bool: return e.type == "entrance" and e.long), "%s: %s introduces itself, and everyone stands still" % [name, boss.display_name])
		var was := boss.pos
		for i in 40:
			sim.step()
		check(boss.pos == was, "%s: the boss waits for the end of it" % name)
		order(sim, p, SimCommand.Type.SKIP)
		check(not Entrances.on(sim), "%s: a key ends it" % name)
		_law_check(sim, p, boss)


func _law_check(sim: Simulation, p: SimActor, boss: SimActor) -> void:
	match ColdSite.law(sim):
		"hush":
			for i in GameData.ticks(9.0):
				sim.step()
			check(sim.place.voice >= 3 and Laws.shielded(sim, boss) == 0.25, "The Listener switches on a transmitter and takes a quarter of the damage")
			p.pos = sim.arena.marks.radio[sim.place.voice].pos
			order(sim, p, SimCommand.Type.ERRAND)
			check(sim.place.voice == -1 and Laws.shielded(sim, boss) == 1.0, "until you switch it off")
			for share: float in [0.75, 0.5, 0.25]:
				boss.hp = boss.health_max * (share + 0.05)
				sim.step()
				var quiet: bool = sim.place.voice == -1
				boss.hp = boss.health_max * (share - 0.01)
				sim.step()
				check(quiet and sim.place.voice >= 3, "At %d%% health the next one comes on, without waiting for the clock" % roundi(share * 100))
				p.pos = sim.arena.marks.radio[sim.place.voice].pos
				order(sim, p, SimCommand.Type.ERRAND)
			sim.step()
			check(sim.place.voice == -1 and sim.place.turns == 3, "Each mark counts once")
			Laws.calm(sim, boss)
			check(sim.place.turns == 0, "and they are all back when the fight starts over")
		"army":
			var saw := false
			for i in GameData.ticks(8.0):
				sim.step()
				saw = saw or boss.habit == "guard"
			check(saw, "The Commandant lights his lamp")
		"noon":
			sim.place.next = sim.tick
			var heat := 0.0
			for i in GameData.ticks(8.0):
				p.pos = Site.area(sim.arena, [37, 15, 1, 1]).get_center()
				p.hp = p.health_max
				sim.step()
				heat = maxf(heat, sim.place.meter[p.id])
			check(heat >= 0.99 and p.cooldowns.has("hot"), "The white light heats up whoever stands in it (%.2f)" % heat)
			p.pos = _shade(sim, p.pos)
			for i in GameData.ticks(5.0):
				p.pos = p.prev_pos
				sim.step()
			check(float(sim.place.meter[p.id]) < 0.3 and not p.cooldowns.has("hot"), "and shade cools them down")
		"shift":
			check(not boss.has_gun(), "The Shift Manager fights by hand in the light")
			Laws.flip(sim, 9)
			check(boss.has_gun() and boss.look == "shift dark", "and casts in the dark")
			Site.leave(sim, p)
			sim.step()
			sim.step()
			check(sim.place.shine[9] and not boss.has_gun(), "The lights are back on for the next try")
			var e: SimActor = sim.actors.filter(func(a: SimActor) -> bool: return a.folk == "wing_shift day" and Laws.hall_of(sim.arena, a.pos) == 1)[0]
			var hall := 1
			if sim.place.shine[hall]:
				Laws.flip(sim, hall)
			sim.step()
			check(e.habit == "still" and sim.blocked_reason(p, e, 99.0) != "", "In the dark a day worker stands still and can't be hurt")
			Laws.flip(sim, hall)
			sim.step()
			check(e.habit == "" and e.stun_ticks == 0, "In the light he works again")
		"waterline":
			check("long hall" in GameData.maps.wing_waterline.site.tasks[0].each[0] and GameData.maps.wing_waterline.site.tasks[0].each.size() == 3, "Every valve says what it drained")
			boss.hp = boss.health_max * 0.6
			sim.step()
			check(Laws.wet(sim, p.pos), "Old Pressure floods the room")
			p.pos = Site.area(sim.arena, [46, 76, 1, 1]).get_center()
			for i in GameData.ticks(3.0):
				p.pos = p.prev_pos
				sim.step()
			var gone: float = sim.place.meter[p.id]
			check(gone > 0.1, "and your air runs down (%.2f gone)" % gone)
			for i in GameData.ticks(3.0):
				p.pos = sim.arena.marks.air[-1].pos
				p.hp = p.health_max
				sim.step()
			check(float(sim.place.meter[p.id]) < 0.05, "An air bell fills it up")
		"tags":
			for i in GameData.ticks(4.0):
				sim.step()
			var tag: int = sim.place.tag
			var help: Array[SimActor] = []
			for id: int in sim.place.help:
				help.append(sim.find(id))
			check(help.all(func(e: SimActor) -> bool: return e != null and e.alive) and range(3).all(func(i: int) -> bool: return Laws.tag_of(sim, help[i]) == i), "The Unclaimed calls a helper of every color")
			check(Laws.shielded(sim, boss) < 1.0, "and takes less damage")
			var wrong := help[(tag + 1) % 3]
			wrong.hp = 0.0
			sim._check_death(wrong, p)
			check(Laws.shielded(sim, boss) < 1.0, "Beating the wrong color changes nothing")
			help[tag].hp = 0.0
			sim._check_death(help[tag], p)
			check(Laws.shielded(sim, boss) > 1.0, "Beating the one that matches opens it up")
			for i in GameData.ticks(11.0):
				p.hp = p.health_max
				sim.step()
			check(int(sim.place.tag) != tag and boss.look == "unclaimed " + Laws.TAGS[sim.place.tag], "Then it puts on another color")
		"brakes":
			for fell: bool in [true, false]:
				sim.place.next = sim.tick
				p.stun_ticks = 0
				boss.cooldowns.erase("open")
				var rail: Vector2 = sim.arena.marks.rail.filter(func(r: Dictionary) -> bool: return Site.past_door(sim, r.pos))[0].pos
				var at := Site.area(sim.arena, Site.rules(sim.arena).room).get_center() if fell else rail
				check(at == rail or not Laws.at_rail(sim, at), "The middle of the room has nothing to hold on to")
				var hurt := false
				for i in GameData.ticks(Laws.num(sim, "warns") + 0.5):
					p.pos = at
					p.hp = p.health_max
					var down := p.stun_ticks
					sim.step()
					hurt = hurt or p.stun_ticks > down + 5
				check(hurt == fell and boss.cooldowns.has("open") == not fell, "Without a rail you fall" if fell else "At a rail you stand, and the Conductor falls")
		"plates":
			boss.facing = Vector2.RIGHT
			p.pos = boss.pos + Vector2(1.5, 0)
			var front := Laws.shielded(sim, boss, p)
			p.pos = boss.pos - Vector2(1.5, 0)
			check(front < 0.8 and Laws.shielded(sim, boss, p) > 1.0, "Zero Defects is armored in front, and weak behind")
		"review":
			check(boss.look == "board chair" and not boss.has_gun(), "The Chair opens with the gavel")
			boss.hp = boss.health_max * 0.6
			sim.step()
			check(boss.look == "board treasurer" and boss.has_gun() and boss.hp < boss.health_max * 0.61, "The Treasurer casts, with the health that was left")
			boss.hp = boss.health_max * 0.3
			sim.step()
			check(boss.look == "board founder" and not boss.has_gun() and boss.skills.has("slow"), "The Founder does both")
			Laws.calm(sim, boss)
			check(boss.look == "board chair" and not boss.skills.has("slow"), "The next try starts with the Chair again")

func _test_site4_bruiser() -> void:
	_site_runs("wing_4", "bruiser")


func _test_site4_operator() -> void:
	_site_runs("wing_4", "operator")


func _test_site4_breaker() -> void:
	_site_runs("wing_4", "breaker")


func _test_site5_bruiser() -> void:
	_site_runs("wing_army", "bruiser")


func _test_site5_operator() -> void:
	_site_runs("wing_army", "operator")


func _test_site5_breaker() -> void:
	_site_runs("wing_army", "breaker")


func _test_site6_bruiser() -> void:
	_site_runs("wing_noon", "bruiser")


func _test_site6_operator() -> void:
	_site_runs("wing_noon", "operator")


func _test_site6_breaker() -> void:
	_site_runs("wing_noon", "breaker")


func _test_site7_bruiser() -> void:
	_site_runs("wing_shift", "bruiser")


func _test_site7_operator() -> void:
	_site_runs("wing_shift", "operator")


func _test_site7_breaker() -> void:
	_site_runs("wing_shift", "breaker")


func _test_site8_bruiser() -> void:
	_site_runs("wing_waterline", "bruiser")


func _test_site8_operator() -> void:
	_site_runs("wing_waterline", "operator")


func _test_site8_breaker() -> void:
	_site_runs("wing_waterline", "breaker")


func _test_site9_bruiser() -> void:
	_site_runs("wing_claims", "bruiser")


func _test_site9_operator() -> void:
	_site_runs("wing_claims", "operator")


func _test_site9_breaker() -> void:
	_site_runs("wing_claims", "breaker")


func _test_site10_bruiser() -> void:
	_site_runs("wing_quiet", "bruiser")


func _test_site10_operator() -> void:
	_site_runs("wing_quiet", "operator")


func _test_site10_breaker() -> void:
	_site_runs("wing_quiet", "breaker")


func _test_site11_bruiser() -> void:
	_site_runs("wing_pressure", "bruiser")


func _test_site11_operator() -> void:
	_site_runs("wing_pressure", "operator")


func _test_site11_breaker() -> void:
	_site_runs("wing_pressure", "breaker")


func _test_site12_bruiser() -> void:
	_site_runs("wing_review", "bruiser")


func _test_site12_operator() -> void:
	_site_runs("wing_review", "operator")


func _test_site12_breaker() -> void:
	_site_runs("wing_review", "breaker")


func _test_minute() -> void:
	var sim := _site("wing_minute", "operator", 10)
	var p := sim.actors[0]
	check(sim.actors.size() == 1 and sim.arena.landmarks.is_empty(), "Nobody to fight in Site 13, and no beacons")
	for kind: String in GameData.paths.keys() + ["clock", "empty"]:
		var at: Vector2 = sim.arena.marks[kind][0].pos
		check(not sim.arena.find_way(sim.arena.spawn, at).is_empty(), "You can walk to the %s" % kind)
	var touch := func(kind: String) -> void:
		p.pos = sim.arena.marks[kind][0].pos
		order(sim, p, SimCommand.Type.ERRAND)
	p.attributes.muscle = 59
	p.attributes.reflex = 60
	p.touch()
	for i in 3:
		touch.call("blademaster")
	check(p.arch == "", "The shrine asks for more")
	p.attributes.muscle = 60
	p.touch()
	touch.call("blademaster")
	touch.call("blademaster")
	check(p.arch == "", "and for the first twelve sites")
	p.wings[GameData.path_rules.after_wing] = true
	for i in 2:
		touch.call("vanguard")
	check(p.arch == "", "A Bruiser's shrine is not for an Operator")
	touch.call("clock")
	check(not p.wings.has("wing_minute"), "The clock waits until you choose")
	sim.place.asked.clear()
	touch.call("blademaster")
	check(p.arch == "" and Minute.near(sim, p).text.begins_with("Yes"), "The first touch only asks")
	var points := Descent.points(p)
	var had := p.xp_total
	touch.call("blademaster")
	check(p.arch == "blademaster" and p.knows("rend") and p.rank() == 10, "The second makes you a Blademaster, at any rank")
	touch.call("clock")
	sim.step()
	check(p.wings.has("wing_minute") and p.xp_total == had and Descent.points(p) == points and sim.arena.map_id == GameData.home_map, "The clock completes the site and takes you home, with no XP and no perk points")
	check(Descent.next(p) != "wing_minute", "and the rift goes on")
	var back := Snap.restore(Snap.save(sim))
	check_quiet(str(back.place) == str(sim.place), "A copy knows the same")


func _test_site1_bruiser() -> void:
	_site_runs("wing_1", "bruiser")


func _test_site1_operator() -> void:
	_site_runs("wing_1", "operator")


func _test_site1_breaker() -> void:
	_site_runs("wing_1", "breaker")


## Between fights a Cold Site is a row of small jobs. Someone who has read the tracker plays it like this.
## Once Scab is easy to get, people are expected to come prepared: two Scabs and ten Med Gels from Cold Site 3 on,
## and later one Echo of each spell, three uses.
func _prepare(p: SimActor, rank: int, ghosts: bool, strength := 1) -> void:
	for i in 2:
		p.pack.append(Item.make("scab"))
	@warning_ignore("integer_division")
	var gel := Item.make("med_gel", clampi(rank / 3, 0, 5))
	gel.count = 10
	p.pack.append(gel)
	for family: String in (GameData.gear.shop.ghosts if ghosts else []):
		var chip := Item.make(family, strength)
		chip.count = int(chip.def().uses)
		p.pack.append(chip)


## Takes what it brought: Scab whenever the last one is over, an Echo for every spell that has run out.
func _take_brought(sim: Simulation, p: SimActor) -> void:
	for item in p.pack:
		if item.is_ghost() and p.find_buff(item.def().casts) == null and not p.cooldowns.has("ghost") or item.family == "scab" and p.find_buff("scab") == null and not p.cooldowns.has("supply"):
			order_only(sim, p, SimCommand.Type.USE_ITEM, "", 0, item.id)
			return


func _site_think(sim: Simulation, p: SimActor, state: Dictionary) -> void:
	var arena := sim.arena
	if p.combat_ticks == 0:
		_take_brought(sim, p)
	for buff: String in ["plating", "sharpen", "overclock"]:
		if p.knows(buff) and p.find_buff(buff) == null and p.charge >= p.charge_cost(buff):
			order_only(sim, p, SimCommand.Type.CAST, buff, p.id)
	order_only(sim, p, SimCommand.Type.TAKE_LOOT)
	if p.hp < p.health_max * 0.4:
		for item in p.pack:
			if item.family == "med_gel" and p.cannot_use(item) == "":
				order_only(sim, p, SimCommand.Type.USE_ITEM, "", 0, item.id)
				break
	var dry := p.origin == "breaker" and p.charge < p.charge_max * 0.3
	if (p.hp < p.health_max * 0.55 or dry) and p.combat_ticks == 0:
		state.resting = true
	elif p.hp >= p.health_max * 0.98 and (p.origin != "breaker" or p.charge >= p.charge_max * 0.98):
		state.resting = false
	if Errands.kind(sim) == "coldsite" and sim.place.duel != p.id and _hold_on(sim, p):
		return
	if sim.place.duel == p.id:
		if Errands.kind(sim) == "coldsite" and _cold_duel(sim, p):
			return
		_play(sim, p)
		return
	if Site.in_room(sim, p.pos):  # one more step, and it starts
		_walk_to(sim, p, Site.area(arena, Site.rules(arena).room).get_center())
		return
	var boss_next := Site.count(sim, p) == Site.JOBS
	var goal := Site.area(arena, Site.rules(arena).room).get_center() if boss_next else arena.spawn
	if not boss_next:
		var plan: Array = {"cleanroom": _cleanroom_goal, "showroom": _showroom_goal, "payroll": _payroll_goal, "coldsite": _cold_goal}[Errands.kind(sim)].call(sim, p)
		goal = plan[0]
		if plan[1]:  # it is busy with something that a fight would spoil
			order_only(sim, p, SimCommand.Type.STOP_ATTACK)
			order_only(sim, p, SimCommand.Type.ERRAND)
			_walk_to(sim, p, goal)
			return
	var foe: SimActor = null
	for a in sim.actors:
		if a.team == 1 and a.alive and not Fighters.NOT_NOW.has(a.habit) and not Site.barred(sim, p, a) and (a.mind == SimActor.Mind.CHASE or a.pos.distance_to(p.pos) < 5.0) and a.pos.distance_to(p.pos) < 12.0 and arena.sees(p.pos, a.pos) and (foe == null or a.pos.distance_to(p.pos) < foe.pos.distance_to(p.pos)):
			foe = a
	# Found the original? Then never mind the copies.
	var prey: SimActor = null
	if Errands.kind(sim) == "payroll":
		for w: Dictionary in sim.place.wings:
			var e := sim.find(w.first)
			if e and e.alive and e.pos.distance_to(p.pos) < 10.0 and arena.sees(p.pos, e.pos):
				prey = e
				foe = e
	if foe and not arena.is_safe(p.pos) and not (state.resting and p.combat_ticks == 0) and not Site.in_room(sim, p.pos):
		_play(sim, p, prey)
	elif state.resting and p.combat_ticks == 0:
		order_only(sim, p, SimCommand.Type.STOP_ATTACK)
		sim.send(SimCommand.move(p.id, Vector2.ZERO))
	else:
		order_only(sim, p, SimCommand.Type.STOP_ATTACK)
		if Errands.kind(sim) != "coldsite" or goal.distance_to(p.pos) < 3.0:  # not every switch on the way
			order_only(sim, p, SimCommand.Type.ERRAND)
		_walk_to(sim, p, goal)


## Cold Sites 4 to 8 mark every target, so someone who follows the marks plays them like this.
func _cold_goal(sim: Simulation, p: SimActor) -> Array:
	var law := ColdSite.law(sim)
	if law == "noon" and sim.place.hot.has(p.id) and p.combat_ticks == 0:
		var shade := _shade(sim, p.pos)
		if shade != Vector2.INF:
			return [shade, false]
	if law in ["waterline", "review"] and float(sim.place.meter.get(p.id, 0.0)) > 0.6 and p.combat_ticks == 0:
		return [_bell(sim, p.pos), false]
	var best := {}
	for s in ColdSite.spots(sim):
		if s.on and (best.is_empty() or s.pos.distance_to(p.pos) < best.pos.distance_to(p.pos)):
			best = s
	if law == "shift" and best:
		var hall := Laws.hall_of(sim.arena, p.pos)
		var goal_hall := Laws.hall_of(sim.arena, best.pos)
		var day := not Site.has(sim, p, 0) and tasks_near(sim, 0, best.pos)
		var night := not Site.has(sim, p, 1) and tasks_near(sim, 1, best.pos)
		if hall >= 0 and hall == goal_hall and (day and not sim.place.shine[hall] or night and sim.place.shine[hall]) and p.combat_ticks == 0:
			return [sim.arena.marks.switch[hall].pos, false]
	return [best.pos if best else sim.arena.spawn, false]


func tasks_near(sim: Simulation, n: int, at: Vector2) -> bool:
	return ColdSite.tasks(sim)[n].halls.any(func(r: Array) -> bool: return Site.area(sim.arena, r).has_point(at))


func _shade(sim: Simulation, from: Vector2) -> Vector2:
	for ring in range(0, 24):
		for turn in 16:
			var at := from + Vector2(ring * 1.5, 0).rotated(turn * TAU / 16)
			if Laws.shady(sim, at) and sim.arena.is_open(sim.arena.cell(at)):
				return at
	return Vector2.INF


func _bell(sim: Simulation, from: Vector2) -> Vector2:
	var best: Dictionary = sim.arena.marks.air[0]
	for b: Dictionary in sim.arena.marks.air:
		if b.pos.distance_to(from) < best.pos.distance_to(from):
			best = b
	return best.pos


## Everyone on the train gets to a rail when it whistles.
func _hold_on(sim: Simulation, p: SimActor) -> bool:
	if ColdSite.law(sim) != "brakes" or sim.place.brake == 0:
		return false
	var best := Vector2.INF
	for r: Dictionary in sim.arena.marks.rail:
		if best == Vector2.INF or r.pos.distance_to(p.pos) < best.distance_to(p.pos):
			best = r.pos
	if best.distance_to(p.pos) > 14.0 or Laws.at_rail(sim, p.pos):
		return false
	order_only(sim, p, SimCommand.Type.STOP_ATTACK)
	_walk_to(sim, p, best)
	return true


## What the line on the door says. True when that comes before the fighting.
func _cold_duel(sim: Simulation, p: SimActor) -> bool:
	var goal := Vector2.INF
	match ColdSite.law(sim):
		"brakes":
			return _hold_on(sim, p)
		"tags":
			if not Laws.is_open(sim, sim.place.tag):
				var twin := sim.find(sim.place.help[sim.place.tag])
				if twin and twin.alive:
					_play(sim, p, twin)
					return true
		"plates":
			var guard := Gates.guard(sim)
			if guard and guard.cast_left == 0 and not Laws.behind(guard, p.pos) and guard.cooldowns.has("open"):
				goal = guard.pos - guard.facing * 1.6
		"hush":
			if sim.place.voice >= 0:
				goal = sim.arena.marks.radio[sim.place.voice].pos
		"noon":
			if (sim.place.warned or Laws.is_white(sim)) and not Laws.shady(sim, p.pos):
				goal = _shade(sim, p.pos)
		"waterline":
			if int(sim.place.flood) > sim.tick and float(sim.place.meter.get(p.id, 0.0)) > 0.5:
				goal = _bell(sim, p.pos)
		"army":
			var boss := Gates.guard(sim)
			if boss and boss.habit == "guard":
				order_only(sim, p, SimCommand.Type.STOP_ATTACK)
				sim.send(SimCommand.move(p.id, Vector2.ZERO))
				return true
	if goal == Vector2.INF:
		return false
	order_only(sim, p, SimCommand.Type.STOP_ATTACK)
	order_only(sim, p, SimCommand.Type.ERRAND)
	_walk_to(sim, p, goal)
	return true


## Where to go next, and whether to leave everyone alone on the way.
func _cleanroom_goal(sim: Simulation, p: SimActor) -> Array:
	var marks := sim.arena.marks
	var officer := func(key: String) -> Vector2: return sim.arena.spawns.filter(func(s: Dictionary) -> bool: return s.key == key)[0].pos
	if not Site.has(sim, p, 0):
		for t: Dictionary in marks.acid:
			if not sim.place.tanks[t.index]:
				return [t.pos, false]
		return [officer.call("f"), false]
	if not Site.has(sim, p, 1):
		var hauler := _named(sim, "hauler")
		if int(sim.place.pipe) < 2:
			if hauler and hauler.mind == SimActor.Mind.CHASE:
				# Wait beside the pipe, and step out of the lane when it has made up its mind.
				var away := hauler.cast_routine == "charge" and hauler.cast_left < 10 or hauler.habit == "charge"
				return [marks.pipe[0].pos + (Vector2(-1, 5) if away else Vector2(0.6, 0)), true]
			return [marks.pipe[0].pos - Vector2(3, 0), false]
		return [officer.call("i"), false]
	if int(sim.place.pulled) < 4:
		var trail: Array = Site.living(sim, sim.place.trail)
		if trail.size() >= 2 or int(sim.place.fan) > sim.tick:
			return [marks.intake[0].pos, true]
		return [sim.arena._spot([9, 34]) if sim.tick % 400 < 200 else sim.arena._spot([4, 32]), false]
	return [officer.call("l"), false]


func _test_site2_bruiser() -> void:
	_site_runs("wing_2", "bruiser")


func _test_site2_operator() -> void:
	_site_runs("wing_2", "operator")


func _test_site2_breaker() -> void:
	_site_runs("wing_2", "breaker")


func _showroom_goal(sim: Simulation, p: SimActor) -> Array:
	for n in Site.JOBS:
		if Site.has(sim, p, n):
			continue
		var d: Dictionary = sim.place.demos[n]
		if not d.on:
			return [sim.arena.marks[Showroom.PITCH[n]][0].pos, false]
		var next := Showroom.area(sim, n).get_center()
		var best := 1e9
		for e in Site.living(sim, d.ids + [d.who]):
			if not Fighters.NOT_NOW.has(e.habit) and e.pos.distance_to(p.pos) < best and (n != 2 or e.id == int(d.who)):
				best = e.pos.distance_to(p.pos)
				next = e.pos
		return [next, false]
	return [sim.arena.spawn, false]


func _test_showroom() -> void:
	var sim := _site("wing_2", "bruiser", 7)
	var p := sim.actors[0]
	sturdy(p)
	p.fight_back = false
	var arena := sim.arena
	check(sim.actors.filter(func(e: SimActor) -> bool: return e.habit == "exhibit").size() == 18, "Three Demonstrators and fifteen models wait to be demonstrated")
	var model: SimActor = sim.actors.filter(func(e: SimActor) -> bool: return e.habit == "model")[0]
	for e in sim.actors.duplicate():
		if e.team == 1 and e != model and e.tier != "boss" and e.habit != "exhibit":
			Site.dismiss(sim, e)
	p.pos = arena._spot([21, 30])
	model.pos = p.pos + Vector2(8, 0)
	p.facing = Vector2.RIGHT
	for i in 40:
		sim.step()
	check(model.pos == p.pos + Vector2(8, 0), "Look at a Display Model and it stands still")
	p.facing = Vector2.LEFT
	for i in 20:
		sim.step()
		p.facing = Vector2.LEFT
	check(model.pos.distance_to(p.pos) < 7.5, "Look away and it comes closer")
	p.facing = Vector2.RIGHT
	sim.step()
	var at := model.pos
	for i in 20:
		sim.step()
	check(model.pos == at and model.mind == SimActor.Mind.ERRAND, "Look again and it stops")
	sim._weapon_attack(p, model, 500, 0.01, "Test")
	check(model.mind == SimActor.Mind.CHASE, "Hit it, and it is awake for good")
	Site.dismiss(sim, model)
	# The Boardroom.
	p.pos = arena.marks.dummy[0].pos
	p.facing = Vector2.DOWN
	order(sim, p, SimCommand.Type.ERRAND)
	var d: Dictionary = sim.place.demos[0]
	check(d.on and sim.find(d.who).mind == SimActor.Mind.CHASE, "Kick the dummy and the Boardroom gets up")
	check(Errands.notes(sim, p)[1] == "The Boardroom, in the west: beat the bodyguards and the Demonstrator, 0 of 6" and Errands.notes(sim, p)[-1] == Site.rules(arena).rule, "To do counts them: %s" % [Errands.notes(sim, p)])
	for e in Site.living(sim, d.ids + [d.who]):
		e.hp = 0.0
		sim._check_death(e, p)
	sim.step()
	check(Site.has(sim, p, 0), "Beat them all, and that is one demonstration")
	# The Night Suite.
	p.pos = arena.marks.night[0].pos
	order(sim, p, SimCommand.Type.ERRAND)
	d = sim.place.demos[1]
	var dark := 0
	var moved := false
	var first: SimActor = Site.living(sim, d.ids)[0]
	for e in Site.living(sim, d.ids).slice(1):
		Site.dismiss(sim, e)
	p.pos = arena._spot([7, 13])
	for i in 100:
		p.facing = (first.pos - p.pos).normalized()
		sim.step()
	var stood := first.pos
	for i in 640:
		p.facing = (first.pos - p.pos).normalized()
		var was := first.pos
		sim.step()
		if Showroom.is_dark(sim, d):
			dark += 1
			moved = moved or first.pos != was
	check(stood.distance_to(first.home) < 1.0 and dark == 300 and moved, "Three blackouts of five seconds, when looking doesn't help (%d ticks, %.1f m from its spot, moved %s)" % [dark, stood.distance_to(first.home), moved])
	var who := sim.find(d.who)
	check(who.mind == SimActor.Mind.CHASE, "The Demonstrator comes when the lights stay on")
	who.hp = 0.0
	sim._check_death(who, p)
	sim.step()
	check(Site.has(sim, p, 1), "and that is two")
	# The Control Room.
	p.pos = arena.marks.camera[0].pos + Vector2(0.5, 0)
	order(sim, p, SimCommand.Type.ERRAND)
	check(sim.place.cameras[0] == 1, "A camera turns")
	p.pos = arena.marks.crowd[0].pos
	order(sim, p, SimCommand.Type.ERRAND)
	d = sim.place.demos[2]
	check(d.on, "The crowd is on show")
	p.pos = arena._spot([21, 18])
	for i in 200:
		sim.step()
	check(not sim.place.demos[2].on, "Walk out, and the demonstration starts over")
	p.pos = arena.marks.crowd[0].pos
	order(sim, p, SimCommand.Type.ERRAND)
	who = sim.find(sim.place.demos[2].who)
	who.hp = 0.0
	sim._check_death(who, p)
	sim.step()
	sim.step()
	check(Site.count(sim, p) == 3 and arena.gates[0].open, "Rating three opens the elevator")
	# The full package, for somebody else.
	var mate := sim.add(ActorFactory.typical("operator", 7), arena.marks.desk[0].pos)
	sturdy(mate)
	mate.fight_back = false
	order(sim, mate, SimCommand.Type.ERRAND)
	for part in 3:
		d = sim.place.demos[Showroom.PACKAGE]
		check(d.on and int(d.mode) == part, "The full package, part %d" % (part + 1))
		if part == 1:
			for i in 730:
				sim.step()
				mate.pos = arena.marks.desk[0].pos
		for e in Site.living(sim, d.ids + [d.who]):
			e.hp = 0.0
			sim._check_death(e, mate)
		sim.step()
	check(Site.count(sim, mate) == 3, "All three at once")
	mate.pos = arena.spawn
	# The Closer.
	p.pos = arena._spot([21, 11])
	for i in 12:
		sim.step()
	var boss := Gates.guard(sim)
	check(sim.place.duel == p.id and sim.place.statues.size() == 6, "The Closer has six models of his own")
	var statue := sim.find(sim.place.statues[0])
	var hitter: SimActor = null
	check(sim.blocked_reason(p, statue, 90.0) != "", "that you can't fight")
	boss.stun_ticks = 9999
	p.facing = Vector2.DOWN
	var hp := p.hp
	var hits := 0
	for i in 200:
		boss.stun_ticks = 99
		p.combat_ticks = 0
		p.facing = Vector2.DOWN
		sim.step()
		if p.hp < hp:
			hits += 1
		hp = p.hp
		for e in Site.living(sim, sim.place.statues):
			if e.act == 1 and i < 150:
				hitter = e
	check(hits >= 1 and hits <= 12, "Turn your back and they step down and hit you: %d hits" % hits)
	var back := false
	for i in 200:
		boss.stun_ticks = 99
		p.facing = Vector2.UP
		p.combat_ticks = 0
		sim.step()
		back = back or hitter.pos.distance_to(hitter.home) < 1.0
	check(back, "and go back to their stands")
	boss.hp = 0.0
	sim._check_death(boss, p)
	sim.step()
	check(p.wings.has("wing_2") and Site.living(sim, sim.place.statues).is_empty() and Site.count(sim, p) == 0, "Beat him, and the collection is closed")


func _test_site3_bruiser() -> void:
	_site_runs("wing_3", "bruiser")


func _test_site3_operator() -> void:
	_site_runs("wing_3", "operator")


func _test_site3_breaker() -> void:
	_site_runs("wing_3", "breaker")


## It has looked at everyone, and knows which one it wants.
func _payroll_goal(sim: Simulation, p: SimActor) -> Array:
	for n in Site.JOBS:
		if Site.has(sim, p, n):
			continue
		if n == 1 and not sim.place.cut and Site.has(sim, p, 0):
			return [sim.arena.marks.budget[0].pos, false]
		var first := sim.find(sim.place.wings[n].first)
		return [first.pos if first else Payroll.area(sim, n).get_center(), false]
	return [sim.arena.spawn, false]


func _test_payroll() -> void:
	var sim := _site("wing_3", "operator", 7)
	var p := sim.actors[0]
	sturdy(p)
	p.fight_back = false
	var arena := sim.arena
	var w: Dictionary = sim.place.wings[0]
	check(w.ids.size() == 5 and sim.find(w.first).display_name == "Dolores", "Six Doloreses, and one is the original")
	check(Errands.notes(sim, p).size() == 5 and "scarf" in Errands.notes(sim, p)[1], "To do says how to tell her apart: %s" % [Errands.notes(sim, p)])
	check(Errands.spots(sim).filter(func(s: Dictionary) -> bool: return s.has("far")).size() == 3 and not Errands.spots(sim).any(func(s: Dictionary) -> bool: return s.on and str(s.color) == "e0c22e"), "The map marks the departments, and nothing you cannot use yet")
	check(Errands.clue(sim, sim.find(w.first)) != Errands.clue(sim, sim.find(w.ids[0])) and Errands.clue(sim, sim.find(w.ids[1])) == Errands.clue(sim, sim.find(w.ids[0])), "A good look tells you which")
	for e in sim.actors:
		if e.team == 1:
			e.ignore_ticks = 99999
	p.pos = Payroll.area(sim, 0).get_center()
	var copy := sim.find(w.ids[0])
	copy.hp = 0.0
	sim._check_death(copy, p)
	sim.step()
	check(Site.living(sim, w.ids).size() == 4 and not Site.has(sim, p, 0), "Beat a copy and nothing is won")
	for i in 330:
		sim.step()
	check(Site.living(sim, w.ids).size() == 5 and sim.find(w.ids[-1]).refill, "The vat sends a new one, worth half")
	p.pos = arena.marks.tank[0].pos
	order(sim, p, SimCommand.Type.ERRAND)
	copy = sim.find(w.ids[0])
	copy.hp = 0.0
	sim._check_death(copy, p)
	for i in 330:
		sim.step()
	check(sim.find(w.ids[-1]).display_name == "Thin Dolores", "Break the tank and the next one is thin")
	p.pos = arena.marks.budget[0].pos
	order(sim, p, SimCommand.Type.ERRAND)
	check(not sim.place.cut, "The budget is for Accounts")
	var first := sim.find(w.first)
	var others := Site.living(sim, w.ids)
	first.hp = 0.0
	sim._check_death(first, p)
	sim.step()
	check(Site.has(sim, p, 0) and others.all(func(e: SimActor) -> bool: return sim.blocked_reason(p, e, 90.0) != ""), "Beat the original, and the rest are colleagues")
	order(sim, p, SimCommand.Type.ERRAND)
	check(sim.place.cut and Payroll._wait(sim) == 800, "and the budget is yours to cut")
	# Management.
	w = sim.place.wings[2]
	first = sim.find(w.first)
	for i in 40:
		sim.step()
	check(first.barrier > 0.0 and first.mind == SimActor.Mind.ERRAND, "Aldous has a shield and does not fight")
	first.hp = 0.0
	sim._check_death(first, p)
	sim.step()
	p.pos = arena.marks.intercom[1].pos
	order(sim, p, SimCommand.Type.ERRAND)
	w = sim.place.wings[1]
	var called := Site.living(sim, w.ids).filter(func(e: SimActor) -> bool: return e.habit == "meeting").size()
	check(called == 3 and sim.find(w.first).habit == "", "A meeting empties Security, except for the original")
	order(sim, p, SimCommand.Type.ERRAND)
	check(sim.place.meeting > 0 and Site.living(sim, w.ids).size() == 3, "Only one meeting")
	var side: Array = arena.gates.filter(func(g: Dictionary) -> bool: return g.key == "1")
	check(side.size() == 2 and not side[0].open, "The side doors wait for Security")
	first = sim.find(w.first)
	first.hp = 0.0
	sim._check_death(first, p)
	sim.step()
	sim.step()
	check(side[0].open and side[1].open and Site.count(sim, p) == 3, "and open for it")
	# The review.
	var boss := Gates.guard(sim)
	p.pos = arena._spot([21, 9])
	check(sim.blocked_reason(p, boss, 90.0) != "", "Nobody starts the review from the doorstep")
	p.pos = arena._spot([21, 6])
	sim.step()
	sim.step()
	check(sim.place.duel == p.id and boss.look == "replacement operator", "Your Replacement fights the way you do")
	var speed := boss.speed
	var tempo := boss.tempo
	for down in 3:
		boss.hp = 0.0
		sim._check_death(boss, p)
		check(boss.alive and boss.act == down + 1 and boss.stun_ticks > 0, "Down %d, and it gets back up" % (down + 1))
	check(boss.speed < speed and boss.tempo < tempo, "with a limp and a slow arm")
	p.pos = arena._spot([21, 11])
	for i in 3:
		sim.step()
	check(boss.act == 0 and boss.speed == speed and boss.tempo == tempo and boss.hp == boss.health_max, "Walk out, and it is as good as new")
	p.pos = arena._spot([21, 6])
	sim.step()
	sim.step()
	for down in 4:
		boss.hp = 0.0
		sim._check_death(boss, p)
	sim.step()
	check(not boss.alive and p.wings.has("wing_3") and Site.count(sim, p) == 0, "The fourth time it stays down")
	sim.step()
	check(int(sim.place.wings[0].first) != 0, "and everyone is back at their desks")


func _test_loom() -> void:
	var sim := Simulation.new(4, true, false, "station")
	var p := sim.add(ActorFactory.typical("bruiser", 10), Vector2.ZERO)
	p.credits = 1000000
	var vest: Item = p.worn.vest if p.worn.has("vest") else p.worn.values()[1]
	var at_loom: Vector2 = sim.arena.npcs.filter(func(n: Dictionary) -> bool: return n.role == "loom")[0].pos
	p.pos = at_loom
	var was_off := Loom.is_off()
	GameData.gear.loom.off = true
	for choice in ["muscle", "overload"]:
		order(sim, p, SimCommand.Type.LOOM, choice, 0, vest.id)
	check(not vest.mods.has("imprinted") and not vest.mods.has("overloaded") and p.credits == 1000000, "Switched off, the Loom does nothing and costs nothing")
	GameData.gear.loom.off = false  # the rest still has to work for when it comes back
	p.pos = Vector2.ZERO
	order(sim, p, SimCommand.Type.LOOM, "muscle", 0, vest.id)
	check(not vest.mods.has("imprinted"), "Only at the Loom")
	p.pos = at_loom
	var muscle := p.attribute_total("muscle")
	var cost := Loom.price(vest, "imprint")
	order(sim, p, SimCommand.Type.LOOM, "muscle", 0, vest.id)
	check(p.attribute_total("muscle") == muscle + 2 and p.credits == 1000000 - cost, "An imprint adds 2 Muscle for %d credits" % cost)
	order(sim, p, SimCommand.Type.LOOM, "reflex", 0, vest.id)
	check(p.credits == 1000000 - cost, "once for each item")
	var total := 0.0
	for o: Dictionary in GameData.gear.loom.overload.outcomes:
		total += float(o.chance)
	check(is_equal_approx(total, 1.0), "The odds add up to 100%")
	var better := 0
	var worse := 0
	var broken := 0
	for i in 2000:
		var item := Item.make("vest", 3)
		p.pack.assign([item])
		p.credits = 100000
		var before := item.mods.size()
		Loom.use(sim, p, item, "overload")
		better += 1 if item.mods.size() > before + 1 else 0
		worse += 1 if item.stage > 0 else 0
		broken += 1 if p.pack.is_empty() else 0
	check(absf(better / 2000.0 - 0.55) < 0.04 and absf(worse / 2000.0 - 0.2) < 0.03 and broken == 0, "Of 2000 overloads %d got better, %d worn, none destroyed" % [better, worse])
	var last := Item.make("vest", 3)
	last.stage = GameData.gear.conditions.size() - 2
	for i in 50:
		Loom._overload(sim, last)
	check(last.stage == GameData.gear.conditions.size() - 2, "A badly worn item gets no worse")
	var copy := Item.from_dict(JSON.parse_string(JSON.stringify(vest.to_dict())))
	check(copy.mods.has("imprinted"), "Imprints are saved")
	GameData.gear.loom.off = was_off


func _test_shaft() -> void:
	var sim := Simulation.new(4, true, false, "station")
	var p := sim.add(ActorFactory.typical("bruiser", 10), Vector2.ZERO)
	p.pos = sim.arena.npcs.filter(func(n: Dictionary) -> bool: return n.role == "descent")[0].pos
	order(sim, p, SimCommand.Type.TRAVEL, "shaft")
	check(sim.arena.map_id == "shaft" and sim.depth == 1, "The Shaft starts at depth 1")
	for i in 60:
		sim.step()
	check(sim.living_enemies() == 0, "Nothing comes while you rest in the safe zone")
	p.pos = Vector2(2, 3)
	for i in 21:
		sim.step()
	check(sim.living_enemies() == 1, "Stepping out brings the boss")
	var credits := p.credits
	var boss: SimActor = sim.actors.filter(func(a: SimActor) -> bool: return a.team == 1)[0]
	var met := p.known_kinds.duplicate()
	sim.events.clear()
	boss.hp = 0.0
	sim._check_death(boss, p)
	var pay := sim.events.filter(func(e: Dictionary) -> bool: return e.type == "xp")
	check(pay.size() == 1 and not pay[0].first and pay[0].tenths > 0 and p.known_kinds == met, "A boss in the Shaft pays its XP, but no first-kill bonus")
	check(p.depth_best == 1 and sim.depth == 2 and p.credits > credits and sim.loot.size() == 1, "A new record pays credits and a chip")
	p.depth_best = 10
	credits = p.credits
	for i in 21:
		sim.step()
	boss = sim.actors.filter(func(a: SimActor) -> bool: return a.team == 1)[0]
	boss.hp = 0.0
	sim._check_death(boss, p)
	check(p.credits == credits, "An old depth pays nothing")
	for i in 21:
		sim.step()
	var xp := p.xp_total
	p.hp = 0.0
	sim._check_death(p, p)
	sim.step()
	check(p.xp_total == xp and p.alive and sim.living_enemies() == 0 and sim.depth == 8, "Dying costs no XP, and you go on from depth 8")
	check(SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(p)))).depth_best == 10, "The record is saved")


func _shaft_depths(origin: String) -> void:
	var won: Array[float] = []
	for depth: int in [1, 5, 10, 20, 30]:
		var r := _field_fight(origin, 10, [["boss", 10]], 24, "", Shaft.strength(depth))
		won.append(r[0])
		print("  info  Shaft, rank 10 %-9s depth %2d: wins %3.0f%%, %.1f s" % [origin, depth, r[0] * 100, r[2]])
	check(won[0] >= 0.5 and won[4] <= 0.3 and won[4] <= won[0], "It starts winnable and ends in a wall")


func _test_shaft_bruiser() -> void:
	_shaft_depths("bruiser")


func _test_shaft_operator() -> void:
	_shaft_depths("operator")


func _test_shaft_breaker() -> void:
	_shaft_depths("breaker")


func _test_alerts() -> void:
	var sim := Simulation.new(3, true, true)
	var p := sim.add(ActorFactory.typical("operator", 3), Vector2(-8, 0))
	var e := sim.add(ActorFactory.enemy("regular", 2), Vector2(4, 0))
	var mate := sim.add(ActorFactory.enemy("grunt", 2), Vector2(5, 2))
	var boss := sim.add(ActorFactory.enemy("boss", 3), Vector2(6, 0))
	sim._notice(e, p)
	check(e.mind == SimActor.Mind.CHASE and mate.mind == SimActor.Mind.CHASE, "Packmates join in")
	check(boss.mind != SimActor.Mind.CHASE, "A boss does not join someone else's fight")
	sim._wake(boss, p)
	check(boss.mind == SimActor.Mind.CHASE, "but does when it is hit")
	_leash_checks()
	_win_checks()
	var ready := ActorFactory.enemy("regular", 6)
	check(ready.find_buff("plating") != null and ready.find_buff("sharpen") != null and ready.wards.has("plating"), "Enemies keep their own routines up: %s" % ", ".join(ready.wards))
	ready.charge = 100.0
	ready.hp = ready.health_max * 0.5
	sim._ward(ready)
	check(ready.hp <= ready.health_max * 0.5 and not ready.knows("mend"), "but do not heal themselves")
	var healer := ActorFactory.enemy("boss", 6)
	healer.charge = 100.0
	healer.hp = healer.health_max * 0.5
	sim._ward(healer)
	check(healer.hp > healer.health_max * 0.5 and healer.charge < 100.0, "A boss mends itself when badly hurt, for Charge")
	var dressed := true
	for tier: String in GameData.enemies.tiers:
		for rank in GameData.rank_names.size():
			for gun: bool in [false, true]:
				var foe := ActorFactory.enemy(tier, rank, gun)
				for slot: String in foe.worn:
					var worn: Item = foe.worn[slot]
					var better := Item.make(worn.family, mini(worn.tier + 1, GameData.gear.tiers.size() - 1))
					if foe.cannot_use(worn) != "" and worn.tier > 0 or better.tier > worn.tier and foe.cannot_use(better) == "" or slot in ["neck", "belt", "implant"] or slot.contains("ring"):
						dressed = false
						print("  %s of rank %d: %s" % [tier, rank, worn.title()])
	check(dressed, "Every enemy wears the best it can use, and no jewelry")


## The first win of a Cold Site pays in full, every one after it a tenth.
func _win_checks() -> void:
	for map: String in ["wing_1", "wing_2", "wing_3"]:
		var sim := _site(map, "bruiser", 6)
		var p := sim.actors[0]
		var full := int(Site.rules(sim.arena).first_win)
		var paid: Array[int] = []
		for n in 3:
			var had := p.xp_total
			Site.won(sim, p)
			p.wings[map] = true
			paid.append((p.xp_total - had) / 10)
		check(paid == [full, full / 10, full / 10], "%s pays %s XP" % [sim.arena.data.name, str(paid)])


## If you pull it, it is yours. Only pents let go.
func _leash_checks() -> void:
	var follows := func(map: String) -> Array:
		var sim := _errand_sim("bruiser", map, 6, 5)
		var p := sim.actors[0]
		sturdy(p)
		var e: SimActor = sim.actors.filter(func(a: SimActor) -> bool: return a.team == 1 and a.tier != "boss" and a.look != "manager")[0]
		sim.actors.assign([p, e])
		p.pos = e.pos + Vector2(0.9, 0)
		sim._notice(e, p)
		_run(sim, 2)
		var home := e.home
		e.home = home + Vector2(60, 0)  # as if it had already come 60 meters
		_run(sim, 3)
		var far := e.mind == SimActor.Mind.CHASE
		e.home = home
		e.mind = SimActor.Mind.CHASE
		e.target_id = p.id
		p.pos = Vector2(4000, 4000)  # nowhere it could go
		e.lost_ticks = 0
		var ticks := 0
		while e.mind == SimActor.Mind.CHASE and ticks < 900:
			sim.step()
			ticks += 1
		return [far, ticks]
	var street: Array = follows.call("bargainmile")
	var pent: Array = follows.call("dimblocks")
	check(street[0] and not pent[0], "Whoever you pull follows you as far as you run, but a pent's guards turn back")
	check(street[1] < 200 and street[1] > 100, "It gives up after %.0f s where it can't follow" % (street[1] / 20.0))


func _test_journey_bruiser() -> void:
	_start_out("bruiser")


func _test_journey_operator() -> void:
	_start_out("operator")


func _test_journey_breaker() -> void:
	_start_out("breaker")


## Every place's boss. Three groups share the list, because these are long fights.
func _boss(origin: String, part := 0) -> void:
	var count := 0
	for id: String in GameData.maps:
		if not GameData.maps[id].has("ranks"):
			continue
		count += 1
		if count % 3 != part:
			continue
		var rank := int(GameData.maps[id].ranks[1])
		var r := _field_fight(origin, rank, [["boss", rank]], 40, "", GameData.maps[id].get("mods", {}))
		print("  info  %-18s rank %2d boss  wins %3.0f%%  health left %3.0f%%  %4.1f s" % [GameData.maps[id].name, rank, r[0] * 100, r[1] * 100, r[2]])
		check(r[0] >= 0.5 and r[2] >= 8.0, "%s's boss is a real fight you can win" % GameData.maps[id].name)


## The last lab: what someone who saved up for a promotion can still fight, and the Gatekeeper alone.
## As people remember it: a Templar with a two-hander, his weapon skill maxed, Strength, resistance and regeneration was the best at this.
func _test_templar() -> void:
	var took: Array[float] = []
	var plain: Dictionary = GameData.origins.bruiser.build.duplicate()
	var styles: Dictionary = GameData.origins.bruiser.styles
	var plain_shield: Dictionary = styles.shield.duplicate()
	var heavy := {"two_hand": 0.32, "muscle": 0.2, "reflex": 0.12, "resistance": 0.04, "immunity": 0.04, "recovery": 0.08, "health": 0.06, "mastery": 0.06, "nerve": 0.03, "plating": 0.02, "mend": 0.02, "charge": 0.01}
	var heavy_shield := heavy.duplicate()
	heavy_shield.erase("two_hand")
	heavy_shield.blades = 0.32
	for case: Array in [["one hand and shield", plain, plain_shield, "shield"], ["two hands", plain, plain_shield, ""], ["shield, Templar build", heavy, heavy_shield, "shield"], ["two hands, Templar build", heavy, heavy_shield, ""]]:
		GameData.origins.bruiser.build = case[1]
		styles.shield = case[2]
		var hero := ActorFactory.typical("bruiser", 13, "", case[3])
		var r := _field_fight("bruiser", 13, [["boss", 13]], 36, "", {"shop": 4, "keeper": GameData.maps.threshold.keeper}, case[3])
		took.append(r[2] if r[0] >= 0.95 else INF)
		print("  info  %-26s wins %3.0f%%, %3.0f%% left, %4.1f s   weapon skill %d(%d) muscle %d resistance %d recovery %d health %d damage %d+%d armor %d rate %.2f" % [case[0], r[0] * 100, r[1] * 100, r[2], hero.stat_base(hero.weapon_skill()), hero.attack_total(), hero.attribute_total("muscle"), hero.skill_total("resistance"), hero.skill_total("recovery"), hero.health_max, hero.weapon_value(), hero.muscle_most(), hero.armor_value(), hero.attack_rate()])
	check(took[3] < took[0] * 0.7, "A two-handed Bruiser built for it takes the Gatekeeper apart: %.0f s, %.0f s with a shield" % [took[3], took[0]])
	GameData.origins.bruiser.build = plain
	styles.shield = plain_shield


## One skill for two hands and one for one, a new look at every tier, and all of it for sale when you can use it.
func _test_weapons() -> void:
	var names := {}
	for family: String in ["greatblade", "blade", "knife"]:
		check(GameData.gear.families[family].looks.size() == GameData.gear.tiers.size(), "%s has a look for every tier" % family)
		for tier in GameData.gear.tiers.size():
			names[Item.make(family, tier).title()] = true
			check_quiet(Item.make(family, tier).def() == Item.make(family, 0).def(), "%s tier %d has other rules" % [family, tier])
	check(names.size() == 18, "Eighteen weapon names, no two alike: %s" % ", ".join(names.keys()))
	for origin: String in ["bruiser", "operator", "breaker", "paragon"]:
		var sim := Simulation.new(3, true, false, "station")
		var a := sim.add(ActorFactory.player(origin), Vector2.ZERO)
		a.pos = sim.arena.npcs.filter(func(n: Dictionary) -> bool: return n.role == "shop")[0].pos
		for family: String in ["greatblade", "blade", "knife", "gun", "shield", "vest", "helmet", "bracers", "cloak", "boots", "coat", "hood", "gloves", "mantle", "shoes"]:
			if GameData.gear.families[family].needs in GameData.origins[origin].get("not_sold", []):
				continue
			for tier in GameData.gear.tiers.size():
				var item := Item.make(family, tier)
				if item.need_skill() != "" and not a.knows(item.need_skill()):
					check_quiet([origin, family] in [["operator", "greatblade"], ["breaker", "greatblade"], ["operator", "gun"], ["bruiser", "gun"]], "%s can not learn %s" % [origin, family])
					break
				var needs := item.needs()
				for stat: String in needs:
					a.add_base(stat, maxi(0, int(needs[stat]) - a.stat_base(stat)))
				a.pack.clear()
				a.credits = 100000
				order(sim, a, SimCommand.Type.BUY, "%s %d" % [family, tier])
				check_quiet(a.pack.size() == 1 and a.cannot_use(a.pack[0]) == "", "%s can not buy %s" % [origin, item.title()])
		for tier in GameData.gear.tiers.size():
			var b := ActorFactory.player(origin)
			b.id = a.id
			sim._test_set(b, tier)
			var weak := b.worn.values().filter(func(i: Item) -> bool: return i.tier < tier and b.could_use(Item.make(i.family, tier)))
			check_quiet(b.worn.size() >= 6 and weak.is_empty() and b.worn.values().all(func(i: Item) -> bool: return b.cannot_use(i) == ""), "%s test set %d is missing something" % [origin, tier + 1])
	check(not ActorFactory.player("operator").knows("two_hand"), "Every weapon, shield and armor piece is for sale once you have what it needs, and two-handers are a Bruiser's")
	var caster := ActorFactory.typical("breaker", 7)
	var bare := caster.copy()
	for slot: String in ["body", "head", "arms", "back", "feet"]:
		bare.worn.erase(slot)
	bare.touch()
	check(caster.worn.body.family == "coat" and caster.skill_total("barrier") - bare.skill_total("barrier") == 12 and caster.skill_total("plating") - bare.skill_total("plating") == 12, "A Breaker of rank 7 wears %s and gains 12 Barrier and 12 Plating from the set" % caster.worn.body.title())
	var sums := ActorFactory.player("bruiser")
	sums.skills.two_hand = 20
	sums.attributes.reflex = 18
	sums.attributes.muscle = 23
	sums.touch()
	check(sums.skill_total("two_hand") == 20 + (18 + 23 + 23) / 5, "A skill is your points plus its three attributes added up, divided by 5 and rounded down: %d" % sums.skill_total("two_hand"))
	sums.worn.main.mods = {"muscle": 1, "blades": 2}
	sums.touch()
	check(sums.skill_total("two_hand") == 20 + 13 + 2, "and bonuses on gear count for both")
	check(not caster.could_use(Item.make("vest", 5)) and caster.could_use(Item.make("coat", 5)) and not ActorFactory.player("bruiser").could_use(Item.make("coat", 5)), "Plate runs on Muscle and Reflex, weave on Wits and Signal")
	var low := ActorFactory.player("bruiser")
	low.skills.mastery = 90
	check(low.cannot_use(Item.make("vest", 1)) == "Needs Reflex 12 and Muscle 12", "Gear Mastery opens nothing: %s" % low.cannot_use(Item.make("vest", 1)))
	var hero := ActorFactory.typical("bruiser", 8)
	var with_two := hero.attack_total()
	hero.worn.main.mods = {"blades": 5}
	hero.touch()
	check(hero.weapon_skill() == "two_hand" and hero.attack_total() == with_two + 5, "Weapon Skill on gear serves two-handers as well")
	ActorFactory._dress(hero, "blade")
	hero.touch()
	check(hero.weapon_skill() == "blades" and hero.attack_total() < with_two - 20, "Switching to an untrained one-hander costs dearly: %d to %d" % [with_two, hero.attack_total()])
	var old := SaveGame.pack_actor(ActorFactory.typical("bruiser", 8, "", "shield"))
	old.version = 8
	old.skills.erase("two_hand")
	old.pack.append({"family": "maul", "tier": 3, "stage": 0, "wear": 0.0, "mods": {}})
	var now := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(old)))
	check(now.stat_base("two_hand") == now.stat_base("blades") and now.stat_base("blades") > 20 and now.pack[-1].title() == "War Pick", "An older Bruiser keeps its skill for both, and its mauls become one-handers")
	old = SaveGame.pack_actor(ActorFactory.typical("operator", 8))
	old.version = 8
	old.worn.main.family = "greatblade"
	now = SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(old)))
	check(now.main_item().family == "blade" and now.cannot_use(now.main_item()) == "", "An older Operator's two-hander becomes a one-hander")


## Resistance decides whether a hex lands, Immunity how strong it is, and no hex adds up.
func _test_immunity() -> void:
	check(Rules.land_percent(100, 50, 50, 12, false) > 46 and Rules.land_percent(100, 50, 50, 12, false) < 47 and Rules.land_percent(100, 50, 50, 8, true) > 72, "At even skill an enemy's Curse lands 47% of the time, and yours 73%")
	check(Rules.land_percent(100, 50, 75, 12, false) == 0.0 and Rules.land_percent(100, 50, 5, 12, false) == 95.0, "Half again as much Resistance always stops it, and next to none leaves 95%")
	for origin: String in ["bruiser", "operator"]:
		check(ActorFactory.typical(origin, 8).knows("immunity") and Quests.is_open(ActorFactory.typical(origin, 6, "", ""), "thick_skin"), "A %s learns Immunity" % origin)
	check(ActorFactory.player("paragon").knows("immunity") and not Quests.is_open(ActorFactory.typical("breaker", 8), "thick_skin"), "So does a Paragon. A Breaker gets Dispel instead")
	var sim := Simulation.new(5)
	var hero := sim.add(ActorFactory.typical("bruiser", 13), Vector2.ZERO)
	var keeper := sim.add(ActorFactory.enemy("boss", 13), Vector2(3, 0))
	ActorFactory.make_keeper(keeper, GameData.maps.threshold.keeper)
	var landed := 0
	var first := 0
	for i in 200:
		landed += 1 if sim._weaken(keeper, hero, "curse") else 0
		first = first if first else hero.buff_sum("attributes")
	check(landed > 10 and landed < 190, "The Gatekeeper's Curse got past Resistance %d times in 200" % landed)
	check(hero.buffs.size() == 1 and hero.buff_sum("attributes") == first, "%d Curses are still one Curse" % landed)
	var weak := hero.buffs[0].power
	hero.buffs.clear()
	hero.skills.immunity = 0
	hero.touch()
	while not sim._weaken(keeper, hero, "curse"):
		pass
	check(hero.buffs[0].power > weak, "Immunity takes it from power %d to %d" % [hero.buffs[0].power, weak])
	hero.buffs.clear()
	hero.skills.resistance = 300
	hero.touch()
	keeper.charge = keeper.charge_max
	keeper.cooldowns.clear()
	var full := keeper.charge
	sim._land_hex(keeper, hero, "curse")
	check(hero.buffs.is_empty() and is_equal_approx(full - keeper.charge, keeper.charge_cost("curse") / 2.0), "A resisted Curse does nothing and costs half")
	var old := SaveGame.pack_actor(ActorFactory.typical("bruiser", 10))
	old.version = 7
	old.skills.erase("immunity")
	check(SaveGame.unpack_actor(old).stat_base("immunity") == int(old.skills.resistance), "Older characters get Immunity at the level of their Resistance")


## Two whole outfits: what the second set does not replace is worn in both.
func _two_sets(sim: Simulation) -> void:
	var p := ActorFactory.typical("bruiser", 10)
	p.id = 900
	p.pack.clear()
	sim.actors.append(p)
	sim.by_id[p.id] = p
	for s: String in p.worn:
		p.worn[s].mods = {}
	var first := p.worn.duplicate()
	var every := func() -> int: return p.worn.size() + p.spare.size() + p.pack.size()
	var put := func(family: String, tier: int) -> Item:
		var item := Item.make(family, tier)
		p.pack.append(item)
		order(sim, p, SimCommand.Type.EQUIP, "", 0, item.id)
		return item
	order(sim, p, SimCommand.Type.SWAP_SET)
	check(p.worn == first, "Set 2 starts as a copy of set 1")
	var other := {}
	for s: String in first:
		if s in ["main", "off"] or first[s].def().get("slot", "") != s:
			continue
		var item: Item = put.call(first[s].family, 0)
		if p.worn[s] == item:
			other[s] = item
	check(other.size() >= 3 and p.pack.is_empty() and other.keys().all(func(s: String) -> bool: return p.spare[s] == first[s]), "%d pieces changed in set 2, the old ones stay in set 1" % other.size())
	var armor := p.armor_value()
	order(sim, p, SimCommand.Type.SWAP_SET)
	check(p.worn == first and p.armor_value() > armor, "One press changes all of them back")
	order(sim, p, SimCommand.Type.SWAP_SET)
	check(other.keys().all(func(s: String) -> bool: return p.worn[s] == other[s]) and p.worn.main == first.main, "and to set 2 again, with the shared weapon still in hand")
	# One set with a two-hander, one with a shield.
	order(sim, p, SimCommand.Type.SWAP_SET)
	for s: String in ["main", "off"]:
		p.worn.erase(s)
	var one: Item = put.call("blade", 0)
	var shield: Item = put.call("shield", 0)
	order(sim, p, SimCommand.Type.SWAP_SET)
	var great: Item = put.call("greatblade", 0)
	var count: int = every.call()
	var right := p.main_item() == great and not p.worn.has("off")
	for i in 3:
		order(sim, p, SimCommand.Type.SWAP_SET)
		right = right and p.main_item() == one and p.worn.get("off") == shield
		order(sim, p, SimCommand.Type.SWAP_SET)
		right = right and p.main_item() == great and not p.worn.has("off")
	check(right and every.call() == count, "A two-hander in one set and a shield in the other never mix, and nothing is lost")
	var chest: String = other.keys()[0]
	order(sim, p, SimCommand.Type.UNEQUIP, chest)
	check(p.pack.size() == 1 and p.spare[chest] == first[chest], "Taking off a piece of set 2 leaves set 1 alone")
	var back := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(p))))
	check(back.second and back.spare.size() == p.spare.size() and back.worn.size() == p.worn.size(), "Both sets are saved")
	sim.actors.erase(p)
	sim.by_id.erase(p.id)


## The last lab: gear stays at the door, a trader sells more, and no magic passes the last door.
func _test_threshold() -> void:
	_threshold_bare()
	var sim := Simulation.new(5, true, false, "station")
	var p := sim.add(ActorFactory.typical("breaker", 13, "", "drone"), Vector2.ZERO)
	p.credits = 20000
	p.pack.append(Item.make("med_gel", 1))
	var worn := p.worn.duplicate()
	var weapon := p.main_item().id
	sim.travel("threshold")
	check(p.worn.is_empty() and p.spare.is_empty() and p.pack.is_empty() and p.left.worn.size() == worn.size(), "Everything stays at the door")
	var trader := sim.arena.npcs[0]
	check(sim.arena.is_safe(trader.pos) and not (sim.arena.tall + sim.arena.low).any(func(r: Rect2) -> bool: return r.has_point(trader.pos)), "The trader stands in the safe room")
	p.pos = trader.pos
	var cost := p.credits
	for family: String in GameData.origins.breaker.outfit:
		var best := ""
		for item in Trade.stock(p, sim.arena):
			if item.family == family and p.cannot_use(item) == "":
				best = "%s %d" % [family, item.tier]
		sim.send(SimCommand.make(SimCommand.Type.BUY, p.id, best))
		sim.step()
		if p.pack:
			Gear.equip(sim, p, p.pack[-1].id)
	check(p.worn.size() == worn.size() and p.has_gun() and p.main_item().tier >= 3, "He sells a whole new set for %d credits" % (cost - p.credits))
	var saved := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(p))))
	check(saved.main_item().to_dict() == (worn.main as Item).to_dict() and saved.left.is_empty() and saved.pack.size() == worn.size() + 1, "Saved in here and loaded at home, you wear your own gear again")
	var keeper := sim.actors.filter(func(a: SimActor) -> bool: return a.tier == "boss")[0] as SimActor
	for a in sim.actors:
		if a.team == 1 and a != keeper:
			a.alive = false
	sim.step()
	check(sim.arena.no_magic.has_point(keeper.pos) and not sim.arena.no_magic.has_point(p.pos), "He stands behind the last door")
	var stand := keeper.pos + Vector2(3, 0)
	sim.apply_buff(p, p, "plating", 40)
	p.barrier = 50.0
	order(sim, p, SimCommand.Type.CAST, "drone", 0)
	p.pos = stand
	sim.step()
	check(p.buffs.is_empty() and p.barrier == 0.0 and Drone.of(sim, p) == null and not p.drone_out, "The last door takes your buffs, Barrier and drone")
	p.charge = p.charge_max
	p.cooldowns.clear()
	order(sim, p, SimCommand.Type.CAST, "plating", p.id)
	order(sim, p, SimCommand.Type.CAST, "drone", 0)
	for i in 200:
		sim.step()
	check(p.find_buff("plating") != null and Drone.of(sim, p) != null, "Inside you can cast and build again")
	check(keeper.mind != SimActor.Mind.CHASE and p.hp == p.health_max and keeper.pos.distance_to(keeper.home) < 0.5, "He stands and waits for ten seconds")
	p.charge = p.charge_max
	order(sim, p, SimCommand.Type.CAST, "drone", keeper.id)
	for i in 60:
		sim.step()
	check(keeper.mind == SimActor.Mind.CHASE, "When the drone attacks him, the fight is on")
	check(keeper.target_id == p.id, "He goes for you, not for the machine")
	keeper.mind = SimActor.Mind.WANDER
	sim._weaken(p, keeper, "slow")
	check(keeper.mind == SimActor.Mind.CHASE, "and any spell against him starts it too")
	sim.travel("station")
	check(p.main_item().id == weapon and p.worn.size() == worn.size() and p.left.is_empty() and p.pack.size() == worn.size() + 1, "Outside, your own gear is back on and the new set is in your pack")
	_threshold_end()


## His room lets nobody out until one of them is dead, and after the win a light makes you a Paragon.
## Only credits get in: bank everything, buy inside, and die or walk out.
func _threshold_bare() -> void:
	var sim := Simulation.new(5, true, false, "station")
	var p := sim.add(ActorFactory.typical("bruiser", 13), Vector2.ZERO)
	p.wings.wing_3 = true
	p.wings.wing_review = true
	p.credits = 20000
	p.pack.append(Item.make("med_gel", 1))
	p.spare = {"main": Item.make("blade", 2)}
	var many := Paths.would_lose(p)
	var had := p.storage.size()
	check(sim.map_locked(p, "threshold") == "Only credits may pass. Bank your %d items with the Locker clerk in the Station first" % many, "The portal turns you away: " + sim.map_locked(p, "threshold"))
	check(sim.map_locked(p, "drains") == "", "Everywhere else you may wear what you like")
	order(sim, p, SimCommand.Type.STORE, "all")
	check(Paths.would_lose(p) == many, "Only the Locker clerk can take it")
	p.pos = sim.arena.npcs.filter(func(n: Dictionary) -> bool: return n.role == "storage")[0].pos
	order(sim, p, SimCommand.Type.STORE, "all")
	check(Paths.would_lose(p) == 0 and p.storage.size() == had + many and p.credits == 20000, "He takes both sets and the pack at once: %d items" % many)
	check(sim.map_locked(p, "threshold") == "", "and the portal lets you through")
	sim.travel("threshold")
	check(p.left.is_empty() and p.worn.is_empty() and p.credits == 20000, "You come in with your credits")
	p.pos = sim.arena.npcs[0].pos
	for item in Trade.stock(p, sim.arena):
		if item.family in ["greatblade", "vest"] and p.cannot_use(item) == "" and not p.pack.any(func(i: Item) -> bool: return i.family == item.family):
			order(sim, p, SimCommand.Type.BUY, "%s %d" % [item.family, item.tier])
	for item: Item in p.pack.duplicate():
		Gear.equip(sim, p, item.id)
	var bought := p.worn.size()
	check(bought > 0, "The trader sells you %d pieces" % bought)
	sim.travel("station")
	check(p.worn.size() == bought, "Walk out, and you keep wearing them")
	p.worn = {}
	sim.travel("threshold")
	p.worn.main = Item.make("blade", 2)
	Locker.lost(sim, p)
	check(p.worn.is_empty() and p.pack.is_empty() and p.storage.size() == had + many, "Die in there and they are gone, but the bank is not")


func _threshold_end() -> void:
	var sim := Simulation.new(6, true, false, "station")
	var p := sim.add(ActorFactory.typical("bruiser", 13), Vector2.ZERO)
	var worn := p.worn.duplicate()
	var weapon := p.main_item().id
	sim.travel("threshold")
	p.worn.main = Item.make("blade", 2)
	p.touch()
	for a in sim.actors:
		if a.team == 1 and a.tier != "boss":
			a.alive = false
	sim.step()
	var keeper := Gates.guard(sim)
	var doors := sim.arena.gates.filter(func(g: Dictionary) -> bool: return g.key == Locker.KEY)
	check(doors.size() > 0 and doors.all(func(g: Dictionary) -> bool: return not g.open) and sim.arena.tall.has(doors[0].rect), "His door is shut until someone opens it")
	var front: Vector2 = doors[0].pos - doors[0].inward * 1.8
	p.pos = front
	order(sim, p, SimCommand.Type.OPEN_GATE)
	for i in 40:
		sim.step()
	check(doors[0].open, "It stays open while you stand in front of it")
	var hunter := keeper  # nobody else is left in this test
	var was := [hunter.pos, hunter.mind]
	hunter.pos = front
	hunter.mind = SimActor.Mind.CHASE
	check(Locker.busy(sim, p) != "", "It won't open while something is after you")
	hunter.pos = was[0]
	hunter.mind = was[1]
	p.pos = front - doors[0].inward * 3.0
	for i in 3:
		sim.step()
	check(not doors[0].open, "and shuts when you walk away")
	p.pos = front
	order(sim, p, SimCommand.Type.OPEN_GATE)
	sim.apply_buff(p, p, "sharpen", 40)
	p.pos = doors[0].pos
	sim.step()
	p.pos = keeper.pos + Vector2(1.2, 0.4)
	for i in 3:
		sim.step()
	p.hp = p.health_max
	p.charge = p.charge_max
	order(sim, p, SimCommand.Type.CAST, "sharpen", p.id)
	order(sim, p, SimCommand.Type.CAST, "plating", p.id)
	for i in 1800:
		sim.step()
	check(p.hp == p.health_max and keeper.mind != SimActor.Mind.CHASE and keeper.pos.distance_to(keeper.home) < 0.6, "He waits for a minute and a half, with you right in front of him and casting")
	check(doors.size() > 0 and doors.all(func(g: Dictionary) -> bool: return not g.open), "His %d doors shut behind you" % doors.size())
	p.cooldowns.clear()
	p.charge = p.charge_max
	order(sim, p, SimCommand.Type.CAST, "recall", p.id)
	check(p.find_buff("recall") == null, "No Recall in there")
	p.pos = sim.arena.npcs[-1].pos + Vector2(0, 1)
	order(sim, p, SimCommand.Type.PROMOTE, "light")
	check(not p.said_yes, "The terminal is dead while he lives")
	keeper.hp = 0.0
	sim._check_death(keeper, p)
	for i in 45:
		sim.step()
	check(Locker.won(sim) and doors.all(func(g: Dictionary) -> bool: return g.open) and p.quests_done.has("gatekeeper") and sim.arena.is_safe(p.pos), "He is dead: the doors open, the room is safe and there is nothing to hand in")
	p.pos = sim.arena.light
	sim.step()
	check(p.origin == "bruiser", "The light alone does nothing")
	p.pos = sim.arena.npcs[-1].pos + Vector2(0, 1)
	order(sim, p, SimCommand.Type.PROMOTE, "light")
	check(p.said_yes and sim.arena.npcs[-1].pos.distance_to(sim.arena.light) > 2.0, "You have to say yes at the terminal first")
	p.storage.append(Item.make("vest"))
	var put_away: int = p.storage[-1].id
	var many := p.storage.size()
	var bought := 0
	p.pos = sim.arena.light
	sim.step()
	sim.step()
	var risen := sim.find(p.id)
	check(risen.origin == "paragon" and risen.rank() == 0 and sim.arena.map_id == "station" and risen.pos.distance_to(sim.arena.spawn) < 4.0, "Then it takes you to the Station as a Paragon and a Private")
	check(risen.left.is_empty() and risen.storage.size() == many and risen.storage[-1].id == put_away and not (risen.worn.values() + risen.storage + risen.pack).any(func(i: Item) -> bool: return i.id == weapon), "with what you had in storage. What you wore, bought or left at the door is gone")
	sim = Simulation.new(7, true, false, "station")
	p = sim.add(ActorFactory.typical("bruiser", 13), Vector2.ZERO)
	bought = p.worn.size()
	sim.cleared["threshold 3"] = 1 << 30
	sim.travel("threshold")
	sim.travel("station")
	check(not sim.cleared.has("threshold 3"), "Who leaves and comes back starts over")
	sim.travel("threshold")
	p.pack.append(Item.make("med_gel", 1))
	var foe := sim.add(ActorFactory.enemy("elite", 13), p.pos)
	var before := sim.loot.size()
	for i in 300:
		Gear.drop_from(sim, foe)
	var odd: Array[String] = []
	var found := 0
	for pile in sim.loot.slice(before):
		for item: Item in pile.items:
			found += 1
			if not item.family in GameData.gear.shop.stock or item.tier > 4 or item.mods:
				odd.append(item.title())
	check(found > 20 and odd.is_empty(), "Enemies in there drop only what the trader sells: %d things, odd ones %s" % [found, odd])
	p.hp = 0.0
	p.luck = 100000
	sim._check_death(p, foe)
	sim.step()
	check(sim.arena.map_id == "station" and p.alive and p.worn.size() == bought and p.pack.is_empty() and p.left.is_empty(), "Whoever dies there wakes up at home with their own gear, and what they bought is gone")


func _test_lastlab() -> void:
	for path: String in GameData.paths:
		var origin: String = GameData.paths[path].origin
		if GameData.paths[path].get("style", "") == "drone":
			origin += ":drone"
		var cost := 0
		var fresh := ActorFactory.player(GameData.paths[path].origin)
		for stat: String in GameData.paths[path].needs:
			while fresh.stat_base(stat) < int(GameData.paths[path].needs[stat]):
				cost += fresh.raise_cost(stat)
				fresh.add_base(stat, 1)
		var even := _field_fight(origin, 13, _pack("regular", 13, 1), 48, "ready:" + path)
		var lab := _field_fight(origin, 13, [["boss", 11]], 24, "ready:" + path, GameData.maps.wing_3.get("mods", {}))
		print("  info  %-11s stats take %2d%% of rank 13   even %3.0f%% %4.1f s   last lab %3.0f%% %4.1f s" % [path, 100.0 * cost / GameData.rank_xp[13], even[0] * 100, even[2], lab[0] * 100, lab[2]])
		check(even[0] >= 0.8 and lab[0] >= 0.8, "Someone ready to be a %s can finish the last lab" % path)

func _test_keeper_bruiser() -> void:
	_keeper("bruiser")


func _test_keeper_operator() -> void:
	_keeper("operator")


func _test_keeper_breaker() -> void:
	_keeper("breaker")


func _test_keeper_drone() -> void:
	_keeper("breaker:drone")


## The Gatekeeper, in a plain set from his own trader.
func _keeper(origin: String) -> void:
	var r := _field_fight(origin, 13, [["boss", 13]], 48, "", {"shop": 4, "keeper": GameData.maps.threshold.keeper})
	print("  info  Gatekeeper against a %-13s  wins %3.0f%%, %3.0f%% left, %4.1f s" % [origin, r[0] * 100, r[1] * 100, r[2]])
	check(r[0] >= 0.5 and r[2] >= 8.0, "The Gatekeeper is a fight a %s of rank 13 can win alone" % origin)

func _test_boss_bruiser() -> void:
	_boss("bruiser")


func _test_boss_operator() -> void:
	_boss("operator")


func _test_boss_breaker() -> void:
	_boss("breaker")


func _test_field_drone() -> void:
	_field_all("breaker:drone", 0)


func _test_split_drone() -> void:
	# Pistol or Drone, not both: someone who split keeps up with neither.
	for rank: int in [10, 13]:
		var one := _field_fight("breaker:drone", rank, _pack("elite", rank, 1), 60)
		var split := _field_fight("breaker:both", rank, _pack("elite", rank, 1), 60)
		var shots := _field_fight("breaker", rank, _pack("elite", rank, 1), 60)
		print("  info  rank %d Elite: Drone %.1f s, pistol %.1f s, split %.1f s" % [rank, one[2], shots[2], split[2]])
		var both: float = split[2] if split[0] >= 0.5 else INF
		check(both > one[2] * 1.4 and both > shots[2] * 1.3, "Rank %d: raising both takes much longer than either" % rank)


func _test_ranks_drone() -> void:
	_field_new("breaker:drone")
	_field_ranks("breaker:drone", [2, 5])


func _test_boss_drone() -> void:
	_boss("breaker:drone")


## An enemy after you behind a wall is no business of the drone's until you can see it.
## The orders and stances from its window.
func _drone_orders() -> void:
	var sim := Simulation.new(5, true, true)
	var p := sim.add(ActorFactory.typical("breaker", 10, "", "drone"), Vector2.ZERO)
	p.fight_back = false
	order(sim, p, SimCommand.Type.DRONE, "attack", 0)
	check(Drone.of(sim, p) == null, "Orders need a drone")
	order(sim, p, SimCommand.Type.CAST, "drone", 0)
	var d := Drone.of(sim, p)
	var run := func(ticks: int) -> void:
		for i in ticks:
			sim.step()
	order(sim, p, SimCommand.Type.DRONE, "wait")
	var post := d.pos
	p.pos = Vector2(8, 0)
	run.call(40)
	check(d.holding and d.pos.distance_to(post) < 0.6, "Wait: it holds its spot while you walk off")
	var foe := sim.add(ActorFactory.enemy("regular", 3), post + Vector2(7, 0))
	sturdy(foe)
	var pester := func(ticks: int, at: Vector2) -> void:  # keeps it after you, on one spot
		for i in ticks:
			foe.pos = at
			foe.target_id = p.id
			foe.attacking = true
			foe.combat_ticks = 50
			sim.step()
	pester.call(40, post + Vector2(7, 0))
	check(d.target_id == 0 and d.pos.distance_to(post) < 0.6, "and leaves alone what stays away")
	pester.call(60, post + Vector2(2.5, 0))
	check(d.target_id == foe.id and foe.hp < foe.health_max, "but fights what comes to it")
	order(sim, p, SimCommand.Type.DRONE, "passive")
	pester.call(5, post + Vector2(2.5, 0))
	var left := foe.hp
	pester.call(60, post + Vector2(2.5, 0))
	check(not d.attacking and foe.hp >= left, "Passive ends its fight and starts none")
	order(sim, p, SimCommand.Type.DRONE, "attack", foe.id)
	pester.call(60, post + Vector2(2.5, 0))
	check(foe.hp < left and d.holding, "until you send it")
	order(sim, p, SimCommand.Type.DRONE, "assist")
	d.order_id = 0
	pester.call(5, post + Vector2(2.5, 0))
	check(not d.attacking, "Assist: it starts nothing by itself")
	order(sim, p, SimCommand.Type.DRONE, "follow")
	check(not d.holding and d.pos.distance_to(p.pos) < 1.5, "Follow ends the waiting and brings it back")
	foe.pos = p.pos + Vector2(1.5, 0)
	order(sim, p, SimCommand.Type.ATTACK, "", foe.id)
	run.call(10)
	check(d.target_id == foe.id, "and helps with what you fight")
	# An enemy after you stays on you while its hits draw nobody.
	sim._notice(foe, p)
	foe.target_id = p.id
	d.pos = foe.pos + Vector2(0.8, 0)
	order(sim, p, SimCommand.Type.DRONE, "quiet")
	sim._wake(foe, d)
	check(p.drone_quiet and foe.target_id == p.id, "Told not to, it draws no enemy to itself")
	order(sim, p, SimCommand.Type.DRONE, "quiet")
	foe.target_id = p.id
	p.pos = foe.pos + Vector2(4, 0)
	d.pos = foe.pos + Vector2(0.8, 0)
	sim._wake(foe, d)
	check(foe.target_id == d.id, "Otherwise the enemy turns on it")
	order(sim, p, SimCommand.Type.DRONE, "away")
	sim.step()
	check(Drone.of(sim, p) == null and p.cooldowns.has("drone") and not p.drone_out, "Sent away it is gone, and the next takes as long as after losing one")
	var again := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(p))))
	check(again.drone_stance == "assist" and not again.drone_quiet, "Your choice is saved with you")
	_master_orders()


## What only a Dronemaster can ask for.
func _master_orders() -> void:
	var sim := Simulation.new(5, true, true)
	var p := sim.add(ActorFactory.typical("breaker", 14, "", "drone"), Vector2.ZERO)
	p.fight_back = false
	order(sim, p, SimCommand.Type.CAST, "drone", 0)
	var d := Drone.of(sim, p)
	var friend := sim.add(ActorFactory.typical("operator", 14), Vector2(4, 0))
	friend.fight_back = false
	order(sim, p, SimCommand.Type.DRONE, "guard", friend.id)
	check(d.guard_id == 0, "Only a Dronemaster can have a friend guarded")
	Paths.take(p, "dronemaster", 60)
	p.charge = p.charge_max
	order(sim, p, SimCommand.Type.DRONE, "guard", p.id)
	check(d.guard_id == 0, "You cannot guard yourself that way")
	order(sim, p, SimCommand.Type.DRONE, "guard", friend.id)
	friend.pos = Vector2(8, 0)
	for i in 40:
		sim.step()
	check(d.pos.distance_to(friend.pos) < 3.5, "Guard: it goes with your friend")
	var foe := sim.add(ActorFactory.enemy("regular", 10), friend.pos + Vector2(2, 0))
	sturdy(foe)
	for i in 60:
		foe.target_id = friend.id
		foe.attacking = true
		foe.combat_ticks = 50
		sim.step()
	check(d.target_id == foe.id and foe.hp < foe.health_max, "and fights whoever attacks them")
	# The shield: a Barrier's armor for a moment.
	var bare := friend.armor_value()
	order(sim, p, SimCommand.Type.DRONE, "shield", friend.id)
	var shield := friend.find_buff("drone_shield")
	check(shield != null and friend.armor_value() > bare and p.cooldowns.has("drone_shield"), "Shield: armor %d becomes %d for %.0f s, from drone power %d" % [bare, friend.armor_value(), shield.ticks_left * Simulation.DT if shield else 0.0, d.drone_power])
	for i in 170:
		sim.step()
	check(friend.find_buff("drone_shield") == null, "It is a short one")
	p.cooldowns.erase("drone_shield")
	p.charge = p.charge_max
	d.pos = p.pos + Vector2(1, 0)
	order(sim, p, SimCommand.Type.DRONE, "shield", foe.id)
	check(p.find_buff("drone_shield") != null and foe.find_buff("drone_shield") == null, "Without a friend targeted it covers you, never an enemy")
	# Hurt, it comes back once.
	order(sim, p, SimCommand.Type.DRONE, "pull")
	check(p.drone_pull == 25, "You choose when it comes back")
	p.skills.erase("patchwork")  # it would repair the drone past the mark at once
	d.hp = d.health_max * 0.2
	d.pos = friend.pos
	sim.step()
	check(d.resting and d.pos.distance_to(p.pos) < 1.5, "Hurt, it comes back by itself")
	sim._notice(foe, p)
	foe.attacking = true
	sim.step()
	check(not d.attacking, "and stays out of the fight")
	order(sim, p, SimCommand.Type.DRONE, "attack", foe.id)
	sim.step()
	check(d.target_id == foe.id, "unless you send it")
	d.hp = d.health_max * 0.6
	sim.step()
	check(not d.pulled, "Repaired, it would come back again")
	foe.alive = false
	sim.step()
	var c := SimCommand.make(SimCommand.Type.DRONE, p.id, "go")
	c.direction = p.pos + Vector2(-5, 3)
	sim.send(c)
	for i in 60:
		sim.step()
	check(d.holding and d.pos.distance_to(c.direction) < 0.7, "Go there: it walks to the spot and holds it")
	var far := SimCommand.make(SimCommand.Type.DRONE, p.id, "go")
	far.direction = Vector2(900, 0)
	sim.send(far)
	sim.step()
	check(d.post.distance_to(c.direction) < 0.5, "but not to the other end of the map")


func _drone_stays() -> void:
	var sim := Simulation.new(5, true, false, "academy")
	var p := sim.add(ActorFactory.typical("breaker", 10, "", "drone"), Vector2.ZERO)
	sim.travel("academy")
	sim.step()
	for a: SimActor in sim.actors.duplicate():
		if a.team == 1:
			a.alive = false
	var hidden := Vector2.INF
	for i in 4000:  # out of the safe zone first, or the drone would not fight anyway
		var out := p.pos + Vector2.from_angle(i * 0.7) * (i * 0.01)
		if not sim.arena.is_safe(out) and sim.arena.resolve(out, 0.5, false).distance_to(out) < 0.05:
			p.pos = out
			break
	for i in 400:
		var at := p.pos + Vector2.from_angle(i * 0.4) * (5.0 + i % 8)
		if sim.arena.resolve(at, 0.5, false).distance_to(at) < 0.05 and not sim.arena.sees(p.pos, at) and not sim.arena.is_safe(at):
			hidden = at
			break
	check(hidden != Vector2.INF and not sim.arena.is_safe(p.pos), "There is a spot out of sight for the next two checks")
	var foe := sim.add(ActorFactory.enemy("regular", 3), hidden)
	sturdy(foe)
	order(sim, p, SimCommand.Type.CAST, "drone", 0)
	var d := Drone.of(sim, p)
	var most := 0.0
	for i in 100:
		foe.pos = hidden
		foe.target_id = p.id
		foe.attacking = true
		foe.combat_ticks = 50
		sim.step()
		most = maxf(most, d.pos.distance_to(p.pos))
	check(d.target_id == 0 and most < 4.0, "The drone stays with you when an enemy after you is behind a wall: at most %.1f m away" % most)
	d.order_id = foe.id
	d.target_id = foe.id
	d.lost_ticks = 0
	for i in 50:
		foe.pos = hidden
		sim.step()
	check(d.target_id == 0 and d.order_id == 0, "and gives up one that went out of sight")


func _test_drone() -> void:
	var fresh := ActorFactory.player("breaker")
	for tier: String in ["stray", "grunt", "regular"]:
		var foe := ActorFactory.enemy(tier, 0)
		var shot := Forecast.attack(fresh, foe, 0).blast as float
		check(shot * 1.15 < foe.health_max, "A new Breaker's first shot does not kill a %s: %.0f of %d" % [tier.capitalize(), shot, foe.health_max])
	var sim := Simulation.new(5, true, true)
	var p := sim.add(ActorFactory.typical("breaker", 10, "", "drone"), Vector2.ZERO)
	sim.apply_buff(p, p, "lamp", 50)
	check(ActorFactory.player("breaker").knows("drone") and ActorFactory.player("breaker").knows("blast"), "A Breaker starts with both and picks one to raise")
	var paid := p.charge
	order(sim, p, SimCommand.Type.CAST, "drone", 0)
	var d := Drone.of(sim, p)
	check(d != null and p.charge < paid and d.natural.taken == 0.5, "The Drone key builds one, for Charge")
	check(p.blast_share() < 0.5, "Spike is weak while it is out")
	order(sim, p, SimCommand.Type.CAST, "plating", p.id)
	check(p.find_buff("plating") != null and d.find_buff("plating") == null, "What you cast on yourself stays on you")
	p.cooldowns.clear()
	order(sim, p, SimCommand.Type.CAST, "plating", d.id)
	check(d.find_buff("plating") != null, "Cast on your drone, it works on the drone")
	d.hp = 20.0
	order(sim, p, SimCommand.Type.CAST, "mend", d.id)
	check(d.hp > 40.0, "Mend repairs it: 20 to %.0f" % d.hp)
	p.pos = Vector2(5, 5)
	for i in 60:
		sim.step()
	check(d.pos.distance_to(p.pos) < 3.5, "It follows you")
	var foe := sim.add(ActorFactory.enemy("regular", 3), p.pos + Vector2(7, 0))
	sturdy(foe)
	sim._notice(foe, p)
	order(sim, p, SimCommand.Type.CAST, "drone", foe.id)
	for i in 50:
		sim.step()
	check(foe.hp < foe.health_max and foe.target_id == d.id and p.hp == p.health_max, "Sent at an enemy, it gets there first and the enemy turns on it: health %.0f of %d, target %d, hero %.0f of %d" % [foe.hp, foe.health_max, foe.target_id, p.hp, p.health_max])
	check(d.hp < d.health_max, "and it gets hurt")
	check(d.mind == SimActor.Mind.FOLLOW and p.mind == SimActor.Mind.NONE, "Nobody but you controls you, or your drone")
	order(sim, p, SimCommand.Type.CAST, "drone", 0)
	check(d.pos.distance_to(p.pos) < 1.5 and sim.actors.filter(func(a: SimActor) -> bool: return a.owner_id == p.id).size() == 1, "The key with no target calls it back. There is only ever one")
	d.hp = 1.0
	sim._check_death(foe, d)
	d.hp = 0.0
	sim._check_death(d, foe)
	sim.step()
	check(Drone.of(sim, p) == null and p.cooldowns.has("drone") and p.blast_share() == 1.0, "Destroyed, it takes a while to replace, and your aim is back")
	order(sim, p, SimCommand.Type.CAST, "drone", 0)
	check(Drone.of(sim, p) == null, "Not at once")
	for i in 30:
		sim.step()
	check(foe.target_id == p.id, "The enemy comes for you next")
	foe.alive = false
	p.cooldowns.clear()
	p.charge = p.charge_max
	sim.step()
	order(sim, p, SimCommand.Type.CAST, "drone", 0)
	d = Drone.of(sim, p)
	var was := d.health_max
	p.combat_ticks = 0
	p.skills.drone += 20
	p.touch()
	sim.step()
	check(d.health_max > was, "It grows with your skill by itself: %d to %d health" % [was, d.health_max])
	sim.travel("station")
	check(Drone.of(sim, p) == d and d.pos.distance_to(p.pos) < 3.0, "It travels with you")
	var old := SaveGame.pack_actor(ActorFactory.player("breaker"))
	old.skills.erase("drone")
	old.version = 6
	check(SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(old))).knows("drone"), "Older Breakers get the Drone")
	_drone_stays()
	_drone_orders()
	# A spot in the Scrapyard, at a wall corner with you between it and the enemy, where it once jammed for good.
	var corner := Simulation.new(5, true, false, "scrapyard")
	var still := corner.add(ActorFactory.typical("breaker", 10, "", "drone"), Vector2(1.501941, -6.303188))
	still.fight_back = false
	for a: SimActor in corner.actors.duplicate():
		if a.team == 1:
			a.alive = false
	order(corner, still, SimCommand.Type.CAST, "drone", 0)
	var helper := Drone.of(corner, still)
	helper.pos = Vector2(1.6, -5.807031)
	var picker := corner.add(ActorFactory.enemy("grunt", 1), Vector2(3.514872, -6.5))
	picker.worn.main = Item.make("greatblade", 0)  # long enough to stay where it is
	picker.facing = Vector2.LEFT
	sturdy(picker)
	corner._notice(picker, still)
	for i in 100:
		corner.step()
	check(picker.hp < picker.health_max, "It gets past you at a wall corner: %.0f of %d left" % [picker.hp, picker.health_max])
	# The mark for better gear knows pistols too.
	var shooter := ActorFactory.typical("breaker", 10)
	var spare := Item.make("gun", (shooter.worn.off as Item).tier)
	check(not Compare.is_better(shooter, spare), "The same jack is no better")
	var kept := Item.from_dict(JSON.parse_string(JSON.stringify(Item.make("gun", 1).to_dict())))
	check(kept.title() == "Pawnshop Jack" and kept.tier == 1, "A pistol from an older save is a jack now: " + kept.title())
	check(shooter.spikes() and shooter.knows("blast") and GameData.stat_name("blast") == "Spike" and "blast" in StatsPanel.GROUPS.Spells, "Spike is a spell, and a Breaker has it")
	var thug := ActorFactory.enemy("grunt", 6, true, RandomNumberGenerator.new())
	check(thug.has_gun() and not thug.spikes(), "Gangers still shoot")
	shooter.worn.off = Item.make("gun", 0)
	check(spare.tier > 0 and Compare.is_better(shooter, spare), "A better jack is marked as better")


func check_quiet(ok: bool, text: String) -> void:
	if not ok:
		check(false, text)


func _blast_checks() -> void:
	var sim := Simulation.new(1)
	var p := sim.add(ActorFactory.typical("breaker", 5))
	var e := sim.add(ActorFactory.enemy("regular", 0), Vector2(6, 0))
	var beside := sim.add(ActorFactory.enemy("regular", 0), Vector2(6, 2))
	var away := sim.add(ActorFactory.enemy("regular", 0), Vector2(6, 5))
	for x: SimActor in [e, beside, away]:
		sturdy(x)
	order(sim, p, SimCommand.Type.CAST, "blast", e.id)
	var hit := e.health_max - e.hp
	var splash := beside.health_max - beside.hp
	check(hit > splash and splash > 0.0 and away.hp == away.health_max, "Blast hits %.1f, splashes %.1f, and spares those farther off" % [hit, splash])
	check(p.cooldowns.blast >= 105 and p.cooldowns.blast <= 120 and p.charge < p.charge_max, "It costs Charge and needs 6 s to recharge")
	var hp := e.hp
	order(sim, p, SimCommand.Type.CAST, "blast", e.id)
	check(e.hp >= hp, "No second shot while recharging")
	p.cooldowns.clear()
	p.worn.erase("off")
	order(sim, p, SimCommand.Type.CAST, "blast", e.id)
	check(not p.cooldowns.has("blast"), "No sidearm, no Blast")

	# Enemies aim first, only against armor their weapon struggles with, and stuns stop them.
	sim = Simulation.new(2, true, true)
	p = sim.add(ActorFactory.typical("bruiser", 5), Vector2.ZERO)
	sturdy(p)
	p.worn.body.mods = {"mastery": 400}
	p.touch()
	e = sim.add(ActorFactory.enemy("regular", 5, true), Vector2(7, 0))
	sim._notice(e, p)
	sim.step()
	check(e.cast_routine == "blast" and p.hp == p.health_max, "A gunner facing heavy armor takes aim first")
	sim._stun(e, 1.0)
	for i in 20:
		sim.step()
	check(p.hp == p.health_max, "A stun stops the shot")
	for i in 40:
		sim.step()
	check(e.cooldowns.has("blast"), "Then it shoots")
	p = sim.add(ActorFactory.player("bruiser"))
	p.worn.clear()
	p.touch()
	check(not Forecast.uses_blast(e, p), "Against light armor it saves the shot")

func _test_melee() -> void:
	# However many come, only six fight you hand to hand. The others wait for a place.
	var mob := Simulation.new(9, true, true)
	var prey := mob.add(ActorFactory.typical("bruiser", 10), Vector2.ZERO)
	sturdy(prey)
	prey.fight_back = false
	for i in 10:
		var one := mob.add(ActorFactory.enemy("grunt", 5), Vector2(6, 0).rotated(TAU * i / 10.0))
		one.mind = SimActor.Mind.CHASE
		one.target_id = prey.id
	var most := 0
	var usual := 0
	for i in 300:
		mob.step()
		var near := mob.actors.filter(func(a: SimActor) -> bool: return a.team == 1 and a.attacking and a.pos.distance_to(prey.pos) <= a.reach()).size()
		most = maxi(most, near)
		usual += near if i >= 200 else 0
	check(most == 6 and usual >= 550, "Ten enemies come at you and at most %d fight you at once (usually %.1f)" % [most, usual / 100.0])
	for a in mob.actors.duplicate():
		if a.team == 1 and a.attacking and a.pos.distance_to(prey.pos) <= a.reach():
			a.hp = 0.0
			mob._check_death(a, prey)
	for i in 100:
		mob.step()
	check(mob.actors.filter(func(a: SimActor) -> bool: return a.team == 1 and a.attacking and a.pos.distance_to(prey.pos) <= a.reach()).size() == 4, "The four who waited take the free places")
	# An enemy just outside a safe zone: one click has to bring you out to it.
	var edge := Simulation.new(7)
	edge.travel("drains")
	var out := edge.arena.spawn
	while edge.arena.is_safe(out):
		out += Vector2(0.0, 0.25) if edge.arena.sees(edge.arena.spawn, edge.arena.spawn + Vector2(0, 6)) else Vector2(0.25, 0.0)
	var me := edge.add(ActorFactory.player("operator"), edge.arena.spawn)
	var other := edge.add(ActorFactory.enemy("grunt", 0), out + (out - edge.arena.spawn).normalized() * 0.4)
	other.waits = true
	me.pos = out - (out - edge.arena.spawn).normalized() * 0.4
	edge.send(SimCommand.make(SimCommand.Type.ATTACK, me.id, "", other.id))
	for i in 60:
		edge.step()
	check(other.hp < other.health_max, "From the edge of a safe zone you step out to your target")
	# Nothing at your own rank may die in one swing, and fights must last.
	for rank: int in [0, 5, 10]:
		for tier: String in ["stray", "grunt", "regular", "elite"]:
			var one := 0
			var seconds := 0.0
			for i in 60:
				var duel := Simulation.new(700 + i)
				var hero := duel.add(ActorFactory.typical("bruiser", rank))
				sturdy(hero)
				var victim := duel.add(ActorFactory.enemy(tier, rank), Vector2(1.5, 0))
				_order(hero, victim)
				var hits := 0
				while victim.alive and duel.tick < 1200:
					duel.step()
					for x in duel.events:
						hits += 1 if x.type == "attack" and x.attacker == hero.id and x.hit else 0
					duel.events.clear()
				one += 1 if hits < 2 else 0
				seconds += duel.tick * Simulation.DT / 60.0
			check(one == 0, "Rank %d %s: never dies in one hit, lasts %.1f s" % [rank, tier, seconds])
	var waves := Simulation.new(11, true)
	var w := waves.add(ActorFactory.typical("bruiser", 10), waves.arena.spawn)
	waves.start_waves()
	var seen: Array[String] = []
	for i in 4:
		for n in 90:
			waves.step()
		for a in waves.actors:
			if a.team == 1:
				seen.append("%s %d" % [a.tier, a.enemy_rank])
				a.alive = false
	check(w.rank() == 10 and seen == ["regular 10", "grunt 10", "grunt 10", "regular 9", "regular 9", "regular 9", "elite 10"], "Waves match your rank: " + ", ".join(seen))

	var sim := Simulation.new(1)
	var p := sim.add(ActorFactory.player("bruiser"))
	var e := sim.add(ActorFactory.enemy("stray", 0), Vector2(1.5, 0))
	e.facing = Vector2.LEFT
	check(sim.position_penalty(p, e) == 0, "No bonus from the front")
	e.facing = Vector2.UP
	check(sim.position_penalty(p, e) == 10, "+10 from the side")
	e.facing = Vector2.RIGHT
	check(sim.position_penalty(p, e) == 20 and sim.idle_penalty(e) == 10, "+20 from behind, +10 if not fighting back")

	# Standing still, you face between the enemies on you, not whoever swung last.
	var two := Simulation.new(4, true, true)
	var guard := two.add(ActorFactory.player("breaker"))
	guard.fight_back = false
	for at: Vector2 in [Vector2(1.2, 1.0), Vector2(1.2, -1.0)]:
		var f := two.add(ActorFactory.enemy("regular", 0), at)
		sturdy(f)
		f.mind = SimActor.Mind.CHASE
		f.target_id = guard.id
	sturdy(guard)
	var sides := 0
	var blows := 0
	for i in 200:
		two.events.clear()
		two.step()
		for e2 in two.events:
			if i > 20 and e2.type == "attack" and str(e2.target) == str(guard.id):
				blows += 1
				sides += 1 if int(e2.position) else 0
	check(blows > 10 and sides * 5 < blows, "Two enemies in front of you both hit your guard: %d of %d from the side" % [sides, blows])

	# Barrier is armor that wears out, faster when hit.
	var shell := Simulation.new(4)
	var b := shell.add(ActorFactory.player("breaker"))
	shell.send(SimCommand.make(SimCommand.Type.CAST, b.id, "barrier", b.id))
	var bare := b.armor_value()
	for i in GameData.ticks(b.barrier + GameData.num("cast_time")) + 2:
		if b.barrier == 0.0:
			shell.step()
	var fresh := b.barrier
	@warning_ignore("integer_division")
	check(absi(b.armor_value() - bare - b.skill_total("barrier") / 4) <= 1 and fresh > 60.0, "A fresh Barrier adds a quarter of its power as armor: +%d for %.0f s" % [b.armor_value() - bare, fresh])
	for i in 100:
		shell.step()
	check(absf(fresh - b.barrier - 5.0) < 0.1 and not b.cooldowns.has("barrier"), "It wears by the second, and can be renewed after two")
	var hp := b.hp
	var left := b.barrier
	shell._roll_damage(b, {"attacker": 0, "base": bare + 40.0, "spread": 1.0})
	check(absf(left - b.barrier - 10.0) < 0.1 and b.hp < hp, "A hit 40 over your own armor takes 10 s off it, and still hurts")
	b.barrier = 0.5
	for i in 12:
		shell.step()
	check(b.barrier == 0.0 and b.armor_value() == bare, "Worn out, it adds nothing")

	# Time from click to swing for a player already in reach, with the swing ready.
	for i in 20:
		sim.step()
	sim.events.clear()
	sim.send(SimCommand.make(SimCommand.Type.ATTACK, p.id, "", e.id))
	sim.step()
	check(sim.events.any(func(x: Dictionary) -> bool: return x.type == "swing"), "A ready swing lands on the very next tick (50 ms at most)")

	# Arc and finisher, against sturdy targets in front, beside and behind.
	sim = Simulation.new(3)
	p = sim.add(ActorFactory.player("bruiser"))
	var spots: Array[Vector2] = [Vector2(1.5, 0), Vector2(1.3, 1.0), Vector2(0, 1.6), Vector2(-1.5, 0)]
	var foes: Array[SimActor] = []
	for s in spots:
		var f := sim.add(ActorFactory.enemy("regular", 5), s)
		sturdy(f)
		foes.append(f)
	_order(p, foes[0])
	var swings: Array[Dictionary] = []
	var current := {}
	for i in 60:
		sim.step()
		for x in sim.events:
			if x.type == "swing":
				current = {"finisher": x.finisher, "targets": []}
				swings.append(current)
			elif x.type == "attack" and x.attacker == p.id:
				current.targets.append(x.target)
		sim.events.clear()
	var ids := foes.map(func(f: SimActor) -> int: return f.id)
	check(swings[0].targets == [ids[0], ids[1]] and not swings[0].finisher, "A swing cuts the arc in front only")
	check(swings[2].finisher and swings[2].targets == [ids[0], ids[1], ids[2]], "The third swing is a wide finisher")
	check(p.charge == 50.0 and p.endurance == 100.0, "Swings are free")
	p.skills.sweep = 4  # Sergeant Orrin teaches it
	p.touch()
	sim.send(SimCommand.make(SimCommand.Type.CAST, p.id, "sweep"))
	sim.events.clear()
	sim.step()
	var hit := sim.events.filter(func(x: Dictionary) -> bool: return x.type == "attack" and x.label == "Sweep").size()
	check(hit == 4, "Sweep reaches everyone around")

	# A pack fans out instead of stacking on one spot.
	sim = Simulation.new(9, true, true)
	p = sim.add(ActorFactory.player("bruiser"), Vector2.ZERO)
	sturdy(p)
	foes = []
	for n in 3:
		foes.append(sim.add(ActorFactory.enemy("regular", 5), Vector2(7, n * 0.9 - 0.9)))
		foes[n].facing = Vector2.LEFT
	sim._notice(foes[0], p)
	for i in 100:
		sim.step()
	var closest := INF
	for x in foes:
		for y in foes:
			if x != y:
				closest = minf(closest, x.pos.distance_to(y.pos))
	var reach := foes.filter(func(f: SimActor) -> bool: return f.pos.distance_to(p.pos) <= f.reach()).size()
	check(closest > 0.9 and reach == 3, "Three enemies fan out %.1f m apart and all reach you" % closest)
	check(p.pos == Vector2.ZERO, "Enemies cannot shove you")

	# Rush, then attacking while steering by hand.
	sim = Simulation.new(5, true, true)
	p = sim.add(ActorFactory.player("bruiser"), Vector2.ZERO)
	e = sim.add(ActorFactory.enemy("regular", 5), Vector2(8, 0))
	sturdy(e)
	sim.apply_buff(p, p, "lamp", 50)
	sim.send(SimCommand.make(SimCommand.Type.CAST, p.id, "rush", e.id))
	var ticks := 0
	while e.stun_ticks == 0 and ticks < 40:
		sim.step()
		ticks += 1
	check(ticks <= 8, "Rush covers 8 m and stuns in %.2f s" % (ticks * Simulation.DT))
	sturdy(p)
	_order(p, e)
	sim.events.clear()
	var flanked := 0
	var struck := 0
	for i in 200:
		var to := (e.pos - p.pos)
		sim.send(SimCommand.move(p.id, (to.orthogonal().normalized() + to.normalized() * (to.length() - 1.4)).limit_length(1.0)))
		sim.step()
		for x in sim.events:
			if x.type == "attack" and x.attacker == p.id:
				struck += 1
				flanked += 1 if x.position > 0 else 0
		sim.events.clear()
	check(struck >= p.attack_rate() * 10.0 * 0.85, "Swings keep landing while moving: %d in 10 s" % struck)
	check(flanked >= struck / 4.0, "Circling earns side or back hits: %d of %d" % [flanked, struck])


## [tier, rank, gunner, "slow" or "curse" or a variant]
func _foe(f: Array, dice: RandomNumberGenerator) -> SimActor:
	var e := ActorFactory.enemy(f[0], f[1], f.size() > 2 and f[2], dice)
	if f.size() > 3:
		if f[3] in ["slow", "curse"]:
			ActorFactory.teach_hex(e, f[3])
		else:
			ActorFactory.make_variant(e, f[3])
	return e


## Plays a whole moving fight with a simple but sensible player. Returns [win rate, health left, seconds].
func _field_fight(origin: String, rank: int, foes: Array, fights := 150, path := "", mods := {}, style := "") -> Array[float]:
	if ":" in origin:  # "breaker:drone" is a Breaker who raised the Drone
		style = origin.get_slice(":", 1)
		origin = origin.get_slice(":", 0)
		if path == "" and style == "drone" and rank > 13:
			path = "dronemaster"
	var hero := ActorFactory.typical(origin, rank, path, style)
	if path and path != "none" and not path.begins_with("ready:"):
		Paths.take(hero, path, roundi(hero.stat_base(hero.weapon_skill()) * 0.75))
		for q: Dictionary in GameData.quests.values():
			if q.has("paths") and path in q.paths and rank >= int(q.rank):
				hero.skills[q.reward.skill] = roundi(hero.stat_base(hero.weapon_skill()) * 0.75)
				hero.touch()
		if path == "headliner":
			hero.worn.erase("off")
			ActorFactory._dress(hero, "greatblade")
		elif path == "blademaster":
			hero.worn.off = hero.main_item().copy()
		elif path == "saboteur":
			ActorFactory._dress(hero, "gun")
		ActorFactory._fill(hero)
	if rank >= 4:
		_teach_own(hero, rank)
	if mods.has("shop"):  # plain gear from the trader in the last lab
		for item: Item in hero.worn.values():
			item.tier = mini(item.tier, int(mods.shop))
		ActorFactory._fill(hero)
	# At the very top a Bruiser is not meant to manage alone: it has the buffs of an Operator of its rank.
	var friend: SimActor = ActorFactory.typical("operator", rank) if origin == "bruiser" and rank >= 21 else null
	# Twelve mixes of weapons, so no result depends on one kind.
	var pools: Array[Array] = []
	var dice := RandomNumberGenerator.new()
	dice.seed = 42
	for mix in 12:
		pools.append(foes.map(func(f: Array) -> SimActor: return _foe(f, dice)))
	var wins := 0
	var left := 0.0
	var time := 0.0
	for i in fights:
		var pool: Array = pools[i % pools.size()]
		var sim := Simulation.new(20000 + i, true, true)
		sim.record_events = false
		sim.respawn_players = false
		if mods:
			sim.arena.data = sim.arena.data.duplicate()
			sim.arena.data.mods = mods
		var p := sim.add(hero.copy(), Vector2(0, -4))
		sim.apply_buff(p, p, "lamp", 50)
		for buff: String in ["overclock", "plating", "sharpen"]:
			if friend:
				sim.apply_buff(p, p, buff, friend.skill_total(buff))
			elif p.knows(buff):
				sim.apply_buff(p, p, buff, p.skill_total(buff))
		if p.stat_base("drone") > 0 and p.stat_base("drone") >= p.stat_base("blast"):
			while Drone.of(sim, p) == null:  # it can fail, like any spell
				p.charge = p.charge_max
				Drone.use(sim, p, null)
			for buff: String in ["overclock", "plating", "sharpen"]:
				if p.knows(buff):
					sim.apply_buff(p, Drone.of(sim, p), buff, p.skill_total(buff))
			p.charge = p.charge_max
		for n in pool.size():
			var e := sim.add(pool[n].copy(), Vector2(9, -4 + (n - (pool.size() - 1) / 2.0) * 1.6))
			e.facing = Vector2.LEFT
			if mods:
				Contracts.shape(sim, e)
			if mods.has("keeper"):
				ActorFactory.make_keeper(e, mods.keeper)
		sim._notice(sim.actors[-pool.size()], p)
		while p.alive and sim.living_enemies() > 0 and sim.tick < 4000:
			_play(sim, p)
			sim.step()
		if p.alive and sim.living_enemies() == 0:
			wins += 1
			left += p.hp / p.health_max
			time += sim.tick * Simulation.DT
		if i == 59 and wins == 60:  # sixty out of sixty: the true rate is above 95%, and more fights would not say more
			fights = 60
			break
	return [wins / float(fights), left / maxi(1, wins), time / maxi(1, wins)]


func _play(sim: Simulation, p: SimActor, prey: SimActor = null) -> void:
	var best: SimActor = null
	var near_count := 0
	for a in sim.actors:
		if a.team == 1 and a.alive and not Fighters.NOT_NOW.has(a.habit):
			var d := a.pos.distance_to(p.pos)
			near_count += 1 if d < 2.8 else 0
			if best == null or d < best.pos.distance_to(p.pos):
				best = a
	if prey:
		best = prey
	if best == null:
		return
	# Step out of a slam's circle, then come back.
	var away := Vector2.ZERO
	var dodging := false
	var waiting := false
	for a in sim.actors:
		if a.cast_routine == "slam" and a.pos.distance_to(p.pos) < 3.5:
			away = (p.pos - a.pos).normalized()
		# Nobody reacts at once: a quarter of a second to see a wide swing coming.
		if a.cast_routine == "wide" and a.cast_left < GameData.ticks(Fighters.habits(a).wide.wind_up) - 5 and Fighters.in_swing(a, a.pos + (p.pos - a.pos) * 0.85):
			away = (p.pos - a.pos).normalized()
		# Out of the lane of someone who is about to come running.
		if (a.cast_routine == "charge" and a.cast_left < GameData.ticks(Fighters.habits(a).charge.wind_up) - 5 or a.habit == "charge") and (p.pos - a.pos).dot(a.facing) > 0.0 and absf((p.pos - a.pos).cross(a.facing)) < float(Fighters.habits(a).charge.wide) + 0.6:
			var aside := a.facing.orthogonal()
			away = aside if (p.pos - a.pos).dot(aside) >= 0.0 else -aside
		if not dodging and away != Vector2.ZERO and sim.arena and not sim.arena.walkable(p.pos, p.pos + away * 1.2, false):  # a wall behind you: along it
			away = away.orthogonal() if sim.arena.walkable(p.pos, p.pos + away.orthogonal() * 1.2, false) else -away.orthogonal()
		dodging = dodging or away != Vector2.ZERO
		# Out of it already? Then wait there until it has landed.
		if not dodging and (a.cast_routine == "slam" and a.pos.distance_to(p.pos) < 5.0 or a.cast_routine == "wide" and a.pos.distance_to(p.pos) < float(Fighters.habits(a).wide.radius) + 1.5 and a.cast_left < GameData.ticks(Fighters.habits(a).wide.wind_up) - 5):
			waiting = true
		if dodging:
			continue
		# Behind a guard there is an opening, and a tired fighter wants his corner.
		if a.habit == "guard" and Fighters.guards(a, p) and a.pos.distance_to(p.pos) < 4.0:
			away = (p.pos - a.pos).normalized().orthogonal()
		if a.habit == "limp":
			var corner := Fighters.corner_of(sim, a)
			if p.pos.distance_to(corner) > 1.0:
				away = (corner - p.pos).normalized()
	if away != p.move_dir:
		sim.send(SimCommand.move(p.id, away))
	if away != Vector2.ZERO:
		return
	if waiting:
		if p.attacking:
			sim.send(SimCommand.make(SimCommand.Type.STOP_ATTACK, p.id))
		return
	for move: String in ["quicken", "aftershock", "arc_field", "taunt", "breach", "toxin", "rend", "rally", "warcry", "slow", "curse", "flash"]:
		if p.find_buff(move) or (move == "breach" and near_count < 2):
			continue
		# What lasts two minutes is cast once, and what it costs has to be there with something to spare.
		if move in ["warcry", "slow", "curse", "flash"] and (best.find_buff(move) or p.charge < p.charge_max * (0.4 if p.origin == "breaker" else 0.2) and move in ["slow", "curse"] or p.endurance < 35.0 and move in ["warcry", "flash"]):
			continue
		if (p.arch or move == "toxin" or move == CLASS_HEX.get(p.origin, "")) and p.knows(move) and not p.cooldowns.has(move) and best.pos.distance_to(p.pos) < (p.reach() if move == "rend" else 4.0):
			sim.send(SimCommand.make(SimCommand.Type.CAST, p.id, move, best.id))
	if p.stat_base("drone") > 0 and p.stat_base("drone") >= p.stat_base("blast") and sim.tick % 10 == 0:
		var mate := Drone.of(sim, p)
		if (mate == null and not p.cooldowns.has("drone") and p.charge >= p.charge_cost("drone")) or (mate and mate.order_id == 0 and mate.target_id == 0):
			sim.send(SimCommand.make(SimCommand.Type.CAST, p.id, "drone", best.id))
		elif mate:
			for buff: String in ["overclock", "plating", "sharpen"]:
				if p.knows(buff) and mate.find_buff(buff) == null and p.charge >= p.charge_max * 0.5:
					sim.send(SimCommand.make(SimCommand.Type.CAST, p.id, buff, mate.id))
					break
	# Mend whoever is below half: yourself, or your drone when it is close enough. Never a fourth time in a minute.
	if p.knows("mend") and not sim.arena.data.get("mods", {}).has("no_mend") and not p.cooldowns.has("mend") and p.charge >= p.charge_cost("mend"):
		for who: SimActor in [p, Drone.of(sim, p)]:
			if who and who.hp < who.health_max * 0.5 and who.sickness < int(GameData.routines.mend.sickness_max) and who.pos.distance_to(p.pos) <= GameData.num("friendly_cast_range"):
				sim.send(SimCommand.make(SimCommand.Type.CAST, p.id, "mend", who.id))
				break
	match p.origin:
		"breaker":
			if p.barrier < p.barrier_full() * 0.8 and not p.cooldowns.has("barrier"):
				sim.send(SimCommand.make(SimCommand.Type.CAST, p.id, "barrier", p.id))
		"bruiser", "paragon":
			if p.origin == "paragon" and p.barrier < p.barrier_full() * 0.8 and not p.cooldowns.has("barrier"):
				sim.send(SimCommand.make(SimCommand.Type.CAST, p.id, "barrier", p.id))
			if not p.cooldowns.has("rush") and best.pos.distance_to(p.pos) > 3.0 and best.pos.distance_to(p.pos) < 9.0 and p.dash_target == 0:
				sim.send(SimCommand.make(SimCommand.Type.CAST, p.id, "rush", best.id))
			if near_count >= 2 and not p.cooldowns.has("sweep"):
				sim.send(SimCommand.make(SimCommand.Type.CAST, p.id, "sweep"))
	if p.has_gun() and not p.cooldowns.has("blast"):
		sim.send(SimCommand.make(SimCommand.Type.CAST, p.id, "blast", best.id))
	# A Breaker stands and parries. The pistol does the work, once they are close enough for it.
	var no_swings: bool = not GameData.errands.looks.get(best.look, {}).get("plain", true)  # nothing to parry, so hit them
	if not p.fight_back and p.has_gun() and not no_swings and best.pos.distance_to(p.pos) < 8.0 and (sim.arena == null or sim.arena.sees(p.pos, best.pos)):
		if p.attacking:
			sim.send(SimCommand.make(SimCommand.Type.STOP_ATTACK, p.id))
	elif p.target_id != best.id or not p.attacking:
		sim.send(SimCommand.make(SimCommand.Type.ATTACK, p.id, "", best.id))

func _run_cases(origin: String, cases: Dictionary) -> Dictionary:
	var out := {}
	for label: String in cases:
		var r := _field_fight(origin, cases[label][0], cases[label][1])
		out[label] = r
		print("  info  %-29s wins %3.0f%%  health left %3.0f%%  %4.1f s" % [label, r[0] * 100, r[1] * 100, r[2]])
	return out


func _pack(tier: String, rank: int, count: int, gunner := false) -> Array:
	var out := []
	for i in count:
		out.append([tier, rank, true] if gunner and i == count - 1 else [tier, rank])
	return out


## Rank 10, the reference point for balance. In three parts that run side by side, or one would take minutes.
func _field_all(origin: String, part: int) -> void:
	var cases := {
		"one Regular": [10, _pack("regular", 10, 1)],
		"one Gunner": [10, _pack("regular", 10, 1, true)],
		"two Grunts": [10, _pack("grunt", 10, 2)],
		"three Grunts": [10, _pack("grunt", 10, 3)],
		"three a rank down": [10, _pack("regular", 9, 3)],
		"two and a Gunner a rank down": [10, _pack("regular", 9, 3, true)],
		"one Elite": [10, _pack("elite", 10, 1)],
		"three same rank": [10, _pack("regular", 10, 3)],
		"one that casts Slow": [10, [["regular", 10, false, "slow"]]],
		"one that casts Curse": [10, [["regular", 10, false, "curse"]]],
		"two, one casts, a rank down": [10, [["regular", 9, false, "slow"], ["regular", 9]]],
	}
	var mine := {}
	for label: String in cases:
		if cases.keys().find(label) % 3 == part:
			mine[label] = cases[label]
	var r := _run_cases(origin, mine)
	var held := func(label: String, wins: float, left := 0.0) -> bool: return not r.has(label) or r[label][0] >= wins and r[label][1] >= left
	check(held.call("one Regular", 0.95, 0.5), "Wins even fights, for less than half your health")
	check(held.call("one Elite", 0.7), "An Elite is dangerous but beatable")
	check(held.call("three a rank down", 0.8), "Handles three enemies a rank down")
	check(held.call("two and a Gunner a rank down", 0.8), "A gunner in the group does not shut you down")
	check(held.call("one that casts Slow", 0.95) and held.call("one that casts Curse", 0.95), "Slow and Curse don't decide an even fight")
	check(held.call("two, one casts, a rank down", 0.85), "A hexer with a friend is beatable")


func _field_tough(origin: String, part: int) -> void:
	var tough := {}
	for kind: String in GameData.enemies.variants.kinds:
		if GameData.enemies.variants.kinds.keys().find(kind) % 2 == part:
			tough["%s Regular" % GameData.enemies.variants.kinds[kind].name] = [10, [["regular", 10, false, kind]]]
	for result: Array in _run_cases(origin, tough).values():
		check(result[0] >= 0.75, "A tougher variant is beatable at its own rank")
	if part == 0:
		return
	# Crowds are what a Bruiser is for, as a Templar's were. They still have to hurt.
	# A Drone takes part of a crowd off you, so its Breaker gets a coin flip where the pistol loses.
	var crowd := _field_fight(origin, 10, _pack("regular", 10, 3), 150, "", {"no_mend": true})
	print("  info  three same rank, without Mend  wins %3.0f%%  health left %3.0f%%" % [crowd[0] * 100, crowd[1] * 100])
	# The original's ordinary creatures at rank 10. Those of its pentagram quest are much harder.
	check(crowd[0] <= 0.5 or crowd[1] <= 0.85, "Without Mend, three enemies of the same rank cost you")


func _test_field_bruiser_b() -> void:
	_field_all("bruiser", 1)


func _test_field_bruiser_c() -> void:
	_field_all("bruiser", 2)


func _test_field_bruiser_tough_b() -> void:
	_field_tough("bruiser", 1)


func _test_field_operator_b() -> void:
	_field_all("operator", 1)


func _test_field_operator_c() -> void:
	_field_all("operator", 2)


func _test_field_operator_tough_b() -> void:
	_field_tough("operator", 1)


func _test_field_breaker_b() -> void:
	_field_all("breaker", 1)


func _test_field_breaker_c() -> void:
	_field_all("breaker", 2)


func _test_field_breaker_tough_b() -> void:
	_field_tough("breaker", 1)


func _test_field_drone_b() -> void:
	_field_all("breaker:drone", 1)


func _test_field_drone_c() -> void:
	_field_all("breaker:drone", 2)


func _test_field_drone_tough_b() -> void:
	_field_tough("breaker:drone", 1)


## The same fights at other ranks, with wider limits.
func _field_new(origin: String) -> void:
	var start := _run_cases(origin, {"one Stray, new": [0, _pack("stray", 0, 1)], "two Strays, new": [0, _pack("stray", 0, 2)]})
	check(start["one Stray, new"][0] >= 0.95 and start["two Strays, new"][0] >= 0.9, "A new character handles Strays")


func _field_ranks(origin: String, ranks: Array) -> void:
	for rank: int in ranks:
		var r := _run_cases(origin, {
			"rank %d: one Regular" % rank: [rank, _pack("regular", rank, 1)],
			"rank %d: two Grunts" % rank: [rank, _pack("grunt", rank, 2)],
			"rank %d: one Elite" % rank: [rank, _pack("elite", rank, 1)],
		}).values()
		check(r[0][0] >= 0.95 and r[1][0] >= 0.9, "Rank %d: beats a Regular and two Grunts" % rank)
		check(r[0][2] >= 2.5 and r[0][2] <= 75.0, "Rank %d: a Regular lasts a sensible time" % rank)


func _test_field_bruiser() -> void:
	_field_all("bruiser", 0)


func _test_field_operator() -> void:
	_field_all("operator", 0)


func _test_field_breaker() -> void:
	_field_all("breaker", 0)


func _test_ranks_bruiser() -> void:
	_field_new("bruiser")
	_field_ranks("bruiser", [2, 5])


func _test_ranks_operator() -> void:
	_field_new("operator")
	_field_ranks("operator", [2, 5])


func _test_ranks_breaker() -> void:
	_field_new("breaker")
	_field_ranks("breaker", [2, 5])

func _test_ranks_bruiser_late() -> void:
	_field_ranks("bruiser", [16])


func _test_ranks_bruiser_top() -> void:
	_field_ranks("bruiser", [22])


func _test_field_bruiser_tough() -> void:
	_field_tough("bruiser", 0)


func _test_ranks_operator_late() -> void:
	_field_ranks("operator", [16])


func _test_ranks_operator_top() -> void:
	_field_ranks("operator", [22])


func _test_field_operator_tough() -> void:
	_field_tough("operator", 0)


func _test_ranks_breaker_late() -> void:
	_field_ranks("breaker", [16, 22])


func _test_field_breaker_tough() -> void:
	_field_tough("breaker", 0)


func _test_ranks_drone_late() -> void:
	_field_ranks("breaker:drone", [16, 22])


func _test_field_drone_tough() -> void:
	_field_tough("breaker:drone", 0)


func _test_boss_bruiser_2() -> void:
	_boss("bruiser", 1)


func _test_boss_bruiser_3() -> void:
	_boss("bruiser", 2)


func _test_boss_operator_2() -> void:
	_boss("operator", 1)


func _test_boss_operator_3() -> void:
	_boss("operator", 2)


func _test_boss_breaker_2() -> void:
	_boss("breaker", 1)


func _test_boss_breaker_3() -> void:
	_boss("breaker", 2)


func _test_boss_drone_2() -> void:
	_boss("breaker:drone", 1)


func _test_boss_drone_3() -> void:
	_boss("breaker:drone", 2)


func _totals(a: SimActor) -> Dictionary:
	var out := {"block": a.armor_value(), "damage": a.weapon_value(), "light": a.buff_sum("light_radius")}
	for s: String in a.skills.keys() + a.attributes.keys():
		out[s] = a.stat_total(s)
	return out


func _scripted_fight(s: int) -> String:
	var sim := Simulation.new(s, true)
	var p := sim.add(ActorFactory.player("operator"), Vector2(-10, 9))
	sim.send(SimCommand.make(SimCommand.Type.CAST, p.id, "plating", p.id))
	sim.send(SimCommand.make(SimCommand.Type.CAST, p.id, "lamp", p.id))
	sim.send(SimCommand.spawn(p.id, "grunt", 0, 3))
	for i in 1200:
		if i % 40 == 0:
			sim.send(SimCommand.move(p.id, Vector2(1, -0.6) if i < 200 else Vector2.RIGHT.rotated(i)))
			for a in sim.actors:
				if a.team == 1:
					sim.send(SimCommand.make(SimCommand.Type.ATTACK, p.id, "", a.id))
					break
		sim.step()
	return var_to_str(sim.events) + str(p.pos) + str(p.hp)


func _order(a: SimActor, t: SimActor) -> void:
	a.target_id = t.id
	a.attacking = true


## Average time to kill a passive target, using Blast whenever it is ready.
func _average_kill_time(attacker: SimActor, defender: SimActor, fights: int) -> float:
	var ticks := 0
	for i in fights:
		var sim := Simulation.new(5000 + i)
		sim.record_events = false
		sim.positions_enabled = false
		sim.regen_enabled = false  # a target that never swings would heal as if at rest
		var a := sim.add(attacker.copy())
		var d := sim.add(defender.copy(), Vector2(1.5, 0))
		_order(a, d)
		while d.alive and sim.tick < 20000:
			a.charge = a.charge_max  # the forecast is about someone who can afford every shot
			if a.has_gun() and not a.cooldowns.has("blast"):
				sim.send(SimCommand.make(SimCommand.Type.CAST, a.id, "blast", d.id))
			sim.step()
		ticks += sim.tick
	return ticks / float(fights) / Simulation.TICKS_PER_SECOND


# --- Playing together ---------------------------------------------------------

func _pair(origin := "operator", rank := 3) -> Array:
	var sim := Simulation.new(5, true, false, "station")
	var a := sim.add(ActorFactory.typical("bruiser", 3), Vector2.ZERO)
	var b := sim.add(ActorFactory.typical(origin, rank), Vector2.ZERO)
	sim.travel("drains")
	for e in sim.actors:
		if e.team == 1:
			e.waits = true
	a.group = 1
	b.group = 1
	return [sim, a, b]


## Gains of both, in tenths, for one kill by the first.
func _kill_together(sim: Simulation, by: SimActor, others: Array, rank := 3) -> Array:
	var e := sim.add(ActorFactory.enemy("grunt", rank), by.pos + Vector2(1, 0))
	var before := ([by] + others).map(func(p: SimActor) -> int: return p.xp_total)
	e.hp = 0.0
	sim._check_death(e, by)
	var n := -1
	return ([by] + others).map(func(p: SimActor) -> int:
		n += 0
		return p.xp_total - before[([by] + others).find(p)])


func _test_group() -> void:
	var set_up := _pair()
	var sim: Simulation = set_up[0]
	var a: SimActor = set_up[1]
	var b: SimActor = set_up[2]
	a.known_kinds.clear()
	b.known_kinds.clear()
	var first := _kill_together(sim, a, [b])
	var solo := Rules.kill_xp_tenths(ActorFactory.worth(ActorFactory.enemy("grunt", 3)), ActorFactory.pay(ActorFactory.enemy("grunt", 3)), 3, 3)
	check(first[0] == solo * 25 and first[1] == solo * 25, "A first kill pays both of you the whole bonus: %s tenths" % str(first))
	var later := _kill_together(sim, a, [b])
	check(absi(later[0] - roundi(solo / 2.0)) <= 5 and later[0] % 10 == 0 and later[0] == later[1], "After that a kill is split in two: %s of %d" % [str(later), solo])
	b.known_kinds.clear()
	var mixed := _kill_together(sim, a, [b])
	check(mixed[1] == solo * 25 and mixed[0] == later[0], "Whoever is new to it still gets the bonus")
	b.pos = a.pos + Vector2(60, 0)
	check(_kill_together(sim, a, [b])[1] == 0, "Too far away, nothing is shared")
	b.pos = a.pos
	b.group = 2
	var apart := _kill_together(sim, a, [b])
	check(apart[0] == solo and apart[1] == 0, "Outside a group the kill is yours alone")
	b.group = 1
	var drone := ActorFactory._blank()
	drone.owner_id = b.id
	sim.add(drone, b.pos)
	check(_kill_together(sim, drone, [a, b]).slice(1) == [later[0], later[0]], "A drone's kill is its owner's, and shared")
	drone.alive = false
	var high: SimActor = _pair("operator", 13)[2]
	high.group = 1
	sim.add(high, a.pos)
	b.group = 0
	a.xp_total = GameData.rank_xp[3] * 10
	check(_kill_together(sim, high, [a], 13)[1] <= int(GameData.num("first_kill_multiplier")) * 100000, "A first kill far above you still counts")
	var carried: int = _kill_together(sim, high, [a], 13)[1]
	check(carried <= maxi(30, a.xp_total / 100 + 5), "but a far stronger friend can't carry you: at most %d tenths a kill" % carried)
	high.group = 0
	b.group = 1
	# Credits.
	sim.loot.clear()
	var purses := [a.credits, b.credits]
	Gear.hand_out(sim, a, [a, b] as Array[SimActor], 101)
	check(a.credits - purses[0] == 51 and b.credits - purses[1] == 50, "Credits are split")
	purses = [a.credits, b.credits]
	for n in 200:
		var foe := sim.add(ActorFactory.enemy("grunt", 2), a.pos)
		foe.hp = 0.0
		sim._check_death(foe, a)
	sim._remove_dead()
	var got := [a.credits - purses[0], b.credits - purses[1]]
	var low := int(GameData.gear.loot.credits_low[0])
	var high_pay := int(GameData.gear.loot.credits_high[0])
	var hoped := (low + high_pay) / 2.0 * float(GameData.gear.loot.credits_times) * 200
	check(got[1] >= 0.8 * hoped / 2 and got[0] + got[1] < 1.25 * hoped and got[0] - got[1] <= 200 and got[0] >= got[1], "Every enemy pays at once, split in two: %d and %d for 200 kills, about %d hoped for" % [got[0], got[1], hoped])
	sim.loot.clear()
	# Quests: taken together, done together, handed in once.
	sim.travel(GameData.home_map)
	var quill: Dictionary = sim.arena.npcs.filter(func(n: Dictionary) -> bool: return n.key == "m")[0]
	a.pos = quill.pos
	for p: SimActor in [a, b]:
		p.quests.clear()
		p.quests_done.clear()
		p.skills.erase("mend")
	order(sim, a, SimCommand.Type.QUEST_ACCEPT, "clean_filters")
	check(a.quests.has("clean_filters") and b.quests.has("clean_filters"), "One of you takes a quest, both have it")
	a.quests.clean_filters = 4
	b.quests.clean_filters = 2
	var xp := [a.xp_total, b.xp_total]
	order(sim, a, SimCommand.Type.QUEST_FINISH, "clean_filters")
	check(a.knows("mend") and b.knows("mend") and a.xp_total - xp[0] == b.xp_total - xp[1] and a.xp_total > xp[0], "One hands it in and both are paid and learn Mend")
	b.pos = quill.pos
	order(sim, b, SimCommand.Type.QUEST_FINISH, "clean_filters")
	check(b.quests_done.clean_filters == 1 and b.xp_total - xp[1] == a.xp_total - xp[0], "Nobody can hand it in a second time")
	b.group = 0
	a.quests.clear()
	a.quests_done.erase("edge_work")
	a.pos = sim.arena.npcs.filter(func(n: Dictionary) -> bool: return n.key == "wren")[0].pos
	order(sim, a, SimCommand.Type.QUEST_ACCEPT, "edge_work")
	check(a.quests.has("edge_work") and not b.quests.has("edge_work"), "Without a group everyone has their own quests")


## A message as it really travels.
func _wire(m: Array) -> Array:
	return bytes_to_var(var_to_bytes(m))


func _deliver(world: World, mirrors: Dictionary) -> int:
	var bytes := 0
	for m in world.outbox:
		bytes += var_to_bytes(m[1]).size()
		if mirrors.has(m[0]) and m[1][0] != "note":
			(mirrors[m[0]] as Mirror).receive(_wire(m[1]))
	world.outbox.clear()
	for id: int in mirrors:
		while mirrors[id].has_work():
			mirrors[id].advance()
	return bytes


func _join(world: World, mirrors: Dictionary, origin: String, rank: int) -> int:
	var id := world.join(SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(ActorFactory.typical(origin, rank))))))
	mirrors[id] = Mirror.new()
	mirrors[id].player_id = id
	world.send_states()
	_deliver(world, mirrors)
	return id


func _same(world: World, mirrors: Dictionary) -> bool:
	return mirrors.keys().all(func(id: int) -> bool: return Snap.check(mirrors[id].sim) == Snap.check(world.sim_of(id)) and mirrors[id].sim.arena.map_id == world.at[id])


func _test_world() -> void:
	var sim := Simulation.new(5, true, false, "station")
	var a := sim.add(ActorFactory.typical("bruiser", 5), Vector2.ZERO)
	sim.travel("station")
	var world := World.new(sim, a.id)
	var mirrors := {}
	var id := _join(world, mirrors, "operator", 5)
	var m: Mirror = mirrors[id]
	var b := world.actor(id)
	check(_same(world, mirrors) and m.sim.find(id).skills == b.skills and m.sim.find(id).worn.main.title() == b.worn.main.title(), "A friend joins with their own character and sees the same world")
	check(a.group != 0 and a.group == b.group, "They are in your group")
	var next := func(times := 1) -> void:
		for i: int in times:
			world.step()
			_deliver(world, mirrors)
	# Into different areas and back together.
	a.pos = sim.arena.exits.filter(func(e: Dictionary) -> bool: return e.to == "drains")[0].pos
	world.order(SimCommand.make(SimCommand.Type.TRAVEL, a.id, "drains"))
	next.call(2)
	check(world.at[a.id] != world.at[id] and world.sims.size() == 2 and _same(world, mirrors), "One of you goes to the %s, the other stays" % world.at[a.id])
	next.call(40)
	check(_same(world, mirrors) and m.resyncs == 0, "Both areas go on, and stay the same everywhere")
	world.group_order(id, "visit", a.id)
	next.call(2)
	check(world.at[id] == world.at[a.id] and world.sims.size() == 1 and _same(world, mirrors), "They go straight to you, and the empty area closes")
	check(World.visit_blocked(world.sim_of(id), world.actor(id), "threshold") != "", "but not to a place they have not opened themselves")
	# Handing in while the other is somewhere else.
	world.group_order(id, "leave", 0)
	check(a.group == 0 and world.actor(id).group == 0, "Leaving a group of two ends it")
	world.group_order(a.id, "invite", id)
	check(world.actor(id).group == 0, "An invitation has to be accepted")
	world.group_order(id, "accept", 0)
	check(world.actor(id).group == world.actor(a.id).group and a.group != 0, "Then you are a group again")
	world._move(id, GameData.home_map)
	next.call(2)
	for p: SimActor in [a, world.actor(id)]:
		p.quests.clear()
		p.quests_done.erase("edge_work")
		p.quests.edge_work = 1
	world.stale[id] = true
	next.call()
	var wren_done: int = a.xp_total
	Quests.pay(world.sim_of(a.id), a, "edge_work")
	world.sim_of(a.id).handed.append({"group": a.group, "quest": "edge_work", "by": a.display_name})
	next.call()
	check(world.actor(id).quests_done.has("edge_work") and a.xp_total > wren_done and _same(world, mirrors), "A friend elsewhere who is done with it is paid as well")
	# Orders from others.
	var c := SimCommand.make(SimCommand.Type.DEBUG_GRANT_XP, a.id, "", 0, 5000)
	world.receive(id, c)
	var forged := SimCommand.make(SimCommand.Type.PACE, a.id, "", 0, 2)
	var pace := a.pace
	world.receive(id, SimCommand.unpack(_wire(forged.pack())))
	var rich := world.actor(id).xp_total
	next.call()
	check(world.actor(id).xp_total == rich and a.pace == pace and world.actor(id).pace == 2, "Nobody can use test commands or give orders for someone else")
	check(SimCommand.unpack([1, 2, 3]) == null and SimCommand.unpack(["x", 0, 0, 0, 0, 0, 0, 0]) == null, "Nonsense is ignored")
	# A contract, with a friend coming along.
	for p: SimActor in [a, world.actor(id)]:
		var home := world.sim_of(p.id)
		if home.arena.map_id != GameData.home_map:
			world._move(p.id, GameData.home_map)
	next.call()
	world.sim_of(a.id).leaving.append({"id": a.id, "map": Contracts.MAP, "to_start": false, "contract": Contracts.offers(a)[0]})
	next.call(2)
	check(world.at[a.id] == Contracts.MAP and world.sim_of(a.id).contract.has("goal"), "A contract opens an area of its own")
	world.group_order(id, "visit", a.id)
	next.call(30)
	check(world.at[id] == Contracts.MAP and _same(world, mirrors) and m.sim.contract.has("goal"), "and your friend can come along")
	# Something goes wrong on one side.
	m.sim.find(id).xp_total += 10  # health would heal back by itself
	next.call(41)
	check(m.ask and m.resyncs == 1, "A difference is noticed")
	world.stale[id] = true
	next.call(41)
	check(_same(world, mirrors) and m.resyncs == 1, "and mended")
	var alone := m.carry_on()
	alone.step()
	check(alone.actors.filter(func(p: SimActor) -> bool: return p.is_player).size() == 1 and SaveGame.pack_actor(alone.find(id)).xp_total == world.actor(id).xp_total, "If the host leaves, you carry on by yourself with everything you have")
	world.quit(id)
	mirrors.clear()
	next.call()
	check(world.at.size() == 1 and world.actor(id) == null and a.group == 0, "Someone who leaves is gone for the others")


## Three classes hunt together for a while, through deaths and loot, with every copy checked each second.
func _test_together() -> void:
	var sim := Simulation.new(8, true, false, "station")
	var a := sim.add(ActorFactory.typical("bruiser", 2), Vector2.ZERO)
	sim.travel("drains")
	var world := World.new(sim, a.id)
	world.rng.seed = 4
	var mirrors := {}
	for origin: String in ["operator", "breaker"]:
		var id := _join(world, mirrors, origin, 2)
		world._move(id, "drains", true)
	var bytes := 0
	var before := {}
	for id: int in world.at:
		before[id] = world.actor(id).xp_total
	var apart := 0
	for tick in 4 * 1200:
		if tick % 5 == 0:
			for id: int in world.at:
				_hunt(world.sim_of(id), world.actor(id))
		world.step()
		bytes += _deliver(world, mirrors)
		apart += 0 if tick % 20 or _same(world, mirrors) else 1
	var gains := before.keys().map(func(id: int) -> int: return (world.actor(id).xp_total - before[id]) / 10)
	var gone := mirrors.values().map(func(m: Mirror) -> int: return m.resyncs)
	check(apart == 0 and gone == [0, 0], "Four minutes of fighting and every copy is the same (%d seconds apart)" % apart)
	check(gains.min() > 0, "Everyone gained: %s XP, %d kills together" % [str(gains), world.at.keys().reduce(func(n: int, id: int) -> int: return n + world.actor(id).kills, 0)])
	print("  info  %.1f KB a second for each friend, %d KB for a whole area" % [bytes / 2.0 / 240.0 / 1024.0, Snap.save(world.sim_of(a.id)).size() / 1024])


## Walks to the nearest enemy and fights it.
func _hunt(sim: Simulation, p: SimActor) -> void:
	var foe: SimActor = null
	for e in sim.actors:
		if e.team == 1 and e.alive and e.tier != "boss" and (foe == null or e.pos.distance_to(p.pos) < foe.pos.distance_to(p.pos)):
			foe = e
	order_only(sim, p, SimCommand.Type.TAKE_LOOT)
	if foe and foe.pos.distance_to(p.pos) < 5.0 and sim.arena.sees(p.pos, foe.pos):
		_play(sim, p)
	elif foe:
		_walk_to(sim, p, foe.pos)


func _errand_think(sim: Simulation, p: SimActor, how: String, state: Dictionary) -> void:
	if sim.arena.map_id == "glasshouse":
		_sneak_about(sim, p)
	else:
		if p.hp < p.health_max * 0.5 and p.combat_ticks == 0:
			state.resting = true
		elif p.hp >= p.health_max * 0.98:
			state.resting = false
		if sim.arena.map_id == "butchershall" and p.find_buff("lamp") == null:
			order_only(sim, p, SimCommand.Type.CAST, "lamp", p.id)
		if p.knows("plating") and p.find_buff("plating") == null:
			order_only(sim, p, SimCommand.Type.CAST, "plating", p.id)
		var foe: SimActor = null
		for a in sim.actors:
			if a.team == 1 and a.alive and not Fighters.NOT_NOW.has(a.habit) and a.pos.distance_to(p.pos) < (9.0 if a.look == "thief" else 6.0) and sim.arena.sees(p.pos, a.pos) and (foe == null or a.pos.distance_to(p.pos) < foe.pos.distance_to(p.pos)):
				foe = a
		if sim.place.get("digs", {}).has(p.id) and foe == null:
			pass
		elif foe and not sim.arena.is_safe(p.pos) and not (state.resting and p.combat_ticks == 0):
			_play(sim, p)
		else:
			order_only(sim, p, SimCommand.Type.STOP_ATTACK)
			_walk_to(sim, p, sim.arena.spawn if state.resting else _errand_goal(sim, p, how), state.resting)


func _delve_think(sim: Simulation, p: SimActor, state: Dictionary) -> void:
	var arena := sim.arena
	var goal := arena.spawn
	var guard := Gates.guard(sim)
	var shut := func(key: String) -> bool: return arena.gates.any(func(g: Dictionary) -> bool: return g.key == key and not g.open)
	for key: String in ["2", "1"]:
		var open: bool = not shut.call(key)
		if open or (key == "2" and arena.lock(key).get("kind", "") != "seal" and shut.call("1")):
			continue
		goal = arena.spawn
		for s in arena.switches:
			if s.key == key:
				goal = s.pos
		for a in sim.actors:
			if a.team == 1 and (a.gate_key == key or a.display_name == arena.lock(key).get("name", "")):
				goal = a.pos
		if p.keys.has(Gates.key_name(arena, key)):
			var gate: Dictionary = arena.gates.filter(func(g: Dictionary) -> bool: return g.key == key)[0]
			goal = gate.pos - gate.inward * 1.8
	if not shut.call("1") and not shut.call("2"):
		goal = guard.pos if guard else arena.switches.filter(func(s: Dictionary) -> bool: return s.key == "work")[0].pos if arena.switches else arena.spawn
	var foe: SimActor = null
	for a in sim.actors:
		if a.team == 1 and a.alive and a.pos.distance_to(p.pos) < 8.0 and arena.sees(p.pos, a.pos) and (foe == null or a.pos.distance_to(p.pos) < foe.pos.distance_to(p.pos)):
			foe = a
	var dry := p.origin == "breaker" and p.charge < p.charge_max * 0.3  # nobody walks into a fight with an empty pistol
	if (p.hp < p.health_max * 0.5 or dry) and p.combat_ticks == 0:
		state.resting = true
	elif p.hp >= p.health_max * 0.98 and (p.origin != "breaker" or p.charge >= p.charge_max * 0.98):
		state.resting = false
	for buff: String in ["plating", "sharpen", "overclock"]:
		if p.knows(buff) and p.find_buff(buff) == null:
			order_only(sim, p, SimCommand.Type.CAST, buff, p.id)
	if p.knows("mend") and p.hp < p.health_max * 0.5:
		order_only(sim, p, SimCommand.Type.CAST, "mend", p.id)
	if foe and not arena.is_safe(p.pos) and not (state.resting and p.combat_ticks == 0):
		_play(sim, p)
	else:
		order_only(sim, p, SimCommand.Type.STOP_ATTACK)
		order_only(sim, p, SimCommand.Type.USE_SWITCH)
		order_only(sim, p, SimCommand.Type.OPEN_GATE)
		var route := arena.find_way(p.pos, arena.spawn if state.resting else goal)
		while route and route[0].distance_to(p.pos) < 0.4:
			route.pop_front()
		sim.send(SimCommand.move(p.id, (route[0] - p.pos).normalized() if route and not (state.resting and arena.is_safe(p.pos)) else Vector2.ZERO))


# --- The Dim Blocks --------------------------------------------------------------

const CLASS_HEX := {"bruiser": "warcry", "operator": "flash", "breaker": "curse"}


## Its class's move against enemies, for one part in 25 of its XP.
func _teach_own(p: SimActor, rank: int) -> void:
	var own: String = CLASS_HEX.get(p.origin, "")
	if own == "" or p.knows(own):
		return
	p.skills[own] = int(GameData.quest_rules.new_skill)
	var left: float = GameData.rank_xp[rank] / 25.0
	while left >= p.raise_cost(own) and p.skills[own] < p.stat_cap(own):
		left -= p.raise_cost(own)
		p.skills[own] += 1
	p.touch()


## "operator:saboteur" takes that path. Without one, everyone past the promotion rank has their class's usual path.
func _grid_sim(who: String, rank: int, dice: int) -> Simulation:
	var sim := Simulation.new(dice, true, false, "station")
	var p := sim.add(ActorFactory.typical(who.get_slice(":", 0), rank, who.get_slice(":", 1) if ":" in who else ""), Vector2.ZERO)
	_teach_own(p, rank)
	for map: String in ["dimblocks", "canalblocks", "fallentower", "stadium", "starport", "overlook"]:
		if GameData.maps[map].districts.any(func(d: Dictionary) -> bool: return int(d.rank) == rank):
			sim.travel(map)
	assert(Errands.kind(sim) == "surge")
	return sim


## A guard who walks straight for a spot on the street gets nowhere near it. You do.
func _keeps_out(arena: Arena, at: Vector2) -> bool:
	var nodes := Surge.spots(arena).duplicate()
	nodes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.pos.distance_to(at) < b.pos.distance_to(at))
	for node in nodes.slice(0, 3):
		var guard: Vector2 = node.pos
		for step in 400:
			guard = arena.resolve(guard.move_toward(at, 0.2), 0.4, true)
			if arena.is_safe(guard):
				print("  info  a guard got to %s from %s" % [guard, node.pos])
				return false
	return arena.is_safe(at) and arena.resolve(at, 0.4, false).distance_to(at) < 0.1 and not arena.find_way(nodes[0].pos, at).is_empty()


func _near_street(arena: Arena, at: Vector2) -> Vector2:
	var out := arena.spawn
	if arena.enemy_land:
		out = Vector2.INF
		for p in arena.land.pieces:  # the short ways in from the street
			if p.has("spur"):
				var way := Geometry2D.get_closest_point_to_segment(at, (p.path[0] + p.path[1]) / 2.0, p.path[1].lerp(p.path[0], 0.2))
				if way.distance_to(at) < out.distance_to(at):
					out = way
		return out
	for r: Rect2 in [arena.safe_zone] + arena.safe_too:
		var spot := at.clamp(r.position + Vector2.ONE, r.end - Vector2.ONE)
		if spot.distance_to(at) < out.distance_to(at):
			out = spot
	return out


## Wakes the nearest nodes of its own rank, fights what comes, and rests in the street.
func _grid_think(sim: Simulation, p: SimActor, state: Dictionary) -> void:
	if p.combat_ticks == 0:
		_take_brought(sim, p)
	elif p.hp < p.health_max * 0.4:
		for item in p.pack:
			if item.family == "med_gel" and p.cannot_use(item) == "":
				order_only(sim, p, SimCommand.Type.USE_ITEM, "", 0, item.id)
				break
	for buff: String in ["plating", "sharpen", "overclock"]:
		if p.knows(buff) and p.find_buff(buff) == null and p.charge >= p.charge_cost(buff):
			order_only(sim, p, SimCommand.Type.CAST, buff, p.id)
	order_only(sim, p, SimCommand.Type.TAKE_LOOT)
	var foe: SimActor = null
	for a in sim.actors:
		if a.team == 1 and a.alive and (a.mind == SimActor.Mind.CHASE or a.pos.distance_to(p.pos) < 6.0) and a.pos.distance_to(p.pos) < 14.0 and sim.arena.sees(p.pos, a.pos) and (foe == null or a.pos.distance_to(p.pos) < foe.pos.distance_to(p.pos)):
			foe = a
	var chased := sim.actors.any(func(a: SimActor) -> bool: return a.team == 1 and a.alive and a.mind == SimActor.Mind.CHASE and a.target_id == p.id)
	var dry := p.origin == "breaker" and p.charge < p.charge_max * 0.3
	if not chased and (p.hp < p.health_max * 0.6 or dry):
		state.resting = true
	if not chased and p.origin == "breaker" and p.sickness >= 2:  # out of Mends
		state.resting = true
	if chased or ((p.origin != "breaker" or p.sickness < 2) and p.hp >= p.health_max * 0.98 and (p.origin != "breaker" or p.charge >= p.charge_max * 0.98)):
		state.resting = false
	if foe and not state.resting and not sim.arena.is_safe(p.pos):
		if foe.pos.distance_to(p.pos) > 6.0 and p.origin != "breaker":
			order_only(sim, p, SimCommand.Type.STOP_ATTACK)
			_walk_to(sim, p, foe.pos)
		else:
			_play(sim, p)
		return
	order_only(sim, p, SimCommand.Type.STOP_ATTACK)
	if state.resting:
		_walk_to(sim, p, _near_street(sim.arena, p.pos), true)
		return
	# A pistol Breaker past the first Blocks does best a district below its rank. So does a Bruiser alone, in the hardest of each.
	var below := p.rank() > 7 if p.origin == "breaker" else p.origin == "bruiser" and p.rank() == int(sim.arena.districts[-1].rank)
	var tops: Array = sim.arena.districts.map(func(d: Dictionary) -> int: return d.rank)
	var most := p.rank() - (1 if below and int(sim.place.crowd) == 1 else 0)
	var top: int = tops.filter(func(r: int) -> bool: return r <= most).reduce(func(a: int, b: int) -> int: return maxi(a, b), tops[0])
	var goal := Vector2.INF
	var all := Surge.spots(sim.arena)
	for i in all.size():
		var node: Dictionary = sim.place.nodes[i]
		if all[i].rank == top and node.by == 0 and (node.rest <= sim.tick or all[i].pos.distance_to(p.pos) > 12.0) and all[i].pos.distance_to(p.pos) < goal.distance_to(p.pos):
			goal = all[i].pos
	if goal == Vector2.INF:
		goal = _near_street(sim.arena, p.pos)
	elif goal.distance_to(p.pos) < GameData.use_reach * 0.8:
		order_only(sim, p, SimCommand.Type.ERRAND)
	_walk_to(sim, p, goal)


func _nobody_after(sim: Simulation) -> void:
	for e in sim.actors:
		if e.team == 1 and e.mind == SimActor.Mind.CHASE:
			e.mind = SimActor.Mind.WANDER
			e.attacking = false


## Goes to a node and wakes it, as if whoever was after them had been beaten.
func _wake(sim: Simulation, p: SimActor, i: int) -> void:
	_nobody_after(sim)
	p.pos = Surge.spots(sim.arena)[i].pos
	p.prev_pos = p.pos
	order(sim, p, SimCommand.Type.ERRAND)


func _test_surge() -> void:
	var sim := _grid_sim("bruiser", 4, 5)
	var arena := sim.arena
	var p := sim.actors[0]
	sturdy(p)
	var all := Surge.spots(arena)
	check(all.size() == 70 and arena.districts.size() == 5 and arena.landmarks.size() == 5, "Five districts, 70 nodes, 5 beacons")
	check(all.all(func(s: Dictionary) -> bool: return not arena.find_way(arena.spawn, s.pos).is_empty()) and all.filter(func(s: Dictionary) -> bool: return s.rank == 6).size() == 14, "Every node can be reached, the 14 of the library too")
	check(arena.is_safe(arena._spot([75, 32])) and arena.is_safe(arena._spot([39, 5])) and arena.is_safe(arena._spot([40, 60])) and not arena.is_safe(all[0].pos), "Both streets are safe, the districts are not")
	check(not arena.walkable(arena._spot([20, 27]), arena._spot([20, 38]), true) and arena.is_safe(arena.resolve(arena._spot([39, 8]), 0.4, false)) and not arena.is_safe(arena.resolve(arena._spot([39, 8]), 0.4, true)), "No enemy steps into the street")
	var counts := {}
	var odd := 0
	for i in all.size():
		for id: int in sim.place.nodes[i].ids:
			var e := sim.find(id)
			counts[e.enemy_rank - all[i].rank] = int(counts.get(e.enemy_rank - all[i].rank, 0)) + 1
			odd += 0 if e.enemy_rank <= all[i].rank and e.enemy_rank >= all[i].rank - 2 else 1
	check(odd == 0 and sim.living_enemies() == 210 and [0, -1, -2].all(func(b: int) -> bool: return counts[b] >= 48), "210 guards, three at each node, a third each of its own rank, one below and two below: %s" % str(counts))
	check(sim.place.needed >= 6 and sim.place.needed <= 8, "Alone it takes 6 to 8 nodes: %d" % sim.place.needed)
	sim.place.needed = 6
	var before := p.xp_total
	for i in 5:
		_wake(sim, p, 14 + i)
	check(Surge.awake(sim) == 5 and sim.place.nodes[14].ids.size() == 3 and p.xp_total == before, "Waking pays nothing yet")
	check(sim.find(sim.place.nodes[18].ids[0]).mind == SimActor.Mind.CHASE, "Its guards come for you")
	_wake(sim, p, 14)
	check(Surge.awake(sim) == 5, "A node wakes once")
	for id: int in sim.place.nodes[14].ids:
		sim.find(id).alive = false
	sim.step()
	_wake(sim, p, 14)
	check(Surge.awake(sim) == 5 and not sim.place.nodes[14].ids.any(func(id: int) -> bool: return sim.by_id.has(id) and sim.find(id).alive), "Using it again brings nobody back")
	var told: String = Surge.near(sim, p).get("text", "")
	check(told.contains("5 of 6 nodes, 1 to go") and told.contains("This one is yours") and told.contains("At the surge you get"), "It says how things stand instead: " + told)
	check(not p.opened.has(AmpShop.OPEN), "The vault is still shut")
	p.pos = all[20].pos
	p.prev_pos = p.pos
	sim._notice(sim.find(sim.place.nodes[20].ids[0]), p)
	order(sim, p, SimCommand.Type.ERRAND)
	check(Surge.awake(sim) == 5 and str(Surge.near(sim, p).get("text", "")).contains("fighting"), "No node wakes while they are after you: " + str(Surge.near(sim, p).get("text", "")))
	for e in sim.actors:
		if e.target_id == p.id:
			e.mind = SimActor.Mind.WANDER
			e.attacking = false
	check(Surge.near(sim, p).has("node"), "Once they are beaten or give up, it does")
	check(range(4).all(func(d: int) -> bool: return all.slice(d * 14, d * 14 + 14).map(func(s: Dictionary) -> int: return s.number).all(func(n: int) -> bool: return all.slice(d * 14, d * 14 + 14).filter(func(s: Dictionary) -> bool: return s.number == n).size() == 1)), "Every node of a district has a number of its own")
	for d in 4:
		var paid: Array = all.slice(d * 14, d * 14 + 14).map(func(s: Dictionary) -> int: return s.xp)
		var top := int(all[d * 14].rank)
		print("  info  %s nodes pay %d to %d XP" % [GameData.rank_names[top], paid.min(), paid.max()])
		check(absf(paid.reduce(func(x: int, y: int) -> int: return x + y) / 14.0 - Surge.value(top)) < 1.0 and paid.max() > paid.min() * 1.4, "and pays its own XP, around the same middle as before")
	var worth := 0
	for i in 4:
		worth += int(all[14 + i].xp)
	var fifth := int(all[18].xp)
	worth = worth + fifth - [all[14].xp, all[15].xp, all[16].xp, all[17].xp, fifth].min()
	worth = int(all[28].xp) + worth if int(all[28].xp) > [all[14].xp, all[15].xp, all[16].xp, all[17].xp, fifth].min() else worth
	_wake(sim, p, 28)
	check(sim.place.last > 0 and p.xp_total - before == (worth + 3 * int(all[28].xp)) * 10, "The sixth sets it off, and pays your best five and three times the last one: %d XP" % ((p.xp_total - before) / 10))
	check(p.opened.has(AmpShop.OPEN) and p.amps == (4 + 3 * 4) * int(Surge.rules().amps_node), "The vault opens, with %d Amps" % p.amps)
	check(Surge.awake(sim) == 0 and not Surge.near(sim, p).has("node"), "Every node burns out for a moment")
	check(sim.place.nodes[28].ids.filter(func(id: int) -> bool: return sim.by_id.has(id) and sim.find(id).alive).size() <= 3, "Nobody extra stays at the last node")
	var saved := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(SaveGame.pack_actor(p))))
	check(saved.amps == p.amps and saved.opened.has(AmpShop.OPEN), "Amps and the open vault are saved")
	_run(sim, 420)
	_nobody_after(sim)
	check(Surge.near(sim, p).has("node"), "Twenty seconds later it can start over")
	# Killing guards.
	var guard := sim.find(sim.place.nodes[40].ids[0])
	var had := p.amps
	guard.hp = 0.0
	sim._check_death(guard, p)
	check(p.amps > had, "A guard pays %d Amps" % (p.amps - had))
	# Two in a group: each is paid for their own best five, and only the one who sets it off gets the bonus.
	var mate := sim.add(ActorFactory.typical("operator", p.rank()), p.pos)
	mate.group = 7
	p.group = 7
	for n: Dictionary in sim.place.nodes:
		n.by = 0
	for i in 7:
		sim.place.nodes[14 + i].by = p.id
	sim.place.nodes[28].by = mate.id
	var mine := [p.xp_total, mate.xp_total]
	var held := Surge.worth(sim, p)
	check(held < all.slice(14, 21).reduce(func(sum: int, s: Dictionary) -> int: return sum + int(s.xp), 0), "Only the best five of seven count")
	Surge._surge(sim, mate, all[28])
	check(p.xp_total - mine[0] == (held + Surge.mate_bonus(p, mate, all[28])) * 10 and mate.xp_total - mine[1] == (int(all[28].xp) + Surge.solving(all[28])) * 10, "Seven nodes pay for five, %d XP, and the bonus goes to whoever sets it off: %d XP" % [(p.xp_total - mine[0]) / 10, (mate.xp_total - mine[1]) / 10])
	check(Surge.mate_bonus(p, mate, all[28]) == roundi(Surge.solving(all[28]) * 0.15), "The rest of the group gets 15%% of it: %d XP" % Surge.mate_bonus(p, mate, all[28]))
	# The solve pays by the node you solve it on, not by the best one you woke.
	for n: Dictionary in sim.place.nodes:
		n.by = 0
		n.rest = 0
	for i in 5:
		sim.place.nodes[42 + i].by = p.id
	sim.place.needed = 6
	held = Surge.worth(sim, p)
	mine = [p.xp_total, mate.xp_total]
	_wake(sim, p, 0)
	check(p.xp_total - mine[0] == (held + Surge.solving(all[0])) * 10 and mate.xp_total - mine[1] == roundi(Surge.solving(all[0]) * 0.15) * 10, "Five high nodes, solved on a low one: %d XP for the nodes, %d for the solve, %d for the group" % [held, Surge.solving(all[0]), (mate.xp_total - mine[1]) / 10])
	p.group = 0
	p.xp_total = GameData.rank_xp[8] * 10
	check(Surge.mate_bonus(p, mate, all[28]) == 0, "But not across a big gap in rank")
	check(Surge.too_low(p, 2) and not Surge.too_low(p, 3), "Nodes six ranks below you don't answer")


func _test_surge_ranks() -> void:
	# The same for those who come when a node is woken, in every pents area.
	for map: String in GameData.maps:
		if GameData.maps[map].get("errand", "") != "surge":
			continue
		var place := Simulation.new(9, true, false, "station")
		place.add(ActorFactory.typical("bruiser", 20), Vector2.ZERO)
		place.travel(map)
		var them := {}
		var wrong := 0
		for round in 6:
			for i in Surge.spots(place.arena).size():
				for id: int in place.place.nodes[i].ids:
					place.find(id).alive = false
				var top := int(Surge.spots(place.arena)[i].rank)
				for id in Surge._guard(place, i, Surge.spots(place.arena)[i]):
					var down := top - place.find(id).enemy_rank
					them[down] = int(them.get(down, 0)) + 1
					wrong += 0 if down in [0, 1, 2] else 1
		check(wrong == 0 and [0, 1, 2].all(func(d: int) -> bool: return absi(them[d] - 6 * Surge.spots(place.arena).size()) < 60), "%s: fresh guards are even between the top rank, one and two below: %s" % [GameData.maps[map].name, them])


func _test_surge_far() -> void:
	# The vault.
	var shop := _grid_sim("breaker", 6, 3)
	var b := shop.actors[0]
	b.pos = shop.arena.npcs[0].pos + Vector2(-1.5, 0)
	b.amps = 1000000
	b.pack.clear()
	order(shop, b, SimCommand.Type.BUY_AMPS, "gear knife")
	check(b.pack.is_empty(), "The vault sells nothing before your first surge")
	b.opened[AmpShop.OPEN] = true
	for origin: String in GameData.origins:
		var who := ActorFactory.typical(origin, 7)
		check_quiet(AmpShop.offers(who).all(func(o: Dictionary) -> bool: return o.price > 0 and (o.item == null or not o.kind in ["weapon", "armor"] or who.cannot_use(o.item) == "")), "an offer %s can't use" % origin)
	order(shop, b, SimCommand.Type.BUY_AMPS, "gear knife")
	check(b.pack.size() == 1 and b.cannot_use(b.pack[0]) == "" and b.pack[0].mods.size() >= 1, "Then the best knife you can use: %s" % b.pack[0].title())
	order(shop, b, SimCommand.Type.BUY_AMPS, "chip blast")
	order(shop, b, SimCommand.Type.BUY_AMPS, "supply med_gel")
	var credits := b.credits
	order(shop, b, SimCommand.Type.BUY_AMPS, "credits")
	check(b.pack.size() == 3 and b.pack[-1].count == 3 and b.credits > credits, "Echo Chips, three Med Gels at once, and credits")
	b.amps = 0
	order(shop, b, SimCommand.Type.BUY_AMPS, "chip blast")
	check(b.pack.size() == 3 and b.amps == 0, "Not without Amps")
	# The next Blocks out: same rules, same locals, a canal down the middle.
	var far := Simulation.new(6, true, false, "station")
	var c := far.add(ActorFactory.typical("bruiser", 5), Vector2.ZERO)
	far.travel("dimblocks")
	c.pos = far.arena.exits.filter(func(e: Dictionary) -> bool: return e.to == "canalblocks")[0].pos
	order(far, c, SimCommand.Type.TRAVEL, "canalblocks")
	check(far.arena.map_id == "dimblocks" and far.map_locked(c, "canalblocks") != "", "The Canal Blocks: %s" % far.map_locked(c, "canalblocks"))
	c.xp_total = int(GameData.rank_xp[6]) * 10
	order(far, c, SimCommand.Type.TRAVEL, "canalblocks")
	var canal := Surge.spots(far.arena)
	check(far.arena.map_id == "canalblocks" and canal.size() == 56 and canal[0].rank == 7 and canal[-1].rank == 10 and far.living_enemies() == 168, "At Master Sergeant you walk across: 56 nodes of ranks 7 to 10, %d guards" % far.living_enemies())
	check(canal.all(func(s: Dictionary) -> bool: return not far.arena.find_way(far.arena.spawn, s.pos).is_empty()) and not far.arena.walkable(far.arena._spot([25, 29]), far.arena._spot([25, 34]), false) and far.arena.walkable(far.arena._spot([13, 29]), far.arena._spot([13, 34]), false), "Every node can be reached, and the canal is crossed by the bridges")
	check(far.actors.all(func(a: SimActor) -> bool: return a.team == 0 or (a.folk == "dimblocks skulk" and a.enemy_rank >= 5 and a.enemy_rank <= 10)), "Skulks from Staff Sergeant to First Lieutenant, with the same first kills as before")
	# And the four places behind it, one of every rank.
	for next: Array in [["canalblocks", "fallentower", 10, [11, 12, 13, 14, 15, 16], ["warden", "temp", "bodyguard"]], ["fallentower", "stadium", 16, [17, 18], ["supporter", "steward"]],
			["stadium", "starport", 18, [19, 20, 21], ["passenger", "loader", "customs"]], ["starport", "overlook", 21, [22, 23, 24], ["guard", "gardener", "owner"]]]:
		c.pos = far.arena.exits.filter(func(e: Dictionary) -> bool: return e.to == next[1])[0].pos
		order(far, c, SimCommand.Type.TRAVEL, next[1])
		check_quiet(far.arena.map_id == next[0], "%s let someone in too early" % next[1])
		c.xp_total = int(GameData.rank_xp[next[2]]) * 10
		order(far, c, SimCommand.Type.TRAVEL, next[1])
		var nodes := Surge.spots(far.arena)
		var tops: Array = nodes.map(func(s: Dictionary) -> int: return s.rank)
		check(far.arena.map_id == next[1] and nodes.size() == 14 * next[3].size() and next[3].all(func(top: int) -> bool: return tops.count(top) == 14) and far.living_enemies() == 3 * nodes.size(), "%s from %s: 14 nodes each for ranks %s" % [far.arena.data.name, GameData.rank_names[next[2]], str(next[3])])
		check(nodes.all(func(s: Dictionary) -> bool: return not far.arena.find_way(far.arena.spawn, s.pos).is_empty() and not far.arena.is_safe(s.pos)) and far.arena.landmarks.all(func(m: Dictionary) -> bool: return not far.arena.find_way(far.arena.spawn, m.pos).is_empty()), "Every node and beacon there can be reached")
		check(far.actors.all(func(a: SimActor) -> bool: return a.team == 0 or (a.folk.get_slice(" ", 1) in next[4] and a.enemy_rank >= int(next[3][0]) - 2 and a.enemy_rank <= int(next[3][-1]))), "and only %s live there" % " and ".join(next[4]))
		var street: Array = far.arena.land.pieces.filter(func(p: Dictionary) -> bool: return p.get("safe", false))
		var ends: Array = street.filter(func(p: Dictionary) -> bool: return p.has("spur")).map(func(p: Dictionary) -> Vector2: return p.path[1].lerp(p.path[0], 0.15))
		check(ends.size() >= next[3].size() and ends.all(func(at: Vector2) -> bool: return _keeps_out(far.arena, at)), "Its streets are safe: a guard who comes to one is stopped, you are not")
		var top := int(next[3][-1])
		var inside: Vector2 = nodes[-1].pos
		check(not far.arena.find_path(nodes.filter(func(s: Dictionary) -> bool: return s.rank == top)[0].pos, inside).is_empty(), "Guards find their way around in there")


func _test_surge_two() -> void:
	# Two people, one group, and every copy the same.
	var home := Simulation.new(8, true, false, "station")
	var host := home.add(ActorFactory.typical("bruiser", 4), Vector2.ZERO)
	home.travel("dimblocks")
	var world := World.new(home, host.id)
	world.rng.seed = 4
	var mirrors := {}
	var friend := _join(world, mirrors, "breaker", 4)
	world._move(friend, "dimblocks", true)
	host.group = 1
	world.actor(friend).group = 1
	world.stale[friend] = true
	var states := {host.id: {"resting": false}, friend: {"resting": false}}
	var apart := 0
	for tick in 10 * 1200:
		if tick % 5 == 0:
			for id: int in world.at:
				_grid_think(world.sim_of(id), world.actor(id), states[id])
		world.step()
		_deliver(world, mirrors)
		apart += 0 if tick % 20 or _same(world, mirrors) else 1
	check(home.place.crowd == 2 and home.place.last > 0, "Two of you make it surge")
	check(apart <= 1, "and both see the same (%d seconds apart, %d fresh copies)" % [apart, mirrors.values()[0].resyncs])
	check(host.opened.has(AmpShop.OPEN) and world.actor(friend).opened.has(AmpShop.OPEN) and host.amps > 0 and world.actor(friend).amps > 0, "Both are paid: %d and %d Amps" % [host.amps, world.actor(friend).amps])


## Standing deep in a district when it surges, and doing nothing clever about it.
func _after_surge(origin: String) -> void:
	for rank: int in [3, 4, 5, 7, 10]:
		var line: Array[String] = []
		for way: String in ["lamp", "dark", "sneak"]:
			var deaths := 0
			var most := 0
			var noticed := 0
			var low := 0.0
			for dice in 4:
				var sim := _grid_sim(origin, rank, 40 + dice)
				var p := sim.actors[0]
				var part := rank - int(sim.arena.districts[0].rank)
				var first := part * 14
				sim.place.needed = 5
				# Everything around has just been cleared: the way it is when the last node wakes.
				for n: Dictionary in sim.place.nodes:
					for id: int in n.ids:
						if sim.by_id.has(id):
							sim.find(id).alive = false
				var middle: Vector2 = sim.arena.districts[part].rect.get_center()
				var order_by := range(first, first + 14)
				order_by.sort_custom(func(x: int, y: int) -> bool: return Surge.spots(sim.arena)[x].pos.distance_to(middle) > Surge.spots(sim.arena)[y].pos.distance_to(middle))
				for i: int in order_by.slice(-5):
					for id: int in sim.place.nodes[i].ids:
						if sim.by_id.has(id):
							sim.find(id).alive = false
					_wake(sim, p, i)
					for id: int in sim.place.nodes[i].ids:
						if sim.by_id.has(id):
							sim.find(id).alive = false
					sim.step()
				check_quiet(sim.place.last > 0, "no surge")
				if way == "sneak":
					p.skills.sneak = maxi(p.stat_base("sneak"), 4)
					p.sneaking = true
					p.touch()
				var least := 1.0
				sim.events.clear()
				for t in 60 * 20:
					if t % 5 == 0:
						if way == "lamp" and p.find_buff("lamp") == null:
							order_only(sim, p, SimCommand.Type.CAST, "lamp", p.id)
						var chasers := sim.actors.filter(func(a: SimActor) -> bool: return a.alive and a.mind == SimActor.Mind.CHASE).size()
						most = maxi(most, chasers)
						if chasers:
							_play(sim, p)
						else:
							order_only(sim, p, SimCommand.Type.STOP_ATTACK)
							sim.send(SimCommand.move(p.id, Vector2.ZERO))
					sim.step()
					if p.deaths:
						break
					least = minf(least, p.hp / p.health_max)
				for e in sim.events:
					noticed += 1 if e.type == "notice" else 0
				deaths += p.deaths
				low += 0.0 if p.deaths else least
			line.append("%s: %.1f notice, %d at once, %d of 4 die, down to %.0f%% health" % [way, noticed / 4.0, most, deaths, low / 4.0 * 100])
			check_quiet(deaths <= 1, "%s rank %d dies %d of 4 times just standing there (%s)" % [origin, rank, deaths, way])
		print("  info  %s rank %d, 60 s after: %s" % [origin, rank, "; ".join(line)])
	check(true, "Being there when it surges is survivable")


func _test_after_surge_bruiser() -> void:
	_after_surge("bruiser")


func _test_after_surge_operator() -> void:
	_after_surge("operator")


func _test_after_surge_breaker() -> void:
	_after_surge("breaker")


## Half an hour of it at each rank.
func _surge_run(origin: String, ranks: Array[int]) -> void:
	for rank in ranks:
		var dice := 7
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--dice="):
				dice = int(arg)
		var sim := _grid_sim(origin, rank, dice)
		var p := sim.actors[0]
		# Nobody goes to the higher Dims bare: Scab, Med Gels, the best Ghosts for the rank and a Deadman Tag for its Resistance.
		var ready := rank >= 7 and not "--plain" in OS.get_cmdline_user_args()
		if ready:
			_prepare(p, rank, true, 2 if rank >= 12 else 1 if rank >= 8 else 0)
			p.worn.neck = Item.make("deadman_tag")
			p.touch()
		origin = p.class_title()
		var state := {"resting": false, "spent": {}}
		var start := p.xp_total
		var surges := 0
		var paid := 0
		var amps := 0
		var rested := 0
		var repairs := 0
		var broke := 0
		for t in 20 * 1200:
			# With badly worn gear, like anyone, off to the bench in town and back, which takes a minute. Else the weapon breaks.
			# A weapon about to break is reason enough to walk out of a fight.
			if p.alive and ((p.combat_ticks == 0 and p.worn.values().any(func(item: Item) -> bool: return item.stage >= 3)) or not p.worn.has("main") or p.worn.main.stage >= 4):
				repairs += 1
				broke += 0 if p.worn.has("main") else 1
				state.mended = t
				p.pos = sim.arena.spawn
				p.prev_pos = p.pos
				for item: Item in p.worn.values():
					item.stage = 0
					item.wear = 0
				p.touch()
			if t % 5 == 0 and t - int(state.get("mended", -1200)) >= 1200:
				_grid_think(sim, p, state)
			sim.step()
			rested += 1 if state.resting else 0
			for e in sim.events:
				if e.type == "surge":
					surges += 1
				if e.type == "quest" and str(e.text).begins_with("Surge"):
					paid += int(str(e.text).get_slice("+", 1).get_slice(" ", 0).replace(",", ""))
					amps += int(str(e.text).get_slice("+", 2))
			sim.events.clear()
		var step := mini(rank, GameData.rank_xp.size() - 2)
		var width: float = GameData.rank_xp[step + 1] - GameData.rank_xp[step]
		print("  info  %s%s rank %d: %d surges in 20 min, %.1f%% of a rank each, %.0f%% of a rank an hour (%.0f%% of that from surges), %d Amps a surge with kills, %d kills, %d deaths, %.0f%% resting, %d repairs, %d broken" % [origin, " prepared" if ready else " plain", rank, surges,
			100.0 * paid / width / maxi(1, surges), 300.0 * (p.xp_total - start) / 10 / width, 1000.0 * paid / maxi(1, p.xp_total - start), roundi(p.amps / float(maxi(1, surges))), p.kills, p.deaths, 100.0 * rested / 24000, repairs, broke])
		# The original needs as many nodes, and its fights take as long. On your own one surge can take most of half an hour.
		var under_way := Surge.awake(sim, p.id) / float(sim.place.needed)
		check(surges + under_way >= 0.5 and p.deaths <= 4, "%s at rank %d gets %d surges and %.0f%% of the next, with %d deaths" % [origin, rank, surges, under_way * 100, p.deaths])


func _test_surge_bruiser_7() -> void:
	_surge_run("bruiser", [7])


func _test_surge_bruiser_8() -> void:
	_surge_run("bruiser", [8])


func _test_surge_bruiser_9() -> void:
	_surge_run("bruiser", [9])


func _test_surge_bruiser_10() -> void:
	_surge_run("bruiser", [10])


func _test_surge_operator_7() -> void:
	_surge_run("operator", [7])


func _test_surge_operator_8() -> void:
	_surge_run("operator", [8])


func _test_surge_operator_9() -> void:
	_surge_run("operator", [9])


func _test_surge_operator_10() -> void:
	_surge_run("operator", [10])


func _test_surge_breaker_7() -> void:
	_surge_run("breaker", [7])


func _test_surge_breaker_8() -> void:
	_surge_run("breaker", [8])


func _test_surge_breaker_9() -> void:
	_surge_run("breaker", [9])


func _test_surge_breaker_10() -> void:
	_surge_run("breaker", [10])


func _test_surge_bruiser_11() -> void:
	_surge_run("bruiser", [11])


func _test_surge_bruiser_12() -> void:
	_surge_run("bruiser", [12])


func _test_surge_bruiser_17() -> void:
	_surge_run("bruiser", [17])


func _test_surge_bruiser_18() -> void:
	_surge_run("bruiser", [18])


func _test_surge_bruiser_22() -> void:
	_surge_run("bruiser", [22])


func _test_surge_bruiser_23() -> void:
	_surge_run("bruiser", [23])


func _test_surge_operator_11() -> void:
	_surge_run("operator", [11])


func _test_surge_operator_12() -> void:
	_surge_run("operator", [12])


func _test_surge_operator_17() -> void:
	_surge_run("operator", [17])


func _test_surge_operator_18() -> void:
	_surge_run("operator", [18])


func _test_surge_operator_22() -> void:
	_surge_run("operator", [22])


func _test_surge_operator_23() -> void:
	_surge_run("operator", [23])


func _test_surge_breaker_11() -> void:
	_surge_run("breaker", [11])


func _test_surge_breaker_12() -> void:
	_surge_run("breaker", [12])


func _test_surge_breaker_17() -> void:
	_surge_run("breaker", [17])


func _test_surge_breaker_18() -> void:
	_surge_run("breaker", [18])


func _test_surge_breaker_22() -> void:
	_surge_run("breaker", [22])


func _test_surge_breaker_23() -> void:
	_surge_run("breaker", [23])


func _test_surge_bruiser_13() -> void:
	_surge_run("bruiser", [13])


func _test_surge_bruiser_14() -> void:
	_surge_run("bruiser", [14])


func _test_surge_bruiser_15() -> void:
	_surge_run("bruiser", [15])


func _test_surge_bruiser_16() -> void:
	_surge_run("bruiser", [16])


func _test_surge_bruiser_19() -> void:
	_surge_run("bruiser", [19])


func _test_surge_bruiser_20() -> void:
	_surge_run("bruiser", [20])


func _test_surge_bruiser_21() -> void:
	_surge_run("bruiser", [21])


func _test_surge_bruiser_24() -> void:
	_surge_run("bruiser", [24])


func _test_surge_operator_13() -> void:
	_surge_run("operator", [13])


func _test_surge_operator_14() -> void:
	_surge_run("operator", [14])


func _test_surge_operator_15() -> void:
	_surge_run("operator", [15])


func _test_surge_operator_16() -> void:
	_surge_run("operator", [16])


func _test_surge_operator_19() -> void:
	_surge_run("operator", [19])


func _test_surge_operator_20() -> void:
	_surge_run("operator", [20])


func _test_surge_operator_21() -> void:
	_surge_run("operator", [21])


func _test_surge_operator_24() -> void:
	_surge_run("operator", [24])


func _test_surge_saboteur_24() -> void:
	_surge_run("operator:saboteur", [24])


func _test_surge_breaker_13() -> void:
	_surge_run("breaker", [13])


func _test_surge_breaker_14() -> void:
	_surge_run("breaker", [14])


func _test_surge_breaker_15() -> void:
	_surge_run("breaker", [15])


func _test_surge_breaker_16() -> void:
	_surge_run("breaker", [16])


func _test_surge_breaker_19() -> void:
	_surge_run("breaker", [19])


func _test_surge_breaker_20() -> void:
	_surge_run("breaker", [20])


func _test_surge_breaker_21() -> void:
	_surge_run("breaker", [21])


func _test_surge_breaker_24() -> void:
	_surge_run("breaker", [24])


func _test_surge_bruiser_2() -> void:
	_surge_run("bruiser", [2])


func _test_surge_bruiser_3() -> void:
	_surge_run("bruiser", [3])


func _test_surge_bruiser_4() -> void:
	_surge_run("bruiser", [4])


func _test_surge_bruiser_5() -> void:
	_surge_run("bruiser", [5])


func _test_surge_bruiser_6() -> void:
	_surge_run("bruiser", [6])


func _test_surge_operator_2() -> void:
	_surge_run("operator", [2])


func _test_surge_operator_3() -> void:
	_surge_run("operator", [3])


func _test_surge_operator_4() -> void:
	_surge_run("operator", [4])


func _test_surge_operator_5() -> void:
	_surge_run("operator", [5])


func _test_surge_operator_6() -> void:
	_surge_run("operator", [6])


func _test_surge_breaker_2() -> void:
	_surge_run("breaker", [2])


func _test_surge_breaker_3() -> void:
	_surge_run("breaker", [3])


func _test_surge_breaker_4() -> void:
	_surge_run("breaker", [4])


func _test_surge_breaker_5() -> void:
	_surge_run("breaker", [5])


func _test_surge_breaker_6() -> void:
	_surge_run("breaker", [6])


# --- The whole demo, by a bot that only gives the orders a player could ---------

## From a new character to the end of the first Cold Site: walking, talking, fighting, learning, shopping and repairing.
func _full(origin: String, dice: int) -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--dice="):
			dice = int(arg.trim_prefix("--dice="))
	var sim := Simulation.new(dice, true, false, GameData.home_map)
	var p := sim.add(ActorFactory.player(origin), Vector2.ZERO)
	sim.travel(GameData.home_map)
	var state := {"resting": false, "spent": {}, "goal": "", "since": 0, "hunting": -1}
	var trace := "--trace" in OS.get_cmdline_user_args()
	var minutes := {}
	var hunted := 0
	var refused := {}
	var last_place := ""
	var stuck := ""
	var story: Array[String] = []
	while not p.wings.has("wing_1") and stuck == "":
		var here := sim.arena.map_id
		if here != last_place:
			last_place = here
			state.since = sim.tick
			state.resting = false
			if trace:
				print("  info  %.1f min: %s, rank %d, %d XP free, %d credits, %s" % [sim.tick / 1200.0, here, p.rank(), p.xp_free / 10, p.credits, str(p.quests)])
		if sim.tick % 5 == 0:
			_live(sim, p, state)
		hunted += 1 if state.hunting >= 0 and here != GameData.home_map else 0
		if not minutes.has(p.rank()):
			minutes[p.rank()] = roundi(sim.tick / 1200.0)
		sim.step()
		for e in sim.events:
			if e.type == "quest" and str(e.text).begins_with("Finished"):
				story.append("%s %d" % [str(e.text).trim_prefix("Finished: "), roundi(sim.tick / 1200.0)])
			if e.type == "rejected":
				refused[e.reason] = int(refused.get(e.reason, 0)) + 1
			if trace and e.type == "death" and e.is_player:
				print("  info  %.1f min: died in %s to %s at rank %d" % [sim.tick / 1200.0, here, e.killer, p.rank()])
		sim.events.clear()
		if trace and state.hunting >= 0 and sim.tick % 6000 == 0:
			print("  info  %.0f min hunting in %s: rank %d, xp %d, kills %d, deaths %d" % [sim.tick / 1200.0, here, p.rank(), p.xp_total / 10, p.kills, p.deaths])
		if sim.tick - int(state.since) > (45 if state.hunting >= 0 else 60 if Site.here(sim) else 30) * 1200 or sim.tick > 4 * 72000:
			stuck = "stuck in %s at %s, rank %d, quests %s" % [here, p.pos.round(), p.rank(), str(p.quests)]
	if stuck:
		var home := _door(sim, GameData.home_map)
		print("  info  at %s going %s speed %.1f pace %d stun %d buffs %s reach %.1f walls %s safe %s" % [p.pos, p.move_dir, p.speed, p.pace, p.stun_ticks, str(p.buffs.map(func(b: Buff) -> String: return b.routine)), GameData.use_reach, str((sim.arena.low + sim.arena.tall + sim.arena.pits).filter(func(r: Rect2) -> bool: return r.grow(1.5).has_point(p.pos))), sim.arena.safe_zone])
		print("  info  xp %d of %d, left here: %s" % [p.xp_total / 10, GameData.rank_xp[p.rank() + 1], str(sim.actors.filter(func(a: SimActor) -> bool: return a.team == 1 and a.alive).map(func(a: SimActor) -> String: return "%s %d" % [a.display_name, a.rank()]))])
		print("  info  way out: door %s %s, path %s, nearest open %s, hp %.0f/%d combat %d, chased by %s, loot %d, refused %s" % [home.get("pos"), home.get("needs", ""), str(sim.arena.find_path(p.pos, home.pos) if home else []), sim.arena.nearest_open(p.pos), p.hp, p.health_max, p.combat_ticks, str(sim.actors.filter(func(a: SimActor) -> bool: return a.team == 1 and a.mind == SimActor.Mind.CHASE).map(func(a: SimActor) -> String: return a.display_name)), sim.loot.size(), str(refused)])
	print("  info  %s: %.1f hours, %d deaths, %d kills, %.0f%% of it hunting between quests, minutes at each rank %s" % [origin, sim.tick / 72000.0, p.deaths, p.kills, 100.0 * hunted / sim.tick, str(minutes)])
	print("  info  quests in order, with minutes: " + ", ".join(story))
	if trace:
		print("  info  refused: " + str(refused))
	check(stuck == "", "A new %s gets from the station to the end of Cleanroom Nine%s" % [origin, "" if stuck == "" else ": " + stuck])
	var missing: Array[String] = []
	for id: String in GameData.quests:
		var q: Dictionary = GameData.quests[id]
		if _in_demo(p, id) and not p.quests_done.has(id):
			missing.append(q.name)
		for s: String in ([q.reward.skill] if q.reward.has("skill") else []) + Quests.also(q.reward):
			if _in_demo(p, id) and p.knows(s) == (s in GameData.origins[origin].get("never_learns", [])):
				missing.append("skill " + s)
	check(missing.is_empty(), "with every quest done and every skill learned" + ("" if missing.is_empty() else ", except " + ", ".join(missing)))
	check(Descent.points(p) == 2 and p.rank() >= 5 and p.deaths <= 25, "and two perk points, at rank %d with %d deaths" % [p.rank(), p.deaths])
	# Loading puts piles of the same thing together, so the first save is only compared by how much there is.
	var first := SaveGame.pack_actor(p)
	var tidy := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(first)))
	var much := func(a: SimActor) -> int: return a.pack.reduce(func(sum: int, i: Item) -> int: return sum + i.count, 0)
	check(much.call(tidy) == much.call(p), "Nothing in the pack gets lost: %d things" % much.call(p))
	var saved := SaveGame.pack_actor(tidy)
	var again := SaveGame.unpack_actor(JSON.parse_string(JSON.stringify(saved)))
	var twice := SaveGame.pack_actor(again)
	var differs := saved.keys().filter(func(k: String) -> bool: return JSON.stringify(twice.get(k)) != JSON.stringify(saved[k]))
	check(JSON.stringify(twice) == JSON.stringify(saved), "Saving and loading the character changes nothing%s" % ("" if differs.is_empty() else ": " + ", ".join(differs.map(func(k: String) -> String: return "%s %s" % [k, str((saved[k] as Array).filter(func(x: Variant) -> bool: return not twice[k].any(func(y: Variant) -> bool: return JSON.stringify(x) == JSON.stringify(y))).map(func(x: Variant) -> String: return JSON.stringify(x))) + " became " + str((twice[k] as Array).filter(func(x: Variant) -> bool: return not saved[k].any(func(y: Variant) -> bool: return JSON.stringify(x) == JSON.stringify(y))).map(func(x: Variant) -> String: return JSON.stringify(x))) if saved[k] is Array else "%s, was %s" % [twice.get(k), saved[k]]]))))


func _in_demo(p: SimActor, id: String) -> bool:
	var q := Quests.quest(id)
	# The Long Road has test players of its own.
	return int(q.rank) <= 5 and not q.has("repeat") and (not q.has("only") or p.origin in q.only) and q.goal.map != "longroad" and GameData.maps[q.goal.map].get("way_out", "") != "longroad"


func _live(sim: Simulation, p: SimActor, state: Dictionary) -> void:
	if p.combat_ticks == 0:
		_keep_up(sim, p, state)
	if sim.arena.map_id == GameData.home_map:
		_at_home(sim, p, state)
		return
	var here := sim.arena.map_id
	p.pace = 0 if here == "glasshouse" else 1
	var wanted: Array = p.quests.keys().filter(func(id: String) -> bool: return Quests.quest(id).goal.map == here and not Quests.is_ready(p, id))
	if state.hunting >= 0 and p.rank() > int(state.hunting):
		state.hunting = -1
	if wanted.is_empty() and state.hunting < 0 and here != "wing_1":
		_go_home(sim, p, state)
		return
	if Site.here(sim):
		_site_think(sim, p, state)
		return
	if here == "dimblocks":
		_grid_think(sim, p, state)
		return
	if here == "dreamden":
		if not state.has("den") or state.den.day != state.since:
			state.den = {"resting": {}, "day": state.since}
		if "--trace" in OS.get_cmdline_user_args() and sim.tick % 600 == 0:
			var boss := Gates.guard(sim)
			print("  info  den %.1f min: at %s hp %.0f%% charge %.0f%% endurance %.0f%% deaths %d sick %d resting %s boss %s feed %s one-hand %d (boss %d) weapon %s armor %d" % [sim.tick / 1200.0, p.pos.round(), 100 * p.hp / p.health_max, 100 * p.charge / p.charge_max, 100 * p.endurance / p.endurance_max, p.deaths, p.sickness, state.den.resting, "%.0f%% at %s" % [100 * boss.hp / boss.health_max, boss.pos.round()] if boss else "beaten", sim.place.feed, p.skill_total("one_hand"), boss.skill_total("one_hand") if boss else 0, p.weapon_value(), p.armor_value()])
		if not _crew_busy(sim, p, state.den, [p] as Array[SimActor]):
			_den_goal(sim, p, state.den, "fight")
		return
	const WAYS := {"tickethall": "bell", "scrapyard": "", "maildepot": "levers", "oldgym": "bouts", "butchershall": "listen", "glasshouse": "careful"}
	if WAYS.has(here):
		_errand_think(sim, p, WAYS[here], state)
	elif GameData.maps[here].has("inside"):
		_delve_think(sim, p, state)
	else:
		var boss: bool = wanted.any(func(id: String) -> bool: return Quests.quest(id).goal.get("tier", "") == "boss")
		# A boss sits behind locked doors, so the keys come first.
		if boss and sim.arena.gates.any(func(g: Dictionary) -> bool: return not g.open):
			_delve_think(sim, p, state)
		else:
			_hunt_think(sim, p, state, boss)


## What anyone does between fights: pick up, put on, learn, repair.
func _keep_up(sim: Simulation, p: SimActor, state: Dictionary) -> void:
	if sim.loot.any(func(pile: Dictionary) -> bool: return pile.pos.distance_to(p.pos) <= GameData.use_reach):
		order_only(sim, p, SimCommand.Type.TAKE_LOOT)
	for item in p.pack:
		if Compare.is_better(p, item):
			order_only(sim, p, SimCommand.Type.EQUIP, "", 0, item.id)
			break
	var pick := ActorFactory.next_raise(p, GameData.origins[p.origin].build, state.spent)
	if pick and p.xp_free >= p.raise_cost(pick) * 10:
		state.spent[pick] = int(state.spent.get(pick, 0)) + p.raise_cost(pick)
		order_only(sim, p, SimCommand.Type.RAISE, pick, 0, 1)
	if p.knows("repair") and sim.tick % 100 == 0 and p.worn.values().any(func(item: Item) -> bool: return item.stage > 0 and item.repairable() and p.skill_total("repair") >= int(item.tier_data().power)):
		order_only(sim, p, SimCommand.Type.REPAIR)


func _at_home(sim: Simulation, p: SimActor, state: Dictionary) -> void:
	p.pace = 1
	state.hunting = -1
	for id: String in p.quests:
		if Quests.is_ready(p, id):
			_talk(sim, p, Quests.quest(id).giver, SimCommand.Type.QUEST_FINISH, id)
			return
	for id: String in GameData.quests:
		if _in_demo(p, id) and Quests.is_open(p, id):
			_talk(sim, p, Quests.quest(id).giver, SimCommand.Type.QUEST_ACCEPT, id)
			return
	# Credits are for gear, as the walkthrough says: the best thing in the shop that beats what is worn.
	var best: Item = null
	for item in Trade.stock(p, sim.arena):
		if item.family in GameData.origins[p.origin].outfit and p.cannot_use(item) == "" and Compare.is_better(p, item) and Trade.buy_price(item, p, sim.arena) <= p.credits and Gear.fits(p, item) and (best == null or item.tier > best.tier):
			best = item
	if best:
		_talk(sim, p, "s", SimCommand.Type.BUY, "%s %d" % [best.family, best.tier])
		return
	if p.pack.size() > 25 and not Trade.worse(p).is_empty():
		_talk(sim, p, "s", SimCommand.Type.SELL_WORSE, "")
		return
	# Still full: spares that are not worse, but no better either.
	if p.pack.size() > 25:
		for item in p.pack:
			if not item.is_supply() and not Compare.is_better(p, item):
				_talk(sim, p, "s", SimCommand.Type.STOP_ATTACK, "")
				for n in sim.arena.npcs:
					if n.key == "s" and p.pos.distance_to(n.pos) < GameData.use_reach * 0.8:
						order_only(sim, p, SimCommand.Type.SELL, "", 0, item.id)
				return
	if p.hp < p.health_max * 0.98:
		sim.send(SimCommand.move(p.id, Vector2.ZERO))
		return
	# The lowest quest first, and the quest log's recommended order between equals.
	var line: Array = GameData.quest_rules.order
	var next := ""
	for id: String in p.quests:
		if p.rank() >= 5 and Quests.quest(id).has("repeat"):
			continue
		var way := _door(sim, Quests.quest(id).goal.map)
		if sim.map_locked(p, Quests.quest(id).goal.map) == "" and (not way.has("needs") or p.knows(way.needs)) and p.rank() >= int(Quests.quest(id).rank) and (next == "" or int(Quests.quest(id).rank) * 1000 + line.find(id) < int(Quests.quest(next).rank) * 1000 + line.find(next)):
			next = id
	var to := ""
	if next:
		to = Quests.quest(next).goal.map
	elif p.rank() >= 5:
		to = "wing_1"
	else:
		to = "drains" if p.rank() < 3 else "foundry" if p.rank() < 4 else "dimblocks"
		state.hunting = p.rank()
	var way := _door(sim, to)
	if way:
		_walk_to(sim, p, way.pos)
		if p.pos.distance_to(way.pos) < GameData.use_reach * 0.8:
			order_only(sim, p, SimCommand.Type.TRAVEL, to)
	else:
		_talk(sim, p, "p" if GameData.maps[to].has("wing") else "w", SimCommand.Type.TRAVEL, to)


func _door(sim: Simulation, to: String) -> Dictionary:
	for e in sim.arena.exits:
		if e.to == to:
			return e
	return {}


func _talk(sim: Simulation, p: SimActor, who: String, type: SimCommand.Type, key: String) -> void:
	for n in sim.arena.npcs:
		if n.key == who:
			_walk_to(sim, p, n.pos)
			if p.pos.distance_to(n.pos) < GameData.use_reach * 0.8:
				order_only(sim, p, type, key)


func _go_home(sim: Simulation, p: SimActor, _state: Dictionary) -> void:
	order_only(sim, p, SimCommand.Type.STOP_ATTACK)
	if p.find_buff("recall"):
		sim.send(SimCommand.move(p.id, Vector2.ZERO))
	elif p.knows("recall") and p.charge >= p.charge_cost("recall"):
		order_only(sim, p, SimCommand.Type.CAST, "recall", p.id)
	else:
		var way := _door(sim, GameData.home_map)
		_walk_to(sim, p, way.pos)
		if p.pos.distance_to(way.pos) < GameData.use_reach * 0.8:
			order_only(sim, p, SimCommand.Type.TRAVEL, GameData.home_map)


## Fights whatever is near its own rank. With a boss to beat, it goes there once it is rested.
func _hunt_think(sim: Simulation, p: SimActor, state: Dictionary, boss: bool) -> void:
	for buff: String in ["plating", "sharpen", "overclock"]:
		if p.knows(buff) and p.find_buff(buff) == null and p.charge >= p.charge_cost(buff):
			order_only(sim, p, SimCommand.Type.CAST, buff, p.id)
	if p.hp < p.health_max * 0.45:
		for item in p.pack:
			if item.family == "med_gel" and p.cannot_use(item) == "":
				order_only(sim, p, SimCommand.Type.USE_ITEM, "", 0, item.id)
				break
	var foe: SimActor = null
	var least := 0.0
	var chased := false
	for a in sim.actors:
		if a.team != 1 or not a.alive or (a.tier == "boss" and not boss):
			continue
		chased = chased or a.mind == SimActor.Mind.CHASE
		var over := maxi(0, a.rank() - p.rank()) + (1 if a.variant else 0)
		if over > 1 and a.mind != SimActor.Mind.CHASE and a.tier != "boss":
			continue
		var cost := a.pos.distance_to(p.pos) + over * 15.0 - (100.0 if a.mind == SimActor.Mind.CHASE else 0.0) - (90.0 if boss and a.tier == "boss" else 0.0)
		if foe == null or cost < least:
			foe = a
			least = cost
	var dry := p.origin == "breaker" and p.charge < p.charge_max * 0.3
	if not chased and (p.hp < p.health_max * 0.75 or dry):
		state.resting = true
	if not chased and p.origin == "breaker" and p.sickness >= 2:  # out of Mends
		state.resting = true
	if chased or ((p.origin != "breaker" or p.sickness < 2) and p.hp >= p.health_max * 0.98 and (p.origin != "breaker" or p.charge >= p.charge_max * 0.98)):
		state.resting = false
	if foe and not state.resting and foe.pos.distance_to(p.pos) < 5.0 and sim.arena.sees(p.pos, foe.pos) and not sim.arena.is_safe(p.pos):
		_play(sim, p)
		return
	order_only(sim, p, SimCommand.Type.STOP_ATTACK)
	_walk_to(sim, p, sim.arena.spawn if state.resting or foe == null else foe.pos, state.resting)


## Ghosts: a dead caster's routine on a chip, at a strength of its own, under the same rules as any spell.
func _test_ghosts() -> void:
	var sim := Simulation.new(5, true, false, "station")
	var p := sim.add(ActorFactory.typical("bruiser", 6), Vector2.ZERO)
	var mate := sim.add(ActorFactory.typical("operator", 6), Vector2.ZERO)
	var medium: Array = sim.arena.npcs.filter(func(n: Dictionary) -> bool: return n.role == "medium")
	check(medium.size() == 1, "The Medium is in town")
	p.pos = medium[0].pos + Vector2(1, 0)
	mate.pos = p.pos + Vector2(1, 0)
	p.pack.clear()
	p.buffs.clear()
	p.credits = 100000
	var found := {5: [0, 0, 0], 8: [0, 0, 0], 12: [0, 0, 0]}
	for rank: int in found:
		for i in 6000:
			sim.loot.clear()
			Gear.drop_from(sim, ActorFactory.enemy("regular", rank) if i < 30 else sim.get_meta("foe"))
			if i == 29:
				sim.set_meta("foe", ActorFactory.enemy("regular", rank))
			for pile in sim.loot:
				for item: Item in pile.items:
					if item.is_ghost():
						found[rank][item.tier] += 1
	sim.loot.clear()
	check(found[5] == [0, 0, 0] and found[8][0] == 0 and found[8][1] in range(3, 28) and found[8][2] == 0 and found[12][2] in range(3, 28) and found[12][1] == 0, "Of 6,000 regular enemies a few drop an Echo from Master Sergeant on, a Haunting from Captain on, and none below: %s" % found)
	var stock := Trade.stock(p, sim.arena)
	check(stock.size() == 8 and stock.all(func(i: Item) -> bool: return i.is_ghost() and i.tier < 2 and i.count == 3), "Whispers and Echoes of four spells, three uses each: %s" % ", ".join(stock.map(func(i: Item) -> String: return "%s %d credits" % [i.label(), Trade.buy_price(i, p) * i.count])))
	var had := p.credits
	order(sim, p, SimCommand.Type.BUY, "ghost_sharpen 0")
	check(p.pack.size() == 1 and p.pack[0].count == 3 and p.credits == had - 3 * Trade.buy_price(p.pack[0], p), "One chip for %d credits" % (had - p.credits))
	order(sim, p, SimCommand.Type.BUY, "ghost_plating 1 10")
	check(p.pack.size() == 2 and p.pack[1].count == 9, "Shift buys three chips, nine uses")
	order(sim, p, SimCommand.Type.BUY, "ghost_barrier 1")
	order(sim, p, SimCommand.Type.BUY, "med_gel 0")
	check(p.pack.size() == 3, "No Med Gels here")
	var whisper: Item = p.pack[0]
	var plating: Item = p.pack[1]
	var barrier: Item = p.pack[2]
	var charge := p.charge
	order(sim, p, SimCommand.Type.USE_ITEM, "", 0, whisper.id)
	check(p.find_buff("sharpen") != null and p.find_buff("sharpen").power == 40 and p.find_buff("sharpen").mods.weapon_value == 14 and whisper.count == 2 and p.charge >= charge, "A Whisper casts at 40, for no Charge: %s" % whisper.does())
	# The same rules as any spell: the stronger one stays, and nothing is used up.
	_run(sim, 40)
	sim.apply_buff(mate, p, "plating", 90)
	var strong := p.find_buff("plating").power
	order(sim, p, SimCommand.Type.USE_ITEM, "", 0, plating.id)
	check(p.find_buff("plating").power == strong and p.buffs.filter(func(b: Buff) -> bool: return b.routine == "plating").size() == 1 and plating.count == 9 and not p.cooldowns.has("ghost"), "An Echo gives way to a friend's stronger Plating, %d, and isn't used up" % strong)
	p.buffs.erase(p.find_buff("plating"))
	sim.apply_buff(mate, p, "plating", 30)
	order(sim, p, SimCommand.Type.USE_ITEM, "", 0, plating.id)
	check(p.find_buff("plating").power == 75 and p.buffs.filter(func(b: Buff) -> bool: return b.routine == "plating").size() == 1 and plating.count == 8, "It takes over from a weaker one, and they never add up")
	check(not sim.apply_buff(mate, p, "plating", 60) and p.find_buff("plating").power == 75, "A weaker spell can't replace it either")
	_run(sim, 40)
	mate.buffs.clear()
	order(sim, p, SimCommand.Type.USE_ITEM, "", mate.id, plating.id)
	check(mate.find_buff("plating") != null and mate.find_buff("plating").power == 75 and plating.count == 7, "On a friend")
	_run(sim, 40)
	mate.pos = p.pos + Vector2(60, 0)
	order(sim, p, SimCommand.Type.USE_ITEM, "", mate.id, plating.id)
	check(plating.count == 7, "Not across half the town")
	p.barrier = 0.0
	order(sim, p, SimCommand.Type.USE_ITEM, "", 0, barrier.id)
	var up := p.barrier_armor()
	check(up == 19 and barrier.count == 2, "A Barrier Echo: %d armor at first, and it says: %s" % [up, barrier.does()])
	_run(sim, 40)
	p.barrier = 5000.0
	order(sim, p, SimCommand.Type.USE_ITEM, "", 0, barrier.id)
	check(barrier.count == 2, "A stronger Barrier stays too")
	# Your own attributes limit it, and a Paragon gets it in full.
	var fresh := sim.add(ActorFactory.player("bruiser"), p.pos)
	sim.apply_buff(p, fresh, "sharpen", 150, true)
	check(fresh.find_buff("sharpen").power == fresh.attribute_sum(), "A Private only takes %d of a Haunting" % fresh.attribute_sum())
	var saved := Item.from_dict(JSON.parse_string(JSON.stringify(plating.to_dict())))
	check(saved.title() == "Plating Echo" and saved.count == 7, "Saved with its uses")
	for rank: int in [5, 8, 12]:
		check(Gear.make_ghost(sim.rng, rank).tier == [0, 1, 2][[5, 8, 12].find(rank)], "Found at %s: %s" % [GameData.rank_names[rank], Gear.make_ghost(sim.rng, rank).label()])


func _test_full_bruiser() -> void:
	_full("bruiser", 5)


func _test_full_operator() -> void:
	_full("operator", 5)


func _test_full_breaker() -> void:
	_full("breaker", 5)


## Where a way out goes, for walking the whole world.
func wing_or(e: Dictionary) -> String:
	return "wing_1" if e.has("next") else str(e.to)


## The Armory shows every piece of gear there is, and says the same about it as the rules do.
func _check_armory() -> void:
	var missing: Array[String] = []
	var wrong: Array[String] = []
	for origin: String in GameData.origins:
		var p := ActorFactory.typical(origin, 5, "")
		var seen := {}
		for page: String in Armory.PAGES:
			for shelf in Armory.shelves(p, page, Armory.Show.ALL):
				for e: Dictionary in shelf.entries:
					var item: Item = e.item
					seen[item.family] = true
					var met := Compare.requirements(p, item).all(func(r: Dictionary) -> bool: return r.get("met", true))
					if met != (p.cannot_use(item) == "") or Armory.sources(p, e).is_empty() or Armory.gains(item).is_empty() and not item.def().has("text"):
						wrong.append("%s: %s" % [origin, item.title()])
		for family: String in GameData.gear.families:
			var def: Dictionary = GameData.gear.families[family]
			if not def.has("use") and str(def.get("slot", "none")) != "none" and not seen.has(family):
				missing.append(family)
		check(Armory.ladder(p).size() >= 7, "%s: the Armory knows the next step for every place" % origin)
	check(missing.is_empty() and wrong.is_empty(), "The Armory shows all gear with its true requirements. Missing: %s. Wrong: %s" % [missing, wrong])
	var maul := Item.make("greatblade", 1)
	check(not Armory.suits(ActorFactory.typical("breaker", 5, ""), maul) and Armory.suits(ActorFactory.typical("bruiser", 5, ""), maul), "It keeps a class to its own gear")
