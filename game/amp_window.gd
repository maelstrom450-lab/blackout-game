class_name AmpWindow
extends ServiceWindow
## The vault in the Dim Blocks: things that fit you, for Amps.

const SHELVES := {"weapon": "Weapons", "armor": "Armor", "chip": "Echo Chips", "implant": "Implants", "supply": "Supplies"}

var _info: Label
var _key := ""


func build() -> void:
	_key = _state()
	var p := main.player()
	var open: bool = p.opened.has(AmpShop.OPEN)
	Ui.label(body, "You have %s Amps." % LogFormat.xp(p.amps * 10), 15, Color("ffd27a"))
	var how := Ui.label(body, "You earn Amps from the guards here and from every surge. Gear on offer is always the best you can use now." if open else "Still locked. Be there for one surge and it opens for you, for good. Until then you can only look.", 13, Ui.DIM)
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var offers := AmpShop.offers(p)
	for kind: String in SHELVES:
		var here := offers.filter(func(o: Dictionary) -> bool: return o.kind == kind)
		if here.is_empty():
			continue
		var costs: Array = here.map(func(o: Dictionary) -> int: return o.price)
		StatsPanel.heading(body, "%s: %s Amps%s" % [SHELVES[kind], LogFormat.xp(costs.min() * 10) + ("" if costs.min() == costs.max() else " to " + LogFormat.xp(costs.max() * 10)), " each" if here.size() > 1 else ""])
		var grid := GridContainer.new()
		grid.columns = 15
		grid.add_theme_constant_override("h_separation", 2)
		grid.add_theme_constant_override("v_separation", 2)
		body.add_child(grid)
		for o: Dictionary in here:
			_offer(grid, o, open)
	for o in offers:
		if o.kind == "credits":
			Ui.button(body, "%s for %d Amps" % [o.text, o.price], func() -> void: main.command(SimCommand.Type.BUY_AMPS, o.key)).disabled = not open or p.amps < o.price
	_info = Ui.label(body, "Hover over something to see what it does.", 13)
	_info.custom_minimum_size = Vector2(560, 120)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _offer(grid: GridContainer, o: Dictionary, open: bool) -> void:
	var s := ItemSlot.new()
	grid.add_child(s)
	s.show_item(o.item, open and main.player().amps >= int(o.price), false)
	s.used.connect(func(_s: ItemSlot) -> void: main.command(SimCommand.Type.BUY_AMPS, o.key))
	s.hovered.connect(func(_s: ItemSlot, inside: bool) -> void:
		if inside:
			_info.text = _describe(o))


func _describe(o: Dictionary) -> String:
	return "%s\n%s%s Amps. Click to buy." % [ShopWindow.facts(o.item), o.text + ". " if o.text else "", LogFormat.xp(int(o.price) * 10)]

func refresh() -> void:
	if _state() == _key:
		return
	for c in body.get_children():
		body.remove_child(c)
		c.queue_free()
	build()


func _state() -> String:
	var p := main.player()
	return "%d/%d/%d/%s" % [p.amps, p.rank(), p.skills.size(), p.opened.has(AmpShop.OPEN)]
