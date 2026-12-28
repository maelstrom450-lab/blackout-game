class_name ContractWindow
extends ServiceWindow
## Three contracts, each with its goal, pay, help and harm.

var _key := "-"


func build() -> void:
	var p := main.player()
	if p.rank() < int(GameData.contracts.from_rank):
		Ui.label(body, "Sable looks you over. \"Come back as a %s.\"" % GameData.rank_names[int(GameData.contracts.from_rank)], 14, Ui.DIM)
		return
	Ui.label(body, "A contract ends when you leave, and you can't go back in. You have finished %d." % p.contracts_done, 13, Ui.DIM)
	for o in Contracts.offers(p):
		var level: Dictionary = GameData.contracts.levels[o.level]
		var box := Ui.panel(body)
		var top := Ui.row(box)
		Ui.label(top, "%s: %s" % [level.name, o.name], 15, Color(str(level.color))).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Ui.button(top, "Take it", func() -> void:
			main.command(SimCommand.Type.CONTRACT_START, "", 0, o.index)
			queue_free())
		var goal: String = GameData.contracts.goals[o.goal].text
		var aim := Ui.row(box, 8)
		Ui.label(aim, goal + (": " + str(o.boss) if o.goal == "boss" else "") + ", %s enemies" % GameData.rank_names[int(o.rank)], 13, Color("8fc4e8"))
		Ui.rank(aim, int(o.rank), -1, Color("8fc4e8"))
		for id: String in o.help:
			Ui.label(box, "+ " + str(GameData.contracts.help[id].text), 13, Ui.GOOD)
		for id: String in o.harm:
			Ui.label(box, "- " + str(GameData.contracts.harm[id].text), 13, Ui.BAD)
		var extra := "%d Echo Chip%s%s" % [level.chips, "s" if level.chips > 1 else "", ", %d%% chance of special gear" % roundi(level.special * 100) if level.special else ""]
		Ui.label(box, "Pays %s XP, %d credits, %s" % [LogFormat.xp(Contracts.xp(o, p) * 10), Contracts.credits(o), extra], 13)
