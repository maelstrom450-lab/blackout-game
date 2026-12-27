class_name ArmoryTile
extends PanelContainer
## One piece of gear in the Armory: its picture, what it does, and everything it asks for next to what you have.

signal chosen

var entry: Dictionary
var ready_now := false
var goal := false:  # the next one to work toward
	set(value):
		goal = value
		_dress()
var _picked := false
var _inside := false
var _worn := false
var _early := false  # its quest is for a higher rank
var _state: Label


func _init(p: SimActor, e: Dictionary, wide: float, story: bool) -> void:
	entry = e
	var item: Item = e.item
	ready_now = p.cannot_use(item) == ""
	_worn = e.now == "You wear" or (e.now == "" and Armory.worn(p, item))
	custom_minimum_size.x = wide
	mouse_filter = Control.MOUSE_FILTER_PASS
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(func() -> void: _hover(true))
	mouse_exited.connect(func() -> void: _hover(false))
	var room := wide - 6.0
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	add_child(v)
	_state = _text(v, "", 11, Ui.DIM, room)
	var slot := ItemSlot.new("", 40)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	slot.show_item(item, true, false)
	v.add_child(slot)
	_text(v, item.title() if story else Armory.caption(item), 13, Color(str(item.tier_data().color)).lightened(0.35), room)
	var gains := Armory.gains(item)
	if story and gains.is_empty() and item.def().has("text"):
		_text(v, item.def().text, 11, Color("d6dee5"), room)
	elif story:
		_text(v, ", ".join(gains) if gains else "Random bonuses", 12, Color.WHITE, room)
	else:
		for i in gains.size():
			_text(v, gains[i], 13 if i == 0 else 11, Color.WHITE if i == 0 else Color("a9d8ea"), room)
	var push := Control.new()  # lines the requirements up along the bottom of the shelf
	push.size_flags_vertical = Control.SIZE_EXPAND_FILL
	push.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(push)
	v.add_child(HSeparator.new())
	(v.get_child(-1) as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var needs := Compare.requirements(p, item)
	if needs.is_empty():
		_text(v, "Needs nothing", 11, Ui.GOOD, room)
	for r in needs:
		var color := Ui.GOOD if r.get("met", true) else Ui.BAD
		if r.has("only"):
			_text(v, r.only, 11, Ui.GOLD, room)
		elif r.stat == "":
			_text(v, r.need_text, 11, color, room)
		else:
			var line := Ui.row(v, 2)
			line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var name_ := Ui.label(line, r.name, 11, color)
			name_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			name_.clip_text = true
			Ui.label(line, "%s/%d" % [str(r.have) if r.have >= 0 else "-", r.need], 11, color)
	if e.now:
		_state.text = e.now
	elif e.quest:
		var rank := int(GameData.quests[e.quest].rank)
		_state.text = "Quest done" if p.quests_done.has(e.quest) else "Quest: " + GameData.rank_names[rank]
		_early = p.rank() < rank
	elif item.is_chip() or (item.family == "rigged_belt" and item.wants.is_empty()):
		_state.text = "Set into gear" if item.is_chip() else "Each one differs"
	elif _worn:
		_state.text = "You wear this"
	elif ready_now:
		_state.text = "Better" if Compare.is_better(p, item) else "Can wear"
	else:
		_state.text = "Not yet" if Armory.in_reach(p, item) else "Out of reach"
	_dress()


func _text(parent: Node, text: String, size_: int, color: Color, room: float) -> Label:
	var l := Ui.label(parent, text, size_, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = room
	return l


func mark(on: bool) -> void:
	_picked = on
	_dress()


func _hover(on: bool) -> void:
	_inside = on
	_dress()


func _dress() -> void:
	var hue := Ui.LIGHT if _worn else Ui.GOOD if ready_now else Ui.GOLD if goal else Color("7f8b96")
	_state.add_theme_color_override("font_color", Ui.BAD if _early else hue)
	var edge := Color.WHITE if _picked else Color(hue, 0.9 if _inside else 0.55 if goal or ready_now or _worn else 0.2)
	add_theme_stylebox_override("panel", NeonFrame.make(Color("1f3242") if _picked or _inside else Color("16212c"), Color("0d141b"), edge, 6.0, 3.0))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		chosen.emit()
		accept_event()
