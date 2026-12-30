class_name Hud
extends CanvasLayer
## Every window around the play area, where you left it. Reads the simulation and sends commands through GameMain.

const COLORS := {"you": Color("7fd4ff"), "enemy": Color("ff9a80"), "miss": Color("9aa3ad"), "good": Color("9be38d"), "info": Color("d9c98a"), "first": Color("ffd23f"), "friend": Color("8dffb0"), "npc": Color("e3c8ff")}
const LogList := preload("res://game/log_list.gd")
const HELP := "WASD move, wheel zooms. Click an enemy to look at it, click again to fight; walk away to stop.\nThe marks over its head give its rank. Color is the danger to you: gray none, green easy, yellow fair, orange hard, red deadly.\nRight-click a skill key to change it. Drag windows by their titles; the arrow folds them."
## The menu bar: picture, name, what it is called in controls.json, what it opens.
const MENU := [["menu_skills", "Skills", "toggle_character", "Attributes, skills and worn gear"], ["menu_pack", "Pack", "toggle_pack", "Pack"], ["menu_armory", "Armory", "toggle_armory", "All gear, and what it asks of you"], ["menu_quests", "Quests", "toggle_quests", "Quest log"], ["menu_map", "Map", "toggle_map", "Map of this place"],
	["menu_journal", "Journal", "toggle_journal", "Notes you have read"], ["menu_group", "Group", "toggle_group", "Play together"], ["menu_guide", "Guide", "toggle_guide", "Field guide"], ["menu_hide", "Hide UI", "toggle_ui", "Hide or show the windows you choose. Right-click to choose which"], ["menu_menu", "Menu", "clear_target", "Save, sound, settings, quit"]]

const DOCK_HIGH := 127.0  # the pieces at the bottom are equally high
const TOOLS := "f06ce60e20b43fe9870873b89adfab7c90856667580274a99c47e8a89da97151"  # the word that opens the test console, scrambled so that reading the code does not tell it
const ASK_KEY := "ask key"
const PICK := "pick "  # in front of the kind of supply a button should use
## What the Hide UI button can hide. The menu bar always stays, so the button does too.
const HIDEABLE := {"stats": "Attributes and skills", "worn": "Equipment", "pack": "Pack", "map": "Map", "goals": "To do", "log": "Combat and messages", "mates": "Group", "target": "Target", "me": "Health and charge", "bar": "Skill keys", "alarm": "Spell warnings", "drone": "Drone"}

static var details := false  # shows the full numbers of a fight
var strike_banner: StrikeBanner
var cast_bar: CastBar
var spell_alarm: SpellAlarm
var main: GameMain
var stats: StatsPanel
var gear: GearPanel
var console_panel: ConsolePanel
var farewell: Farewell
var key_buttons: Array[KeyTile] = []
var asking := -1  # the button you are choosing a key for
var windows: Dictionary = {}  # name to HudWindow, for those that are always there
var drone_panel: DronePanel
var ui_hidden := false
var _peeked := {}  # windows you opened while the rest stays hidden, each with whether it was open before
var hides: Array = ["stats", "worn", "pack", "map", "goals", "log"]  # what goes away with the button, your choice

var _health: ProgressBar
var _endurance: ProgressBar
var _charge: ProgressBar
var _name: Label
var _rank: TextureRect
var _pace: Button
var _stand: Button
var _to_drone: Button  # only while your drone is out and its window is closed
var _menu_tiles: Array[KeyTile] = []
var _target: Label
var _target_bar: ProgressBar
var _target_charge: ProgressBar
var _target_name: Label
var _target_rank: TextureRect
var _target_danger: Label
var _target_effects: HFlowContainer
var _target_gear: HBoxContainer
var _target_row: HBoxContainer
var _target_hits: HBoxContainer
var _target_mine: Label
var _target_theirs: Label
var _target_more: Button
var _target_identify: Button
var _xp: ProgressBar
var _more_keys: Button
var _guides: Control  # lights up the edges a window you move is about to join
var _lent := false  # the pack opened by itself along with a shop
var _details_button: Button
var combat: LogList
var messages: LogList
var log_tabs: Dictionary = {}  # Combat and Messages, each with its button at the top of the one log window
var _say: LineEdit
var _menu := PopupMenu.new()
var _bar_sizes := PopupMenu.new()
var _menu_slot := 0
var _refresh := 0.0
var _second_half := false
var _pause: Control
var _pause_title: Label
var _lock_button: Button
var _prompt: Label
var _prompt_ranks: TextureRect
var service: ServiceWindow
var quest_log: QuestLog
var todo := TodoPanel.new()
var _shake_button: Button
var _health_button: Button
var names: Nameplates
var _pages: Dictionary = {}  # the menu and its submenus, by title
var zone_map: ZoneMap
var group_window: GroupWindow
var identify_window: IdentifyWindow
var guide_window: GuideWindow
var journal: Journal
var armory: ArmoryWindow
var patch_notes: PatchNotes
var feedback: FeedbackWindow
var _mates: Array[ProgressBar] = []


func _ready() -> void:
	names = Nameplates.new()
	names.main = main
	add_child(names)
	_guides = Control.new()
	_guides.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_guides.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_guides.z_index = 5
	_guides.draw.connect(func() -> void:
		for line: Array in HudWindow.guides:
			_guides.draw_line(line[0], line[1], Color(Ui.LIGHT, 0.3), 7.0)
			_guides.draw_line(line[0], line[1], Ui.LIGHT, 2.0))
	add_child(_guides)
	stats = StatsPanel.new()
	stats.main = main
	_window("stats", "Attributes and skills", 292, stats)
	windows.stats.resize_with(stats.scroll, Vector2(0, 80), Vector2(0, 900))
	_window("worn", "Equipment", 294, stats.equipment)
	var map := Minimap.new()
	map.main = main
	_window("map", "", 316, map)
	windows.map.resize_with(map, Vector2(302, 130), Vector2(520, 520))
	todo.main = main
	_window("goals", "To do", 0, todo)
	windows.goals.resize_with(todo, Vector2(200, 36), Vector2(800, 700))
	_build_log()
	_build_dock()
	_build_target()
	var group := _window("mates", "Group", 220)
	for i in World.MOST_PLAYERS - 1:
		var mate := Ui.bar(group, Color("4f9f7a"), 17)
		mate.mouse_filter = Control.MOUSE_FILTER_STOP
		mate.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mate.gui_input.connect(_on_mate.bind(mate))
		_mates.append(mate)
	var pet := _window("drone", "Drone", 236)
	drone_panel = DronePanel.new(main, windows.drone)
	pet.add_child(drone_panel)
	windows.drone.hide()
	gear = GearPanel.new()
	gear.main = main
	add_child(gear)
	gear.build(_window("pack", "Pack", 0), stats.worn)
	windows.pack.resize_with(gear.scroll, Vector2(5 * 36 + 10, 34), Vector2(15 * 36 + 10, 430))
	farewell = Farewell.new()
	farewell.main = main
	add_child(farewell)
	console_panel = ConsolePanel.new()
	console_panel.main = main
	console_panel.visible = false
	add_child(console_panel)
	quest_log = QuestLog.new()
	zone_map = ZoneMap.new()
	group_window = GroupWindow.new()
	guide_window = GuideWindow.new()
	journal = Journal.new()
	armory = ArmoryWindow.new()
	patch_notes = PatchNotes.new()
	feedback = FeedbackWindow.new()
	for w: HudWindow in _popups():
		w.set("main", main)
		add_child(w)
	identify_window = IdentifyWindow.new()
	add_child(identify_window)
	add_child(_menu)
	_build_pause()
	_prompt = Ui.label(self, "", 18, Color("ffe9b0"))
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_constant_override("outline_size", 6)
	_prompt.add_theme_color_override("font_outline_color", Color.BLACK)
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.offset_top = -220
	_prompt_ranks = Ui.rank(self, 0, -1, Color.WHITE, 24)
	_prompt_ranks.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_ranks.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt_ranks.offset_top = -250
	_prompt_ranks.offset_bottom = -224
	_bar_sizes.id_pressed.connect(func(id: int) -> void: windows.bar.pick_size(id))
	_menu.index_pressed.connect(func(n: int) -> void:
		if str(_menu.get_item_metadata(n)) == ASK_KEY:
			_ask_key(_menu_slot)
		elif str(_menu.get_item_metadata(n)).begins_with(PICK):
			main.picked[main.bar[_menu_slot].trim_prefix("use_")] = str(_menu.get_item_metadata(n)).trim_prefix(PICK)
		else:
			main.assign(_menu_slot, _menu.get_item_metadata(n)))
	strike_banner = StrikeBanner.new()
	add_child(strike_banner)
	cast_bar = CastBar.new()
	add_child(cast_bar)
	spell_alarm = SpellAlarm.new()
	spell_alarm.main = main
	windows.alarm = spell_alarm
	add_child(spell_alarm)
	for key: String in ["map", "goals", "log", "drone"]:
		windows[key].stays = true
	_default_layout()
	var file := ConfigFile.new()
	file.load(Sounds.settings)
	_join_old_logs(file)
	for w in _all_windows():
		w.restore(file)
	_mend_stacks()
	show_third_row(file.get_value("view", "third_row", false) == true, false)
	show_log("Messages" if file.get_value("view", "log", "") == "Messages" else "Combat", false)
	windows.pack.hide()
	hides = file.get_value("view", "hides", hides)
	_set_lock(file.get_value(HudWindow.SECTION, "locked", false) == true)
	_set_details(file.get_value("view", "details", false) == true, false)
	_set_shake(file.get_value("view", "shake", false) == true, false)
	_set_health(str(file.get_value("view", "health", "bar")), false)


