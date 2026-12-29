class_name SmithWindow
extends ServiceWindow
## Hones gear, and sets, merges and tunes echo chips.

var chosen: Item
var _about: Label
var _slot: ItemSlot
var _buttons: Dictionary = {}
var _chips: Array[ItemSlot] = []
var _chip_hint: Label
var _tune: OptionButton
var _tune_button: Button


func build() -> void:
	Ui.label(body, "Click a pack item, or wear it and pick it here:", 13, Ui.DIM)
	var worn := Ui.row(body, 3)
	for slot: String in GameData.gear.slots:
		var s := ItemSlot.new(slot)
		worn.add_child(s)
		s.show_item(main.player().worn.get(slot), true, false)
		s.used.connect(func(which: ItemSlot) -> void: chosen = main.player().worn.get(which.slot))
	var row := Ui.row(body, 10)
	_slot = ItemSlot.new("", 56)
	row.add_child(_slot)
	_about = Ui.label(row, "", 14)
	var grid := GridContainer.new()
	grid.columns = 2
	body.add_child(grid)
	for choice: String in GameData.gear.hone.choices:
		var b := Ui.button(grid, GameData.gear.hone.choices[choice].name, func() -> void:
			if chosen:
				main.command(SimCommand.Type.HONE, choice, 0, chosen.id))
		b.custom_minimum_size.y = 30
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_buttons[choice] = b
	var top := Ui.row(body)
	Ui.label(top, "Echo chips in your pack", 14, Color("ffd27a")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Ui.button(top, "Merge all pairs", func() -> void: main.command(SimCommand.Type.CHIP_MERGE_ALL)).tooltip_text = "Merges every two chips with the same level and skill"
	var line := Ui.row(body, 3)
	for i in 15:
		var s := ItemSlot.new()
		line.add_child(s)
		_chips.append(s)
		s.used.connect(_chip_clicked)
		s.hovered.connect(func(which: ItemSlot, _in: bool) -> void: which.tooltip_text = which.item.title() if which.item else "")
	_chip_hint = Ui.label(body, "", 13, Ui.DIM)
	var tuning := Ui.row(body)
	_tune = Ui.options(tuning, GameData.gear.chips.skills.map(func(s: String) -> String: return GameData.bonus_name(s)))
	_tune_button = Ui.button(tuning, "Tune", func() -> void:
		if chosen:
			main.command(SimCommand.Type.CHIP_TUNE, GameData.gear.chips.skills[_tune.selected], 0, chosen.id))
	refresh()


func refresh() -> void:
	var p := main.player()
	if chosen and not (chosen in p.pack or chosen in p.worn.values()):
		chosen = null
	_slot.show_item(chosen, true, false)
	var able := chosen != null and Trade.can_hone(chosen)
	if chosen == null:
		_about.text = "Nothing chosen"
	elif able:
		_about.text = "%s\n%d credits (you have %d)" % [chosen.title(), Trade.hone_price(chosen), p.credits]
	else:
		_about.text = "%s\n%s" % [chosen.title(), "Already honed" if chosen.mods.has("honed") else ""]
	for choice: String in _buttons:
		_buttons[choice].disabled = not able or p.credits < Trade.hone_price(chosen)
	var is_chip := chosen != null and chosen.is_chip()
	var chips := p.pack.filter(func(i: Item) -> bool: return i.is_chip())
	for i in _chips.size():
		var item: Item = chips[i] if i < chips.size() else null
		var fits := item != null and (chosen == null or item == chosen or (item.chip_level() == chosen.chip_level() if is_chip else Trade.chip_blocked(item, chosen) == ""))
		_chips[i].show_item(item, fits, item != null and item == chosen)
	if chosen == null:
		_chip_hint.text = "Choose gear, then click a chip to set it. Or choose a chip to merge or tune it."
	elif is_chip:
		_about.text = "%s\nTuning costs %d credits (you have %d)" % [chosen.title(), Trade.tune_price(chosen), p.credits]
		_chip_hint.text = "Click another level %d chip to merge it into this one." % chosen.chip_level()
	elif chosen.mods.has("chip"):
		_chip_hint.text = "This already holds a chip. A chip can't be taken out."
	else:
		_chip_hint.text = "Click a chip to set it for good, up to level %d." % chosen.chip_limit()
	_tune_button.disabled = not is_chip or p.credits < Trade.tune_price(chosen)


func _chip_clicked(s: ItemSlot) -> void:
	if s.item == null:
		return
	if chosen == null or s.item == chosen or (chosen.is_chip() and chosen.chip_level() != s.item.chip_level()):
		chosen = s.item
	elif chosen.is_chip():
		main.command(SimCommand.Type.CHIP_MERGE, "", s.item.id, chosen.id)
	else:
		main.command(SimCommand.Type.CHIP_SET, "", chosen.id, s.item.id)


func pack_hint(item: Item) -> String:
	return "" if item.is_supply() else "Click to choose"


func pack_clicked(item: Item) -> void:
	chosen = item
