class_name CrumbWindow
extends ServiceWindow
## Professor Crumb turns glass into a gem of the kind you choose, and sets gems into bands.

static var kind := "muscle"  # what you chose last

var _kinds: Dictionary = {}
var _about: Label
var _gems: Array[Button] = []
var _rings: VBoxContainer
var _shown := ""


func build() -> void:
	Ui.label(body, "1. Choose what the gem should give", 15, Color("ffd27a"))
	var line := Ui.row(body, 4)
	for k: String in GameData.gear.exchange.gems:
		var b := Ui.button(line, "All five" if k == "union" else GameData.stat_name(k), func() -> void:
			kind = k
			refresh())
		b.add_theme_color_override("font_color", Color(str(GameData.gear.exchange.gems[k])))
		b.toggle_mode = true
		_kinds[k] = b
	Ui.label(body, "2. Turn glass into the gem", 15, Color("ffd27a"))
	_about = Ui.label(body, "", 13, Ui.DIM)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	body.add_child(grid)
	for n in GameData.gear.exchange.recipes.size():
		var b := Ui.button(grid, "", func() -> void: main.command(SimCommand.Type.MAKE_GEM, kind, 0, n))
		b.custom_minimum_size = Vector2(278, 30)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_gems.append(b)
	Ui.label(body, "3. Set a gem into a band. The guardian of each floor always drops one", 15, Color("ffd27a"))
	_rings = VBoxContainer.new()
	_rings.add_theme_constant_override("separation", 3)
	body.add_child(_rings)
	Ui.label(body, "Right-click a ring you wear to switch it on for its bigger bonus. It runs for 4 and a half minutes,\nthen takes a piece of any Ghostglass from your pack when you switch it on again.", 12, Ui.DIM)
	refresh()


func refresh() -> void:
	var p := main.player()
	for k: String in _kinds:
		(_kinds[k] as Button).set_pressed_no_signal(k == kind)
	var names: Array = GameData.gear.families.ghostglass.names
	_about.text = "You have " + ", ".join(range(names.size()).map(func(t: int) -> String: return "%d %s" % [Exchange.glass(p, t), names[t]]))
	for n in _gems.size():
		var r: Dictionary = GameData.gear.exchange.recipes[n]
		_gems[n].text = "%s:  %d %s" % [Item.gem_size(int(r.size)), int(r.count), names[int(r.glass)]]
		_gems[n].disabled = Exchange.glass(p, int(r.glass)) < int(r.count)
	var pairs: Array[Array] = []
	for band in p.pack:
		for gem in p.pack:
			if Exchange.set_blocked(band, gem) == "":
				pairs.append([band, gem])
	var now := str(pairs.map(func(x: Array) -> Array: return [x[0].id, x[1].id])) + str(p.rank())
	if now == _shown:
		return
	_shown = now
	for c in _rings.get_children():
		_rings.remove_child(c)
		c.queue_free()
	if pairs.is_empty():
		Ui.label(_rings, "Bring a band and a gem that fit together", 13, Ui.DIM)
	for x in pairs:
		var made := Exchange.ring(x[0], x[1])
		var enough := p.rank() >= made.need_rank()
		var b := Ui.button(_rings, "%s   %s   needs %s" % [made.title(), made.bonus_text()[0], GameData.rank_names[made.need_rank()]], func() -> void:
			main.command(SimCommand.Type.SET_GEM, "", x[1].id, x[0].id))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if not enough:
			b.add_theme_color_override("font_color", Ui.BAD)
	reset_size()