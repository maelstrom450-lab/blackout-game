class_name StartMenu
extends CanvasLayer
## The title screen: carry on, pick a saved character, make a new one, or change how one looks.

const GOLD := Color("ffd27a")
const WORD := "red door"  # typed as a name, it opens the way to a Paragon

var main: GameMain
var name_edit: LineEdit
var origin := ""
var _center: CenterContainer
var _create: Button
var _cards: Dictionary = {}
var _stage: LookStage
var _face: Dictionary = {}
var _bare := false  # the helmet comes off while you pick what is under it
var _touched := false  # someone who has picked a face keeps it when they change class
var _rows: VBoxContainer
var _updater := Updater.new()
var _on_title := false
var _draft := ""  # feedback begun and left
var _filling: ProgressBar  # how far the download is
const SHOWS := {"bruiser": "warcry", "operator": "overclock", "breaker": "barrier"}


func _ready() -> void:
	_stage = LookStage.new()
	add_child(_stage)
	_center = CenterContainer.new()
	_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_center.anchor_left = 0.4
	_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_center)
	add_child(_updater)
	_updater.changed.connect(_on_update)
	show_title()


func _process(_delta: float) -> void:
	if _filling:
		_filling.value = _updater.progress()


## The button appears without moving you off the page you are on.
func _on_update() -> void:
	if _updater.state == Updater.State.FOUND:
		if _on_title:
			show_title()
	else:
		show_update()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		show_title()


func _page(width: float) -> VBoxContainer:
	for child in _center.get_children():
		_center.remove_child(child)
		child.queue_free()
	name_edit = null
	_filling = null
	_on_title = false
	_stage.close = false
	_center.anchor_top = 0.2 if width > 600 else 0.0  # a wide page stays below the name of the game
	var page := Ui.plate(_center)
	page.custom_minimum_size.x = width
	page.add_theme_constant_override("separation", 10)
	return page


func _big(parent: Node, text: String, action: Callable) -> Button:
	var b := Ui.button(parent, text, action)
	b.custom_minimum_size.y = 46
	b.add_theme_font_size_override("font_size", 18)
	return b


## The three classes side by side, for those who have nobody yet.
func _show_classes() -> void:
	var all: Array[SimActor] = []
	for key: String in GameData.origins:
		if not GameData.origins[key].has("hidden"):
			all.append(ActorFactory.player(key))
	_stage.present(all, true)


func show_title() -> void:
	_updater.cancel()
	var saves := SaveGame.list()
	var page := _page(420)
	_on_title = true
	var test := Ui.label(page, "TEST VERSION " + Net.number(), 20, GOLD)
	test.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var means := Ui.label(page, "Expect bugs, and things that still change. Tell us what you think!", 13, Ui.DIM)
	means.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _updater.state == Updater.State.FOUND:
		var update := _big(page, "Update the game", show_update)
		update.add_theme_color_override("font_color", GOLD)
	if saves:
		var all: Array[SimActor] = []
		for s in saves.slice(0, LookStage.SPOTS.size()):
			all.append(SaveGame.unpack_actor(s.data.actor))
		_stage.present(all)
	else:
		_show_classes()
	if saves:
		var last: Dictionary = saves[0]
		_big(page, "Continue", func() -> void: main.begin(last.data, last.id))
		var who := Ui.label(page, "%s, %s" % [last.data.actor.name, describe(last.data.actor)], 14, Ui.DIM)
		who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_big(page, "Characters", show_characters)
	_big(page, "New character", show_create)
	var sound := Sounds.mute_button(page)
	sound.custom_minimum_size.y = 46
	sound.add_theme_font_size_override("font_size", 18)
	for b: Button in [Screen.button(page), Graphics.button(page, main)]:
		b.custom_minimum_size.y = 46
		b.add_theme_font_size_override("font_size", 18)
	var extras := Ui.row(page, 10)
	for entry: Array in [["Patch notes", show_patch_notes], ["Watch the opening", func() -> void: Opening.play(main)]]:
		var b := _big(extras, entry[0], entry[1])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if entry[0] == "Patch notes" and PatchNotes.has_new():
			b.add_theme_color_override("font_color", GOLD)
	_big(page, "Send feedback", show_feedback)
	_big(page, "Quit", func() -> void: get_tree().quit())
	var credit := Ui.label(page, "Combat rules and numbers from The Last Gate, built on the Mercenaries of Astonia engine by Daniel Brockhaus. Free to play, never for sale.", 13)
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var version := Ui.label(page, Net.version_name(), 13, Ui.DIM)
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	version.tooltip_text = "To play together, everyone needs the same version"
	version.mouse_filter = Control.MOUSE_FILTER_PASS


