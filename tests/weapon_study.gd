extends "res://tests/run_tests.gd"
## What keeps each class alive: the same fights with one thing changed at a time.
## Changes nothing in the game. godot --headless --path . -s res://tests/weapon_study.gd -- breaker 10

const FIGHTS := 120


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var origin: String = args[0]
	var rank := int(args[1])
	for variant: String in ["now", "no shot", "no barrier", "blades +10", "blades -10", "swings"]:
		if variant == "no barrier" and origin != "breaker" or variant.contains("no shot") and origin == "bruiser":
			continue
		var one := _study(origin, rank, variant, [["regular", rank]])
		var three := _study(origin, rank, variant, _pack("regular", maxi(0, rank - 1), 3))
		print("%s|%d|%s|%.0f|%.0f|%.1f|%.0f|%.0f|%.0f|%.0f" % ([origin, rank, variant] + one + [three[0]]))
	quit()


func _study(origin: String, rank: int, variant: String, foes: Array) -> Array:
	var hero := ActorFactory.typical(origin, rank)
	if variant.contains("no shot"):
		hero.worn.erase("off")
	if variant == "no barrier":
		hero.skills.erase("barrier")
	for skill: String in ["blades", "mastery"]:
		var stat := hero.weapon_skill() if skill == "blades" else skill
		if variant.ends_with(skill + " +10"):
			hero.skills[stat] = int(hero.skills[stat]) + 10
		if variant.ends_with(skill + " -10"):
			hero.skills[stat] = int(hero.skills[stat]) - 10
	if variant == "swings":
		hero.fight_back = true
	hero.touch()
	var pools: Array[Array] = []
	var dice := RandomNumberGenerator.new()
	dice.seed = 42
	for mix in 12:
		var pool := foes.map(func(f: Array) -> SimActor: return _foe(f, dice))
		pools.append(pool)
	var wins := 0
	var left := 0.0
	var time := 0.0
	var shot := 0.0
	var dealt := 0.0
	var tried := 0
	var landed := 0
	for i in FIGHTS:
		var sim := Simulation.new(20000 + i, true, true)
		sim.respawn_players = false
		var p := sim.add(hero.copy(), Vector2(0, -4))
		sim.apply_buff(p, p, "lamp", 50)
		sim.apply_buff(p, p, "plating", p.skill_total("plating"))
		var pool: Array = pools[i % pools.size()]
		for n in pool.size():
			var e := sim.add(pool[n].copy(), Vector2(9, -4 + (n - (pool.size() - 1) / 2.0) * 1.6))
			e.facing = Vector2.LEFT
		sim._notice(sim.actors[1], p)
		while p.alive and sim.living_enemies() > 0 and sim.tick < 4000:
			_play(sim, p)
			sim.step()
			for x in sim.events:
				if x.type in ["attack", "blast"]:
					if x.attacker == p.id and x.hit:
						dealt += x.damage
						shot += x.damage if x.type == "blast" else 0.0
					elif x.target == p.id and x.type == "attack":
						tried += 1
						landed += 1 if x.hit else 0
			sim.events.clear()
		if p.alive and sim.living_enemies() == 0:
			wins += 1
			left += p.hp / p.health_max
			time += sim.tick * Simulation.DT
	return [100.0 * wins / FIGHTS, 100.0 * left / maxi(1, wins), time / maxi(1, wins), 100.0 * landed / maxi(1, tried), 100.0 * shot / maxf(1.0, dealt), float(hero.attack_total())]
