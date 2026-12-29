class_name SmithWindow
extends ServiceWindow
## Builds and improves your implant, and sets, merges and tunes echo chips.

static var _tab := "implant"  # the one you last looked at

var chosen: Item
var _pages: Dictionary = {}
var _tabs: Dictionary = {}
var _about: Label
var _slot: ItemSlot
var _stat := ""  # what the implant is for
var _stats: Dictionary = {}
var _has: Label
var _cost: Label
var _build: Button
var _chips: Array[ItemSlot] = []
var _chip_hint: Label
var _tune: OptionButton
var _tune_button: Button


func build() -> void:
	var tabs := Ui.row(body, 4)
	for key: String in ["implant", "chips"]:
		var b := Ui.button(tabs, {"implant": "Implant", "chips": "Echo chips"}[key], func() -> void: open_tab(key))
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(120, 28)
		_tabs[key] = b
		var page := VBoxContainer.new()
		page.add_theme_constant_override("separation", 4)
		body.add_child(page)
		_pages[key] = page
	_build_implant(_pages.implant)
	_build_chips(_pages.chips)
	open_tab(_tab)


func open_tab(key: String) -> void:
	_tab = key
	for k: String in _pages:
		_pages[k].visible = k == key
		_tabs[k].set_pressed_no_signal(k == key)
	refresh()
	size.y = 0.0  # the pages differ in height


func _build_implant(page: Container) -> void:
	_has = Ui.label(page, "", 13)
	var kinds := Ui.row(page, 4)
	for stat: String in GameData.attributes:
		var b := Ui.button(kinds, GameData.stat_name(stat), func() -> void:
			_stat = stat
			refresh())
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_stats[stat] = b
	_cost = Ui.label(page, "", 13, Ui.DIM)
	_build = Ui.button(page, "", func() -> void: main.command(SimCommand.Type.IMPLANT, _stat))
	_build.custom_minimum_size.y = 30


func _build_chips(page: Container) -> void:
	Ui.label(page, "Click a pack item, or wear it and pick it here:", 13, Ui.DIM)
	var worn := Ui.row(page, 3)
	for slot: String in GameData.gear.slots:
		var s := ItemSlot.new(slot)
		worn.add_child(s)
		s.show_item(main.player().worn.get(slot), true, false)
		s.used.connect(func(which: ItemSlot) -> void: chosen = main.player().worn.get(which.slot))
	var row := Ui.row(page, 10)
	_slot = ItemSlot.new("", 56)
	row.add_child(_slot)
	_about = Ui.label(row, "", 14)
	var top := Ui.row(page)
	Ui.label(top, "Echo chips in your pack", 14, Color("ffd27a")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Ui.button(top, "Merge all pairs", func() -> void: main.command(SimCommand.Type.CHIP_MERGE_ALL)).tooltip_text = "Merges every two chips with the same level and skill"
	var line := Ui.row(page, 3)
	for i in 15:
		var s := ItemSlot.new()
		line.add_child(s)
		_chips.append(s)
		s.used.connect(_chip_clicked)
		s.hovered.connect(func(which: ItemSlot, _in: bool) -> void: which.tooltip_text = which.item.title() if which.item else "")
	_chip_hint = Ui.label(page, "", 13, Ui.DIM)
	var tuning := Ui.row(page)
	_tune = Ui.options(tuning, GameData.gear.chips.skills.map(func(s: String) -> String: return GameData.bonus_name(s)))
	_tune_button = Ui.button(tuning, "Tune", func() -> void:
		if chosen:
			main.command(SimCommand.Type.CHIP_TUNE, GameData.gear.chips.skills[_tune.selected], 0, chosen.id))


func refresh() -> void:
	var p := main.player()
	if chosen and not (chosen in p.pack or chosen in p.worn.values()):
		chosen = null
	_slot.show_item(chosen, true, false)
	_show_implant(p)
	_about.text = chosen.title() if chosen else "Nothing chosen"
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


func _show_implant(p: SimActor) -> void:
	var item := Implant.of(p)
	if _stat == "":
		_stat = Implant.stat_of(item) if item else Armory.main_attribute(p)
	for stat: String in _stats:
		_stats[stat].set_pressed_no_signal(stat == _stat)
	var most := int(Implant.steps()[-1].gives)
	_has.text = "+%d %s now, up to +%d" % [int(item.mods[Implant.stat_of(item)]), GameData.stat_name(Implant.stat_of(item)), most] if item else "Brask builds one, for you alone. Pick what it is for:"
	var what := Implant.offer(p, _stat)
	var reason := Implant.blocked(p, what)
	_build.disabled = reason != ""
	if what.is_empty():
		_build.text = "Finished"
		_cost.text = reason
		return
	_build.text = "%s: +%d %s" % [{"build": "Build it", "raise": "Improve it", "change": "Rewire it"}[what.do], int(what.gives), GameData.stat_name(_stat)]
	_cost.text = "%s%d credits (you have %d)%s" % ["%d %s (you have %d), " % [int(what.count), Implant.glass_name(what), Exchange.glass(p, int(what.glass))] if int(what.count) else "",
		int(what.credits), p.credits, "\n" + reason if reason.begins_with("Needs") else ""]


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
	return "" if _tab != "chips" or item.is_supply() else "Click to choose"


func pack_clicked(item: Item) -> void:
	chosen = item