func _popups() -> Array[HudWindow]:
	return [quest_log, zone_map, group_window, guide_window, journal, armory, patch_notes, feedback]


## Adds a window and returns where its content goes.
func _window(key: String, title: String, width: float, content: Control = null, bare := false) -> VBoxContainer:
	var w := HudWindow.make(key, title, width, bare)
	windows[key] = w
	add_child(w)
	if content:
		w.inside.add_child(content)
	return w.inside


func _all_windows() -> Array[HudWindow]:
	var out: Array[HudWindow] = []
	for c in get_children():
		if c is HudWindow and not c.is_queued_for_deletion():
			out.append(c)
	return out


## Corner of the screen and distance to it. Or the corner it lines up with on the window it is joined to, and on which side of that.
func _default_layout() -> void:
	var edge := Vector2.ONE * HudWindow.EDGE
	var beside := edge.x + 292.0 + HudWindow.GAP
	var places := {"stats": [Vector2(0, 0), edge], "worn": [Vector2(0, 1), edge],
		"map": [Vector2(1, 0), edge], "goals": [Vector2(1, 0), Vector2.ZERO, "map", "under"], "log": [Vector2(1, 0), Vector2.ZERO, "goals", "under"],
		"bar": [Vector2(0.5, 1), Vector2(-13, edge.y)], "me": [Vector2(1, 1), Vector2.ZERO, "bar", "left"], "menu": [Vector2(0, 1), Vector2.ZERO, "bar", "right"],
		"target": [Vector2(0.5, 0), Vector2(0, edge.y)], "mates": [Vector2(0, 0), Vector2(beside, edge.y)], "pack": [Vector2(1, 1), Vector2(328, 160)],
		"service": [Vector2(0, 0), Vector2(beside, 8)], "armory": [Vector2(0, 0), Vector2(beside, 58)], "notes": [Vector2(0, 0), Vector2(beside, 58)], "feedback": [Vector2(0, 0), Vector2(beside, 58)], "identify": [Vector2(1, 0), Vector2(328, 154)], "console": [Vector2(1, 0), Vector2(328, 6)], "alarm": [Vector2(0.5, 1), Vector2(-40, 252)], "drone": [Vector2(0, 1), Vector2(beside, 160)]}
	for key: String in ["quests", "group", "journal", "zone", "guide"]:
		places[key] = [Vector2(0, 0), Vector2(beside, 154)]
	var sizes := {"stats": Vector2(0, 460), "goals": Vector2(302, 190), "map": Vector2(302, 200), "pack": Vector2(370, 142), "log": Vector2(302, 300)}
	for w in _all_windows():
		w.set_zoom(1.0)
		w.closed = false
		w.corner = places[w.key][0]
		w.gap = places[w.key][1]
		w.on = places[w.key][2] if places[w.key].size() > 2 else ""
		w.side = places[w.key][3] if w.on else "under"
		w.folded = false
		w.fills = w.key in ["log", "stats"]
		if sizes.has(w.key):
			w.resize_to(sizes[w.key])
		w.update_fold()


## A damaged settings file could stack windows in a circle.
func _mend_stacks() -> void:
	for w in _all_windows():
		if w.on != "" and (w._find(w.on) == null or w._rests_on(w.key)):
			w.on = ""


func reset_windows() -> void:
	_default_layout()
	_set_lock(false)
	show_third_row(false)
	for key: String in ["stats", "worn", "map", "log"]:
		windows[key].show()
	windows.stats.save_all()


func _set_lock(on: bool) -> void:
	HudWindow.locked = on
	_lock_button.text = "Windows: locked in place" if on else "Windows: free to move"
	for w in _all_windows():
		w.show_lock()


## C and I: unfolds a folded window, otherwise shows or hides it.
func toggle_stats() -> void:
	_toggle([windows.stats, windows.worn])


func toggle_pack() -> void:
	_lent = false
	_toggle([windows.pack])

func _toggle(which: Array) -> void:
	var first: HudWindow = which[0]
	if ui_hidden and (first.veiled or _peeked.has(first.key)):  # only these, and away again with the next press
		_peek(which, first.veiled)
		return
	if first.visible and first.folded:
		first.fold()
		return
	var on := not first.visible
	for w: HudWindow in which:
		w.visible = on


## Brings a few windows back while the rest stays hidden, or puts them away again as they were.
func _peek(which: Array, on: bool) -> void:
	for w: HudWindow in which:
		if on:
			_peeked[w.key] = w.visible
			w.show()
		elif _peeked.has(w.key):
			w.visible = _peeked[w.key]
			_peeked.erase(w.key)
	_veil()


