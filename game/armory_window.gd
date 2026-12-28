class_name ArmoryWindow
extends HudWindow
## Every piece of gear in the game, with what it does and exactly what it asks of you. Only shows, never changes anything.

const LIST := 572.0
const SIDE := 214.0
const TALL := 566.0
const SHOWS := [["For my class", "Everything %s can use, now or later"], ["I can wear now", "Only what you meet every requirement for"], ["Everything", "Gear for the other classes too"]]

var main: GameMain
var page := "For you"
var which := Armory.Show.CLASS
var picked: Dictionary = {}  # the entry shown on the right
var tiles: Array[ArmoryTile] = []

var _pages: Dictionary = {}
var _counts: Dictionary = {}
var _filters: Array[Button] = []
var _hint: Label
var _shelves: VBoxContainer
var _scroll: ScrollContainer
var _facts: VBoxContainer
var _key := ""


func _init() -> void:
	setup_popup("armory", Vector2(310, 58))
	visible = false


func _ready() -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	var top := Ui.row(v, 6)
	grab_by(top)
	Ui.label(top, "Armory", 19, Ui.GOLD)
	_hint = Ui.label(top, "", 13, Ui.DIM)
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for i in SHOWS.size():
		var b := Ui.button(top, SHOWS[i][0], func() -> void: _choose(page, i))
		b.toggle_mode = true
		_filters.append(b)
	Ui.button(top, "Close", hide)
	var h := Ui.row(v, 6)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 4)
	h.add_child(side)
	for name_: String in Armory.PAGES:
		var b := Ui.button(side, "", func() -> void: _choose(name_, which))
		b.custom_minimum_size = Vector2(130, 38)
		b.toggle_mode = true
		b.draw.connect(_draw_page.bind(b, name_))
		_pages[name_] = b
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(LIST, TALL)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h.add_child(_scroll)
	_shelves = VBoxContainer.new()
	_shelves.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shelves.add_theme_constant_override("separation", 6)
	_scroll.add_child(_shelves)
	_facts = Ui.panel(h)
	_facts.add_theme_constant_override("separation", 4)
	_facts.custom_minimum_size = Vector2(SIDE, 0)


func _choose(new_page: String, new_which: int) -> void:
	page = new_page
	which = new_which as Armory.Show
	picked = {}
	_scroll.scroll_vertical = 0
	refresh()


func refresh() -> void:
	if not visible:
		return
	var p := main.player()
	var fresh := str([page, which, p.origin, p.arch, p.rank(), p.attributes, p.skills, p.worn.keys(), p.worn.values().map(func(i: Item) -> int: return i.id)])
	if fresh == _key:
		return
	_key = fresh
	for i in _filters.size():
		_filters[i].set_pressed_no_signal(i == which)
		_filters[i].tooltip_text = str(SHOWS[i][1]).replace("%s", Armory.a_class(p))
		_filters[i].visible = page != "For you"
	for name_: String in _pages:
		(_pages[name_] as Button).set_pressed_no_signal(name_ == page)
		if name_ != "For you":
			var all := 0
			var ready_ := 0
			for shelf in Armory.shelves(p, name_, Armory.Show.CLASS if which == Armory.Show.READY else which):
				all += shelf.entries.size()
				ready_ += shelf.entries.filter(func(e: Dictionary) -> bool: return p.cannot_use(e.item) == "").size()
			_counts[name_] = [ready_, all]
		(_pages[name_] as Button).queue_redraw()
	for c in _shelves.get_children():
		_shelves.remove_child(c)
		c.queue_free()
	tiles.clear()
	if page == "For you":
		_hint.text = "  Your next step for every place, as %s" % Armory.a_class(p)
		_your_page(p)
	else:
		_hint.text = "  Under each piece: what you have / what it needs"
		_shelf_page(p)
	if picked.is_empty() and tiles:
		var first := tiles.filter(func(t: ArmoryTile) -> bool: return t.goal)
		picked = (first[0] if first else tiles[0]).entry
	_pick(picked)


