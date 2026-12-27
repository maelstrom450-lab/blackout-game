class_name Ui
extends RefCounted
## Small builders shared by every panel.

const DIM := Color("9aa3ad")
const GOLD := Color("ffd27a")
const LIGHT := Color("3fc8e8")  # the line of light on every panel
const GOOD := Color("7bd88f")
const BAD := Color("f07a68")


static var _font: SystemFont


## One look for everything: a narrow technical typeface that every Windows 10 and 11 has, thin scroll bars, dark tooltips.
static func dress() -> void:
	if _font:
		return
	_font = SystemFont.new()
	_font.font_names = PackedStringArray(["Bahnschrift", "Segoe UI", "Noto Sans"])
	ThemeDB.fallback_font = _font
	var theme := ThemeDB.get_default_theme()
	theme.default_font = _font
	theme.set_stylebox("panel", "TooltipPanel", style(0.98))
	theme.set_stylebox("panel", "PopupMenu", style(0.98))
	for bar_: String in ["VScrollBar", "HScrollBar"]:
		for part: Array in [["scroll", Color("0f1822")], ["grabber", Color("4a7d9a")], ["grabber_highlight", Color("6fb4d4")], ["grabber_pressed", LIGHT]]:
			var s := StyleBoxFlat.new()
			s.bg_color = part[1]
			s.set_corner_radius_all(2)
			s.set_content_margin_all(4)
			theme.set_stylebox(part[0], bar_, s)
	var line := StyleBoxLine.new()
	line.color = Color("2a3a4a")
	theme.set_stylebox("separator", "HSeparator", line)
	for state: String in ["normal", "focus", "read_only"]:
		theme.set_stylebox(state, "LineEdit", NeonFrame.make(Color("0a0f15"), Color("0e151d"), LIGHT.darkened(0.3) if state == "focus" else Color("2f4152"), 5.0, 7.0))


static func style(alpha := 0.93) -> StyleBox:
	return NeonFrame.make(Color("121b26", alpha), Color("090d13", alpha), Color("27384a"), 10.0, 7.0, LIGHT)


## A card inside a window: quieter, without the line of light.
static func card() -> StyleBox:
	return NeonFrame.make(Color("172331", 0.85), Color("101822", 0.85), Color("263646"), 7.0, 8.0)


## The top row of a window, with its name and a button to close it.
static func heading(parent: Node, title: String, close: Callable) -> HBoxContainer:
	var top := row(parent, 6)
	label(top, title, 19, GOLD).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button(top, "Close", close)
	return top


static func plate(parent: Node) -> VBoxContainer:
	var v := panel(parent)
	(v.get_parent() as PanelContainer).add_theme_stylebox_override("panel", style(0.97))
	return v


static func panel(parent: Node) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", card())
	parent.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	p.add_child(v)
	return v


static func row(parent: Node, gap := 4) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	parent.add_child(h)
	return h


static func label(parent: Node, text: String, size := 13, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


## The insignia of a rank, or of a range of ranks.
static func rank(parent: Node, from: int, to := -1, color := Color("ffd27a"), height := 18) -> TextureRect:
	var t := TextureRect.new()
	t.texture = RankMark.icon(from, to, height)
	t.modulate = color
	t.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t


## Puts the insignia of a place's ranks at the right end of a button, in the color of its danger to you.
static func rank_button(b: Button, map: String, your_rank: int) -> void:
	var color := Threat.COLORS[Threat.of_place(your_rank, map)]
	b.add_theme_color_override("font_color", color)
	var marks := Threat.marks(map)
	if marks.is_empty():
		return
	b.icon = RankMark.icon(marks[0], marks[1])
	b.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_color_override("icon_%s_color" % state, color)
	b.add_theme_color_override("icon_disabled_color", Color(color, 0.5))


static func button(parent: Node, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 13)
	b.pressed.connect(action)
	dress_button(b, 5.0)
	parent.add_child(b)
	return b


static func dress_button(b: Button, corner: float) -> void:
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var look: Array = {"normal": ["22384b", "182836", "36546b"], "hover": ["2f5872", "21404f", "3fc8e8"], "pressed": ["14222e", "1b3040", "3fc8e8"], "disabled": ["141b23", "10161d", "222c37"]}[state]
		var s := NeonFrame.make(Color(str(look[0])), Color(str(look[1])), Color(str(look[2])), corner, 3.0)
		s.content_margin_left = 8
		s.content_margin_right = 8
		b.add_theme_stylebox_override(state, s)


static func options(parent: Node, items: Array) -> OptionButton:
	var o := OptionButton.new()
	for i: String in items:
		o.add_item(i)
	o.focus_mode = Control.FOCUS_NONE
	o.add_theme_font_size_override("font_size", 13)
	parent.add_child(o)
	return o


static func bar(parent: Node, color: Color, height := 19.0) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size.y = height
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.step = 0.01
	paint_bar(b, color)
	b.add_theme_stylebox_override("background", NeonFrame.make(Color("0a0e13"), Color("131b24"), Color("2a3a4a"), 4.0, 0.0))
	parent.add_child(b)
	var l := label(b, "", 12)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	return b


static func paint_bar(b: ProgressBar, color: Color) -> void:
	if b.get_meta("color", Color.BLACK) != color:
		b.set_meta("color", color)
		b.add_theme_stylebox_override("fill", NeonFrame.make(color.lightened(0.16), color.darkened(0.22), Color(0, 0, 0, 0), 4.0, 0.0))


static func set_bar(b: ProgressBar, value: float, top: float, text: String) -> void:
	b.max_value = maxf(top, 0.01)
	b.value = value
	(b.get_child(0) as Label).text = text


static func seconds(t: float) -> String:
	return "%.1f s" % t if is_finite(t) else "never"


## Puts a floating box next to something, on the side with room, and never off the screen.
static func beside(box: Control, what: Rect2, below := false) -> void:
	var screen := box.get_viewport_rect().size
	var at := Vector2(what.position.x, what.end.y + 6) if below else Vector2(what.end.x + 6, what.position.y)
	var axis := 1 if below else 0
	if at[axis] + box.size[axis] > screen[axis] - 8 and what.position[axis] - 6 - box.size[axis] >= 8:
		at[axis] = what.position[axis] - 6 - box.size[axis]
	box.position = at.clamp(Vector2(8, 8), (screen - box.size - Vector2(8, 8)).max(Vector2(8, 8)))


## A floating box for hover details. It never catches the mouse.
static func popup(parent: Node, width: float) -> RichTextLabel:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style(0.98))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.visible = false
	p.z_index = 50
	parent.add_child(p)
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = true
	l.scroll_active = false
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("normal_font_size", 13)
	l.add_theme_constant_override("line_separation", 2)
	l.custom_minimum_size.x = width
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.add_child(l)
	return l


## Text in a color, for those boxes.
static func ink(text: String, color: Color) -> String:
	return "[color=#%s]%s[/color]" % [color.to_html(false), text]


## The same text without its colors, for places that can't show them.
## Breaks a long text into lines, for the plain tooltips that would run off the screen.
static func fold(text: String, wide: int) -> String:
	var lines: Array[String] = [""]
	for word in text.split(" "):
		if lines[-1] and lines[-1].length() + word.length() >= wide:
			lines.append("")
		lines[-1] += (" " if lines[-1] else "") + word
	return "\n".join(lines)


static func plain(text: String) -> String:
	return RegEx.create_from_string("\\[/?color[^\\]]*\\]").sub(text, "", true)