func show_patch_notes() -> void:
	var page := _page(620)
	Ui.label(page, "Patch notes", 28, GOLD)
	PatchNotes.fill(PatchNotes.scroller(page, 460))
	_big(page, "Back", show_title)


## The same note as in the game, without a picture: there is nothing to see yet.
func show_feedback() -> void:
	var page := _page(560)
	Ui.label(page, "Feedback", 28, GOLD)
	var words := TextEdit.new()
	words.text = _draft
	words.placeholder_text = "What is wrong, or what would you like?"
	words.custom_minimum_size.y = 180
	words.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	words.add_theme_font_size_override("font_size", 15)
	page.add_child(words)
	var state := _wrapped(page, "It goes to the makers of the game over the internet, with the version and your last character's name. To add a picture, send it while you play: F2, or Esc and Send feedback.", 14, Ui.DIM)
	var foot := Ui.row(page, 10)
	_big(foot, "Back", show_title)
	var send := _big(foot, "Send", func() -> void:
		var saves := SaveGame.list()
		var who: String = saves[0].data.actor.name if saves else "Someone"
		if not Feedback.write({"id": Feedback.new_id(), "name": who.left(24), "words": words.text.strip_edges(), "facts": "%s, %s\nFrom the title screen" % [Net.version_name(), Time.get_datetime_string_from_system(false, true)], "picture": PackedByteArray()}):
			state.text = "It couldn't be saved. Is the disk full?"
			return
		_draft = ""
		main.mailbox.look_again()
		var thanks := _page(420)
		Ui.label(thanks, "Thank you!", 28, GOLD)
		_big(thanks, "Back", show_title))
	send.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var check := func() -> void:
		_draft = words.text
		var over := words.text.length() - Feedback.LONGEST
		send.disabled = over > 0 or words.text.strip_edges() == ""
		send.text = "Send" if over <= 0 else "%d letters too many" % over
	words.text_changed.connect(check)
	check.call()
	words.grab_focus()


