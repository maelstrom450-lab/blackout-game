extends "res://tests/run_tests.gd"
## How each class does against the enemy ladder: win rate, health left and seconds for a few fights.
## Changes nothing in the game. godot --headless --path . -s res://tests/ladder_study.gd -- breaker 10 [path or style]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var origin: String = args[0]
	var rank := int(args[1])
	var path := args[2] if args.size() > 2 else ""
	var style := ""
	if GameData.origins[origin].has("styles") and GameData.origins[origin].styles.has(path):
		style = path
		path = "none" if rank > 13 else ""
	var hero := ActorFactory.typical(origin, rank, path, style)
	var line := "%-8s %2d" % [style if style else origin, rank]
	for foes: Array in [_pack("regular", rank, 1), _pack("elite", rank, 1), _pack("regular", maxi(0, rank - 1), 3), _pack("regular", rank, 3), [["regular", rank, false, "curse"]], [["regular", rank, false, "keen"]]]:
		var r := _field_fight(origin, rank, foes, 48, path, {}, style)
		line += " | %3.0f%% %3.0f%% %4.1fs" % [r[0] * 100, r[1] * 100, r[2]]
	var foe := ActorFactory.enemy("regular", rank)
	if hero.knows("drone"):
		line += " | blast %d drone %d" % [hero.skill_total("blast"), hero.skill_total("drone")]
	print(line + " | hit %d parry %d hp %d vs hit/parry %d hp %d" % [hero.attack_total(), hero.parry_total(), hero.health_max, foe.attack_total(), foe.health_max])
	quit()