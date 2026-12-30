class_name GearPanel
extends Node
## The pack, and what you wear laid out like a body, with everything that works on you next to it.

const COLUMNS := 10
# Left and right of the boots there is room for two numbers.
const VALUES := {15: ["weapon_value", "Weapon", "Weapon value: every hit of yours does at least this much, before their armor"],
	18: ["armor_value", "Armor", "Armor value: comes straight off every hit you take"]}
const BODY := ["", "neck", "head", "implant", "", "main", "arms", "body", "back", "off", "", "ring_right", "belt", "ring_left", "", "", "", "feet", "", ""]

var main: GameMain
var pack_slots: Array[ItemSlot] = []
var worn_slots: Dictionary = {}
var values: Dictionary = {}  # weapon_value and armor_value to their number and what effects add
var effects := EffectBoard.new()
var info: RichTextLabel
var scroll := ScrollContainer.new()

var _money: Label
var _hover: ItemSlot
var _swap: Button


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
	for i in BODY.size():
		var name_: String = BODY[i]
		if name_ == "":
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(34, 34)
			gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			body.add_child(gap)
			if VALUES.has(i):
				_value(gap, VALUES[i])
		else:
			worn_slots[name_] = _slot(body, name_)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	beside.add_child(side)
	effects.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(effects)
	var both := Ui.row(side, 2)  # one row, or the effects above run out of room
	_swap = Ui.button(both, "Swap set", func() -> void: main.command(SimCommand.Type.SWAP_SET))
	_swap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var again := Ui.button(both, "Rebuff", func() -> void: main.command(SimCommand.Type.REFRESH_BUFFS))
	again.tooltip_text = "Cast all your buffs again, one after another"
	for b: Button in [_swap, again]:
		b.add_theme_font_size_override("font_size", 11)
	_swap.clip_text = true  # a 2 is wider than a 1, and the window would grow with it


## A number as wide as two slots, and next to it the part that comes from effects.
func _value(at: Control, entry: Array) -> void:
	var v := VBoxContainer.new()
	v.size = Vector2(70, 34)
	v.add_theme_constant_override("separation", -3)
	v.tooltip_text = entry[2] + ".\nGreen or red is the part that comes from effects"
	at.add_child(v)
	Ui.label(v, entry[1], 11, Ui.DIM)
	var row := Ui.row(v, 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	values[entry[0]] = [Ui.label(row, "", 14), Ui.label(row, "", 12)]


func show_effects(p: SimActor, list: Array) -> void:
	effects.show_effects(list, EffectTile.weakened(p))
	for which: String in values:
		var added := p.buff_sum(which) + (p.barrier_armor() if which == "armor_value" else 0)
		values[which][0].text = str(p.weapon_value() if which == "weapon_value" else p.armor_value())
		values[which][1].text = "%+d" % added if added else ""
		values[which][1].modulate = Ui.GOOD if added > 0 else Color("ff9a80")


func _slot(parent: Control, slot: String) -> ItemSlot:
	var s := ItemSlot.new(slot)
	parent.add_child(s)
	s.used.connect(_use)
	s.alternate.connect(_alternate)
	_explains(s)
	return s


## The pieces the other set wears instead of what you have on.
func _other_set(p: SimActor) -> String:
	if p.spare.is_empty():
		return "It is empty. The two sets share nothing: swap, then put on what it should wear.\nOnly your implant stays in for both."
	var lines: Array[String] = ["It wears:"]
	for slot: String in BODY:
		if slot != "" and p.spare.has(slot):
			lines.append("%s: %s" % [GameData.gear.slot_names[slot], (p.spare[slot] as Item).title()])
	lines.append("Only your implant stays in for both.")
	return "\n".join(lines)


## What someone else wears, as pictures you can hover over. Yours to look at, not to take.
func show_worn(box: Container, a: SimActor, window: HudWindow) -> void:
	var items: Array[Item] = []
	for slot: String in BODY:
		if slot != "" and a != null and a.worn.has(slot):
			items.append(a.worn[slot])
	box.visible = not items.is_empty()
	while box.get_child_count() < items.size():
		var s := ItemSlot.new("", 28)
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
	elif s.item.is_supply() or s.item.def().has("part") or Heist.BOXES.has(s.item.family):
		main.command(SimCommand.Type.USE_ITEM, "", main._friend() if s.item.is_ghost() else 0, s.item.id)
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
	_swap.text = "Set %d" % [2 if p.second else 1]
	_swap.tooltip_text = "Changes all your gear to set %d (X).\n%s" % [1 if p.second else 2, _other_set(p)]
	_money.text = "%s credits%s    %d / %d" % [LogFormat.xp(p.credits * 10), "    %s Amps" % LogFormat.xp(p.amps * 10) if p.amps else "", p.pack.size(), pack_slots.size()]
	if _hover:
		_show_info()