func _shelf_page(p: SimActor) -> void:
	var shelves := Armory.shelves(p, page, which)
	if shelves.is_empty():
		var none := Ui.label(_shelves, "Nothing here that you could wear right now." if which == Armory.Show.READY else "No use to %s. Choose Everything to see them." % Armory.a_class(p), 14, Ui.DIM)
		none.custom_minimum_size.y = 60
		none.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	for shelf in shelves:
		var box := _card(_shelves, shelf.title, shelf.note)
		var grid := GridContainer.new()
		grid.columns = 3 if shelf.wide else 6
		grid.add_theme_constant_override("h_separation", 4)
		grid.add_theme_constant_override("v_separation", 4)
		box.add_child(grid)
		var goal := true  # the first one you can't wear yet
		for e: Dictionary in shelf.entries:
			var t := _tile(grid, p, e, 179.0 if shelf.wide else 87.5, shelf.wide)
			t.goal = goal and not t.ready_now
			goal = goal and t.ready_now


func _your_page(p: SimActor) -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	_shelves.add_child(grid)
	for step in Armory.ladder(p):
		var box := _card(grid, step.title, "")
		box.custom_minimum_size.x = 260
		var line := Ui.row(box, 4)
		for e: Dictionary in step.entries:
			var t := _tile(line, p, e, 84.0, false)
			t.goal = e.now == "Work toward"


func _card(parent: Node, title: String, note: String) -> VBoxContainer:
	var box := Ui.panel(parent)
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	(box.get_parent() as Control).mouse_filter = Control.MOUSE_FILTER_PASS
	var top := Ui.row(box, 8)
	Ui.label(top, title, 15, Color("a9d8ea"))
	if note:
		var l := Ui.label(top, note, 12, Ui.DIM)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return box


func _tile(parent: Node, p: SimActor, e: Dictionary, wide: float, story: bool) -> ArmoryTile:
	var t := ArmoryTile.new(p, e, wide, story)
	parent.add_child(t)
	t.chosen.connect(func() -> void: _pick(e))
	tiles.append(t)
	return t


## A page button: its picture, its name, and how much of it you could wear now.
func _draw_page(b: Button, name_: String) -> void:
	var on := name_ == page
	var color := Ui.GOLD if on else Color("a9c4d4")
	var box := Rect2(6, 6, 26, 26)
	match str(Armory.ICONS[name_]):
		"menu":
			ActionIcon.paint(b, "menu_skills", box, color)
		"quest":
			ActionIcon.paint(b, "menu_quests", box, color)
		_:
			ItemSlot.icon(b, Armory.ICONS[name_], box, color)
	var font := b.get_theme_default_font()
	var count: Array = _counts.get(name_, [])
	b.draw_string(font, Vector2(38, 17 if count else 23), name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Ui.GOLD if on else Color("dfe8ee"))
	if count:
		b.draw_string(font, Vector2(38, 31), ("%d pieces" % count[1] if name_ == "Quest rewards" else "%d levels" % count[1] if name_ == "Echo chips" else "can wear %d of %d" % count) if count[1] else "not for you", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Ui.GOOD if count[0] and not name_ in ["Quest rewards", "Echo chips"] else Ui.DIM)


# --- The one you clicked ------------------------------------------------------