## The bottom of the screen in three pieces that each go where you like: how you are doing, your keys with your XP, and the menu.
func _build_dock() -> void:
	var w := _piece("me")
	var you := VBoxContainer.new()
	you.custom_minimum_size = Vector2(186, DOCK_HIGH)
	you.add_theme_constant_override("separation", 3)
	w.add_child(you)
	var top := Ui.row(you, 6)
	_rank = Ui.rank(top, 0, -1, Ui.GOLD, 15)
	_name = Ui.label(top, "", 14)
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	w.grab_by(top)
	_health = Ui.bar(you, Color("3f9a59"), 23)
	_endurance = Ui.bar(you, Color("b08a35"), 16)
	_charge = Ui.bar(you, Color("3f76c0"), 16)
	for b: ProgressBar in [_health, _endurance, _charge]:
		b.mouse_filter = Control.MOUSE_FILTER_STOP
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var ways := Ui.row(you, 3)
	_pace = Ui.button(ways, "", func() -> void: main.next_pace())
	_pace.tooltip_text = "How fast you walk, and what it costs in endurance (%s)" % GameData.controls.keys.change_pace
	_stand = Ui.button(ways, "", func() -> void: main.switch_ground())
	_stand.tooltip_text = "Fighting back: you swing at whoever attacks you.\nStanding ground: you only parry, and heal at the full rate while you stand still (%s)" % GameData.controls.keys.fight_back
	_to_drone = Ui.button(ways, "Drone", func() -> void: windows.drone.reopen())
	_to_drone.tooltip_text = "Your drone's window is closed. This brings it back"
	for b: Button in [_pace, _stand, _to_drone]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 11)

	w = _piece("bar")
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 5)
	w.add_child(all)
	var grid := _tile_grid(all, 8)
	for i in main.bar.size():
		var b := KeyTile.new(main.slot_key(i), func() -> void: main.trigger(i, Input.is_key_pressed(KEY_SHIFT)))
		grid.add_child(b)
		b.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
				_open_menu(i))
		b.set_drag_forwarding(_drag_key.bind(i), _takes_action, func(_at: Vector2, data: Variant) -> void: _drop_action(i, data))
		key_buttons.append(b)
	var low := Ui.row(all, 4)
	w.grab_by(low)
	_xp = Ui.bar(low, Color("a06a1c"), 15)
	_xp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_more_keys = Ui.button(low, "+", func() -> void: show_third_row(not key_buttons[16].visible))
	_more_keys.custom_minimum_size = Vector2(22, 15)
	_more_keys.add_theme_font_size_override("font_size", 10)
	_more_keys.tooltip_text = "Show or hide a third row of keys"

	w = _piece("menu")
	var menu := Ui.row(w, 4)
	var hold := Control.new()
	hold.custom_minimum_size = Vector2(9, 0)
	hold.draw.connect(func() -> void:
		for n in 12:
			hold.draw_circle(Vector2(2.5 + n % 2 * 4.0, hold.size.y / 2.0 - 27.5 + floorf(n / 2.0) * 11.0), 1.1, Color("4a6478")))
	hold.tooltip_text = "Drag to move"
	menu.add_child(hold)
	w.grab_by(hold)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 3)
	menu.add_child(lines)
	var rows := [Ui.row(lines, 3), Ui.row(lines, 3)]
	for entry: Array in MENU:
		var b := KeyTile.new("", func() -> void: _open_from_menu(entry[2]))
		b.custom_minimum_size = Vector2(37, (DOCK_HIGH - 3) / 2.0)  # five above five
		rows[0 if _menu_tiles.size() < 5 else 1].add_child(b)
		b.show_action(entry[0], entry[1], "", 0.0, true, "%s  (%s)" % [entry[3], "Esc" if entry[2] == "clear_target" else GameData.controls.keys[entry[2]]])
		if entry[2] == "toggle_ui":
			b.gui_input.connect(func(e: InputEvent) -> void:
				if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
					choose_hidden())
		else:
			b.gui_input.connect(func(e: InputEvent) -> void:
				if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
					windows.menu.offer_sizes())
		_menu_tiles.append(b)


func _piece(key: String) -> HudWindow:
	var w := HudWindow.slim(key)
	windows[key] = w
	add_child(w)
	return w


## The third row of keys, for those who want more than sixteen.
func show_third_row(on: bool, keep := true) -> void:
	for i in range(16, key_buttons.size()):
		key_buttons[i].visible = on
	_more_keys.text = "-" if on else "+"
	if keep:
		var file := ConfigFile.new()
		file.load(Sounds.settings)
		file.set_value("view", "third_row", on)
		file.save(Sounds.settings)


# --- What the keys do ---------------------------------------------------------

## Picks up a skill, from the Skills window or from a key. `from` is the key it was on, or -1.
static func carry(action: String, name_: String, from: int, by: Control) -> Variant:
	if action == "":
		return null
	var picture := KeyTile.new("", func() -> void: pass)
	picture.show_action(action, name_, "", 0.0, true, "")
	picture.size = Vector2(61, 52)
	picture.modulate.a = 0.85
	by.set_drag_preview(picture)
	return {"action": action, "from": from}


func _drag_key(_at: Vector2, slot: int) -> Variant:
	return carry(main.bar[slot], main.action_name(main.bar[slot]), slot, key_buttons[slot])


