class_name GuideWindow
extends HudWindow
## The field guide: how things work, in short, for your class. Written in data/guide.json; the lists come from the game's own data.

const WIDE := 400.0

var main: GameMain
var topic := 0
var _tabs: Array[Button] = []
var _page: VBoxContainer
var _scroll: ScrollContainer
var _key := ""
var _shown := ""  # the class whose arch classes are on the page


func _init() -> void:
	setup_popup("guide", Vector2(322, 222))
	visible = false


func _ready() -> void:
	var v := VBoxContainer.new()
	add_child(v)
	var top := Ui.row(v)
	grab_by(top)
	Ui.label(top, "Field guide", 19, Ui.GOLD).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Ui.button(top, "Close", hide)
	var h := Ui.row(v, 10)
	var side := VBoxContainer.new()
	h.add_child(side)
	for t: Dictionary in GameData.guide.topics:
		var n := _tabs.size()
		var b := Ui.button(side, t.name, func() -> void:
			topic = n
			refresh())
		b.custom_minimum_size = Vector2(120, 28)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_tabs.append(b)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(WIDE + 14, 400)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h.add_child(_scroll)
	_page = VBoxContainer.new()
	_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_page)


func refresh() -> void:
	var p := main.player()
	var fresh := "%d %s %s %d %d %s %s" % [topic, p.origin, p.arch, p.rank(), p.skills.size(), _shown, p.attributes]
	if not visible or fresh == _key:
		return
	_key = fresh
	for c in _page.get_children():
		c.queue_free()
	_scroll.scroll_vertical = 0
	for i in _tabs.size():
		_tabs[i].add_theme_color_override("font_color", Color("ffd23f") if i == topic else Color("c9d3dc"))
	var t: Dictionary = GameData.guide.topics[topic]
	if t.has("class"):
		_entry(t["class"][p.origin][0], t["class"][p.origin][1], Color("ffd23f"))
	for e: Array in t.get("text", []):
		_entry(e[0], e[1])
	match str(t.get("list", "")):
		"skills":
			_skills(p)
		"arch":
			_arch(p, _shown if _shown else p.origin)
		"places":
			_places(p)
		"keys":
			for k: Array in GameData.guide.keys:
				_line(k[0], k[1], 150)
				if k[0] == "I":
					_line(GameData.controls.keys.toggle_armory, "Armory: all gear, and what it asks of you", 150)
	_line(GameData.controls.keys.toggle_ui, "Hide or show the windows. Right-click the button to choose which", 150)


func _entry(title: String, text: String, color := Color("8fc4e8")) -> void:
	Ui.label(_page, title, 15, color)
	_wrap(_page, text, WIDE)
	Ui.label(_page, "", 4)


