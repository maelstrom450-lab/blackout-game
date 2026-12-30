class_name ConsolePanel
extends HudWindow
## Test tools: spawn enemies, change character, get items and XP.

var main: GameMain
var tier_pick: OptionButton


func _ready() -> void:
	setup_popup("console", Vector2(912, 10))
	var c := VBoxContainer.new()
	add_child(c)
	var top := Ui.row(c)
	Ui.label(top, "Test console", 14).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Ui.button(top, "Close", hide)
	grab_by(top)
	Ui.label(c, "A character that uses this can only play alone from then on", 13, Ui.DIM)
	var row := Ui.row(c)
	var count := Ui.options(row, ["1", "2", "3", "4", "5"])
	tier_pick = Ui.options(row, GameData.enemies.tiers.keys().map(func(t: String) -> String: return GameData.enemies.tiers[t].name))
	tier_pick.select(2)
	var rank := Ui.options(row, GameData.rank_names)
	row = Ui.row(c)
	var kind := Ui.options(row, ["Mixed", "Melee", "Guns"])
	Ui.button(row, "Spawn", func() -> void:
		main.sim.send(SimCommand.spawn(main.player_id, GameData.enemies.tiers.keys()[tier_pick.selected], rank.selected, count.selected + 1, ["mixed", "melee", "guns"][kind.selected])))
	Ui.button(row, "Clear enemies", func() -> void: main.command(SimCommand.Type.DEBUG_CLEAR))
	row = Ui.row(c)
	Ui.button(row, "Build me at this rank", func() -> void:
		var build := SimCommand.make(SimCommand.Type.DEBUG_BUILD, main.player_id)
		build.rank = rank.selected
		main.sim.send(build))
	Ui.button(row, "Teach every skill", func() -> void: main.command(SimCommand.Type.DEBUG_TEACH))
	row = Ui.row(c)
	Ui.label(row, "Full gear set:", 13)
	for n in range(-1, GameData.gear.tiers.size()):
		Ui.button(row, "Best I can use" if n < 0 else "%d" % (n + 1), func() -> void:
			var give := SimCommand.make(SimCommand.Type.DEBUG_GEAR, main.player_id)
			give.rank = n
			main.sim.send(give)).tooltip_text = "Puts on the best plain gear you can use" if n < 0 else "Puts on a set of this tier and raises your attributes and weapon skill to match"
	Ui.button(row, "+100,000 credits", func() -> void: main.command(SimCommand.Type.DEBUG_CREDITS, "", 0, 100000))
	Ui.button(row, "+10,000 Amps", func() -> void: main.command(SimCommand.Type.DEBUG_CREDITS, "amps", 0, 10000))
	row = Ui.row(c)
	for amount: int in [100, 10000, 1000000]:
		Ui.button(row, "+%s XP" % LogFormat.xp(amount * 10), func() -> void: main.command(SimCommand.Type.DEBUG_GRANT_XP, "", 0, amount))
	row = Ui.row(c)
	for origin: String in GameData.origins:
		Ui.button(row, "New " + GameData.origins[origin].name, func() -> void: main.command(SimCommand.Type.DEBUG_SET_ORIGIN, origin))
	row = Ui.row(c)
	for path: String in GameData.paths:
		Ui.button(row, "New " + GameData.paths[path].name, func() -> void: main.command(SimCommand.Type.DEBUG_SET_ORIGIN, path))
	row = Ui.row(c)
	var families: Array = GameData.gear.families.keys().slice(1)
	var family := Ui.options(row, families.map(func(f: String) -> String: return GameData.gear.families[f].name))
	var tier := Ui.options(row, GameData.gear.tiers.map(func(t: Dictionary) -> String: return t.name))
	Ui.button(row, "Give item", func() -> void:
		var give := SimCommand.make(SimCommand.Type.DEBUG_ITEM, main.player_id, families[family.selected])
		give.rank = tier.selected
		main.sim.send(give))