func _takes_action(_at: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.has("action")


## Dropped on a key: two keys change places, and a skill from the list takes the key over.
func _drop_action(slot: int, data: Variant) -> void:
	if int(data.from) >= 0:
		main.assign(int(data.from), main.bar[slot])
	main.assign(slot, data.action)


## Waits for the key you want for this button.
func _ask_key(slot: int) -> void:
	asking = slot
	add_event({"type": "info", "text": "Press the key for %s, alone or with Ctrl or Alt. Esc leaves it as it is, Delete takes the key off" % (main.action_name(main.bar[slot]) if main.bar[slot] else "this button")})


func show_keys() -> void:
	for i in key_buttons.size():
		key_buttons[i].letter = main.slot_key(i)
		key_buttons[i].queue_redraw()

func _tile_grid(parent: Node, columns: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 3)
	grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(grid)
	return grid


func _open_from_menu(which: String) -> void:
	match which:
		"toggle_character":
			toggle_stats()
		"toggle_pack":
			toggle_pack()
		"clear_target":
			toggle_menu()
		"toggle_ui":
			toggle_ui()
		_:
			_toggle_popup({"toggle_quests": quest_log, "toggle_map": zone_map, "toggle_journal": journal, "toggle_armory": armory, "toggle_group": group_window, "toggle_guide": guide_window}[which])


## The nameplate of whoever you are looking at, at the top of the view.
func _build_target() -> void:
	var w := HudWindow.slim("target")
	windows["target"] = w
	add_child(w)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 390
	v.add_theme_constant_override("separation", 4)
	w.add_child(v)
	var top := Ui.row(v, 7)
	w.grab_by(top)
	_target_rank = Ui.rank(top, 0, -1, Color.WHITE, 18)
	_target_name = Ui.label(top, "", 17)
	_target_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_target_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_target_danger = Ui.label(top, "", 14)
	_target_identify = Ui.button(top, "Identify", func() -> void: main.cast("identify", false))
	_target_identify.tooltip_text = "See who they really are: every attribute and skill, next to yours. Costs 20 Charge"
	_target_identify.focus_mode = Control.FOCUS_NONE
	_target_more = Ui.button(top, "+", func() -> void: _set_details(not details))
	_target_more.tooltip_text = "Show or hide the full numbers of the fight"
	_target_more.custom_minimum_size = Vector2(22, 20)
	var bars := VBoxContainer.new()
	bars.add_theme_constant_override("separation", 2)
	v.add_child(bars)
	_target_bar = Ui.bar(bars, Color("b0402f"), 21)
	_target_charge = Ui.bar(bars, Color("3f78c8"), 7)
	_target_charge.mouse_filter = Control.MOUSE_FILTER_PASS
	# One row: what works on it to the left, what it wears to the right.
	_target_row = Ui.row(v, 8)
	_target_effects = HFlowContainer.new()
	_target_effects.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_target_effects.add_theme_constant_override("h_separation", 2)
	_target_effects.add_theme_constant_override("v_separation", 2)
	_target_row.add_child(_target_effects)
	_target_gear = Ui.row(_target_row, 2)
	_target_gear.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_target_hits = Ui.row(v, 8)
	_target_mine = Ui.label(_target_hits, "", 13, Color("9be0b0"))
	_target_mine.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_target_mine.tooltip_text = "Your chance to hit it, and what one hit takes off"
	_target_theirs = Ui.label(_target_hits, "", 13, Color("ffab9e"))
	_target_theirs.tooltip_text = "Its chance to hit you, and what one hit takes off"
	for l: Label in [_target_mine, _target_theirs]:
		l.mouse_filter = Control.MOUSE_FILTER_PASS
	_target = Ui.label(v, "", 13, Color("cdd8e0"))
	_target.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_target.custom_minimum_size.x = 390


## What stands over the heads of you and your friends.
func _set_health(what: String, keep := true) -> void:
	names.health = what if Nameplates.HEALTH.has(what) else "bar"
	_health_button.text = "Health above heads: " + Nameplates.HEALTH[names.health]
	if keep:
		var file := ConfigFile.new()
		file.load(Sounds.settings)
		file.set_value("view", "health", names.health)
		file.save(Sounds.settings)


func _set_shake(on: bool, keep := true) -> void:
	main.shakes = on
	_shake_button.text = "Screen shake: %s" % ("on" if on else "off")
	if keep:
		var file := ConfigFile.new()
		file.load(Sounds.settings)
		file.set_value("view", "shake", on)
		file.save(Sounds.settings)


## Whether the full numbers of a fight are shown, on the nameplate and when you hover over gear and skills.
func _set_details(on: bool, keep := true) -> void:
	details = on
	_target_more.text = "-" if on else "+"
	_details_button.text = "Fight numbers: all" if on else "Fight numbers: short"
	if keep:
		var file := ConfigFile.new()
		file.load(Sounds.settings)
		file.set_value("view", "details", on)
		file.save(Sounds.settings)


## Two logs: your fights, spells and XP in one, everything else and all talk in the other.
func _build_log() -> void:
	combat = LogList.new(LogFormat.COMBAT)
	messages = LogList.new(LogFormat.MESSAGES)
	var pages := MarginContainer.new()
	_window("log", "", 0, pages)
	var w: HudWindow = windows.log
	w.resize_with(pages, Vector2(200, 50), Vector2(800, 1200))
	w.own_menu = true
	w._handle.tooltip_text = "Right-click to choose what this shows, and its size"
	w._handle.gui_input.connect(func(event: InputEvent) -> void: (messages if messages.visible else combat).offer(event))
	var at := w._title.get_index()
	for entry: Array in [["Combat", combat], ["Messages", messages]]:
		var tab := Ui.button(w._handle, entry[0], show_log.bind(entry[0]))
		tab.custom_minimum_size = Vector2(66, 20)
		w._handle.move_child(tab, at + log_tabs.size())
		log_tabs[entry[0]] = tab
		entry[1].window = w
		pages.add_child(entry[1])
	_say = LineEdit.new()
	_say.placeholder_text = "Enter to talk"
	_say.max_length = Net.LONGEST_LINE
	_say.focus_mode = Control.FOCUS_CLICK
	_say.context_menu_enabled = false
	_say.add_theme_font_size_override("font_size", 13)
	_say.gui_input.connect(_on_typing)
	_say.focus_exited.connect(func() -> void: _peek([windows.log], false))  # if it only came up for this line
	w.inside.add_child(_say)


## Brings one of the two logs to the front.
func show_log(which: String, by_hand := true) -> void:
	combat.visible = which == "Combat"
	messages.visible = which == "Messages"
	_light_tabs()
	if not by_hand:
		return
	if windows.log.folded:
		windows.log.fold()
	var file := ConfigFile.new()
	file.load(Sounds.settings)
	file.set_value("view", "log", which)
	file.save(Sounds.settings)


## The open one is bright. Messages turns gold while something new waits behind the other.
func _light_tabs(news := false) -> void:
	for which: String in log_tabs:
		var on: bool = (combat if which == "Combat" else messages).visible
		var color := Ui.LIGHT if on else Ui.GOLD if news and which == "Messages" else Color("7f909e")
		for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			log_tabs[which].add_theme_color_override(state, color)
		log_tabs[which].text = "Messages *" if news and not on and which == "Messages" else which


## Combat and Messages were two windows once. Whoever had them together gets one of the same height, in the same place.
func _join_old_logs(file: ConfigFile) -> void:
	var chat: Variant = file.get_value(HudWindow.SECTION, "chat", false)
	var fights: Variant = file.get_value(HudWindow.SECTION, "log", false)
	if not chat is Dictionary or not fights is Dictionary:
		return
	var together: bool = str(chat.get("on", "")) == "log" or str(fights.get("on", "")) == "chat"
	if together and fights.get("size") is Vector2 and chat.get("size") is Vector2:
		fights.size += Vector2(0, chat.size.y + 40.0)
	if str(fights.get("on", "")) == "chat":
		for part: String in ["corner", "gap", "on", "side"]:
			fights[part] = chat.get(part)
	for key: String in windows:
		var d: Variant = file.get_value(HudWindow.SECTION, key, false)
		if d is Dictionary and str(d.get("on", "")) == "chat":
			d.on = "log"
	file.set_value(HudWindow.SECTION, "log", fights)
	file.erase_section_key(HudWindow.SECTION, "chat")
	file.save(Sounds.settings)

func is_typing() -> bool:
	return _say != null and (_say.has_focus() or feedback.words.has_focus() or farewell.visible)


func start_typing() -> void:
	if windows.log.closed:
		windows.log.reopen()
	if windows.log.veiled:
		_peek([windows.log], true)
	show_log("Messages")
	_say.grab_focus()
	_say.edit()


func stop_typing() -> void:
	if is_typing():
		get_viewport().gui_release_focus()


## Enter says it and gives the keys back to walking. Esc only does the second.
func _on_typing(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or not event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
		return
	_say.accept_event()
	if event.is_echo():
		return
	if event.physical_keycode != KEY_ESCAPE:
		var line := _say.text.strip_edges()
		if not line.begins_with("#"):
			main.net.chat(line)
		elif line.to_lower().sha256_text() == TOOLS:
			main.toggle_console()
		else:
			add_event({"type": "info", "text": "There is no such command"})
		_say.clear()
	stop_typing()


## Esc with nothing targeted. Playing alone, the world waits.
func _build_pause() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.visible = false
	shade.z_index = 100
	add_child(shade)
	_pause = shade
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var box := Ui.plate(center)
	box.custom_minimum_size.x = 270
	_pause_title = Ui.label(box, "Paused", 20)
	_pause_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var first := _page(box, "")
	_choice(first, "Resume", toggle_menu)
	_gap(first)
	_choice(first, "Play together", _closing(toggle_group))
	_choice(first, "Field guide", _closing(toggle_guide))
	_choice(first, "Patch notes", _closing(func() -> void: _toggle_popup(patch_notes)))
	_choice(first, "Send feedback", _closing(toggle_feedback))
	_gap(first)
	for title: String in ["Screen", "Windows", "Sound", "Keys"]:
		_choice(first, title + "  >", show_page.bind(title))
	_gap(first)
	_choice(first, "Save", main.save)
	_choice(first, "Switch character", main.leave)
	_choice(first, "Save and quit", main.quit)
	var screen := _page(box, "Screen")
	_dress_choice(Screen.button(screen))
	_dress_choice(Graphics.button(screen, main))
	_shake_button = _choice(screen, "", func() -> void: _set_shake(not main.shakes))
	_shake_button.tooltip_text = "On: the picture shakes when a heavy blow lands or a door is kicked in."
	_health_button = _choice(screen, "", func() -> void:
		var kinds := Nameplates.HEALTH.keys()
		_set_health(kinds[(kinds.find(names.health) + 1) % kinds.size()]))
	_health_button.tooltip_text = "What stands over you and your friends: the life bar, the percentage, both or none."
	var places := _page(box, "Windows")
	_lock_button = _choice(places, "", func() -> void:
		_set_lock(not HudWindow.locked)
		windows.stats.save_all())
	_choice(places, "Show or hide windows", _offer_windows)
	_choice(places, "Put windows back", reset_windows)
	_choice(places, "What Hide UI hides", choose_hidden)
	_choice(places, "Move the spell warnings", _closing(func() -> void: spell_alarm.place()))
	_details_button = _choice(places, "", func() -> void: _set_details(not details))
	_details_button.tooltip_text = "Short: what matters in a fight.\nAll: every number behind it, on the target and on gear, and your friends' damage too."
	var sound := _page(box, "Sound")
	_dress_choice(Sounds.mute_button(sound))
	Sounds.volume_sliders(sound)
	var help := Ui.label(_page(box, "Keys"), HELP, 14)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.custom_minimum_size.x = 380
	for title: String in _pages:
		if title:
			_gap(_pages[title])
			_choice(_pages[title], "<  Back", show_page.bind(""))
	show_page("")


func _page(box: Control, title: String) -> VBoxContainer:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 5)
	box.add_child(page)
	_pages[title] = page
	return page


func _choice(page: Control, text: String, action: Callable) -> Button:
	return _dress_choice(Ui.button(page, text, action))


func _dress_choice(b: Button) -> Button:
	b.custom_minimum_size = Vector2(250, 34)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 15)
	return b


