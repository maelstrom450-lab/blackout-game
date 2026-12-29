class_name StatsPanel
extends VBoxContainer
## Attributes, pools and a list of skills to scroll through. What you wear, and what it all makes of you in a fight, has a window of its own. + and - plan points and show the result. Nothing is spent until Update.

const POOLS := ["health", "charge"]
## The skills list, by what they are for. Every skill is in here once.
const GROUPS := {
	"Weapons": ["blades", "two_hand", "shielding", "dual_wield", "tactics", "finesse", "precision"],
	"Attacks and shouts": ["sweep", "rend", "sunder", "breach", "aftershock", "toxin", "warcry", "flash", "taunt", "rally"],
	"Defense": ["mastery", "bracing", "barrier", "resistance", "immunity"],
	"Spells": ["blast", "overclock", "plating", "sharpen", "quicken", "mend", "purge", "slow", "curse", "arc_field", "drone", "patchwork", "lamp"],
	"Recovery": ["recovery", "rest", "focus"],
	"Utility": ["perception", "repair", "recall", "sneak", "lockwork", "haggle"]}

var main: GameMain
var queued: Dictionary = {}  # stat to number of raises
var hover_stat := ""
var rows: Dictionary = {}
var update_button: Button
var preview: RichTextLabel
var scroll := ScrollContainer.new()
var worn := VBoxContainer.new()  # filled by the GearPanel
var equipment := VBoxContainer.new()  # that, and the numbers of a fight

var _top: VBoxContainer
var _skills: VBoxContainer
var _xp: Label
var _left: Label
var _fight: Dictionary = {}  # what to its number
var _rank: TextureRect
var _who: Label
var _reset: Button
var _key := ""
var _planned: SimActor
var _cost := 0


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var who := Ui.row(self, 10)
	_rank = Ui.rank(who, 0, -1, Color("ffd27a"), 30)
	_who = Ui.label(who, "", 14)
	_who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top = VBoxContainer.new()
	_top.add_theme_constant_override("separation", 0)
	add_child(_top)
	add_child(HSeparator.new())
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_skills = VBoxContainer.new()
	_skills.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skills.add_theme_constant_override("separation", 0)
	var room := MarginContainer.new()  # keeps the numbers clear of the scroll bar
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room.add_theme_constant_override("margin_right", 4)
	scroll.add_child(room)
	room.add_child(_skills)
	var foot := Ui.row(self)
	foot.alignment = BoxContainer.ALIGNMENT_END
	var purse := VBoxContainer.new()
	purse.add_theme_constant_override("separation", -4)
	purse.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(purse)
	_xp = Ui.label(purse, "", 24, Ui.GOLD)
	_left = Ui.label(purse, "XP to spend", 12, Ui.DIM)
	_reset = Ui.button(foot, "Clear", func() -> void: queued.clear())
	update_button = Ui.button(foot, "Update", _buy)
	_reset.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	update_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	equipment.add_theme_constant_override("separation", 6)
	equipment.add_child(worn)
	equipment.add_child(HSeparator.new())
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 1)
	equipment.add_child(grid)
	for entry: Array in [["Damage", "What one hit takes off, before their armor"], ["Armor", "Comes straight off every hit you take"], ["To hit", "The skill of the weapon in your hand, against their parry. Next to nothing with bare hands"], ["Parry", "The skill of the weapon in your hand, against their attack. Next to nothing with bare hands"],
			["Swings", "How often you swing in a second"], ["Critical", "Chance for a much heavier hit"], ["Luck", "Better loot, small extras in a fight, and sometimes your life"], ["Spike", "Its power, with what your jack adds"]]:
		var what := Ui.label(grid, entry[0], 13, Ui.DIM)
		what.custom_minimum_size.x = 52
		what.mouse_filter = Control.MOUSE_FILTER_STOP
		what.tooltip_text = entry[1]
		var number := Ui.label(grid, "", 13)
		number.custom_minimum_size.x = 72
		_fight[entry[0]] = [what, number]
	preview = Ui.popup(main.hud, 300)


