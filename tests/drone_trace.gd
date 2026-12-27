extends "res://tests/run_tests.gd"
## Prints one Breaker fight with a drone, second by second.
## godot --headless --path . -s res://tests/drone_trace.gd -- 5 drone 3  (rank, build or pistol, enemies)


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var rank := int(args[0])
	var hero := ActorFactory.typical("breaker", rank, "", args[1] if args[1] != "pistol" else "")
	var sim := Simulation.new(20001, true, true)
	sim.respawn_players = false
	var p := sim.add(hero, Vector2(0, -4))
	sim.apply_buff(p, p, "lamp", 50)
	Drone.use(sim, p, null)
	var d := Drone.of(sim, p)
	for who: SimActor in [p, d]:
		for buff: String in ["overclock", "plating", "sharpen"]:
			if p.knows(buff):
				sim.apply_buff(p, who, buff, p.skill_total(buff))
	p.charge = p.charge_max
	var e := sim.add(ActorFactory.enemy("regular", rank), Vector2(9, -4))
	for n in int(args[2]) - 1:
		sim.add(ActorFactory.enemy("regular", rank), Vector2(9, -2.4 + n * -3.2))
	sim._notice(e, p)
	print("drone hp %d dmg %d+%d av %d hit %d parry %d | foe hp %d dmg %d+%d av %d hit %d" % [d.health_max, d.weapon_value(), d.muscle_most(), d.armor_value(), d.attack_total(), d.parry_total(), e.health_max, e.weapon_value(), e.muscle_most(), e.armor_value(), e.attack_total()])
	while p.alive and sim.living_enemies() > 0 and sim.tick < 600:
		_play(sim, p)
		sim.step()
		for v: Dictionary in sim.events:
			if v.type in ["rejected", "info", "death", "give_up"]:
				print("   %d %s" % [sim.tick, v.get("reason", v.get("text", v.get("name", "")))])
		sim.events.clear()
		if sim.tick % 20 == 0:
			d = Drone.of(sim, p)
			print("%2d s  me %.0f ch %.0f  foes %s  drone %s" % [sim.tick / 20, p.hp, p.charge, " ".join(sim.actors.filter(func(o: SimActor) -> bool: return o.team == 1).map(func(o: SimActor) -> String: return "%.0f>%s/%d" % [o.hp, "me" if o.target_id == p.id else "dr" if o.target_id else "-", o.mind])), "%.0f at %s on %d" % [d.hp, d.pos.round(), d.target_id] if d else "gone"])
	quit()