func _gap(page: Control) -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = 8
	page.add_child(gap)


## For what opens a window of its own: the menu makes way first.
func _closing(action: Callable) -> Callable:
	return func() -> void:
		toggle_menu()
		action.call()


## A submenu by its title, or the menu itself with "".
func show_page(title: String) -> void:
	for one: String in _pages:
		_pages[one].visible = one == title
	_pause_title.text = title if title else "Paused" if main.net == null or main.net.mode == Net.Mode.ALONE else "Menu (the game goes on)"


## Esc goes back one step. False when no submenu is open.
func page_back() -> bool:
	if not main.paused or _pages[""].visible:
		return false
	show_page("")
	return true


## The windows that are always there can be closed. Here they come back.
func _offer_windows() -> void:
	var menu := PopupMenu.new()
	add_child(menu)
	menu.hide_on_checkable_item_selection = false
	var keys := ["stats", "worn", "map", "goals", "log"]
	if main.player().knows("drone"):
		keys.append("drone")
	for i in keys.size():
		menu.add_check_item(["Attributes and skills", "Equipment", "Map", "To do", "Combat and messages", "Drone, while it is out"][i])
		menu.set_item_checked(i, not windows[keys[i]].closed and (windows[keys[i]].visible or keys[i] in ["goals", "drone"]))
	menu.index_pressed.connect(func(i: int) -> void:
		var w: HudWindow = windows[keys[i]]
		if menu.is_item_checked(i):
			w.close()
		else:
			w.reopen()
		menu.set_item_checked(i, not menu.is_item_checked(i)))
	menu.popup_hide.connect(menu.queue_free)
	menu.position = Vector2i(get_viewport().get_mouse_position())
	menu.popup()


## Hides the windows you chose, or brings them back to where they were.
func toggle_ui() -> void:
	ui_hidden = not ui_hidden
	_peeked.clear()
	if ui_hidden and is_typing():
		stop_typing()
	_veil()
	if ui_hidden and not hides.is_empty():
		add_event({"type": "info", "text": "Windows hidden. %s or the Hide UI button brings them back" % GameData.controls.keys.toggle_ui})


func _veil() -> void:
	var trading := is_instance_valid(service) and not service.is_queued_for_deletion()
	for key: String in HIDEABLE:
		windows[key].veil(ui_hidden and key in hides and not _peeked.has(key) and not (key == "pack" and trading))


func choose_hidden() -> void:
	var menu := PopupMenu.new()
	add_child(menu)
	menu.hide_on_checkable_item_selection = false
	menu.add_separator("Hide UI hides")
	for key: String in HIDEABLE:
		menu.add_check_item(HIDEABLE[key])
		menu.set_item_metadata(-1, key)
		menu.set_item_checked(-1, key in hides)
	menu.index_pressed.connect(func(i: int) -> void:
		var key: String = menu.get_item_metadata(i)
		if key in hides:
			hides.erase(key)
		else:
			hides.append(key)
		menu.set_item_checked(i, key in hides)
		_veil()
		var file := ConfigFile.new()
		file.load(Sounds.settings)
		file.set_value("view", "hides", hides)
		file.save(Sounds.settings))
	menu.popup_hide.connect(menu.queue_free)
	menu.position = Vector2i(get_viewport().get_mouse_position())
	menu.popup()


func toggle_menu() -> void:
	main.paused = not main.paused
	_pause.visible = main.paused
	show_page("")


func _open_menu(slot: int) -> void:
	_menu_slot = slot
	_menu.clear()
	if main.bar[slot].begins_with("use_"):
		var kind := main.bar[slot].trim_prefix("use_")
		var mine: String = main.picked.get(kind, "")
		var keys: Array[String] = [""]
		for item in main.supplies(kind):
			keys.append(GameMain.supply_key(item))
		if not mine in keys:
			keys.append(mine)
		_menu.add_separator("Use which?")
		for key in keys:
			_menu.add_radio_check_item("%s: %s (%d left)" % [GameMain.supply_name(key), Item.make(key.get_slice(":", 0), int(key.get_slice(":", 1))).does(), main.supply_left(key)] if key else "The biggest I have")
			_menu.set_item_checked(-1, key == mine)
			_menu.set_item_metadata(-1, PICK + key)
		_menu.add_separator("Or another action")
	for action in main.available_actions():
		_menu.add_item(main.action_name(action) if action else "Empty")
		_menu.set_item_metadata(-1, action)
	_menu.add_separator()
	_menu.add_item("Choose its key (now %s)" % (main.slot_key(slot) if main.slot_key(slot) else "none"))
	_menu.set_item_metadata(-1, ASK_KEY)
	_bar_sizes.clear()
	windows.bar.add_sizes(_bar_sizes)
	_menu.add_submenu_node_item("Size of the hotbar (now %d%%)" % roundi(windows.bar.zoom * 100.0), _bar_sizes)
	_menu.popup(Rect2i(Vector2i(get_viewport().get_mouse_position()) - Vector2i(120, 260), Vector2i(150, 0)))


# --- Updates ----------------------------------------------------------------

func _process(delta: float) -> void:
	var p := main.player()
	Ui.set_bar(_health, p.hp, p.health_max, "Health %d / %d" % [ceili(p.hp), p.health_max])
	_guides.queue_redraw()
	Ui.set_bar(_endurance, p.endurance, p.endurance_max, "Endurance %d / %d" % [floori(p.endurance), p.endurance_max])
	Ui.set_bar(_charge, p.charge, p.charge_max, "Charge %d / %d" % [floori(p.charge), p.charge_max])
	var done := {}
	for w in _all_windows():
		w.arrange(get_viewport().get_visible_rect().size, done)
	var lift := minf(0.0, windows.bar.position.y - (_guides.size.y - 146.0)) if windows.bar.corner == Vector2(0.5, 1) else 0.0
	cast_bar.offset_top = -222 + lift
	cast_bar.offset_bottom = -192 + lift
	_prompt.offset_top = -220 + lift
	_prompt.offset_bottom = _prompt.offset_top + 24
	_prompt_ranks.offset_top = -250 + lift
	_prompt_ranks.offset_bottom = -224 + lift
	_refresh -= delta
	if _refresh > 0.0:
		return
	_refresh = 0.05  # half of it each time, so no single frame has to do it all
	_second_half = not _second_half
	if _second_half:
		_refresh_fight()
	else:
		_refresh_windows()


## Opens the window for someone's trade. A second press closes it.
func open_service(npc: Dictionary) -> void:
	if is_instance_valid(service) and not service.is_queued_for_deletion():
		var same := service.npc == npc
		service.queue_free()
		service = null
		if same:
			return
	_open(npc, npc.role)


## The last door before the Gatekeeper.
func warn_at_door(gate: Dictionary) -> void:
	if is_instance_valid(service):
		service.queue_free()
	service = LastDoorWindow.new()
	service.main = main
	service.npc = {"name": "The last door", "pos": gate.pos, "key": "last_door", "role": "door"}
	add_child(service)