func _pick(e: Dictionary) -> void:
	picked = e
	for t in tiles:
		t.mark(t.entry == e)
	for c in _facts.get_children():
		_facts.remove_child(c)
		c.queue_free()
	if e.is_empty():
		return
	var p := main.player()
	var item: Item = e.item
	var color := Color(str(item.tier_data().color)).lightened(0.3)
	var top := Ui.row(_facts, 8)
	var slot := ItemSlot.new("", 52)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.show_item(item, true, false)
	top.add_child(slot)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", 0)
	names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(names)
	_wrap(names, item.title(), SIDE - 62, 16, color)
	var place := "Goes into other gear" if item.is_chip() else str(GameData.gear.slot_names[p.slots_for(item)[0]]).replace("Left ring", "Ring")
	Ui.label(names, place + (", both hands" if item.def().has("two_handed") else ""), 12, Ui.DIM)
	var gains := Armory.gains(item)
	for i in gains.size():
		_wrap(_facts, gains[i], SIDE, 14 if i == 0 else 13, Color.WHITE if i == 0 else Color("a9d8ea"))
	if item.is_weapon():
		for line in Compare.weapon_lines(p, item, Compare.wearing(p, item)).slice(1):
			_wrap(_facts, Ui.plain(line), SIDE, 13, Color("cbd6df"))
	if item.def().has("text"):
		_wrap(_facts, item.def().text, SIDE, 12, Ui.DIM)
	_requirements(p, e)
	var after := Compare.wearing(p, item) if e.now != "You wear" else null
	var fight: Array[String] = []
	if after:
		fight = Compare.fight(main, p, after)
	if fight.any(func(s: String) -> bool: return s.contains("[color")):  # nothing to say when nothing changes
		StatsPanel.heading(_facts, "If you put it on")
		var l := RichTextLabel.new()
		l.bbcode_enabled = true
		l.fit_content = true
		l.scroll_active = false
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_theme_font_size_override("normal_font_size", 12)
		l.custom_minimum_size.x = SIDE
		l.text = "\n".join(fight.slice(1))
		_facts.add_child(l)
	StatsPanel.heading(_facts, "Where to get it")
	for line in Armory.sources(p, e):
		_wrap(_facts, line + ".", SIDE, 12, Color("d6dee5"))


## One bar for each thing it asks for, and what the missing points would cost.
func _requirements(p: SimActor, e: Dictionary) -> void:
	StatsPanel.heading(_facts, "Requirements")
	var needs := Compare.requirements(p, e.item)
	if needs.is_empty():
		Ui.label(_facts, "None. Anyone can wear it", 13, Ui.GOOD)
		return
	var cost := 0
	var spend := false
	for r in needs:
		if r.has("only"):
			_wrap(_facts, r.only, SIDE, 13, Ui.GOLD)
			continue
		var line := Ui.row(_facts, 6)
		var name_ := Ui.label(line, r.name, 13)
		name_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if r.stat == "":
			Ui.rank(line, r.need, -1, Ui.GOOD if r.met else Ui.BAD, 14)
		Ui.label(line, str(r.need_text), 14, Ui.GOOD if r.met else Ui.BAD)
		var bar := Ui.bar(_facts, Color("3f9a59") if r.met else Color("b0402f"), 15)
		Ui.set_bar(bar, minf(r.have, r.need), maxf(r.need, 1), "you: %s%s" % [r.have_text, "" if r.met or r.stat == "" or not p.knows(r.stat) and not p.attributes.has(r.stat) else ", %d short" % (r.need - r.have)])
		if not r.met and r.stat != "" and (p.knows(r.stat) or p.attributes.has(r.stat)):
			cost += _cost(p, r.stat, r.need)
			spend = true
		elif not r.met and r.stat != "":
			var from := GuideWindow.source(p, r.stat)
			_wrap(_facts, from + "." if from else "%s never learns this." % p.class_title(), SIDE, 12, Ui.DIM)
	if spend:
		if not Armory.in_reach(p, e.item):
			_wrap(_facts, "More than %s can ever reach." % Armory.a_class(p), SIDE, 12, Ui.BAD)
		else:
			_wrap(_facts, "The missing points cost about %s XP. You have %s to spend." % [LogFormat.xp(cost * 10), LogFormat.xp(p.xp_free)], SIDE, 12, Ui.GOLD if cost * 10 <= p.xp_free else Ui.DIM)
	if needs.any(func(r: Dictionary) -> bool: return r.get("stat", "") != ""):
		_wrap(_facts, "Only points you bought count, not bonuses from gear.", SIDE, 11, Ui.DIM)


static func _cost(p: SimActor, stat: String, to: int) -> int:
	var c := p.copy()
	var sum := 0
	while c.stat_base(stat) < to:
		sum += c.raise_cost(stat)
		c.add_base(stat, 1)
	return sum


func _wrap(parent: Node, text: String, width: float, size_ := 13, color := Color.WHITE) -> void:
	var l := Ui.label(parent, text, size_, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = width
