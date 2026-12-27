class_name StrikeBanner
extends Control
## Big letters for the good moments: STRIKE!, BEACON LIT, OBJECTIVE COMPLETE and QUEST COMPLETE. Up for a few seconds, never in the way of the mouse.

const HOLD := 3.0
const LOW := 105.0  # below the target at the top
const UNDER := 455.0  # below the window of whoever you hand a quest to
const GREEN := Color("7dffa8")

var _big: Label
var _small: Label
var _line: ColorRect
var _tween: Tween
var _waiting: Array[Array] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	offset_left = -450
	offset_right = 450
	offset_top = LOW
	offset_bottom = LOW + 130
	pivot_offset = Vector2(450, 60)
	_big = _text("STRIKE!", 64, Color("ffd23f"), 0.0)
	_line = ColorRect.new()
	_line.color = Color("ff8a5c")
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.position = Vector2(300, 84)
	_line.size = Vector2(300, 3)
	add_child(_line)
	_small = _text("", 22, Color("fff3d0"), 92.0)


func _text(what: String, size_of: int, color: Color, top: float) -> Label:
	var l := Ui.label(self, what, size_of, color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(0, top)
	l.custom_minimum_size.x = 900
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size.x = 900
	l.add_theme_constant_override("outline_size", 10)
	l.add_theme_color_override("font_outline_color", Color("14100a"))
	return l


func show_for(place: String, tenths: int) -> void:
	_say("STRIKE!", "%s is cleared   +%s XP" % [place, LogFormat.xp(tenths)], Color("ffd23f"), Color("ff8a5c"))


func show_beacon(place: String, pay: String) -> void:
	_say("BEACON LIT", place + "   " + pay, BeaconView.BLUE, BeaconView.BLUE)


func show_shrine(place: String, news: String) -> void:
	_say("SHRINE FOUND", place + "\n" + news, ShrineView.FLAME, ShrineView.RED)


func show_red_door() -> void:
	_say("A RED DOOR", "It knows what you are", ShrineView.RED, ShrineView.RED)


func show_site(place: String, tenths: int, seconds: int) -> void:
	_say("COLD SITE COMPLETE", "%s   +%s XP\nBack to the station in %d seconds" % [place.get_slice(": ", 1), LogFormat.xp(tenths), seconds], RiftView.PALE, RiftView.VIOLET)


func show_objective(quest: String, person: String) -> void:
	_say("OBJECTIVE COMPLETE", "%s   Go back to %s" % [quest, person], GREEN, GREEN)


func show_quest(quest: String, pay: String) -> void:
	_say("QUEST COMPLETE", quest + "\n" + pay, Color("ffd23f"), GREEN, UNDER)


## One at a time. When more are waiting, each stays up a little shorter.
func _say(big: String, small: String, color: Color, line: Color, top := LOW) -> void:
	_waiting.append([big, small, color, line, top])
	if not visible:
		_next()


func _next() -> void:
	if _waiting.is_empty():
		hide()
		return
	var now: Array = _waiting.pop_front()
	_big.text = now[0]
	_big.add_theme_color_override("font_color", now[2])
	_line.color = now[3]
	_small.text = now[1]
	offset_top = now[4]
	offset_bottom = now[4] + 130.0
	move_to_front()  # over the window of whoever you are talking to
	visible = true
	modulate.a = 0.0
	scale = Vector2(1.5, 1.5)
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, 0.12)
	_tween.parallel().tween_property(self, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(HOLD if _waiting.is_empty() else HOLD * 0.6)
	_tween.tween_property(self, "modulate:a", 0.0, 0.6 if _waiting.is_empty() else 0.25)
	_tween.tween_callback(_next)