func _buy() -> void:
	for stat: String in queued:
		for left in range(int(queued[stat]), 0, -100):  # one command raises at most 100
			main.command(SimCommand.Type.RAISE, stat, 0, mini(left, 100))
	queued.clear()


## How many points one click is worth: 1, with Shift 10, with Ctrl or Alt 90.
static func step() -> int:
	if Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_ALT):
		return 90
	return 10 if Input.is_key_pressed(KEY_SHIFT) else 1


## Plans more points, as many as you can pay for, or takes planned ones back.
func queue(stat: String, amount: int) -> void:
	if amount < 0:
		queued[stat] = maxi(0, int(queued.get(stat, 0)) + amount)
		if queued[stat] == 0:
			queued.erase(stat)
	else:
		_plan()
		for i in amount:
			if not _affordable(stat):
				break
			_cost += _planned.raise_cost(stat)
			_planned.add_base(stat, 1)
			queued[stat] = int(queued.get(stat, 0)) + 1
	_plan()


func _affordable(stat: String) -> bool:
	return _planned.stat_base(stat) < _planned.stat_cap(stat) and (_cost + _planned.raise_cost(stat)) * 10 <= main.player().xp_free


## What you would be after buying everything queued.
func _plan() -> void:
	_planned = main.player().copy()
	_cost = 0
	for stat: String in queued:
		for i in int(queued[stat]):
			_cost += _planned.raise_cost(stat)
			_planned.add_base(stat, 1)


func refresh() -> void:
	var p := main.player()
	_rank.texture = RankMark.icon(p.rank(), -1, 30)
	_who.text = "%s\n%s" % [GameData.rank_names[p.rank()], p.class_title()]
	var stats: Array = POOLS + GameData.attributes
	for s: String in GameData.skills:
		if p.knows(s) or GameData.skills[s].group == "core":
			stats.append(s)
	var taught: Array = GameData.routines.keys().filter(func(s: String) -> bool: return GameData.routines[s].has("quest") and p.can_use(s))
	var key := p.origin + ",".join(stats + taught)
	if key != _key:
		_key = key
		queued.clear()
		rows.clear()
		for c in _top.get_children() + _skills.get_children():
			c.queue_free()
		_add_heads()
		for s: String in GameData.attributes + POOLS:
			_add_row(_top, s)
		for group: String in GROUPS:
			var mine: Array = GROUPS[group].filter(func(s: String) -> bool: return s in stats)
			if mine.is_empty():
				continue
			heading(_skills, group)
			for s: String in mine:
				_add_row(_skills, s)
		if taught:
			heading(_skills, "Taught by quests")
			for s: String in taught:
				_add_taught(s)
	_plan()
	if _cost * 10 > p.xp_free:
		queued.clear()
		_plan()
	for s: String in rows:
		var r: Array = rows[s]
		var known: bool = s in POOLS or p.attributes.has(s) or p.knows(s)
		var plus: Button = r[3]
		var minus: Button = r[4]
		var price: Label = r[5]
		if not known:
			r[1].text = "-"
			r[2].text = "-"
			price.text = ""
			r[0].modulate = Ui.DIM
			_show_button(plus, false)
			_show_button(minus, false)
			continue
		r[0].modulate = Color.WHITE
		var more := int(queued.get(s, 0))
		r[1].text = str(p.stat_base(s) + more)
		r[2].text = str(_planned.stat_total(s))
		r[1].modulate = Ui.GOOD if more else Color("8fc4e8")
		r[2].modulate = Ui.GOOD if _planned.stat_total(s) != p.stat_total(s) else Color.WHITE
		_show_button(plus, _affordable(s))
		_show_button(minus, more > 0)
		price.text = "max" if _planned.stat_base(s) >= p.stat_cap(s) else LogFormat.xp(_planned.raise_cost(s) * 10)
		price.modulate = Color.WHITE if _affordable(s) else Ui.DIM
	_xp.text = LogFormat.xp(p.xp_free - _cost * 10)
	_xp.modulate.a = 1.0 if p.xp_free >= 10 else 0.4
	_left.text = "of %s XP" % LogFormat.xp(p.xp_free) if _cost else "XP to spend"
	update_button.text = "Update  %s" % LogFormat.xp(_cost * 10) if _cost else "Update"
	update_button.disabled = _cost == 0
	_reset.visible = _cost > 0
	for entry: Array in [["Damage", "%d-%d" % [p.weapon_value(), p.swing_most()]], ["Armor", str(p.armor_value())], ["To hit", str(p.attack_total())], ["Parry", str(p.parry_total())],
			["Swings", "%.2f a sec" % p.attack_rate()], ["Critical", "%.1f%%" % p.crit_chance()], ["Luck", str(p.luck)], ["Spike", str(p.blast_total()) if p.has_gun() else ""]]:
		_fight[entry[0]][1].text = entry[1]
		_fight[entry[0]][0].visible = entry[1] != ""
		_fight[entry[0]][1].visible = entry[1] != ""
	_update_preview(p)