## The trade someone does, or with "quests" what they ask of you.
func _open(npc: Dictionary, role: String) -> void:
	if is_instance_valid(service):
		service.queue_free()
	match role:
		"transit":
			service = TransitWindow.new()
		"beam":
			service = BeamWindow.new()
		"loom":
			service = LoomWindow.new()
		"lift":
			service = LiftWindow.new()
		"glass":
			service = CrumbWindow.new()
		"amps":
			service = AmpWindow.new()
		"light":
			service = AscentWindow.new()
		"descent":
			service = DescentWindow.new()
		"shop", "medium":
			service = ShopWindow.new()
		"storage":
			service = StorageWindow.new()
		"smith":
			service = SmithWindow.new()
		"contracts":
			service = ContractWindow.new()
		"quests":
			service = QuestWindow.new()
	for w in _popups():
		w.hide()
	if role in ["shop", "medium", "storage", "smith", "loom", "glass"] and not windows.pack.visible and not (role == "loom" and Loom.is_off()):
		_lent = true
		windows.pack.show()
	service.main = main
	service.npc = npc
	add_child(service)
	if role in ["shop", "medium", "storage", "smith", "loom", "glass"]:
		windows.pack.to_front()  # its things are what you click
	var file := ConfigFile.new()
	file.load(Sounds.settings)
	service.restore(file)
	service.show_lock()
	main.greet(npc)
	if npc.role != "quests" and Quests.from(main.player(), npc.key):
		var other := "quests" if role != "quests" else npc.role as String
		service.add_switch("Quests  " + Quests.mark(main.player(), npc.key) if other == "quests" else "Back to work", func() -> void: _open(npc, other))


## Opens the quest log at one quest.
func show_quest(id: String) -> void:
	quest_log.show_mine(id)
	if not quest_log.visible:
		_toggle_popup(quest_log)


func toggle_quests() -> void:
	_toggle_popup(quest_log)


func toggle_map() -> void:
	_toggle_popup(zone_map)


func toggle_group() -> void:
	_toggle_popup(group_window)


## Whether the mouse is over one of the windows, someone's trade included.
func over_window(at: Vector2) -> bool:
	return get_children().any(func(c: Node) -> bool: return c is HudWindow and c.visible and not (c as HudWindow).veiled and (c != spell_alarm or spell_alarm.is_open()) and (c as HudWindow).get_global_rect().has_point(at))


func toggle_guide() -> void:
	_toggle_popup(guide_window)


func toggle_journal() -> void:
	_toggle_popup(journal)


func toggle_armory() -> void:
	_toggle_popup(armory)


## Only one of the big windows is open at a time.
## The picture is taken first, so this window is not in it.
func toggle_feedback() -> void:
	if not feedback.visible:
		await feedback.look()
		feedback.begin.call_deferred()
	_toggle_popup(feedback)


func _toggle_popup(which: HudWindow) -> void:
	if is_instance_valid(service):
		service.queue_free()
	for w in _popups():
		w.visible = w == which and not w.visible
	which.to_front()


## A note someone just read. It closes again when you walk on.
func show_note(e: Dictionary) -> void:
	if not journal.visible:
		_toggle_popup(journal)
	journal.open(e.map, e.n, main.player().pos)


## Esc closes what is open before it does anything else. Returns whether there was something.
func close_popup() -> bool:
	if is_instance_valid(service) and not service.is_queued_for_deletion():
		service.queue_free()
		return true
	for w: HudWindow in _popups() + [identify_window]:
		if w.visible:
			w.hide()
			return true
	return false

## Health of the others in your group, wherever they are.
func _update_mates(p: SimActor) -> void:
	var mates := main.net.roster.filter(func(r: Dictionary) -> bool: return r.id != p.id and p.group and r.group == p.group)
	windows.mates.visible = not mates.is_empty()
	windows.mates.brief = str(mates.size())
	for i in _mates.size():
		_mates[i].visible = i < mates.size()
		if _mates[i].visible:
			Ui.set_bar(_mates[i], mates[i].health, 1.0, "%s%s" % [mates[i].name, "" if mates[i].map == main.sim.arena.map_id else ", " + mates[i].place])
			_mates[i].set_meta("who", mates[i].id)
			_mates[i].tooltip_text = "Click to target %s, for your buffs and healing" % mates[i].name


## A click on a friend's bar targets them, as long as they are in the same place.
func _on_mate(event: InputEvent, bar: ProgressBar) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	bar.accept_event()
	var t := main.sim.find(int(bar.get_meta("who", 0)))
	if t:
		main.selected_id = t.id
		main.engaged = false


## What clicking a pack item does because of the open window, or "".
func service_hint(item: Item) -> String:
	return service.pack_hint(item) if is_instance_valid(service) and not service.is_queued_for_deletion() else ""


var _met: Dictionary = {}  # each quest you have, and whether its goal was met when last seen


## Says so the moment a goal is met. A quest that starts out ready, like a message to bring, says nothing.
func _watch_quests(p: SimActor) -> void:
	var now := {}
	for id: String in p.quests:
		now[id] = Quests.is_ready(p, id)
		if now[id] and _met.get(id, true) == false:
			var who := Quests.taker(id)
			strike_banner.show_objective(Quests.quest(id).name, GameData.maps[Quests.map_of(who)].npcs[who].name)
			main.sounds.play("done", -4.0)
	_met = now


func refresh() -> void:
	_refresh_windows()
	_refresh_fight()


func _refresh_windows() -> void:
	var p := main.player()
	if is_instance_valid(service) and not service.is_queued_for_deletion():
		service.refresh()
	elif _lent:
		_lent = false
		windows.pack.hide()
	_watch_quests(p)
	_veil()
	var what := main.nearby()
	var slot := main.bar.find("use")
	# Behind an open window it would only be in the way.
	if (is_instance_valid(service) and not service.is_queued_for_deletion()) or _popups().any(func(w: HudWindow) -> bool: return w.visible):
		what = {}
	_prompt.text = "%s   %s" % [main.slot_key(slot), what.text] if what and slot >= 0 else ""
	_prompt.add_theme_color_override("font_color", what.get("color", Color("ffe9b0")))
	var way: Array = Threat.marks(what.to) if _prompt.text and what.has("to") else []
	_prompt_ranks.visible = not way.is_empty()
	if way:
		_prompt_ranks.texture = RankMark.icon(way[0], way[1], 24)
		_prompt_ranks.modulate = what.get("color", Color.WHITE)
	windows.map.set_title(main.sim.arena.data.name)
	for w in _popups():
		w.call("refresh")
	_update_mates(p)
	drone_panel.refresh(p)
	todo.refresh(p)
	windows.goals.visible = not windows.goals.closed
	windows.goals.brief = str(todo.count)
	stats.refresh()
	gear.refresh()
	_update_dock(p)
	windows.stats.brief = "%s XP to spend" % LogFormat.xp(p.xp_free)
	windows.pack.brief = "%d / %d" % [p.pack.size(), gear.pack_slots.size()]

	windows.worn.brief = "%d effects" % p.buffs.size() if p.buffs else ""
	for w: HudWindow in windows.values():
		w.show_brief()


func _refresh_fight() -> void:
	var p := main.player()
	_update_target(p)
	gear.show_effects(p, _shown_effects(p))
	spell_alarm.watch(p, _effects_of(p))
	_update_keys(p)


## Enough free XP to buy something, and more than small change for this rank.
func _worth_spending(p: SimActor) -> bool:
	var next := mini(p.rank() + 1, GameData.rank_xp.size() - 1)
	if p.xp_free < (GameData.rank_xp[next] - GameData.rank_xp[next - 1]) * 10 * 0.05:
		return false
	for stat: String in p.skills.keys() + p.attributes.keys() + ["health", "charge"]:
		if p.stat_base(stat) < p.stat_cap(stat) and p.raise_cost(stat) * 10 <= p.xp_free:
			return true
	return false


