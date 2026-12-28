class_name SpellAlarm
extends Control
## Over the skill keys: your long spells that are about to end, big and with a countdown, and for a moment those that just did.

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


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	offset_left = -400
	offset_right = 400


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
	visible = not (_soon().is_empty() and _gone.is_empty())


func _soon() -> Array:
	var out := _running.keys().filter(func(r: String) -> bool: return _running[r] <= WARN)
	out.sort_custom(func(a: String, b: String) -> bool: return _running[a] < _running[b])
	return out


func _process(delta: float) -> void:
	for routine: String in _gone.keys():
		_gone[routine] -= delta
		if _gone[routine] <= 0.0:
			_gone.erase(routine)
	if visible:
		queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	var list := _gone.keys() + _soon()
	var x := (size.x - WIDE * list.size()) / 2.0
	var now := Time.get_ticks_msec() / 1000.0
	for routine: String in list:
		var over := _gone.has(routine)
		var left := int(_running.get(routine, 0))
		var hurry := over or left <= HURRY
		var color := EffectTile.BAD if hurry else EffectTile.ENDING
		var beat := 0.5 + 0.5 * sin(now * (9.0 if hurry else 4.5))
		var box := Rect2(x + (WIDE - SIDE) / 2.0, 6, SIDE, SIDE)
		draw_rect(box.grow(2.0 + 3.0 * beat), Color(color, 0.18 + 0.32 * beat))
		draw_rect(box, Color(0.03, 0.05, 0.08, 0.92))
		draw_rect(box, color, false, 2.0)
		ActionIcon.paint(self, routine, box.grow(-6), Color("5a6672") if over else ActionIcon.color_of(routine))
		if over:
			draw_line(box.position + Vector2(5, 5), box.end - Vector2(5, 5), color, 3.0, true)
		else:
			_write(font, Vector2(x, box.end.y - 13), str(left), 24, Color.WHITE)
		_write(font, Vector2(x, box.end.y + 17), GameData.stat_name(routine), 13, color)
		_write(font, Vector2(x, box.end.y + 32), "ended" if over else "seconds left", 11, Color("dfe8ee"))
		x += WIDE
	if _hint:
		_write(font, Vector2(0, SIDE + 55), _hint, 13, Ui.GOLD, size.x)


func _write(font: Font, at: Vector2, text: String, high: int, ink: Color, wide := WIDE) -> void:
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, wide, high, 5, Color.BLACK)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, wide, high, ink)