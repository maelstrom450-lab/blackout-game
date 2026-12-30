class_name QuestLog
extends HudWindow
## Quests: a short list on the left, and on the right what to do, where, and what you get for the one you pick.

const DONE := Color("7bd88f")
const DOING := Color("8fc4e8")
const PICKED := Color("ffd23f")

enum Page { MINE, ORDER, BEACONS, SHRINES }

var main: GameMain
var _page := Page.MINE
var _pick := ""  # the quest shown on the right
var _finished := false  # whether the order also lists what is done
var _dropping := ""  # the quest that asks whether you are sure
var _key := "-"
var _tabs: Array[Button] = []
var _list: VBoxContainer
var _scroll: ScrollContainer
var _info: VBoxContainer
var _info_scroll: ScrollContainer
var _count: Label


func _init() -> void:
	setup_popup("quests", Vector2(322, 222))
	visible = false


func _ready() -> void:
	var v := VBoxContainer.new()
	add_child(v)
	var top := Ui.row(v)
	grab_by(top)
	Ui.label(top, "Quests", 19, Ui.GOLD).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for name_: String in ["My quests", "Recommended order", "Beacons", "Red doors"]:
		var page := _tabs.size()
		_tabs.append(Ui.button(top, name_, func() -> void:
			_page = page as Page
			_dropping = ""
			refresh()))
	Ui.button(top, "Close", hide)
	var panes := Ui.row(v, 10)
	_scroll = _pane(panes, 270)
	_list = _scroll.get_child(0)
	_list.add_theme_constant_override("separation", 2)
	_info_scroll = _pane(panes, 340)
	_info_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info = _info_scroll.get_child(0)
	_info.add_theme_constant_override("separation", 5)
	_count = Ui.label(v, "", 13, Ui.DIM)
	resize_with(panes, Vector2(620, 260), Vector2(1100, 900))
	if panes.custom_minimum_size == Vector2.ZERO:
		panes.custom_minimum_size = Vector2(640, 400)


func _pane(parent: Node, width: float) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.custom_minimum_size.x = width
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(s)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(box)
	return s


func refresh() -> void:
	var p := main.player()
	var fresh := str([p.quests, p.tracked, p.quests_done.size(), p.rank(), p.wings.size(), p.arch, p.shrines.size(), p.found.size(), _page, _pick, _finished, _dropping])
	if not visible or fresh == _key:
		return
	_key = fresh
	_tabs[Page.SHRINES].visible = p.origin == "paragon"
	if _page == Page.SHRINES and p.origin != "paragon":
		_page = Page.MINE
	for i in _tabs.size():
		_tabs[i].add_theme_color_override("font_color", PICKED if _page == i else Ui.DIM)
	for box: Control in [_list, _info]:
		for c in box.get_children():
			c.queue_free()
	_info_scroll.visible = _page in [Page.MINE, Page.ORDER]
	_scroll.size_flags_horizontal = Control.SIZE_FILL if _info_scroll.visible else Control.SIZE_EXPAND_FILL
	match _page:
		Page.MINE:
			_show_mine(p)
		Page.ORDER:
			_show_order(p)
		Page.BEACONS:
			_show_beacons(p)
		Page.SHRINES:
			_show_shrines(p)
	if _info_scroll.visible:
		_show_info(p)


# --- The list -------------------------------------------------------------------

func _show_mine(p: SimActor) -> void:
	var ready: Array[String] = []
	var doing: Array[String] = []
	for id: String in p.quests:
		(ready if Quests.is_ready(p, id) else doing).append(id)
	var fresh: Array[String] = []
	var again: Array[String] = []
	for id in Quests.path(p):  # in the order we recommend
		if Quests.is_open(p, id):
			fresh.append(id)
	for id: String in GameData.quests:
		if Quests.is_open(p, id) and not id in fresh:
			(again if Quests.quest(id).has("repeat") else fresh).append(id)
	var all: Array[String] = ready + doing + fresh + again
	if not _pick in all:
		_choose(p.tracked if p.tracked in all else "" if all.is_empty() else all[0])
	for group: Array in [["Hand in", ready, DONE], ["Under way", doing, DOING], ["New work", fresh, Ui.GOLD], ["As often as you like", again, Ui.DIM]]:
		if group[1].is_empty():
			continue
		Ui.label(_list, "%s (%d)" % [group[0], group[1].size()], 13, group[2])
		for id: String in group[1]:
			_row(p, id)
	_count.text = "%d finished. The arrow on the map follows the quest you track" % p.quests_done.size()