## What the newer version brings, and the download itself.
func show_update() -> void:
	var page := _page(560)
	Ui.label(page, "A newer version is ready", 28, GOLD)
	Ui.label(page, "From %s. Your characters stay as they are." % _updater.news.day, 14, Ui.DIM)
	if _updater.notes() != "":
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size.y = 300
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		page.add_child(scroll)
		_wrapped(scroll, _updater.notes(), 15, Color.WHITE).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	match _updater.state:
		Updater.State.LOADING:
			_filling = Ui.bar(page, GOLD, 24)
			_filling.max_value = 1.0
			_filling.step = 0.0
			_wrapped(page, "Downloading. The game restarts by itself when it is done.", 14, Ui.DIM)
			_big(page, "Cancel", show_title)
			return
		Updater.State.DONE:
			Ui.label(page, "Restarting...", 18)
			return
		Updater.State.FAILED:
			_wrapped(page, _updater.trouble, 15, Ui.BAD)
	if _updater.needs_all():
		_wrapped(page, "This one is bigger than usual, so it needs the whole game. Download Blackout.zip, close the game, and unzip it over your Blackout folder.", 15, GOLD)
	var foot := Ui.row(page, 10)
	_big(foot, "Not now", show_title)
	var go: Button
	if _updater.needs_all():
		go = _big(foot, "Open the download page", func() -> void: OS.shell_open(_updater.page()))
	else:
		go = _big(foot, "Update and restart (%s)" % _updater.size_text(), _updater.fetch)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _wrapped(parent: Node, text: String, size: int, color: Color) -> Label:
	var l := Ui.label(parent, text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func describe(a: Dictionary) -> String:
	@warning_ignore("integer_division")
	var rank: String = GameData.rank_names[Rules.rank_for_xp(int(a.xp_total) / 10)]
	return "%s, %s" % [GameData.paths[a.arch].name if GameData.paths.has(a.get("arch", "")) else GameData.origins[a.origin].name, rank]


static func played(time: float) -> String:
	var days := floori((Time.get_unix_time_from_system() - time) / 86400.0)
	return "Played in the last day" if days < 1 else "Played a day ago" if days == 1 else "Played %d days ago" % days


func show_characters() -> void:
	var saves := SaveGame.list()
	if saves.is_empty():
		show_title()
		return
	var page := _page(700)
	Ui.label(page, "Characters", 28, GOLD)
	_stage.present([SaveGame.unpack_actor(saves[0].data.actor)] as Array[SimActor])
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = minf(480.0, saves.size() * 74.0)
	page.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	for s in saves:
		var line := Ui.row(list, 10)
		line.custom_minimum_size.y = 68
		var facts := VBoxContainer.new()
		facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		facts.alignment = BoxContainer.ALIGNMENT_CENTER
		line.add_child(facts)
		var name_row := Ui.row(facts, 10)
		Ui.label(name_row, s.data.actor.name, 19)
		@warning_ignore("integer_division")
		Ui.rank(name_row, Rules.rank_for_xp(int(s.data.actor.xp_total) / 10))
		Ui.label(facts, "%s. %s" % [describe(s.data.actor), played(float(s.data.get("time", 0)))], 13, Ui.DIM)
		var point := func() -> void: _stage.present([SaveGame.unpack_actor(s.data.actor)] as Array[SimActor])
		line.mouse_filter = Control.MOUSE_FILTER_PASS
		line.mouse_entered.connect(point)
		for entry: Array in [["Play", func(_b: Button) -> void: main.begin(s.data, s.id)], ["Look", func(_b: Button) -> void: show_look(s)], ["Delete", func(b: Button) -> void: _delete(b, s.id)]]:
			var b := _big(line, entry[0], func() -> void: pass)
			b.pressed.connect((entry[1] as Callable).bind(b))
			b.mouse_entered.connect(point)
			b.custom_minimum_size.x = 90
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var foot := Ui.row(page, 10)
	_big(foot, "Back", show_title)
	_big(foot, "New character", show_create)
	_big(foot, "Open save folder", func() -> void: OS.shell_open(ProjectSettings.globalize_path(SaveGame.folder)))


## Asks once more on the same button.
func _delete(b: Button, id: String) -> void:
	if b.text == "Delete":
		b.text = "Sure?"
		b.add_theme_color_override("font_color", Ui.BAD)
		return
	SaveGame.remove(id)
	show_characters()


## Changes the face of a saved character. Nothing else in the save is touched.
func show_look(s: Dictionary) -> void:
	var a := SaveGame.unpack_actor(s.data.actor)
	_face = Looks.of(a).duplicate()
	var page := _page(560)
	Ui.label(page, "How %s looks" % a.display_name, 28, GOLD)
	_bare = false
	var update := func() -> void: _present(a)
	_look_rows(page, a.origin, update)
	_stage.close = true
	update.call()
	var foot := Ui.row(page, 10)
	_big(foot, "Back", show_characters)
	var keep := _big(foot, "Keep it", func() -> void:
		s.data.actor.face = _face.duplicate()
		if SaveGame.write(s.id, s.data):
			show_characters()
		else:
			Ui.label(page, "Saving failed. Nothing has changed.", 14, Ui.BAD))
	keep.size_flags_horizontal = Control.SIZE_EXPAND_FILL


## Close up, nobody holds a weapon in front of their face.
func _present(a: SimActor) -> void:
	var shown := a.copy()
	shown.face = _face.duplicate()
	if _bare:
		shown.face.hat = false
	if _stage.close:
		shown.worn.erase("main")
		shown.worn.erase("off")
	_stage.present([shown] as Array[SimActor])


## One line for each thing you can pick. Colors are swatches, the rest goes round with < and >.
func _look_rows(page: VBoxContainer, of: String, changed: Callable) -> void:
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 6)
	page.add_child(_rows)
	_fill_rows(of, changed)


func _fill_rows(of: String, changed: Callable) -> void:
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	var pick := func(part: String, value: Variant) -> void:
		_face[part] = value
		_touched = true
		_bare = part != "hat"
		_stage.close = true
		_fill_rows(of, changed)
		changed.call()
	for part: Array in [["skin", "Skin", Looks.SKINS], ["hair", "Hair", Looks.HAIR], ["hair_color", "Hair color", Looks.DYES], ["eyes", "Eyes", Looks.EYES], ["face", "Face", Looks.FACE], ["hat", "Headgear", {true: "Shown", false: "Hidden"}]]:
		var row := Ui.row(_rows, 6)
		row.custom_minimum_size.y = 32
		var title := Ui.label(row, part[1], 15, Ui.DIM)
		title.custom_minimum_size.x = 110
		title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if part[2] is Array:
			for i in (part[2] as Array).size():
				var b := Ui.button(row, "", pick.bind(part[0], i))
				b.custom_minimum_size = Vector2(30, 30)
				for state: String in ["normal", "hover", "pressed"]:
					var box := StyleBoxFlat.new()
					box.bg_color = part[2][i]
					box.set_corner_radius_all(3)
					box.border_color = GOLD if int(_face[part[0]]) == i else Color.WHITE if state == "hover" else Color("0d1116")
					box.set_border_width_all(3 if int(_face[part[0]]) == i else 1)
					b.add_theme_stylebox_override(state, box)
			continue
		var keys: Array = (part[2] as Dictionary).keys()
		var at := keys.find(_face[part[0]])
		for step: int in [-1, 0, 1]:
			if step == 0:
				var value := Ui.label(row, part[2][keys[at]], 16)
				value.custom_minimum_size.x = 170
				value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				value.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				continue
			var b := Ui.button(row, "<" if step < 0 else ">", pick.bind(part[0], keys[posmod(at + step, keys.size())]))
			b.custom_minimum_size = Vector2(40, 30)
	var foot := Ui.row(_rows, 6)
	for choice: Array in [["Surprise me", func() -> void: _face = Looks.random(of)], ["The usual", func() -> void: _face = Looks.usual(of, "")]]:
		var b := Ui.button(foot, choice[0], func() -> void:
			(choice[1] as Callable).call()
			_touched = choice[0] == "Surprise me"
			_bare = true
			_stage.close = true
			_fill_rows(of, changed)
			changed.call())
		b.custom_minimum_size = Vector2(130, 30)


