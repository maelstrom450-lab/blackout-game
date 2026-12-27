class_name Journal
extends HudWindow
## Every note you have read, by the place you found it. Reading one opens it here.

const PAPER := Color("e9e3d0")
const INK := Color("26231d")

var main: GameMain
var map := ""
var n := 0
var _tabs: HFlowContainer
var _list: VBoxContainer
var _sheet: VBoxContainer
var _paper: StyleBoxFlat
var _count: Label
var _key := ""
var _read_at := Vector2.INF  # opened by reading something here, so it closes when you walk on


func _init() -> void:
	setup_popup("journal", Vector2(322, 222))
	visible = false


func _ready() -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	grab_by(Ui.heading(v, "Journal", hide))
	_tabs = HFlowContainer.new()  # as many rows as it takes, so the window never grows wider
	_tabs.add_theme_constant_override("h_separation", 4)
	_tabs.add_theme_constant_override("v_separation", 4)
	v.add_child(_tabs)
	var h := Ui.row(v, 10)
	_list = VBoxContainer.new()
	_list.custom_minimum_size = Vector2(190, 0)
	h.add_child(_list)
	var page := PanelContainer.new()
	page.custom_minimum_size = Vector2(390, 300)
	_paper = StyleBoxFlat.new()
	_paper.bg_color = PAPER
	_paper.border_width_top = 5
	_paper.set_content_margin_all(18)
	_paper.set_corner_radius_all(2)
	page.add_theme_stylebox_override("panel", _paper)
	h.add_child(page)
	_sheet = VBoxContainer.new()
	_sheet.add_theme_constant_override("separation", 10)
	page.add_child(_sheet)
	_count = Ui.label(v, "", 13, Ui.DIM)


func open(at_map: String, at_n: int, standing: Vector2) -> void:
	map = at_map
	n = at_n
	_read_at = standing
	show()
	to_front()
	refresh()


## True while it shows a note because you are standing in front of it.
func is_reading() -> bool:
	return visible and _read_at != Vector2.INF


func refresh() -> void:
	if not visible:
		return
	var p := main.player()
	if _read_at != Vector2.INF and p.pos.distance_to(_read_at) > GameData.use_reach + 1.0:
		_read_at = Vector2.INF
		hide()
		return
	if map == "":
		map = main.sim.arena.map_id if Notes.of(main.sim.arena.map_id) else GameData.notes.keys()[0]
	var known := GameData.notes.keys().map(func(m: String) -> int: return Notes.count(p, m))
	var fresh := "%s %d %s" % [map, n, known]
	if fresh == _key:
		return
	_key = fresh
	for box: Node in [_tabs, _list, _sheet]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	for m: String in GameData.notes:
		if Notes.count(p, m) == 0 and m != map:
			continue  # places you have not read anything in stay a surprise
		var b := Ui.button(_tabs, str(GameData.maps[m].name).get_slice(": ", 1), func() -> void:
			map = m
			n = 0
			_read_at = Vector2.INF
			refresh())
		b.custom_minimum_size = Vector2(120, 28)
		b.add_theme_color_override("font_color", Ui.GOLD if m == map else Ui.DIM)
	var all := Notes.of(map)
	if not Notes.has(p, map, n):
		for i in range(all.size() - 1, -1, -1):
			if Notes.has(p, map, i):
				n = i
	for i in all.size():
		var got := Notes.has(p, map, i)
		var b := Ui.button(_list, all[i].title if got else "Not found yet", func() -> void:
			n = i
			refresh())
		b.disabled = not got
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(190, 40)
		b.add_theme_color_override("font_color", Ui.GOLD if i == n else Color("c9d3dc"))
	_count.text = "%d of %d found here. They glow until you have read them." % [Notes.count(p, map), all.size()]
	_paper.border_color = Color(str(GameData.notes[map].color)).darkened(0.25)
	if not Notes.has(p, map, n):
		_write("You have not read anything here yet. Look for a glowing sheet on a stand. The first one is right by the entrance.", 15)
		return
	_write(str(GameData.notes[map].kind).to_upper(), 12, 0.6)
	_write(all[n].title, 21)
	for line: String in all[n].text:
		_write(line, 15)
	_write("- " + str(all[n].by), 13, 0.7)


func _write(text: String, size_: int, strength := 1.0) -> void:
	var l := Ui.label(_sheet, text, size_, Color(INK, strength))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 350