## As in the original, + is there when you can pay for the next point and - when there is one to take back.
func _show_button(b: Button, on: bool) -> void:
	b.disabled = not on
	b.modulate.a = 1.0 if on else 0.0
	b.mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE


func _add_heads() -> void:
	var h := Ui.row(_top, 2)
	for head: Array in [["", 96, "", HORIZONTAL_ALIGNMENT_LEFT], ["own", 30, "Points you have bought", HORIZONTAL_ALIGNMENT_RIGHT], ["total", 34, "With attributes, gear and effects. This is what counts.", HORIZONTAL_ALIGNMENT_RIGHT], ["", 46, "", HORIZONTAL_ALIGNMENT_LEFT], ["next costs", 52, "XP for one more point", HORIZONTAL_ALIGNMENT_RIGHT]]:
		var l := Ui.label(h, head[0], 11, Ui.DIM)
		l.custom_minimum_size.x = head[1]
		l.horizontal_alignment = head[3]
		l.tooltip_text = head[2]
		l.mouse_filter = Control.MOUSE_FILTER_STOP
	(h.get_child(-1) as Label).size_flags_horizontal = Control.SIZE_EXPAND_FILL


## A small title with a line after it.
static func heading(parent: Node, text: String) -> void:
	var h := Ui.row(parent, 6)
	h.custom_minimum_size.y = 20
	Ui.label(h, text, 12, Color("a9d8ea")).size_flags_vertical = Control.SIZE_SHRINK_END
	var line := HSeparator.new()
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(line)


## A soft line under a row, as in a table.
static func _underline(h: Control) -> void:
	h.draw.connect(func() -> void: h.draw_line(Vector2(0, h.size.y - 0.5), Vector2(h.size.x, h.size.y - 0.5), Color("8fc4e8", 0.16), 1.0))


func _add_row(parent: Control, stat: String) -> void:
	var h := Ui.row(parent, 2)
	_underline(h)
	h.mouse_filter = Control.MOUSE_FILTER_STOP
	var labels: Array = []
	for i in 3:
		var l := Ui.label(h, GameData.stat_name(stat) if i == 0 else "", 13)
		l.custom_minimum_size.x = [96, 30, 34][i]
		if i > 0:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		labels.append(l)
	for sign: int in [1, -1]:
		var b := Ui.button(h, "+" if sign > 0 else "-", func() -> void: queue(stat, sign * step()))
		b.custom_minimum_size = Vector2(22, 20)
		b.focus_mode = Control.FOCUS_NONE
		labels.append(b)
	var price := Ui.label(h, "", 13)
	price.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	price.custom_minimum_size.x = 52
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	labels.append(price)
	for c: Control in [h, labels[3], labels[4]]:
		c.mouse_entered.connect(func() -> void:
			hover_stat = stat
			_update_preview(main.player()))
		c.mouse_exited.connect(func() -> void: _still_there.call_deferred())
		c.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
				queue(stat, -step()))
	rows[stat] = labels
	if GameData.routines.has(stat):
		_can_be_carried(h, stat)