func _update_dock(p: SimActor) -> void:
	_name.text = p.display_name + (", " + p.class_title() if p.display_name != p.class_title() else "")
	_rank.texture = RankMark.icon(p.rank(), -1, 15)
	_rank.tooltip_text = GameData.rank_names[p.rank()]
	_pace.text = p.pace_now().name + (", winded" if p.winded else "") + (", sneaking" if p.sneaking else "")
	_stand.text = "Fights back" if p.fight_back else "Stands ground"
	_stand.modulate = Color.WHITE if p.fight_back else Color("ffd98a")
	_to_drone.visible = windows.drone.closed and Drone.of(main.sim, p) != null
	var safe := main.sim.arena.is_safe(p.pos)
	var stance := p.stance()
	var now := "in a safe place" if safe else ["standing still", "walking", "fighting"][stance] as String
	var health := p.health_max * GameData.num("safe_health_regen") if safe else p.natural_regen(stance)
	var charge := p.charge_max * GameData.num("safe_charge_regen") if safe else p.charge_regen(stance)
	_health.tooltip_text = "Heals %.2f a second, %s%s.\nStanding still heals in full, walking a quarter, fighting an eighth." % [health, now, " with a Deadman Tag" if p.worn_regen("always") > 0.0 else ""]
	_charge.tooltip_text = "Spent on spells and special attacks. Comes back at %.2f a second, %s." % [charge, now]
	_endurance.tooltip_text = "Spent by running, heavy attacks and repairs. Comes back while you rest."
	var top := p.rank() + 1 >= GameData.rank_xp.size()
	var from := GameData.rank_xp[p.rank()] * 10
	var to := from if top else GameData.rank_xp[p.rank() + 1] * 10
	var spare := _worth_spending(p)
	Ui.set_bar(_xp, 1.0 if top else float(p.xp_total - from), 1.0 if top else float(to - from), "%s    %s%s XP" % [GameData.rank_names[p.rank()], LogFormat.xp(p.xp_total), "" if top else " / %s" % LogFormat.xp(to)])
	var open := [windows.stats.visible, windows.pack.visible, armory.visible, quest_log.visible, zone_map.visible, journal.visible, group_window.visible, guide_window.visible, ui_hidden, main.paused]
	for i in _menu_tiles.size():
		_menu_tiles[i].light(open[i], i == 0 and spare)

## Someone in town you are only looking at.
func _person_text(p: SimActor, npc: Dictionary) -> String:
	var lines: Array[String] = [str(npc.where).capitalize() if npc.has("where") else "", str(People.about(npc).get("look", "")), ""]
	match Quests.mark(p, npc.key):
		"?":
			lines.append("Is waiting to hear from you.")
		"!":
			lines.append("Has work for you.")
	lines.append("Press F or click again up close to %s." % ("use it" if npc.role in ["transit", "beam", "loom", "amps", "lift"] else "talk"))
	if p.can_use("identify"):
		lines.append("The Identify button shows who they really are.")
	return "\n".join(lines)


func show_identified(e: Dictionary) -> void:
	if e.person:
		for n in main.sim.arena.npcs:
			if n.key == e.person:
				identify_window.show_person(main, n)
	elif main.sim.find(e.target):
		identify_window.show_actor(main, main.sim.find(e.target))


func _update_target(p: SimActor) -> void:
	var t := main.target()
	var talking := is_instance_valid(service) and not service.is_queued_for_deletion()
	windows.target.visible = t != null or (not main.looking.is_empty() and not talking)
	if not windows.target.visible:
		return
	_target_bar.visible = t != null
	_target_charge.visible = t != null and _uses_charge(t)
	_target_identify.visible = p.can_use("identify")
	_target_more.visible = t != null and t.team == 1
	_target_rank.visible = t != null and (t.is_player or t.team == 1)
	_target_danger.text = ""
	gear.show_worn(_target_gear, t if t else People.sheet(main.looking), windows.target)
	EffectTile.fill(_target_effects, _shown_effects(t) if t else [], 26.0)
	_target_row.visible = _target_gear.visible or (t != null and (not t.buffs.is_empty() or t.barrier > 0.0 or t.sickness > 0))
	_target_hits.visible = t != null and t.team == 1
	_target.visible = true
	if t == null:
		_target_name.text = main.looking.name
		_target_name.add_theme_color_override("font_color", Ui.GOLD)
		_target.text = _person_text(p, main.looking)
		return
	Ui.paint_bar(_target_bar, Color("3f9a59") if t.team == 0 else Color("b0402f"))
	Ui.set_bar(_target_bar, t.hp, t.health_max, "%d / %d" % [ceili(t.hp), t.health_max])
	Ui.set_bar(_target_charge, t.charge, t.charge_max, "")
	_target_charge.tooltip_text = "Charge %d / %d. Spells take it: when it runs out, so do they" % [floori(t.charge), t.charge_max]
	_target_name.text = t.display_name
	if _target_rank.visible:
		_target_rank.texture = RankMark.icon(t.rank(), -1, 18)
		_target_rank.tooltip_text = GameData.rank_names[t.rank()]
	if t.team == 0:
		_target_rank.modulate = Ui.GOLD
		_target_name.add_theme_color_override("font_color", Color("8dffb0"))
		_target_danger.text = "Ally"
		_target_danger.add_theme_color_override("font_color", Color("8dffb0"))
		if t.is_player:
			_target.text = "%s, %s. %s" % [t.class_title(), GameData.rank_names[t.rank()], "In your group." if p.group and t.group == p.group else "Not in your group (P)."]
		elif t.drone_power:
			_target.text = "Power %d. The Drone key sends it at your target, with Shift it comes back.%s" % [t.drone_power, "\nHit %d, parry %d, damage %d-%d, armor value %d, takes half damage" % [t.attack_total(), t.parry_total(), t.weapon_value(), t.swing_most(), t.armor_value()] if details else ""]
		else:
			_target.text = "Your buffs and Mend go to them. Hold Shift to cast on yourself."
		return
	var level := main.threat(t)
	_target_rank.modulate = Threat.COLORS[level]
	_target_name.add_theme_color_override("font_color", Threat.COLORS[level].lightened(0.35))
	_target_danger.text = Threat.WORDS[level] + (", leaves you alone" if ActorFactory.leaves_alone(t, p) and t.mind != SimActor.Mind.CHASE else "")
	_target_danger.add_theme_color_override("font_color", Threat.COLORS[level])
	var mine := Forecast.attack(p, t, main.sim.defense_change(p, t))
	var theirs := Forecast.attack(t, p, main.sim.defense_change(t, p))
	_target_mine.text = "You  %.0f%%  for %.0f-%.0f" % [mine.hit, mine.low, mine.high]
	_target_theirs.text = "It  %.0f%%  for %.0f-%.0f" % [theirs.hit, theirs.low, theirs.high]
	var lines: Array[String] = []
	var clue := Errands.clue(main.sim, t) if main.sim.arena else ""
	if clue:
		lines.push_front(clue)
	var notes := _target_notes(p, t)
	if notes:
		lines.append("  |  ".join(notes))
	if details:
		lines.append_array(_target_details(p, t, mine, theirs))
	_target.text = "\n".join(lines).strip_edges()
	_target.visible = _target.text != ""


## Whoever has no spells gets no bar for them.
static func _uses_charge(t: SimActor) -> bool:
	return t.charge_max > 0 and (t.is_player or GameData.routines.keys().any(func(r: String) -> bool: return float(GameData.routines[r].get("charge", 0.0)) > 0.0 and t.knows(r)))


