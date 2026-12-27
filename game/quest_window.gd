class_name QuestWindow
extends ServiceWindow
## What someone asks of you: rewards waiting first, then work under way, then new work.

var _key := "-"
var _list: VBoxContainer


func build() -> void:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(566, 380)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)
	refresh()


func refresh() -> void:
	var p := main.player()
	var ids := Quests.from(p, npc.key)
	var fresh := str(ids) + str(p.quests) + p.origin + p.arch + p.signature + str(Paths.can_borrow(p)) + str(p.attributes) + str(p.wings.size())
	if fresh == _key:
		return
	_key = fresh
	for c in _list.get_children():
		c.queue_free()
	if npc.key == GameData.path_rules.giver and Paths.can_choose(p):
		Ui.label(_list, "Choose what you become. This is for good.", 15, Color("ffd27a"))
		for id in Paths.open_to(p):
			var title: String = GameData.paths[id].name if GameData.paths.has(id) else "Paragon"
			var box := Ui.panel(_list)
			var top := Ui.row(box)
			Ui.label(top, title, 17).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var needs := Paths.lacking(p, id)
			Ui.button(top, "Become a %s" % title, func() -> void: main.command(SimCommand.Type.PROMOTE, id)).disabled = needs != ""
			if needs:
				Ui.label(box, "Needs " + needs, 13, Color("ffb27a"))
			var l := Ui.label(box, GameData.paths[id].text if GameData.paths.has(id) else GameData.path_rules.paragon_text, 13, Color("cbd6df"))
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = 530
	elif npc.key == GameData.path_rules.giver and Paths.unpromoted(p) and p.rank() >= int(GameData.path_rules.from_rank):
		Ui.label(_list, "Beat %s, and you can choose what you become. Warden Teel has the way down." % GameData.maps[GameData.path_rules.after_wing].name, 14, Color("ffd27a"))
	if npc.key == GameData.path_rules.giver and Paths.can_borrow(p):
		Ui.label(_list, "Learn one move from another class. This is for good.", 15, Color("ffd27a"))
		for id: String in GameData.path_rules.signatures:
			if p.knows(id):
				continue
			var top := Ui.row(Ui.panel(_list))
			var l := Ui.label(top, "%s: %s" % [GameData.stat_name(id), GameData.skills[id].text], 13, Color("cbd6df"))
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			Ui.button(top, "Learn " + GameData.stat_name(id), func() -> void: main.command(SimCommand.Type.PROMOTE, id))
	if ids.is_empty():
		Ui.label(_list, "Nothing for you right now. Come back at a higher rank.", 14, Ui.DIM)
	for id in ids:
		entry(_list, p, id, main, true)


## One quest with its goal, reward and button. The quest log uses this too.
static func entry(parent: Node, p: SimActor, id: String, main: GameMain, at_giver: bool) -> void:
	var q := Quests.quest(id)
	var box := Ui.panel(parent)
	var top := Ui.row(box)
	var ready := Quests.is_ready(p, id)
	Ui.label(top, q.name, 15, Color("ffd27a") if ready else Color.WHITE).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if ready and at_giver:
		Ui.button(top, "Hand in", func() -> void: main.command(SimCommand.Type.QUEST_FINISH, id))
	elif p.quests.has(id):
		Ui.label(top, "ready" if ready else "%d / %d" % [p.quests[id], q.goal.count], 14, Ui.GOOD if ready else Color("8fc4e8"))
		if not at_giver:
			track_button(top, p, id, main)
			Ui.button(top, "Drop", func() -> void: main.command(SimCommand.Type.QUEST_DROP, id))
	elif at_giver:
		Ui.button(top, "Accept", func() -> void: main.command(SimCommand.Type.QUEST_ACCEPT, id))
	for line: Array in [[q.text, Color("cbd6df")], [Quests.goal_text(id), Color("8fc4e8")], ["Reward: " + Quests.reward_text(p, id), Ui.GOOD]]:
		var l := Ui.label(box, line[0], 13, line[1])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 530


static func track_button(parent: Node, p: SimActor, id: String, main: GameMain) -> void:
	var on := p.tracked == id
	var track := Ui.button(parent, "Tracking" if on else "Track", func() -> void: main.command(SimCommand.Type.QUEST_TRACK, "" if on else id))
	track.tooltip_text = "Click to let the arrow pick for you again" if on else "The arrow on the map follows this quest"
	if on:
		track.add_theme_color_override("font_color", Color("ffd23f"))
