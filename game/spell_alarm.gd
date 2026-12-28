class_name SpellAlarm
extends HudWindow
## Your long spells that are about to end, big and with a countdown, and for a moment those that just did.
## See-through, and nothing for the mouse, until you point at it: then it has a title to drag it by.

const WARN := 30  # seconds before the end
const HURRY := 10
const STAYS := 15.0  # seconds a spell that ended is still shown
const LONG := 60.0  # shorter ones come and go all the time, so nobody needs a warning
const SIDE := 44.0
const WIDE := 74.0

var main: GameMain
var _running := {}  # routine to the seconds it has left
var _gone := {}  # routine to the seconds it is still shown
var _hint := ""
var _soon_or_gone := false  # something to warn you of
var _placing := false  # shown with examples, so you can put it somewhere
var _open := false  # the mouse is on it
var _bar: HBoxContainer
var _done: Button
var _icons: Control
var _look: Array[StyleBox] = []  # without a frame, and with one


func _init() -> void:
	setup_popup("alarm", Vector2(0, 252))
	var framed := Ui.style(0.75)
	var bare := StyleBoxEmpty.new()
	for edge: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		bare.set_content_margin(edge, framed.get_margin(edge))
	_look = [bare, framed]
	add_theme_stylebox_override("panel", bare)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _ready() -> void:
	var all := VBoxContainer.new()
	all.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(all)
	_bar = Ui.row(all)
	_bar.custom_minimum_size.y = 22
	Ui.label(_bar, "Spell warnings", 13, Color("a9d8ea")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grab_by(_bar)
	_done = Ui.button(_bar, "Done", func() -> void: _placing = false)
	_icons = Control.new()
	_icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icons.custom_minimum_size = Vector2(WIDE * 3.0, 104)
	_icons.draw.connect(_paint)
	all.add_child(_icons)
	_show_frame(false)


## Shows examples until you press Done, so you can choose its place when nothing is about to end.
func place() -> void:
	_placing = true
	visible = true


## Whether the mouse wheel and the like belong to it.
func is_open() -> bool:
	return visible and _open


func _show_frame(on: bool) -> void:
	_open = on
	add_theme_stylebox_override("panel", _look[1 if on else 0])
	_bar.modulate.a = 1.0 if on else 0.0
	_bar.mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE
	_done.visible = _placing


static func _counts(routine: String) -> bool:
	return routine == "barrier" or float(GameData.routines[routine].get("duration", 0.0)) >= LONG


## Called ten times a second with everything that works on you.
func watch(p: SimActor, effects: Array) -> void:
	var now := {}
	for b: Buff in effects:
		if not b.is_bad() and _counts(b.routine):
			now[b.routine] = ceili(b.ticks_left * Simulation.DT)
	for routine: String in _running:
		if not now.has(routine) and p.alive:
			_gone[routine] = STAYS
			main.sounds.play("dispel", -4.0)
	for routine: String in now:
		_gone.erase(routine)
		if now[routine] <= WARN and int(_running.get(routine, 0)) > WARN:
			main.sounds.play("tick", 0.0)
	if not p.alive:
		_gone.clear()
	_running = now
	var mine := false
	for routine: String in _soon() + _gone.keys():
		mine = mine or routine in Simulation.REBUFF and p.knows(routine)
	_hint = ""
	if mine:
		for i in main.bar.size():
			if main.bar[i] == "refresh" and main.slot_key(i):
				_hint = "%s: Rebuff" % main.slot_key(i)
	_soon_or_gone = not (_soon().is_empty() and _gone.is_empty())


func _soon() -> Array:
	var out := _running.keys().filter(func(r: String) -> bool: return _running[r] <= WARN)
	out.sort_custom(func(a: String, b: String) -> bool: return _running[a] < _running[b])
	return out


func _process(delta: float) -> void:
	for routine: String in _gone.keys():
		_gone[routine] -= delta
		if _gone[routine] <= 0.0:
			_gone.erase(routine)
	visible = _soon_or_gone or _placing or dragging
	if not visible:
		return
	var on := _placing or dragging or (not HudWindow.locked and not veiled and get_global_rect().has_point(get_viewport().get_mouse_position()))
	if on != _open or _done.visible != _placing:
		_show_frame(on)
	if _grip:
		_grip.modulate.a = 1.0 if on else 0.0
		_grip.mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE
	_icons.custom_minimum_size.x = WIDE * maxi(3, _gone.size() + _soon().size())
	_icons.queue_redraw()


func _paint() -> void:
	var font := get_theme_default_font()
	var list: Array = _gone.keys() + _soon()
	var example := list.is_empty()
	if example:
		list = ["barrier", "plating", "overclock"]
	var x := (_icons.size.x - WIDE * list.size()) / 2.0
	var now := Time.get_ticks_msec() / 1000.0
	for routine: String in list:
		var over: bool = _gone.has(routine) or example and routine == "barrier"
		var left := int({"plating": 8, "overclock": 25}.get(routine, 0) if example else _running.get(routine, 0))
		var hurry := over or left <= HURRY
		var color := EffectTile.BAD if hurry else EffectTile.ENDING
		var beat := 0.5 + 0.5 * sin(now * (9.0 if hurry else 4.5))
		var box := Rect2(x + (WIDE - SIDE) / 2.0, 6, SIDE, SIDE)
		_icons.draw_rect(box.grow(2.0 + 3.0 * beat), Color(color, 0.18 + 0.32 * beat))
		_icons.draw_rect(box, Color(0.03, 0.05, 0.08, 0.92))
		_icons.draw_rect(box, color, false, 2.0)
		ActionIcon.paint(_icons, routine, box.grow(-6), Color("5a6672") if over else ActionIcon.color_of(routine))
		if over:
			_icons.draw_line(box.position + Vector2(5, 5), box.end - Vector2(5, 5), color, 3.0, true)
		else:
			_write(font, Vector2(x, box.end.y - 13), str(left), 24, Color.WHITE)
		_write(font, Vector2(x, box.end.y + 17), GameData.stat_name(routine), 13, color)
		_write(font, Vector2(x, box.end.y + 32), "ended" if over else "seconds left", 11, Color("dfe8ee"))
		x += WIDE
	if _hint:
		_write(font, Vector2(0, SIDE + 55), _hint, 13, Ui.GOLD, _icons.size.x)


func _write(font: Font, at: Vector2, text: String, high: int, ink: Color, wide := WIDE) -> void:
	_icons.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, wide, high, 5, Color.BLACK)
	_icons.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, wide, high, ink)