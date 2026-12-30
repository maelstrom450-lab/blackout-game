class_name IdentifyWindow
extends HudWindow
## What Identify shows: who someone is, down to every skill, with your own numbers next to theirs.

const MINE := Color("8fc4e8")

var _main: GameMain
var _name: Label
var _body: VBoxContainer


func _init() -> void:
	setup_popup("identify", Vector2(812, 296))
	custom_minimum_size = Vector2(560, 0)
	visible = false


func _ready() -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	add_child(v)
	var top := Ui.row(v)
	grab_by(top)
	_name = Ui.label(top, "", 19, Ui.GOLD)
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Ui.button(top, "Close", hide)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 5)
	v.add_child(_body)


## A townsperson or a thing, as they are.
func show_person(main: GameMain, npc: Dictionary) -> void:
	_main = main
	var about := People.about(npc)
	_begin(npc.name)
	var a := People.sheet(npc)
	if a:
		_who(a)
	_text(str(about.get("look", "Nothing special.")), Color("cbd6df"))
	_text(str(about.get("secret", "")), Color("c58bff"))
	if a:
		_sheet(a)


func show_actor(main: GameMain, a: SimActor) -> void:
	_main = main
	_begin(a.display_name)
	if a.owner_id == 0:
		_who(a)
	_sheet(a)


func _begin(title: String) -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	_name.text = title
	show()
	to_front()


func _who(a: SimActor) -> void:
	var line := Ui.row(_body, 8)
	Ui.rank(line, a.rank(), -1, Color("ffd27a"), 24)
	var kind: String = a.class_title() if a.origin else str(GameData.enemies.tiers[a.tier].name) if GameData.enemies.tiers.has(a.tier) else ""
	Ui.label(line, GameData.rank_names[a.rank()] + (", " + kind if kind else ""), 15)


func _text(words: String, color: Color) -> void:
	if words == "":
		return
	var l := Ui.label(_body, words, 13, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 546


func _sheet(a: SimActor) -> void:
	var effects: Array[String] = []
	for b in a.buffs:
		effects.append("%s %d" % [GameData.stat_name(b.routine), b.power])
	if a.barrier > 0.0:
		effects.append("Barrier +%d" % a.barrier_armor())
	_text("Effects: " + (", ".join(effects) if effects else "none"), Ui.DIM)
	var worn := HFlowContainer.new()
	worn.add_theme_constant_override("h_separation", 2)
	_body.add_child(worn)
	_main.hud.gear.show_worn(worn, a, self)
	_fight(a)
	_body.add_child(HSeparator.new())
	_grid(a, GameData.attributes + ["health", "charge"])
	_body.add_child(HSeparator.new())
	_grid(a, GameData.skills.keys().filter(func(s: String) -> bool: return a.knows(s)))


## The four numbers that decide a fight, theirs and yours.
func _fight(a: SimActor) -> void:
	var p := _main.player()
	var grid := _table(5)
	for words: String in ["", "To hit", "Parry", "Damage", "Armor value"]:
		_cell(grid, words, Ui.DIM, 100)
	for who: SimActor in ([a] if a == p else [a, p]):
		_cell(grid, "You" if who == p else "They", MINE if who == p else Color.WHITE, 100, false)
		for words: String in [str(who.attack_total()), str(who.parry_total()), "%d-%d" % [who.weapon_value(), who.swing_most()], str(who.armor_value())]:
			_cell(grid, words, MINE if who == p else Color.WHITE, 100)


## Two columns of name, base, total, and your own total. Yours is green where you are ahead and red where you are behind.
func _grid(a: SimActor, stats: Array) -> void:
	var p := _main.player()
	var grid := _table(8)
	for n in mini(2, stats.size()):
		for i in 4:
			_cell(grid, ["", "own", "total", "you" if a != p else ""][i], Ui.DIM, [126, 38, 40, 40][i], i > 0)
	if stats.size() == 1:
		grid.columns = 4
	for n in stats.size():
		var s: String = stats[n]
		var theirs := a.stat_total(s)
		# Enemies have one skill for every weapon. It goes by the name of what they hold.
		var called := "two_hand" if s == "blades" and a.origin == "" and a.worn.has("main") and a.main_item().def().has("two_handed") else s
		var known := not GameData.skills.has(called) or p.knows(called)
		var yours := p.stat_total(called) if known else 0
		_cell(grid, ("    " if n % 2 else "") + GameData.stat_name(called), Color.WHITE, 126, false)
		_cell(grid, str(a.stat_base(s)), Ui.DIM, 38)
		_cell(grid, str(theirs), Color.WHITE, 40)
		_cell(grid, "" if a == p else str(yours) if known else "-", Ui.GOOD if yours > theirs else Ui.BAD if yours < theirs else MINE, 40)


func _table(columns: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 0)
	_body.add_child(grid)
	return grid


func _cell(grid: GridContainer, words: String, color: Color, wide: int, right := true) -> void:
	var l := Ui.label(grid, words, 13, color)
	l.custom_minimum_size.x = wide
	if right:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