func _wrap(parent: Node, text: String, width: float, color := Color("d6dee5")) -> void:
	var l := Ui.label(parent, text, 13, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = width


func _line(left: String, right: String, width: float, color := Color("8fc4e8")) -> void:
	var r := Ui.row(_page, 8)
	var l := Ui.label(r, left, 13, color)
	l.custom_minimum_size.x = width
	_wrap(r, right, WIDE - width - 8)


## Everything this class can ever learn, and where.
func _skills(p: SimActor) -> void:
	for group: String in StatsPanel.GROUPS:
		var mine: Array = StatsPanel.GROUPS[group].filter(func(s: String) -> bool: return source(p, s) != "")
		if mine:
			StatsPanel.heading(_page, group)
		for s: String in mine:
			_line(GameData.stat_name(s), "%s%s" % ["" if p.knows(s) else source(p, s) + ". ", GameData.origins[p.origin].get("skill_text", {}).get(s, GameData.skills[s].text)], 100, Ui.GOOD if p.knows(s) else Color("ffd27a"))

## What each class can become: what it is good at, what it asks for and what it gives. Yours first, and the others a click away.
func _arch(p: SimActor, origin: String) -> void:
	var row := Ui.row(_page, 6)
	for o: String in GameData.origins:
		var b := Ui.button(row, GameData.origins[o].name, func() -> void:
			_shown = o
			refresh())
		b.add_theme_color_override("font_color", Color("ffd23f") if o == origin else Color("c9d3dc"))
	if origin == "paragon":
		_entry("Paragon", GameData.path_rules.paragon_text, Color("ffd23f"))
		_wrap(_page, "Any class can become one, by beating the Gatekeeper instead of choosing an arch class.", WIDE, Color("ffb27a"))
		Ui.label(_page, "", 4)
		Ui.label(_page, "Signature moves, two of these", 15, Color("8fc4e8"))
		var one := p if p.origin == "paragon" else ActorFactory.player("paragon")
		for s: String in GameData.path_rules.signatures:
			_line(Paths.name_of(s), "%s. %s" % [source(one, s), Paths.text_of(s)], 100, Ui.GOOD if Paths.has(one, s) else Color("ffd27a"))
		return
	_wrap(_page, "Beat the first twelve Cold Sites, and touch the shrine of one of these in the thirteenth. It is for good. No rank is asked for, only the attributes named here. The numbers are the highest you can raise something to, before and after.", WIDE)
	Ui.label(_page, "", 4)
	for id: String in GameData.paths:
		if GameData.paths[id].origin != origin:
			continue
		var def: Dictionary = GameData.paths[id]
		_entry(def.name, def.text, Color("ffd23f"))
		var needs: Array[String] = []
		for stat: String in def.needs:
			needs.append("%s %d" % [GameData.stat_name(stat), int(def.needs[stat])] + (" (yours is %d)" % p.stat_base(stat) if p.origin == origin and p.arch == "" else ""))
		_line("Asks for", ", ".join(needs), 100)
		for l: Array in arch_lines(origin, id):
			_line(l[0], l[1], 100, l[2])
		Ui.label(_page, "", 8)


## [what, text, color] for each thing an arch class changes.
static func arch_lines(origin: String, id: String) -> Array:
	var before := ActorFactory.player(origin)
	var after := ActorFactory.player(origin)
	after.arch = id
	var stats: Array[String] = []
	for stat: String in GameData.sheets.stats + ["health", "charge"]:
		stats.append("%s %d to %d" % [GameData.stat_name(stat), before.stat_cap(stat), after.stat_cap(stat)])
	var skills: Array[String] = []
	for s: String in GameData.skills:
		if source(after, s) != "" and after.stat_cap(s) > 90:
			skills.append("%s %d" % [GameData.stat_name(s), after.stat_cap(s)])
	var out := [["Attributes", ", ".join(stats), Color("8fc4e8")], ["Best skills", ", ".join(skills), Color("8fc4e8")]]
	for s: String in GameData.skills:
		var way := source(after, s)
		if source(before, s) == "As a %s" % GameData.paths[id].name:
			out.append([GameData.stat_name(s), GameData.skills[s].text, Color("ffd27a")])
		elif way.begins_with("From") and source(before, s).contains(", at ") and source(before, s).contains(GameData.paths[id].name):
			out.append([GameData.stat_name(s), "%s. %s" % [way, GameData.skills[s].text], Color("ffd27a")])
	return out


## Where a class learns a skill: "Known", a quest, a promotion, or "" for never.
static func source(p: SimActor, skill: String) -> String:
	if Paths.has(p, skill):
		return "Known"
	if skill in GameData.origins[p.origin].get("never_learns", []):
		return ""
	for id: String in GameData.quests:
		var q: Dictionary = GameData.quests[id]
		if (not q.has("only") or p.origin in q.only or p.origin == "paragon" and not q.has("no_paragon")) and (Paths.lesson(q) == skill or skill in Quests.also(q.reward)):
			if q.has("paths") and not p.arch in q.paths and not Paths.is_pick(p, skill):
				if p.arch == "":
					var open: Array = q.paths.filter(func(id_: String) -> bool: return GameData.paths[id_].origin == p.origin).map(func(id_: String) -> String: return GameData.paths[id_].name)
					return "As a %s, at %s" % [" or ".join(open), GameData.rank_names[int(q.rank)]]
				continue
			return "From %s, for %s, at %s" % [Quests.giver(id).name, q.name, GameData.rank_names[Quests.rank_for(p, id)]]
	for id: String in GameData.paths:
		if GameData.paths[id].origin == p.origin and p.arch in ["", id] and skill in GameData.paths[id].skills:
			return "As a %s" % GameData.paths[id].name
	return ""


func _places(p: SimActor) -> void:
	var all := GameData.maps.keys().filter(func(m: String) -> bool: return not Threat.ranks(m).is_empty())
	all.sort_custom(func(a: String, b: String) -> bool: return Threat.ranks(a)[0] * 100 + Threat.ranks(a)[1] < Threat.ranks(b)[0] * 100 + Threat.ranks(b)[1])
	for m: String in all:
		var danger := Threat.of_place(p.rank(), m)
		var r := Ui.row(_page, 8)
		var marks := Threat.marks(m)
		var name_ := Ui.label(r, GameData.maps[m].name, 13, Threat.COLORS[danger])
		name_.custom_minimum_size.x = 200
		Ui.rank(r, marks[0], marks[1], Threat.COLORS[danger], 15)
		_wrap(r, Threat.names(marks[0], marks[1]), 130, Ui.DIM)