func show_create() -> void:
	origin = ""
	_cards.clear()
	_touched = false
	_face = {}
	_show_classes()
	var page := _page(840)
	Ui.label(page, "New character", 28, GOLD)
	Ui.label(page, "Name", 15, Ui.DIM)
	name_edit = LineEdit.new()
	name_edit.max_length = 20
	name_edit.placeholder_text = "What do they call you?"
	name_edit.add_theme_font_size_override("font_size", 18)
	name_edit.text_changed.connect(func(t: String) -> void:
		if t.strip_edges().to_lower() == WORD:
			_secret()
		_refresh())
	name_edit.text_submitted.connect(func(_t: String) -> void: _make())
	page.add_child(name_edit)
	Ui.label(page, "Class", 15, Ui.DIM)
	var cards := Ui.row(page, 10)
	for key: String in GameData.origins:
		var def: Dictionary = GameData.origins[key]
		if def.has("hidden"):
			continue
		var column := Ui.panel(cards)
		column.custom_minimum_size = Vector2(262, 150)
		_cards[key] = _big(column, def.name, func() -> void:
			origin = key
			if not _touched:
				_face = Looks.usual(key, "")
			_fill_rows(key, _show_new)
			_stage.close = false
			_bare = false
			_show_new()
			_stage.show_off(SHOWS[key])
			_refresh())
		var gear: Array = def.gear.map(func(f: String) -> String: return GameData.gear.families[f].name)
		for text: String in [def.text, "Starts with: " + ", ".join(gear)]:
			var about := Ui.label(column, text, 14, Color.WHITE if text == def.text else Ui.DIM)
			about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			about.custom_minimum_size.x = 248
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 6)
	page.add_child(_rows)
	var foot := Ui.row(page, 10)
	_big(foot, "Back", show_title)
	_create = _big(foot, "Create", _make)
	_create.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_refresh()
	name_edit.grab_focus()


## The hidden way: a Paragon from the first rank, without the Cold Sites and the Gatekeeper.
func _secret() -> void:
	name_edit.clear()
	if _cards.has("paragon"):
		return
	var row := Ui.row(_rows.get_parent(), 12)
	_rows.get_parent().move_child(row, _rows.get_index())
	var pick := func() -> void:
		origin = "paragon"
		if not _touched:
			_face = Looks.usual("paragon", "")
		_fill_rows("paragon", _show_new)
		_stage.close = false
		_bare = false
		_show_new()
		_refresh()
	_cards.paragon = Ui.button(row, "Paragon", pick)
	(_cards.paragon as Button).custom_minimum_size = Vector2(262, 32)
	(_cards.paragon as Button).add_theme_font_size_override("font_size", 18)
	Ui.label(row, "The red door knows you. " + str(GameData.origins.paragon.text), 14, ShrineView.RED.lightened(0.35)).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pick.call()


func _show_new() -> void:
	_present(ActorFactory.player(origin))


func _refresh() -> void:
	for key: String in _cards:
		(_cards[key] as Button).add_theme_color_override("font_color", GOLD if key == origin else Color.WHITE)
		(_cards[key] as Button).text = ("> %s <" if key == origin else "%s") % GameData.origins[key].name
	var named := name_edit.text.strip_edges() != ""
	_create.disabled = origin == "" or not named
	_create.text = "Create" if not _create.disabled else "Pick a class" if named else "Type a name"


func _make() -> void:
	if not _create.disabled:
		var data := {"origin": origin, "name": name_edit.text.strip_edges(), "face": _face.duplicate()}
		name_edit.release_focus()
		Opening.play(main, func() -> void: main.begin(data, SaveGame.new_id()))
