class_name GearPanel
extends Node
## The pack, and what you wear laid out like a body.

const COLUMNS := 10
const BODY := ["", "neck", "head", "implant", "", "main", "arms", "body", "back", "off", "", "ring_right", "belt", "ring_left", "", "", "", "feet", "", ""]

var main: GameMain
var pack_slots: Array[ItemSlot] = []
var worn_slots: Dictionary = {}
var info: RichTextLabel
var scroll := ScrollContainer.new()

var _money: Label
var _hover: ItemSlot


## Fills the pack window, and the place for worn gear under the skills.
func build(pack: VBoxContainer, worn: VBoxContainer) -> void:
	info = Ui.popup(main.hud, 330)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pack.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 2)
	grid.add_theme_constant_override("v_separation", 2)
	scroll.add_child(grid)
	scroll.minimum_size_changed.connect(func() -> void: grid.columns = maxi(1, floori((scroll.custom_minimum_size.x - 8) / 36.0)))
	for i in int(GameData.gear.pack_size):
		pack_slots.append(_slot(grid, ""))
	var foot := Ui.row(pack)
	_money = Ui.label(foot, "", 13)
	_money.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_money.clip_text = true
	Ui.button(foot, "Sort", func() -> void: main.command(SimCommand.Type.SORT))
	Ui.button(foot, "Repair all", func() -> void: main.command(SimCommand.Type.REPAIR))

	var body := GridContainer.new()
	body.columns = 5
	body.add_theme_constant_override("h_separation", 2)
	body.add_theme_constant_override("v_separation", 2)
	var beside := Ui.row(worn, 8)
	beside.add_child(body)
	for name_: String in BODY:
		if name_ == "":
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(34, 34)
			body.add_child(gap)
		else:
			worn_slots[name_] = _slot(body, name_)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.alignment = BoxContainer.ALIGNMENT_END
	beside.add_child(side)
	var swap := Ui.button(side, "Swap set", func() -> void: main.command(SimCommand.Type.SWAP_SET))
	swap.tooltip_text = "Changes to your second weapon set (X)"


func _slot(parent: Control, slot: String) -> ItemSlot:
	var s := ItemSlot.new(slot)
	parent.add_child(s)
	s.used.connect(_use)
	s.alternate.connect(_alternate)
	_explains(s)
	return s


## What someone else wears, as pictures you can hover over. Yours to look at, not to take.
func show_worn(box: Container, a: SimActor, window: HudWindow) -> void:
	var items: Array[Item] = []
	for slot: String in BODY:
		if slot != "" and a != null and a.worn.has(slot):
			items.append(a.worn[slot])
	box.visible = not items.is_empty()
	while box.get_child_count() < items.size():
		var s := ItemSlot.new("", 32)
		s.set_meta("beside", window)
		box.add_child(s)
		_explains(s)
	for i in box.get_child_count():
		var s := box.get_child(i) as ItemSlot
		s.visible = i < items.size()
		s.show_item(items[i] if s.visible else null, true, false)


func _explains(s: ItemSlot) -> void:
	s.hovered.connect(func(which: ItemSlot, inside: bool) -> void:
		if inside:
			_hover = which
		elif _hover == which:
			_hover = null
		_show_info())


func _use(s: ItemSlot) -> void:
	if s.item == null:
		return
	if s.slot == "" and main.hud.service_hint(s.item) != "":
		main.hud.service.pack_clicked(s.item)
	elif s.slot != "":
		main.command(SimCommand.Type.UNEQUIP, s.slot)
	elif s.item.is_supply() or s.item.def().has("part") or s.item.family == "cooler":
		main.command(SimCommand.Type.USE_ITEM, "", 0, s.item.id)
	elif not s.item.def().has("stacks"):
		main.command(SimCommand.Type.EQUIP, "", 0, s.item.id)


func _alternate(s: ItemSlot) -> void:
	if s.item == null:
		return
	if s.slot != "" and s.item.def().has("sizes"):
		main.command(SimCommand.Type.FLIP_RING, "", 0, s.item.id)
	elif s.slot != "" or Input.is_key_pressed(KEY_SHIFT):
		main.command(SimCommand.Type.REPAIR, "", 0, s.item.id)
	else:
		main.command(SimCommand.Type.DROP, "", 0, s.item.id)


func _show_info() -> void:
	var box := info.get_parent() as Control
	box.visible = _hover != null and _hover.is_visible_in_tree() and (_hover.item != null or _hover.slot != "")
	if not box.visible:
		return
	info.text = Compare.item_text(main, _hover.item, _hover.slot) if _hover.item else str(GameData.gear.slot_names[_hover.slot]) + ": empty"
	box.reset_size()
	var window: HudWindow = _hover.get_meta("beside") if _hover.has_meta("beside") else main.hud.windows.pack if _hover.slot == "" else main.hud.windows.worn
	Ui.beside(box, Rect2(_hover.global_position.x, window.position.y, _hover.size.x, window.full().y), true)


func refresh() -> void:
	var p := main.player()
	for i in pack_slots.size():
		var item: Item = p.pack[i] if i < p.pack.size() else null
		pack_slots[i].show_item(item, item != null and p.cannot_use(item) == "", item != null and Compare.is_better(p, item))
	for slot: String in worn_slots:
		(worn_slots[slot] as ItemSlot).show_item(p.worn.get(slot), true, false)
	_money.text = "%s credits%s    %d / %d" % [LogFormat.xp(p.credits * 10), "    %s Amps" % LogFormat.xp(p.amps * 10) if p.amps else "", p.pack.size(), pack_slots.size()]
	if _hover:
		_show_info()