## What matters right now about an enemy, in a few words each.
func _target_notes(p: SimActor, t: SimActor) -> Array[String]:
	var notes: Array[String] = []
	if p.rank() == 0 and not (main.engaged or main.after_us(t)):
		notes.append("Click it again to fight")
	var angle := main.sim.position_penalty(p, t)
	if angle:
		notes.append("%s it: +%d to hit" % ["Behind" if angle >= int(GameData.num("back_penalty")) else "Beside", angle])
	if main.sim.idle_penalty(t):
		notes.append("Not fighting back: +%d" % main.sim.idle_penalty(t))
	if main.sim.position_penalty(t, p):
		notes.append("It has your flank")
	if p.has_gun() and main.sim.in_cover(p, t):
		notes.append("Cover halves your Spike")
	var blocked := main.sim.blocked_reason(p, t, p.reach())
	if blocked and main.engaged:
		notes.append(blocked)
	return notes


## Every number behind a fight, for those who want them.
func _target_details(p: SimActor, t: SimActor, mine: Dictionary, theirs: Dictionary) -> Array[String]:
	var lines: Array[String] = ["", "%s: damage %d-%d, armor value %d" % [t.weapon_name(), t.weapon_value(), t.swing_most(), t.armor_value()]]
	if mine.blast or theirs.blast:
		lines.append("From afar: %s" % ", ".join([("your Spike about %.0f" % mine.blast) if mine.blast else "", ("its shot about %.0f" % theirs.blast) if theirs.blast else ""].filter(func(x: String) -> bool: return x != "")))
	var drone := Drone.of(main.sim, p)
	if drone:
		var its := Forecast.attack(drone, t, main.sim.defense_change(drone, t))
		mine.time = 1.0 / (1.0 / float(mine.time) + 1.0 / float(its.time))
		lines.append("Drone: %.0f%% to hit, %.0f to %.0f%s" % [its.hit, its.low, its.high, ". It is after your drone" if t.target_id == drone.id else ""])
	lines.append("One against one you win in about %s and lose in %s" % [Ui.seconds(mine.time), Ui.seconds(theirs.time)])
	var rate := 0.0
	var count := 0
	for e in main.sim.actors:
		if e.team == 1 and e.mind == SimActor.Mind.CHASE and e.target_id == p.id:
			rate += 1.0 / float(Forecast.attack(e, p, main.sim.defense_change(e, p)).time)
			count += 1
	if count > 1:
		lines.append("Against all %d chasing you, you lose in %s" % [count, Ui.seconds(1.0 / rate if rate > 0.0 else INF)])
	return lines


## Buffs and debuffs, with Barrier among them.
func _effects_of(a: SimActor) -> Array:
	var out: Array = a.buffs.duplicate()
	if a.barrier > 0.0:
		var b := Buff.new()
		b.routine = "barrier"
		b.power = a.barrier_armor()
		b.ticks_left = int(a.barrier / Simulation.DT)
		out.append(b)
	return out


## The same with healing sickness, which is nothing the spell warnings should count down.
func _shown_effects(a: SimActor) -> Array:
	var out := _effects_of(a)
	if a.sickness > 0:
		out.append(EffectTile.sickness(a))
	return out


func _update_keys(p: SimActor) -> void:
	for i in key_buttons.size():
		var action := main.bar[i]
		var note := ""
		var wait := 0.0
		var can := true
		var about := "Empty"
		if DronePanel.ABOUT.has(action):
			can = Drone.of(main.sim, p) != null or action.trim_prefix("drone_") in Drone.STANCES + ["quiet", "pull"]
			wait = int(p.cooldowns.get(action, 0)) * Simulation.DT
			about = main.action_name(action) + "\n" + DronePanel.ABOUT[action]
		elif GameData.routines.has(action):
			var def: Dictionary = GameData.routines[action]
			var cost := main.sim.blast_cost(p) if action == "blast" else p.charge_cost(action)
			about = "\n".join([main.action_name(action), Ui.fold(SkillText.about(p, action), 60), SkillText.now(p, action), SkillText.price(p, action)].filter(func(l: String) -> bool: return l != ""))
			can = p.endurance >= p.endurance_cost(action) if def.has("endurance") else p.charge >= cost
			wait = maxi(int(p.cooldowns.get(action, 0)), p.move_wait if Spells.paused(p, action) else 0) * Simulation.DT
			if not p.can_use(action):
				can = false
				about += "\nYou have not learned this yet"
			elif action == "sneak":
				note = "on" if p.sneaking else ""
			elif action == "drone" and Drone.of(main.sim, p):
				var mate := Drone.of(main.sim, p)
				note = "%d%%" % ceili(100.0 * mate.hp / mate.health_max)
				can = true
			elif action == "blast" and not p.has_gun():
				can = false
		elif action.begins_with("use_"):
			var kind := action.trim_prefix("use_")
			var mine: String = main.picked.get(kind, "")
			var left := main.supply_left(mine) if mine else Item.total(p.pack, func(x: Item) -> bool: return x.is_supply() and x.def().use == kind)
			var one := main.supply(kind)
			note = str(left)
			can = left > 0
			var clock := "ghost" if kind.begins_with("ghost_") else "supply"
			wait = p.cooldowns[clock] * Simulation.DT if p.cooldowns.has(clock) else 0.0
			about = "%s: %s" % [one.title(), one.does()] if one else "No %s left" % (GameMain.supply_name(mine) if mine else main.action_name(action))
			about += "\nIt uses only this kind, and the number is how many you have" if mine else "\nIt uses the biggest you have first. The number counts every size"
			if clock == "ghost":
				about += "\nOn you, or on the friend you have targeted"
			about += "\nRight-click to pick which one it uses"
		elif action == "toggle_mend":
			note = "slow" if p.mend_as_regen else "now"
			can = main.sim.can_switch_mend(p)
			about = "Mend heals %s. %s" % ["over time" if p.mend_as_regen else "at once", "Press to switch" if can else "You can only switch on safe ground"]
		elif action:
			about = {"refresh": "Cast all your buffs again, one after another. Walking calls off the rest", "use": "Take loot, talk, read, open, go through", "repair_all": "Repair everything you wear and carry", "swap_set": "Change all your gear to your other set. The gear window shows what it wears"}.get(action, main.action_name(action))
		key_buttons[i].show_action(action, main.action_name(action) if action else "", note, wait, can, about + "\nRight-click to choose what it does, its key, and the size of the hotbar. Drag it onto another to swap them")

# --- The two logs -----------------------------------------------------------

func add_event(e: Dictionary) -> void:
	if e.type == "strike" and e.actor == main.player_id and e.left == 0:
		strike_banner.show_for(e.name, e.tenths)
	if e.type == "shrine" and e.actor == main.player_id:
		strike_banner.show_shrine(e.name, e.detail)
		main.shrine_view.flare(1.4)
	if e.type == "red_door" and e.actor == main.player_id and main.shrine_view:
		main.shrine_view.flare(0.5 if e.known else 1.0)
		if not e.known:
			strike_banner.show_red_door()
	if e.type == "site_done" and e.actor == main.player_id:
		strike_banner.show_site(e.name, e.tenths, e.seconds)
	if e.type == "quest" and e.actor == main.player_id and str(e.text).begins_with("Beacon lit: "):
		strike_banner.show_beacon(str(e.text).trim_prefix("Beacon lit: ").get_slice(", +", 0), str(e.detail).replace(", ", "   "))
	if e.type == "quest" and e.actor == main.player_id and e.has("ends"):
		strike_banner.show_quest(Quests.quest(e.ends).name, str(e.detail))
	var d := LogFormat.describe(e, main.player_id)
	if d.is_empty():
		return
	var kind := LogFormat.group(e)
	var lines := combat if LogFormat.COMBAT.has(kind) else messages
	if e.type != "rejected" or d[0] != lines.last_line:
		lines.add(d[0], d[1], COLORS[d[2]], kind)
		if kind in ["Talk", "Quests"] and not messages.visible:
			_light_tabs(true)
