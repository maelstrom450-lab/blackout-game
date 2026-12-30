class_name PatchNotes
extends HudWindow
## What changed in every release, newest first. The title screen shows the same list.
## publish.ps1 adds each release to data/releases.json, and pack.ps1 the one it is making.

const WIDE := 520.0

var main: GameMain
var _list: VBoxContainer


func _init() -> void:
	setup_popup("notes", Vector2(322, 122))
	visible = false


func _ready() -> void:
	var v := VBoxContainer.new()
	add_child(v)
	var top := Ui.row(v)
	grab_by(top)
	Ui.label(top, "Patch notes", 19, Ui.GOLD).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Ui.button(top, "Close", hide)
	_list = scroller(v, 460)
	visibility_changed.connect(func() -> void:
		if visible:
			fill(_list))


## The notes don't change while you play.
func refresh() -> void:
	pass


## A list that scrolls, `high` tall.
static func scroller(parent: Node, high: float) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(WIDE + 14, high)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	return list


static func all() -> Array:
	return Updater.releases(GameData.read("releases"))


## The newest release whose notes were opened on this computer.
static func _seen() -> float:
	var file := ConfigFile.new()
	file.load(Sounds.settings)
	var kept: Variant = file.get_value("view", "notes_seen", 0.0)
	return kept if kept is float else 0.0


static func has_new() -> bool:
	var list := all()
	return not list.is_empty() and list[0].number > _seen()


## Writes the whole list and remembers that you have seen it. What came since your last look is gold.
static func fill(list: VBoxContainer) -> void:
	for c in list.get_children():
		c.queue_free()
	var releases := all()
	var seen := _seen()
	var told := {}  # a line that went out twice only counts for the first time
	var lines := {}
	for i in range(releases.size() - 1, -1, -1):
		var own: Array[String] = []
		var heading := ""
		for line: String in (releases[i].notes as String).split("\n", false):
			if is_heading(line):
				heading = line  # only shown with something under it
				continue
			if not told.has(line):
				if heading:
					own.append(heading)
					heading = ""
				own.append(line)
			told[line] = true
		lines[i] = own
	var title := ""
	for i in releases.size():
		if lines[i].is_empty():
			continue
		var fresh: bool = releases[i].number > seen if seen > 0.0 else i == 0
		var own_title := day_name(releases[i].day) + ("   New" if fresh else "")
		if own_title != title:  # several on one day share it
			if title:
				Ui.label(list, "", 4)
			Ui.label(list, own_title, 16, Ui.GOLD if fresh else Color("8fc4e8"))
		title = own_title
		for line: String in lines[i]:
			var l := Ui.label(list, line, 15 if is_heading(line) else 14, Color("8fc4e8") if is_heading(line) else Color("d6dee5"))
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = WIDE
	if not releases.is_empty() and releases[0].number > seen:
		var file := ConfigFile.new()
		file.load(Sounds.settings)
		file.set_value("view", "notes_seen", float(releases[0].number))
		file.save(Sounds.settings)


## New, Areas, Balance, Fixes: a line that is not a point in a list.
static func is_heading(line: String) -> bool:
	return not line.begins_with("•") and not line.begins_with(" ")


## "2026-12-27" as "December 27, 2026".
static func day_name(day: String) -> String:
	var parts := day.split("-")
	if parts.size() != 3 or int(parts[1]) < 1 or int(parts[1]) > 12:
		return day
	return "%s %d, %s" % [["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"][int(parts[1]) - 1], int(parts[2]), parts[0]]