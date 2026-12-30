extends ScrollContainer
## The lines of one log window. Scroll up to read back; it follows along again once you are at the bottom.

const LIMIT := 80  # lines kept for each kind
const SECTION := "log_2"

var kinds: Dictionary  # what this window shows, each with what it covers
var list := VBoxContainer.new()
var last_line := ""
var window: HudWindow  # its sizes are in the same menu
var _hidden: Array[String] = []
var _menu := PopupMenu.new()
var _bare := StyleBoxEmpty.new()
var _follow := true  # at the bottom, so new lines pull the view along


func _init(new_kinds: Dictionary) -> void:
	kinds = new_kinds
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 0)
	add_child(list)
	add_child(_menu)
	var file := ConfigFile.new()
	file.load(Sounds.settings)
	for kind: String in kinds:
		_menu.add_check_item("%s: %s" % [kind, kinds[kind]])
		if file.get_value(SECTION, kind, true) == false:
			_hidden.append(kind)
	_menu.hide_on_checkable_item_selection = false
	_menu.index_pressed.connect(func(i: int) -> void:
		if i < kinds.size():
			toggle(kinds.keys()[i]))
	_menu.id_pressed.connect(func(id: int) -> void:
		if window and id > HudWindow.ZOOM_ITEM:
			window.pick_size(id)
			_menu.hide())
	_show_kinds()
	var bar := get_v_scroll_bar()
	bar.value_changed.connect(func(_v: float) -> void: _follow = bar.value >= bar.max_value - bar.page - 4)
	# The length is only known once the new line is laid out, which can take a few frames.
	bar.changed.connect(func() -> void:
		if _follow:
			bar.set_deferred("value", bar.max_value))


## Right-clicking the window's title offers what to leave out.
func offer(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		while _menu.item_count > kinds.size():
			_menu.remove_item(kinds.size())
		if window:
			_menu.add_separator()
			window.add_sizes(_menu)
		_menu.position = Vector2i((event as InputEventMouseButton).global_position)
		_menu.popup()


func shows(kind: String) -> bool:
	return not kind in _hidden


func toggle(kind: String) -> void:
	if shows(kind):
		_hidden.append(kind)
	else:
		_hidden.erase(kind)
	var file := ConfigFile.new()
	file.load(Sounds.settings)
	file.set_value(SECTION, kind, shows(kind))
	file.save(Sounds.settings)
	_show_kinds()
	to_end()


func _show_kinds() -> void:
	for i in kinds.size():
		_menu.set_item_checked(i, shows(kinds.keys()[i]))
	for entry: Control in list.get_children():
		entry.visible = shows(entry.get_meta("kind"))


func add(text: String, detail: String, color: Color, kind: String) -> void:
	if shows(kind):
		last_line = text
	var entry := VBoxContainer.new()
	entry.add_theme_constant_override("separation", 0)
	entry.set_meta("kind", kind)
	entry.set_meta("text", text if detail == "" else "%s   [%s]" % [text, detail.replace("\n", "; ")])
	entry.visible = shows(kind)
	list.add_child(entry)
	var b := Ui.button(entry, text, func() -> void: pass)
	b.flat = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.tooltip_text = "Click for the math" if detail != "" else ""
	b.mouse_filter = Control.MOUSE_FILTER_PASS  # so the wheel still scrolls
	b.add_theme_color_override("font_color", color)
	for state: String in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, _bare)
	if detail != "":
		b.pressed.connect(func() -> void:  # most are never read, so it is only made when you ask
			if entry.get_child_count() < 2:
				Ui.label(entry, detail, 12, Ui.DIM).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			else:
				(entry.get_child(1) as Label).visible = not (entry.get_child(1) as Label).visible)
	# Each kind keeps its own lines, so a long fight never pushes your XP out.
	var same := list.get_children().filter(func(c: Node) -> bool: return c.get_meta("kind") == kind)
	if same.size() > LIMIT:
		var old: Node = same[0]
		list.remove_child(old)
		old.queue_free()


## The newest lines with their numbers, for a feedback note. What people said is theirs.
func last(count: int) -> Array:
	return list.get_children().filter(func(c: Node) -> bool: return c.get_meta("kind") != "Talk").slice(-count).map(func(c: Node) -> String: return c.get_meta("text"))


func to_end() -> void:
	_follow = true
	get_v_scroll_bar().set_deferred("value", get_v_scroll_bar().max_value)
