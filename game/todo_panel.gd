class_name TodoPanel
extends ScrollContainer
## The To do window: where to go next, what this place asks for, and your quests with how far you are.
## Rows are kept and only change what they say, so a click never lands on a row that was just replaced.

const NEXT := Color("ffd23f")
const DONE := Color("7bd88f")
const DOING := Color("8fc4e8")
const PLACE := Color("cfe3f2")

enum Do { TRACK, OPEN, HIDE, SHOW_ALL }

var main: GameMain
var count := 0  # things to do, for the title bar when the window is folded
var unlisted: Array = []  # quests you took off this list, by id
var _folded := {}  # sections you closed
var _rows: Array[Row] = []
var _list := VBoxContainer.new()
var _menu := PopupMenu.new()
var _asked := ""  # the quest the menu is about
var _was := {}  # how far each quest was a moment ago
var _numbers := RegEx.create_from_string("(\\d+) / (\\d+)")


func _init() -> void:
	horizontal_scroll_mode = SCROLL_MODE_DISABLED
	vertical_scroll_mode = SCROLL_MODE_SHOW_ALWAYS
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 1)
	add_child(_list)
	add_child(_menu)
	_menu.id_pressed.connect(_picked)


func _ready() -> void:
	var file := ConfigFile.new()
	file.load(Sounds.settings)
	var saved: Variant = file.get_value("view", "todo_hidden", [])
	unlisted = saved.filter(func(id: Variant) -> bool: return id is String) if saved is Array else []


## Shows what there is to do now, or that there is nothing.
func refresh(p: SimActor) -> bool:
	var sim := main.sim
	var out: Array[Dictionary] = []
	var next := Quests.lead(sim, p)
	if next:
		out.append({"key": "next", "title": next.text, "right": "%d m" % roundi(p.pos.distance_to(next.pos)), "color": NEXT, "to": next.pos, "tip": "The arrow points the way. Click to open the map"})
	var here := _here(sim, p)
	count = here.size() + p.quests.size()
	if here:
		out.append({"key": "head here", "head": sim.arena.data.name, "right": ""})
		if not _folded.has("head here"):
			out.append_array(here)
	var ids := _sorted(p)
	if ids:
		var off := p.quests.size() - ids.size()
		out.append({"key": "head quests", "head": "Quests", "right": "%d hidden" % off if off else str(ids.size())})
		if not _folded.has("head quests"):
			for id in ids:
				out.append(_quest(sim, p, id))
	elif p.quests:
		out.append({"key": "head quests", "head": "Quests", "right": "%d hidden" % p.quests.size()})
	else:
		var id := Quests.recommended(p)
		if id:
			out.append({"key": "new " + id, "quest": id, "title": Quests.quest(id).name, "right": "new", "color": Ui.GOLD, "detail": "From %s, %s" % [Quests.giver(id).name, Quests.giver(id).where], "tip": "What we recommend next. Click to read about it"})
	if out.is_empty():
		out.append({"key": "none", "title": "Nothing to do right now", "right": "", "color": Ui.DIM, "detail": "People with work for you have a mark over their heads"})
	while _rows.size() < out.size():
		var row := Row.new()
		row.panel = self
		_list.add_child(row)
		_rows.append(row)
	for i in _rows.size():
		_rows[i].visible = i < out.size()
		if i < out.size():
			_rows[i].fill(out[i])
	for id: String in p.quests:
		if _was.has(id) and _was[id] != p.quests[id]:
			for row in _rows:
				if row.visible and row.entry.get("quest", "") == id:
					row.flash()
	_was = p.quests.duplicate()
	return not out.is_empty()


## What the place you are in asks for, one entry each.
func _here(sim: Simulation, p: SimActor) -> Array[Dictionary]:
	var lines: Array[String] = []
	var body := Remains.note(sim, p)
	if body:
		lines.append(body)
	if Shaft.here(sim):
		lines.append("Next depth %d, record %d" % [sim.depth, p.depth_best])
	if sim.contract:
		var done := Contracts.progress(sim)
		lines.append("%s: %s" % [GameData.contracts.goals[sim.contract.goal].text, "done" if sim.contract.has("done") else "%d / %d" % done])
	if p.keys.has(sim.arena.map_id):
		lines.append("Vault key: find the vault here")
	lines.append_array(Gates.notes(sim, p))
	lines.append_array(Errands.notes(sim, p))
	for line: String in [Strikes.note(sim, p), Notes.hint(sim, p)]:
		if line:
			lines.append(line)
	var out: Array[Dictionary] = []
	for line in lines:
		var e := {"key": "here %d" % out.size(), "title": line, "color": Color("ff9d8a") if line == body else DONE if line.ends_with(": done") or line.begins_with("Strike complete") else PLACE, "wrap": true}
		var n := _numbers.search(line)
		if n and int(n.get_string(2)) > 1:
			e.value = float(n.get_string(1))
			e.top = float(n.get_string(2))
		out.append(e)
	return out


