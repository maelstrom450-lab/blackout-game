class_name ShopWindow
extends ServiceWindow
## Fresh stock on labelled shelves, and what others sold here. Click pack items to sell them.

## What stands where, by kind. Each kind has a row of its own, the weakest first.
const SHELVES := {
	"Weapons": {"greatblade": "Two-hand", "blade": "One-hand", "knife": "Knife", "staff": "Staff", "gun": "Jack"},
	"Armor": {"helmet": "Head", "vest": "Body", "bracers": "Arms", "cloak": "Back", "boots": "Feet", "shield": "Shield"},
	"Weave armor: less armor, but it helps Barrier and Plating": {"hood": "Head", "coat": "Body", "gloves": "Arms", "mantle": "Back", "shoes": "Feet"},
	"Ghosts: three uses each, on you or on the friend you have targeted": {"ghost_plating": "Plating", "ghost_sharpen": "Sharpen", "ghost_overclock": "Overclock", "ghost_barrier": "Barrier"},
	"Supplies": {"med_gel": "Med Gel", "charge_cell": "Cell", "vial": "Empty Vial"}}

var offers: Array[ItemSlot] = []  # everything for sale now, in the order you see it
var _shelves: VBoxContainer
var _info: RichTextLabel
var _key := ""


func build() -> void:
	_shelves = VBoxContainer.new()
	_shelves.add_theme_constant_override("separation", 2)
	body.add_child(_shelves)
	_info = RichTextLabel.new()
	_info.bbcode_enabled = true
	_info.add_theme_font_size_override("normal_font_size", 13)
	_info.custom_minimum_size = Vector2(560, 150)
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(_info)
	var foot := Ui.row(body)
	Ui.label(foot, "Click a pack item to sell it.", 13, Ui.DIM).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Ui.button(foot, "Sell worse gear", func() -> void: main.command(SimCommand.Type.SELL_WORSE)).tooltip_text = "Sells the ordinary gear in your pack that is no better than what you wear. Keeps anything with a bonus"
	refresh()


func refresh() -> void:
	var p := main.player()
	var fresh := "%d/%d" % [p.rank(), p.credits]
	for o in main.sim.resale:
		fresh += "/%d" % o.item.id
	if fresh == _key:
		return
	_key = fresh
	for c in _shelves.get_children():
		_shelves.remove_child(c)
		c.queue_free()
	offers.clear()
	_info.text = "Hover over something to see what it does. A green arrow means it is better than what you wear."
	var stock := Trade.stock(p, main.sim.arena)
	for shelf: String in SHELVES:
		var kinds: Array = SHELVES[shelf].keys().filter(func(f: String) -> bool: return stock.any(func(i: Item) -> bool: return i.family == f))
		if kinds.is_empty():
			continue
		StatsPanel.heading(_shelves, shelf)
		var two := GridContainer.new()
		two.columns = 2
		two.add_theme_constant_override("v_separation", 2)
		_shelves.add_child(two)
		for family: String in kinds:
			var line := Ui.row(two, 2)
			line.custom_minimum_size.x = 281
			var name_ := Ui.label(line, SHELVES[shelf][family], 13, Ui.DIM)
			name_.custom_minimum_size.x = 65
			name_.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			for item in stock.filter(func(i: Item) -> bool: return i.family == family):
				_offer(line, item, Trade.buy_price(item, p, main.sim.arena) * item.count, "%s %d" % [item.family, item.tier], 0)
	if main.sim.resale.is_empty():
		return
	StatsPanel.heading(_shelves, "Buy back: what you sold costs what you got for it, until you leave")
	var grid := GridContainer.new()
	grid.columns = 15
	grid.add_theme_constant_override("h_separation", 2)
	grid.add_theme_constant_override("v_separation", 2)
	_shelves.add_child(grid)
	for o in main.sim.resale.slice(0, 45):
		_offer(grid, o.item, o.price, "", o.item.id)


func _offer(parent: Node, item: Item, price: int, key: String, id: int) -> void:
	var p := main.player()
	var s := ItemSlot.new()
	parent.add_child(s)
	offers.append(s)
	s.show_item(item, p.cannot_use(item) == "" and price <= p.credits, Compare.is_better(p, item))
	s.used.connect(func(_s: ItemSlot) -> void: main.command(SimCommand.Type.BUY, key + (" %d" % Item.stack_size() if key and item.stacks() and Input.is_key_pressed(KEY_SHIFT) else ""), 0, id))
	s.hovered.connect(func(_s: ItemSlot, inside: bool) -> void:
		if inside:
			_info.text = describe(item, price))


## What it is, then its numbers, then what it is for. Every counter tells it this way.
static func facts(item: Item) -> String:
	var out: Array[String] = []
	if item.is_weapon():
		out.append("weapon value %d" % item.weapon_value())
	if item.armor_value():
		out.append("armor value %d" % item.armor_value())
	if item.blast_value():
		out.append("Spike +%d" % item.blast_value())
	if item.is_supply() and item.def().has("amount"):
		out.append(item.does())
	out.append_array(item.bonus_text())
	if item.stage:
		out.append(str(item.condition().name).to_lower())
	var text := item.label() + (": " + ", ".join(out) if out else "")
	return text + ("\n%s." % item.def().text if item.def().has("text") else "")

func describe(item: Item, price: int) -> String:
	var p := main.player()
	var lot := int(item.def().get("uses", 1))
	var text := "%s\n%d credits (you have %d). Click to buy%s." % [facts(item), price, p.credits, ", Shift+click for %d" % (Item.stack_size() / lot * lot) if item.stacks() and item.count == lot else ""]
	if item.slots().is_empty():
		return text
	var needs := Compare.requirement_lines(p, item)
	text += "\n" + needs[0] + (":" + "   ".join(needs.slice(1)) if needs.size() > 1 else "")
	if p.cannot_use(item) != "":
		return text
	var after := Compare.wearing(p, item)
	if after:
		var lines := Compare.fight(main, p, after)
		text += "\n" + lines[1] + " " + "    ".join(lines.slice(2))
	return text


func pack_hint(item: Item) -> String:
	var price := Trade.sell_price(item, main.player())
	return "Click to sell for %d credits%s" % [price, ", Shift+click to sell all for %d" % (price * item.count) if item.count > 1 else ""]


func pack_clicked(item: Item) -> void:
	main.command(SimCommand.Type.SELL, "all" if Input.is_key_pressed(KEY_SHIFT) else "", 0, item.id)
