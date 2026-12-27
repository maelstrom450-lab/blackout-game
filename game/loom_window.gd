class_name LoomWindow
extends ServiceWindow
## Imprints an attribute on an item, or overloads it. The odds are on the window.

var chosen: Item
var _slot: ItemSlot
var _about: Label
var _imprint_note: Label
var _overload_note: Label
var _imprints: Array[Button] = []
var _overload: Button


func build() -> void:
	if Loom.is_off():
		Ui.label(body, "Out of order. The threads hang still, and someone has taped a note to the frame: back when it stops giving things away.", 14).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		Ui.label(body, "What it did to your things stays on them.", 13, Ui.DIM)
		return
	Ui.label(body, "Click a pack item, or something you wear:", 13, Ui.DIM)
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
	Ui.label(body, "Imprint: +%d to one attribute" % int(GameData.gear.loom.imprint.amount), 15, Color("ffd27a"))
	var line := Ui.row(body, 4)
	for attribute: String in GameData.attributes:
		_imprints.append(Ui.button(line, GameData.stat_name(attribute), func() -> void: _send(attribute)))
	_imprint_note = Ui.label(body, "", 13, Ui.DIM)
	Ui.label(body, "Overload: a gamble. The item is never destroyed", 15, Color("ffd27a"))
	for o: Dictionary in GameData.gear.loom.overload.outcomes:
		Ui.label(body, "%d%%  %s" % [roundi(float(o.chance) * 100), o.text], 13, Ui.BAD if o.has("wear") else (Ui.GOOD if o.has("bonuses") else Ui.DIM))
	_overload = Ui.button(body, "Overload", func() -> void: _send("overload"))
	_overload_note = Ui.label(body, "", 13, Ui.DIM)
	refresh()


func _send(choice: String) -> void:
	if chosen:
		main.command(SimCommand.Type.LOOM, choice, 0, chosen.id)


func refresh() -> void:
	if Loom.is_off():
		return
	var p := main.player()
	if chosen and not (chosen in p.pack or chosen in p.worn.values()):
		chosen = null
	_slot.show_item(chosen, true, false)
	_about.text = "%s\n%s" % [chosen.title(), ", ".join(chosen.bonus_text())] if chosen else "Nothing chosen"
	var stopped := Loom.blocked(p, chosen, "imprint")
	for b in _imprints:
		b.disabled = stopped != ""
	_imprint_note.text = _note(stopped, "imprint")
	stopped = Loom.blocked(p, chosen, "overload")
	_overload.disabled = stopped != ""
	_overload_note.text = _note(stopped, "overload")


func _note(stopped: String, kind: String) -> String:
	if chosen == null or chosen.slots().is_empty():
		return stopped
	var cost := "%d credits (you have %d)" % [Loom.price(chosen, kind), main.player().credits]
	return cost if stopped == "" else stopped + ". " + cost


func pack_hint(item: Item) -> String:
	return "" if item.slots().is_empty() or Loom.is_off() else "Click to choose"


func pack_clicked(item: Item) -> void:
	chosen = item