## The one you track first, then what you can hand in, then what is to be done right here, then the rest.
func _sorted(p: SimActor) -> Array[String]:
	var here := main.sim.arena.map_id
	var groups: Array = [[], [], [], []]
	for id: String in p.quests:
		if id in unlisted and id != p.tracked:
			continue
		groups[0 if id == p.tracked else 1 if Quests.is_ready(p, id) else 2 if Quests.quest(id).goal.map == here else 3].append(id)
	var out: Array[String] = []
	for g: Array in groups:
		out.append_array(g)
	return out


func _quest(sim: Simulation, p: SimActor, id: String) -> Dictionary:
	var q := Quests.quest(id)
	var ready := Quests.is_ready(p, id)
	var tracked := p.tracked == id
	var near: bool = q.goal.map == sim.arena.map_id
	var top := int(q.goal.count)
	var who: Dictionary = GameData.maps[Quests.map_of(Quests.taker(id))].npcs[Quests.taker(id)]
	var hand_in := "Hand in to %s, %s" % [who.name, who.where] if who.has("where") else "Hand in to %s" % who.name
	var e := {"key": "quest " + id, "quest": id, "title": q.name, "tracked": tracked, "color": NEXT if tracked else DONE if ready else Color.WHITE,
		"right": "done" if ready else "%d / %d" % [p.quests[id], top] if top > 1 else ""}
	# Far away and not followed, a quest needs one line. The rest is in its tooltip.
	e.detail = hand_in if ready else Quests.goal_text(id) if tracked or near else str(GameData.maps[q.goal.map].name)
	e.detail_color = DONE if ready else Color("aebecb") if tracked or near else Ui.DIM
	if not ready and top > 1:
		e.value = float(p.quests[id])
		e.top = float(top)
	e.tip = "%s\n%s\nReward: %s\n\n%s. Right-click for more" % [q.name, hand_in if ready else Quests.goal_text(id), Ui.fold(Quests.reward_text(p, id), 60), "Click to stop following it" if tracked else "Click to follow it with the arrow"]
	return e


# --- What you can do with a row -------------------------------------------------------

func clicked(e: Dictionary, right: bool) -> void:
	var p := main.player()
	if e.has("head"):
		if right:
			_ask("")
		elif _folded.has(e.key):
			_folded.erase(e.key)
		else:
			_folded[e.key] = true
	elif e.key == "next":
		main.hud.toggle_map()
	elif e.has("quest"):
		if e.key.begins_with("new "):
			main.hud.show_quest(e.quest)
		elif right:
			_ask(e.quest)
		else:
			main.command(SimCommand.Type.QUEST_TRACK, "" if p.tracked == e.quest else str(e.quest))


func _ask(id: String) -> void:
	_asked = id
	_menu.clear()
	if id:
		_menu.add_item("Stop following" if main.player().tracked == id else "Follow with the arrow", Do.TRACK)
		_menu.add_item("Open in the quest log", Do.OPEN)
		_menu.add_item("Hide from this list", Do.HIDE)
	if unlisted.any(func(h: String) -> bool: return main.player().quests.has(h)):
		_menu.add_item("Show hidden quests", Do.SHOW_ALL)
	if _menu.item_count:
		_menu.position = Vector2i(get_viewport().get_mouse_position()) + (Vector2i.ZERO if get_viewport().gui_embed_subwindows else get_window().position)
		_menu.reset_size()
		_menu.popup()


func _picked(what: int) -> void:
	var following := main.player().tracked == _asked
	match what:
		Do.TRACK:
			main.command(SimCommand.Type.QUEST_TRACK, "" if following else _asked)
		Do.OPEN:
			main.hud.show_quest(_asked)
		Do.HIDE:
			if following:
				main.command(SimCommand.Type.QUEST_TRACK, "")
			if not _asked in unlisted:
				unlisted.append(_asked)
			_save()
		Do.SHOW_ALL:
			unlisted.clear()
			_save()


func _save() -> void:
	var file := ConfigFile.new()
	file.load(Sounds.settings)
	file.set_value("view", "todo_hidden", unlisted)
	file.save(Sounds.settings)


