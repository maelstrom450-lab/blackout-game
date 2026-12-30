class_name FeedbackWindow
extends HudWindow
## Write what is wrong, or what you would like. The game adds a picture, where you are, what you wear and the last of the log.

const WIDE := 520.0

var main: GameMain
var words: TextEdit
var send: Button
var _picture: Image  # as the screen was before this opened
var _show: TextureRect
var _with: CheckBox
var _collect: CheckBox
var _state: Label
var _again := 0.0


func _init() -> void:
	setup_popup("feedback", Vector2(322, 122))
	visible = false


func _ready() -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	var top := Ui.row(v)
	grab_by(top)
	Ui.label(top, "Feedback", 19, Ui.GOLD).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Ui.button(top, "Close", hide)
	words = TextEdit.new()
	words.placeholder_text = "What is wrong, or what would you like?"
	words.custom_minimum_size = Vector2(WIDE, 130)
	words.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	words.add_theme_font_size_override("font_size", 14)
	words.gui_input.connect(_on_key)
	words.text_changed.connect(_show_state)
	v.add_child(words)
	var row := Ui.row(v, 10)
	_show = TextureRect.new()
	_show.custom_minimum_size = Vector2(192, 108)
	_show.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_show.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(_show)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(side)
	_with = _tick(side, "With this picture")
	_with.button_pressed = true
	_with.toggled.connect(func(on: bool) -> void: _show.modulate.a = 1.0 if on else 0.25)
	_note(side, "Goes along by itself: version, place, your stats, gear and effects, and the last lines of the log, without what people said. The picture shows all that was on your screen.")
	var last := Ui.row(v)
	_state = _note(last, "")
	_state.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	send = Ui.button(last, "Send", _on_send)
	send.custom_minimum_size = Vector2(90, 32)
	_collect = _tick(v, "Collect the feedback of everyone I play with")
	_collect.tooltip_text = "For whoever works on the game. Their notes come to this computer while you play together."
	_collect.set_pressed_no_signal(Feedback.collects())
	_collect.toggled.connect(func(on: bool) -> void:
		Feedback.set_collects(on)
		main.net.feedback.look_again()
		_show_state())
	Ui.button(v, "Open the folder with the notes", func() -> void:
		DirAccess.make_dir_recursive_absolute(Feedback.folder)
		OS.shell_open(ProjectSettings.globalize_path(Feedback.folder)))


func _tick(parent: Node, text: String) -> CheckBox:
	var b := CheckBox.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_color_override("checkbox_unchecked_color", Color("9fb6c6"))  # the empty box is too dark to see otherwise
	b.add_theme_font_size_override("font_size", 14)
	parent.add_child(b)
	return b


func _note(parent: Node, text: String) -> Label:
	var l := Ui.label(parent, text, 13, Ui.DIM)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## Remembers the screen as it is now. Call it before the window opens.
func look() -> void:
	_picture = null
	if DisplayServer.get_name() != "headless":
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		_picture = get_viewport().get_texture().get_image()
	_show.texture = ImageTexture.create_from_image(_picture) if _picture else null


func begin() -> void:
	_show_state()
	words.grab_focus()


func refresh() -> void:
	_again -= 0.1
	if visible and _again <= 0.0:
		_again = 1.0
		_show_state()


func _show_state() -> void:
	send.disabled = words.text.strip_edges() == ""
	if words.text.length() > Feedback.LONGEST:
		_state.text = "%d letters too many" % (words.text.length() - Feedback.LONGEST)
		send.disabled = true
		return
	if Feedback.collects():
		_state.text = "You collect: notes land in the folder on this computer."
		return
	var left := Feedback.waiting().size()
	_state.text = "It goes to the makers of the game over the internet.%s" % ("" if left == 0 else " %d waiting." % left)


func _on_key(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		words.accept_event()
		hide()


func _on_send() -> void:
	var text := words.text.strip_edges()
	if text == "":
		return
	var p := main.player()
	var note := {"id": Feedback.new_id(), "name": p.display_name.left(24), "words": text, "facts": facts(main),
		"picture": Feedback.jpg(_picture) if _with.button_pressed else PackedByteArray()}
	if not Feedback.write(note):
		_state.text = "It couldn't be saved. Is the disk full?"
		return
	main.net.feedback.look_again()
	main.mailbox.look_again()
	words.clear()
	hide()
	main.hud.add_event({"type": "info", "text": "Thank you! Your feedback is saved%s" % ("" if Feedback.collects() else ", and is on its way")})


## Everything one would ask back about.
static func facts(main: GameMain) -> String:
	var p := main.player()
	var sim := main.sim
	var out: Array[String] = ["%s, %s" % [Net.version_name(), Time.get_datetime_string_from_system(false, true)],
		"%s, %s, %s" % [p.display_name, p.class_title(), GameData.rank_names[p.rank()]],
		"%s (%s) at %.1f, %.1f. %s, %d frames a second" % [sim.arena.data.name, sim.arena.map_id, p.pos.x, p.pos.y, ["Alone", "Hosting", "In a friend's game"][main.net.mode], Engine.get_frames_per_second()],
		"Health %d/%d, Charge %d/%d, Endurance %d/%d, in a fight: %s, fights back: %s" % [p.hp, p.health_max, p.charge, p.charge_max, p.endurance, p.endurance_max, "yes" if p.combat_ticks > 0 else "no", "yes" if p.fight_back else "no"],
		"Attributes: " + _list(p.attributes, p), "Skills: " + _list(p.skills, p)]
	for slot: String in p.worn:
		if p.worn[slot]:
			var i: Item = p.worn[slot]
			out.append("%s: %s, %s %s" % [slot, i.title(), str(i.condition().name).to_lower(), i.mods if i.mods else ""])
	if p.buffs:
		out.append("Effects: " + ", ".join(p.buffs.map(func(b: Buff) -> String: return "%s %d (%d s)" % [GameData.stat_name(b.routine), b.power, b.ticks_left * Simulation.DT])))
	if p.sickness:
		out.append("Healing sickness: %d" % p.sickness)
	var t := sim.find(main.selected_id)
	if t:
		out.append("Target: %s, %s, health %d/%d" % [t.display_name, GameData.rank_names[t.rank()], t.hp, t.health_max])
	var quests := p.quests.keys()
	if quests:
		out.append("Quests: " + ", ".join(quests.map(func(q: Variant) -> String: return str(q))))
	for lines: Array in [["Combat", main.hud.combat], ["Messages", main.hud.messages]]:
		out.append("\n%s, oldest first:" % lines[0])
		out.append_array(lines[1].last(Feedback.LINES))
	return "\n".join(out).left(40000)


static func _list(stats: Dictionary, p: SimActor) -> String:
	return ", ".join(stats.keys().map(func(s: String) -> String: return "%s %d/%d" % [GameData.stat_name(s), p.stat_base(s), p.skill_total(s) if p.skills.has(s) else p.attribute_total(s)]))
