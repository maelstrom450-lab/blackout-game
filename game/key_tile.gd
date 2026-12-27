class_name KeyTile
extends Button
## One of the keys: a picture, its letter, its name, and a shade that runs off while it recharges.

var action := ""
var letter := ""
var title := ""
var note := ""  # a count or a state, in the lower corner
var ready_in := 0.0  # seconds
var usable := true
var _lit := false
var _calls := false
var _full := 0.0  # how long the recharge was when it began


func _init(key: String, act: Callable) -> void:
	letter = key
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(61, 52)
	pressed.connect(act)
	Ui.dress_button(self, 6.0)


func show_action(what: String, name_: String, state: String, wait: float, can: bool, about: String) -> void:
	if what == action and name_ == title and state == note and is_equal_approx(wait, ready_in) and can == usable:
		return
	_full = 0.0 if wait <= 0.0 or what != action else maxf(_full, wait)
	action = what
	title = name_
	note = state
	ready_in = wait
	usable = can
	tooltip_text = about
	queue_redraw()


## A menu tile glows while its window is open, and turns gold when it wants your attention.
func light(on: bool, calls: bool) -> void:
	if on != _lit or calls != _calls:
		_lit = on
		_calls = calls
		queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	var color := ActionIcon.color_of(action) if usable else Color("5a6672")
	if action:
		ActionIcon.paint(self, action, Rect2(size.x / 2.0 - 13, 6, 26, 26), color)
		var wide := size.x - 4.0
		var points := 11
		while points > 8 and font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > wide:
			points -= 1
		draw_string(font, Vector2(2, size.y - 6), title, HORIZONTAL_ALIGNMENT_CENTER, wide, points, Color("dfe8ee") if usable else Color("6f7a85"))
	if _lit:
		draw_rect(Rect2(6, size.y - 3, size.x - 12, 2), Ui.LIGHT)
	if _calls:
		draw_circle(Vector2(size.x - 8, 8), 3.5, Ui.GOLD, true, -1.0, true)
	if ready_in > 0.0:
		draw_rect(Rect2(2, 2, size.x - 4, (size.y - 4) * clampf(ready_in / maxf(_full, 0.01), 0.0, 1.0)), Color(0.02, 0.03, 0.05, 0.72))
		var text := "%.1f" % ready_in if ready_in < 9.95 else "%d" % ceili(ready_in)
		draw_string_outline(font, Vector2(0, 28), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, 6, Color.BLACK)
		draw_string(font, Vector2(0, 28), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, Color.WHITE)
	elif note:
		draw_string_outline(font, Vector2(2, 32), note, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 7, 11, 4, Color.BLACK)
		draw_string(font, Vector2(2, 32), note, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 7, 11, Color("ffe9b0"))
	draw_string_outline(font, Vector2(7, 14), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color.BLACK)
	draw_string(font, Vector2(7, 14), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("8fc4e8") if action else Color("4a5663"))