## One line of the list: a section, the way to go, or a thing to do.
class Row extends PanelContainer:
	var panel: TodoPanel
	var entry := {}
	var _left := Control.new()
	var _title: Label
	var _right: Label
	var _detail: Label
	var _bar: ProgressBar
	var _over := false
	var _glow: Tween


	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		var all := VBoxContainer.new()
		all.add_theme_constant_override("separation", 1)
		all.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(all)
		var top := Ui.row(all, 5)
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_left.custom_minimum_size = Vector2(14, 16)
		_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_left.draw.connect(_draw_mark)
		top.add_child(_left)
		_title = Ui.label(top, "", 13)
		_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_right = Ui.label(top, "", 12)
		_right.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var under := MarginContainer.new()
		under.add_theme_constant_override("margin_left", 19)
		under.mouse_filter = Control.MOUSE_FILTER_IGNORE
		all.add_child(under)
		var low := VBoxContainer.new()
		low.add_theme_constant_override("separation", 2)
		low.mouse_filter = Control.MOUSE_FILTER_IGNORE
		under.add_child(low)
		_detail = Ui.label(low, "", 12)
		_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_bar = Ui.bar(low, TodoPanel.DOING, 5)
		for l: Label in [_title, _right, _detail]:
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mouse_entered.connect(_hover.bind(true))
		mouse_exited.connect(_hover.bind(false))


	func _process(_delta: float) -> void:
		if visible and entry.has("to"):
			_left.queue_redraw()  # it turns while you walk


	func fill(e: Dictionary) -> void:
		if entry.get("key", "") != e.key:
			if _glow:
				_glow.kill()
			modulate = Color.WHITE
		entry = e
		var head := e.has("head")
		var color: Color = Ui.DIM if head else e.color
		_say(_title, str(e.head).to_upper() if head else str(e.title), color)
		_title.add_theme_font_size_override("font_size", 11 if head else 13)
		_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if e.has("wrap") else TextServer.AUTOWRAP_OFF
		_title.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING if e.has("wrap") else TextServer.OVERRUN_TRIM_ELLIPSIS
		_say(_right, e.get("right", ""), color)
		_say(_detail, e.get("detail", ""), e.get("detail_color", Ui.DIM))
		_bar.visible = e.has("value")
		if _bar.visible:
			Ui.set_bar(_bar, e.value, e.top, "")
			Ui.paint_bar(_bar, TodoPanel.DONE if e.value >= e.top else TodoPanel.DOING)
		_bar.get_parent().get_parent().visible = _bar.visible or _detail.visible
		tooltip_text = e.get("tip", "Click to fold or unfold" if head else "")
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if tooltip_text else Control.CURSOR_ARROW
		_left.queue_redraw()
		queue_redraw()


	func _say(l: Label, text: String, color: Color) -> void:
		l.text = text
		l.visible = text != ""
		if l.get_meta("color", Color.TRANSPARENT) != color:
			l.set_meta("color", color)
			l.add_theme_color_override("font_color", color)


	## Lights up for a moment when you got further with it.
	func flash() -> void:
		if _glow:
			_glow.kill()
		modulate = Color(1.9, 1.9, 1.4)
		_glow = create_tween()
		_glow.tween_property(self, "modulate", Color.WHITE, 0.9)


	func _hover(on: bool) -> void:
		_over = on
		queue_redraw()


	func _draw() -> void:
		if entry.get("tracked", false):
			draw_rect(Rect2(Vector2.ZERO, size), Color(TodoPanel.NEXT, 0.09))
			draw_rect(Rect2(0, 0, 2, size.y), TodoPanel.NEXT)
		if _over and tooltip_text:
			draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.06))


	func _draw_mark() -> void:
		var c := Vector2(8, 9)
		if entry.has("head"):
			var shut := panel._folded.has(entry.key)
			var turn := 0.0 if shut else PI / 2
			_left.draw_colored_polygon(PackedVector2Array([c + Vector2(4, 0).rotated(turn), c + Vector2(-3, -4).rotated(turn), c + Vector2(-3, 4).rotated(turn)]), Ui.DIM)
		elif entry.has("to"):
			var main := panel.main
			var from := main.camera.unproject_position(GameMain.to_world(main.player().pos))
			var way := main.camera.unproject_position(GameMain.to_world(entry.to)) - from
			if way.length() < 12.0:
				_left.draw_circle(c, 4.0, entry.color)
				return
			var a := way.angle()
			_left.draw_colored_polygon(PackedVector2Array([c + Vector2(7, 0).rotated(a), c + Vector2(-5, -5).rotated(a), c + Vector2(-2, 0).rotated(a), c + Vector2(-5, 5).rotated(a)]), entry.color)
		elif entry.has("quest") and entry.get("right", "") == "done":
			_left.draw_polyline(PackedVector2Array([c + Vector2(-4, 0), c + Vector2(-1, 4), c + Vector2(5, -4)]), entry.color, 2.0, true)
		else:
			_left.draw_rect(Rect2(c - Vector2(3, 3), Vector2(6, 6)), entry.get("color", Color.WHITE), false, 1.5)


	func _gui_input(event: InputEvent) -> void:
		var b := event as InputEventMouseButton
		if b and b.pressed and b.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			accept_event()
			panel.clicked(entry, b.button_index == MOUSE_BUTTON_RIGHT)