## What to do in which order, from your first rank to the last.
func _show_order(p: SimActor) -> void:
	var path := Quests.path(p)
	var next := Quests.recommended(p)
	var done := path.filter(func(id: String) -> bool: return p.quests_done.has(id)).size()
	if not _pick in path:
		_choose(next if next else path[-1])
	if done > 0:
		Ui.button(_list, "Hide what is finished" if _finished else "Show %d finished" % done, func() -> void:
			_finished = not _finished
			refresh())
	var at := -1
	var here: Control
	for id in path:
		if p.quests_done.has(id) and not _finished:
			continue
		var rank := Quests.advised(p, id)
		if rank != at:
			at = rank
			var shade := Ui.GOLD if at <= p.rank() else Ui.DIM
			var head := Ui.row(_list, 6)
			Ui.rank(head, at, -1, shade, 15)
			Ui.label(head, GameData.rank_names[at], 13, shade)
		var row := _row(p, id, id == next)
		if id == next:
			here = row
	_count.text = "%d of %d finished" % [done, path.size()]
	if here and _finished and _pick == next:
		await get_tree().process_frame
		await get_tree().process_frame
		if is_instance_valid(here):
			_scroll.scroll_vertical = int(here.position.y) - 60


## One quest on one line: its name, and how far you are.
func _row(p: SimActor, id: String, next := false) -> Control:
	var q := Quests.quest(id)
	var row := Ui.row(_list, 4)
	var active := p.quests.has(id)
	var finished := p.quests_done.has(id) and not active and not q.has("repeat")
	var shut := not active and not finished and not Quests.is_open(p, id)
	var b := Ui.button(row, ("> " if p.tracked == id else "") + str(q.name), func() -> void:
		_choose(id)
		_dropping = ""
		refresh())
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.tooltip_text = str(q.name)
	b.add_theme_color_override("font_color", PICKED if p.tracked == id else Ui.DIM if finished or shut else Color.WHITE)
	if id == _pick:
		b.add_theme_stylebox_override("normal", b.get_theme_stylebox("pressed"))
		b.add_theme_stylebox_override("hover", b.get_theme_stylebox("pressed"))
	if Quests.is_difficult(id) and not finished:
		Ui.label(row, "Difficult", 12, Ui.BAD)
	var state := "done" if finished else "ready" if Quests.is_ready(p, id) else "%d/%d" % [p.quests[id], q.goal.count] if active and int(q.goal.count) > 0 else "NEXT" if next else ""
	var l := Ui.label(row, state, 13, DONE if state in ["done", "ready"] else PICKED if next else DOING)
	l.custom_minimum_size.x = 44
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return row


## Turns to your own quests, with this one picked.
func show_mine(id: String) -> void:
	_page = Page.MINE
	_dropping = ""
	_choose(id)


func _choose(id: String) -> void:
	if _pick != id:
		_pick = id
		_info_scroll.scroll_vertical = 0


# --- The quest you picked --------------------------------------------------------

func _show_info(p: SimActor) -> void:
	if _pick == "":
		_say("Nothing to do right now. New work comes with your next rank.", 14, Ui.DIM)
		return
	var id := _pick
	var q := Quests.quest(id)
	var active := p.quests.has(id)
	var ready := Quests.is_ready(p, id)
	var open := Quests.is_open(p, id)
	_say(q.name, 18, Ui.GOLD)
	if Quests.is_difficult(id):
		_say("Difficult quest. Recommended from %s" % GameData.rank_names[Quests.advised(p, id)], 13, Ui.BAD)
	if active or open:
		var buttons := Ui.row(_info, 6)
		QuestWindow.track_button(buttons, p, id, main)
		if active:
			var sure := _dropping == id
			var drop := Ui.button(buttons, "Really drop it?" if sure else "Drop", func() -> void:
				_dropping = "" if sure else id
				if sure:
					main.command(SimCommand.Type.QUEST_DROP, id)
				refresh())
			drop.tooltip_text = "You lose what you did for it, and can take it again"
			if sure:
				drop.add_theme_color_override("font_color", Ui.BAD)

	var giver := Quests.giver(id)
	var taker: Dictionary = GameData.maps[Quests.map_of(Quests.taker(id))].npcs[Quests.taker(id)]
	_head("What to do now")
	if ready:
		_say("Go back to %s, %s, and hand it in." % [taker.name, taker.where], 15, DONE)
	elif active:
		_say(Quests.goal_text(id), 15)
		if int(q.goal.count) > 1:
			var bar := Ui.bar(_info, DOING, 16)
			bar.max_value = float(q.goal.count)
			bar.value = float(p.quests[id])
			var l := Ui.label(bar, "%d of %d" % [p.quests[id], q.goal.count], 12)
			l.set_anchors_preset(Control.PRESET_FULL_RECT)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	elif open:
		_say("Talk to %s, %s." % [giver.name, giver.where], 15)
		_head("The job")
		_say(Quests.goal_text(id), 14)
	elif p.quests_done.has(id):
		_say("Finished.", 15, DONE)
	else:
		_say("Not open yet. You get it %s, from %s, %s." % [Quests.waits_for(p, id), giver.name, giver.where], 15, Ui.DIM)
		_head("The job")
		_say(Quests.goal_text(id), 14)

	var marks := Threat.marks(q.goal.map)
	if marks and not ready:
		_head("Where")
		var color := Threat.COLORS[Threat.of_place(p.rank(), q.goal.map)]
		var place := Ui.row(_info, 8)
		Ui.rank(place, marks[0], marks[1], color, 16)
		Ui.label(place, GameData.maps[q.goal.map].name, 14)
		if Threat.advice(q.goal.map):
			_say(Threat.advice(q.goal.map), 13, color)
	_head("You get")
	_say(Quests.reward_text(p, id), 14, Ui.GOOD)
	_head("%s says" % giver.name)
	_say(Quests.words(p, id), 13, Color("aab6c0"))