## Drag a spell or a move onto a key at the bottom of the screen to put it there.
func _can_be_carried(h: Control, action: String) -> void:
	h.set_drag_forwarding(func(_at: Vector2) -> Variant:
		return Hud.carry(action, GameData.move_name(action), -1, h) if main.player().can_use(action) else null, Callable(), Callable())


## A move somebody taught you. It has no points, so there is only a button to use it.
func _add_taught(move: String) -> void:
	var h := Ui.row(_skills, 2)
	_underline(h)
	h.mouse_filter = Control.MOUSE_FILTER_STOP
	h.tooltip_text = "%s\nDrag it onto a key at the bottom of the screen to put it there." % GameData.routines[move].text
	Ui.label(h, GameData.move_name(move), 13).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b := Ui.button(h, "Use", func() -> void: main.cast(move, false))
	b.tooltip_text = h.tooltip_text
	_can_be_carried(h, move)
	b.custom_minimum_size = Vector2(46, 20)
	b.focus_mode = Control.FOCUS_NONE


## The box goes away as soon as the mouse is on something else, also when that is another window over this row.
func _still_there() -> void:
	if hover_stat == "" or not is_inside_tree():
		return
	var row: Control = rows[hover_stat][0].get_parent() if rows.has(hover_stat) else null
	var at := get_viewport().gui_get_hovered_control()
	if row == null or at == null or not is_visible_in_tree() or (at != row and not row.is_ancestor_of(at)):
		hover_stat = ""
		(preview.get_parent() as Control).visible = false


## Shows what the queue, plus one more of the hovered stat, does against the target.
func _update_preview(p: SimActor) -> void:
	_still_there()
	if hover_stat == "":
		return
	preview.text = _preview_text(p)
	var box := preview.get_parent() as Control
	box.visible = true
	box.reset_size()
	# Next to its row, not next to the mouse, so it holds still.
	var row: Control = rows[hover_stat][0].get_parent()
	Ui.beside(box, Rect2(global_position.x - 7, row.global_position.y - 20, size.x + 14, 40))


func _preview_text(p: SimActor) -> String:
	var about: String = str(GameData.skills[hover_stat].get("text", "")) if GameData.skills.has(hover_stat) else {"health": "Damage you can take", "charge": "Spent on spells and special attacks"}.get(hover_stat, "Every skill grows from three attributes. Add those three up: each full 5 is 1 point more in the skill. It also decides which gear you can wear")
	if GameData.skills.has(hover_stat):
		about = SkillText.about(p, hover_stat)
	var lines: Array[String] = [Ui.ink(GameData.stat_name(hover_stat), Ui.GOLD), about]
	if GameData.skills.has(hover_stat) and p.knows(hover_stat):
		for line: String in [SkillText.now(p, hover_stat), SkillText.price(p, hover_stat)]:
			if line:
				lines.append(Ui.ink(line, Color("8fc4e8")))
	if GameData.skills.has(hover_stat):
		var sum := " + ".join(p.links(hover_stat).map(func(l: String) -> String: return "%s %d" % [GameData.stat_name(l), p.attribute_total(l)]))
		var from_stats := p.linked_share(hover_stat)
		lines.append("From attributes: %s, divided by 5 = %d" % [sum, from_stats])
		if p.knows(hover_stat):
			var other := p.skill_total(hover_stat) - p.stat_base(hover_stat) - from_stats
			lines.append("Total %d = %d of your points + %d from attributes%s" % [p.skill_total(hover_stat), p.stat_base(hover_stat), from_stats, " %s %d from gear and effects" % ["+" if other > 0 else "-", absi(other)] if other else ""])
	if not (hover_stat in POOLS or p.attributes.has(hover_stat) or p.knows(hover_stat)):
		lines.append("You have not learned this yet.")
		return "\n".join(lines)
	lines.append("Cap %d. + adds a point, - takes a planned one back.\nShift+click: 10 at a time. Ctrl+click: 90, or all you can pay for." % p.stat_cap(hover_stat))
	var after := _planned.copy()
	if after.stat_base(hover_stat) < after.stat_cap(hover_stat):
		after.add_base(hover_stat, 1)
	lines.append_array(Compare.fight(main, p, after))
	return "\n".join(lines)
