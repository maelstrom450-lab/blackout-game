class_name StorageWindow
extends ServiceWindow
## Eight pages kept at the station. Click items on either side to move them.

var _slots: Array[ItemSlot] = []
var _tabs: Array[Button] = []
var _page := 0


func build() -> void:
	var tabs := Ui.row(body)
	for i in int(GameData.gear.storage.pages):
		_tabs.append(Ui.button(tabs, str(i + 1), func() -> void:
			_page = i
			refresh()))
		_tabs[i].custom_minimum_size.x = 40
	var grid := GridContainer.new()
	grid.columns = 10
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 3)
	body.add_child(grid)
	for i in int(GameData.gear.storage.page_size):
		var s := ItemSlot.new("", 40)
		grid.add_child(s)
		_slots.append(s)
		s.used.connect(func(which: ItemSlot) -> void:
			if which.item:
				main.command(SimCommand.Type.UNSTORE, "", 0, which.item.id))
		s.hovered.connect(func(which: ItemSlot, _inside: bool) -> void:
			which.tooltip_text = Ui.plain(Compare.item_text(main, which.item, "")) if which.item else "")
	var foot := Ui.row(body, 8)
	Ui.label(foot, "Click a pack item to store it, or an item here to take it.", 13, Ui.DIM).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var all := Ui.button(foot, "Bank everything", func() -> void: main.command(SimCommand.Type.STORE, "all"))
	all.tooltip_text = "Puts away all you wear, in both sets, and all you carry.\nOnly credits get past the Threshold portal"
	refresh()


func refresh() -> void:
	var p := main.player()
	for i in _slots.size():
		var n := _page * _slots.size() + i
		var item: Item = p.storage[n] if n < p.storage.size() else null
		_slots[i].show_item(item, item != null and p.cannot_use(item) == "", item != null and Compare.is_better(p, item))
	for i in _tabs.size():
		_tabs[i].disabled = i == _page


func pack_hint(_item: Item) -> String:
	return "Click to store"


func pack_clicked(item: Item) -> void:
	main.command(SimCommand.Type.STORE, "", 0, item.id)