func _head(text: String) -> void:
	Ui.label(_info, text, 12, Ui.DIM)


func _say(text: String, size_ := 13, color := Color.WHITE) -> void:
	var l := Ui.label(_info, text, size_, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 320


# --- Beacons ------------------------------------------------------------------------------

## Every beacon by area, from the easiest to the hardest, and whether you have lit it.
func _show_beacons(p: SimActor) -> void:
	var about := Ui.label(_list, "Walk up to a beacon to light it. Each one pays XP, credits and %d luck, once." % int(GameData.num("luck_landmark")), 13, Color("cbd6df"))
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var lit := 0
	var all := 0
	for area in Explore.beacons():
		var here := 0
		for b: Dictionary in area.beacons:
			here += 1 if p.found.has(b.key) else 0
		lit += here
		all += area.beacons.size()
		var whole: bool = here == area.beacons.size()
		var row := Ui.row(_list, 8)
		var count := Ui.label(row, "%d of %d" % [here, area.beacons.size()], 13, Ui.GOOD if whole else Ui.DIM)
		count.custom_minimum_size.x = 44
		var marks := Threat.marks(area.map)
		if marks:
			Ui.rank(row, marks[0], marks[1], Ui.DIM if whole else Threat.COLORS[Threat.of_place(p.rank(), area.map)], 15)
		Ui.label(row, GameData.maps[area.map].name, 14, Ui.DIM if whole else Color.WHITE)
		for b: Dictionary in area.beacons:
			var on := p.found.has(b.key)
			var line := Ui.row(_list, 8)
			line.add_child(Control.new())
			line.get_child(0).custom_minimum_size.x = 44
			var mark := Ui.label(line, "lit" if on else "not lit", 13, Ui.GOOD if on else Ui.GOLD)
			mark.custom_minimum_size.x = 48
			Ui.label(line, b.name, 13, Ui.DIM if on else Color("cbd6df"))
	_count.text = "%d of %d beacons lit" % [lit, all]


# --- The red doors, for a Paragon ---------------------------------------------------------

## Every shrine from the easiest to the hardest, and what they have given so far.
func _show_shrines(p: SimActor) -> void:
	var words := Shrines.gains(p)
	for line: String in ["Behind a red door in each of these places is a shrine that only you can open. Each one makes your Lanternbrand stronger for good, and brings %d luck." % int(GameData.shrines.luck), "With your Lanternbrand in hand they give you: " + ", ".join(words) if words else ""]:
		if line:
			var l := Ui.label(_list, line, 13, Color("cbd6df") if line.begins_with("Behind") else Ui.GOOD)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for map: String in GameData.shrines.places.keys() + Shrines.old(p):
		var row := Ui.row(_list, 8)
		var has := p.shrines.has(map)
		var mark := Ui.label(row, "found" if has else "", 13, Ui.GOOD)
		mark.custom_minimum_size.x = 44
		var marks := Threat.marks(map)
		if marks:
			Ui.rank(row, marks[0], marks[1], Ui.DIM if has else Threat.COLORS[Threat.of_place(p.rank(), map)], 15)
		Ui.label(row, GameData.shrines.gone.get(map, GameData.maps.get(map, {}).get("name", "")) + (" (in the Dims)" if GameData.maps.get(map, {}).get("errand", "") == "surge" else "") + (" (the door is gone, yours still counts)" if map in GameData.shrines.retired else ""), 14, Ui.DIM if has else Color.WHITE)
	_count.text = "%d of %d red doors found" % [Shrines.count(p), Shrines.total(p)]
