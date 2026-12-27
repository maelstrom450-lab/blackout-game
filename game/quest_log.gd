class_name QuestLog
extends HudWindow
## Everything you have agreed to do, and the order we recommend for all of it. Opened with a key, anywhere.

var main: GameMain
var _list: VBoxContainer
var _count: Label
var _key := "-"
var _scroll: ScrollContainer
var _tabs: Array[Button] = []
var _order := false  # shows the recommended order


func _init() -> void:
	setup_popup("quests", Vector2(322, 222))
	custom_minimum_size = Vector2(580, 0)
	visible = false


func _ready() -> void:
	var v := VBoxContainer.new()
	add_child(v)
	var top := Ui.row(v)
	grab_by(top)
	Ui.label(top, "Quests", 19, Ui.GOLD).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for name_: String in ["Under way", "Recommended order"]:
		var order := not _tabs.is_empty()
		_tabs.append(Ui.button(top, name_, func() -> void:
			_order = order
			refresh()))
	Ui.button(top, "Close", hide)
	var scroll := ScrollContainer.new()
	_scroll = scroll
	scroll.custom_minimum_size = Vector2(566, 380)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_count = Ui.label(v, "", 13, Ui.DIM)


func refresh() -> void:
	var p := main.player()
	var fresh := str(p.quests) + p.tracked + str(p.quests_done.size()) + str(p.rank()) + str(p.wings.size()) + p.arch + str(_order)
	if not visible or fresh == _key:
		return
	_key = fresh
	for c in _list.get_children():
		c.queue_free()
	for i in 2:
		_tabs[i].add_theme_color_override("font_color", Color("ffd23f") if _order == (i == 1) else Ui.DIM)
	if _order:
		_show_order(p)
		return
	for id: String in p.quests:
		QuestWindow.entry(_list, p, id, main, false)
	var open := 0
	for id: String in GameData.quests:
		open += 1 if Quests.is_open(p, id) and not Quests.quest(id).has("repeat") else 0
	if p.quests.is_empty():
		Ui.label(_list, "Nothing under way. People with a ! above them have work.", 14, Ui.DIM)
	elif p.tracked == "":
		Ui.label(_list, "Track one and the arrow on the map follows it. Until then the arrow picks for you.", 13, Ui.DIM)
	_count.text = "%d finished, %d new ones waiting for you" % [p.quests_done.size(), open]


## What to do in which order, from your first rank to the last.
func _show_order(p: SimActor) -> void:
	var next := Quests.recommended(p)
	var at := -1
	var here: Control = null
	var done := 0
	var path := Quests.path(p)
	for id in path:
		var q := Quests.quest(id)
		if int(q.rank) != at:
			at = int(q.rank)
			var head := Ui.row(_list, 8)
			var shade := Color("ffd27a") if at <= p.rank() else Ui.DIM
			Ui.rank(head, at, -1, shade)
			Ui.label(head, GameData.rank_names[at], 15, shade)
		var finished := p.quests_done.has(id)
		var active := p.quests.has(id)
		var waits := "" if finished or active else Quests.waits_for(p, id)
		done += 1 if finished else 0
		var top := Ui.row(_list, 8)
		var state := "done" if finished else "NEXT" if id == next else "ready" if Quests.is_ready(p, id) else "doing" if active else "" if waits else "open"
		var color := Ui.DIM if finished or waits else Color("ffd23f") if id == next else Color.WHITE
		var mark := Ui.label(top, state, 13, Ui.GOOD if finished or state == "ready" else color)
		mark.custom_minimum_size.x = 44
		var box := VBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_theme_constant_override("separation", 0)
		top.add_child(box)
		var title := Ui.row(box, 8)
		Ui.label(title, q.name + (", " + waits if waits else ""), 14, color)
		var marks := Threat.marks(q.goal.map)
		if marks and not finished:
			Ui.rank(title, marks[0], marks[1], Threat.COLORS[Threat.of_place(p.rank(), q.goal.map)], 15)
		if not finished:
			var who := Quests.giver(id)
			for line: String in ["%s, %s. Takes place in %s%s" % [who.name, who.where, GameData.maps[q.goal.map].name, ". " + Threat.advice(q.goal.map) if Threat.advice(q.goal.map) else ""], Quests.reward_text(p, id)]:
				var l := Ui.label(box, line, 12, Ui.DIM if waits else Color("8fc4e8") if line.contains("Takes place") else Ui.GOOD)
				l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				l.custom_minimum_size.x = 400
			if waits == "":
				QuestWindow.track_button(top, p, id, main)
		if id == next:
			here = top
	_count.text = "%d of %d done. Track one you have not taken yet and the arrow leads to whoever gives it." % [done, path.size()]
	if here:
		await get_tree().process_frame
		await get_tree().process_frame
		if is_instance_valid(here):
			_scroll.scroll_vertical = int(here.position.y) - 40
