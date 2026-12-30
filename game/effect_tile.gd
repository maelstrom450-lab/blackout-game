class_name EffectTile
extends Control
## A buff or debuff: its picture and how long it still lasts. On your own board also its power, with a strip for the time. Hover for all of it.

const BAD := Color("ff6a5a")
const GOOD := Color("4fb0e0")
const ENDING := Color("ffb15e")
const SICK := "heal_sickness"  # no spell, but what Mends in a row cost you

var _what := ""
var _bad := false
var _stacks := 1
var _time := ""
var _power := 0
var _share := 1.0  # of its time left
var _longest := 0
var _soon := false
var _on_board := false
var _ink := Color(0, 0, 0, 0)  # a color of its own, for worn gear


func _init(on_board: bool) -> void:
	_on_board = on_board
	if not on_board:
		custom_minimum_size = Vector2(34, 42)
	mouse_filter = Control.MOUSE_FILTER_STOP


static func worst_first(effects: Array) -> Array:
	var list := effects.filter(func(b: Buff) -> bool: return _is_bad(b))
	list.append_array(effects.filter(func(b: Buff) -> bool: return not _is_bad(b)))
	return list


static func _is_bad(b: Buff) -> bool:
	return b.routine == SICK or b.is_bad()


## Every Mend that heals at once makes the next one weaker for a while. As an effect like the others, its power is how many % less you get.
static func sickness(a: SimActor) -> Buff:
	var b := Buff.new()
	b.routine = SICK
	b.power = roundi(a.sickness * float(GameData.routines.mend.sickness_step) * 100)
	b.ticks_left = a.sickness_ticks
	return b


## Shows a list of effects, the bad ones first, reusing the tiles that are there.
static func fill(box: Container, effects: Array, small := 0.0) -> void:
	var list := worst_first(effects)
	while box.get_child_count() < list.size():
		var fresh := EffectTile.new(small > 0.0)
		if small > 0.0:  # like on your own board: power on it, time as a strip
			fresh.custom_minimum_size = Vector2(small, small + 4.0)
		box.add_child(fresh)
	for i in box.get_child_count():
		var tile := box.get_child(i) as EffectTile
		tile.visible = i < list.size()
		if tile.visible:
			tile.show_effect(list[i])


func show_effect(b: Buff) -> void:
	var seconds := ceili(b.ticks_left * Simulation.DT)
	@warning_ignore("integer_division")
	var time := "%d:%02d" % [seconds / 60, seconds % 60] if seconds >= 60 else "%d s" % seconds
	if b.routine == _what and b.stacks == _stacks and time == _time and b.power == _power:
		return
	if b.routine != _what or b.ticks_left > _longest:
		_longest = b.ticks_left
	_share = b.ticks_left / float(maxi(1, _longest))
	_what = b.routine
	_bad = _is_bad(b)
	_stacks = b.stacks
	_time = time
	_power = b.power
	_soon = seconds < 60
	var lines: Array[String] = ["%s%s" % [GameData.stat_name(b.routine), ": +%d armor value" % b.power if b.routine == "barrier" else ", power %d" % b.power if b.power else ""], "%s left" % time]
	if b.routine == SICK:
		var mend: Dictionary = GameData.routines.mend
		var step := roundi(float(mend.sickness_step) * 100)
		lines = ["Healing sickness: Mend heals %d%% less" % b.power, "%s left, then all of it is gone" % time,
			"Every Mend that heals at once adds %d%%, up to %d%%, and starts the time again." % [step, step * int(mend.sickness_max)],
			"Mend over time is weaker too, but adds nothing."]
	for key: String in b.mods:
		lines.append(LogFormat.mod_text(key, b.mods[key]))
	if b.heal_per_second != 0.0:
		lines.append("%+.2f health/s" % b.heal_per_second)
	tooltip_text = "\n".join(lines)
	queue_redraw()


## Gear that has lost some of its worth: how many pieces, colored like the worst of them. The strip is how much that one has left before it breaks.
func show_wear(pieces: Dictionary) -> void:
	var worst := 0
	var lines: Array[String] = []
	for slot: String in pieces:
		var i: Item = pieces[slot]
		worst = maxi(worst, i.stage)
		lines.append("%s, %s: %s, at %d%% of its values%s" % [GameData.gear.slot_names[slot], i.title(), str(i.condition().name).to_lower(), roundi(float(i.condition().share) * 100), "" if i.repairable() else ", can't be repaired"])
	lines.insert(0, "%d worn %s" % [pieces.size(), "piece" if pieces.size() == 1 else "pieces"])
	if worst == GameData.gear.conditions.size() - 1:
		lines.append("The next step is broken, and then it is gone")
	lines.append("Repair what you can, or replace it")
	tooltip_text = "\n".join(lines)
	_what = "gear_wear"
	_bad = true
	_power = pieces.size()
	_share = 1.0 - worst / float(GameData.gear.conditions.size())
	_ink = Color(str(GameData.gear.conditions[worst].color))
	queue_redraw()


## What you wear that has got weaker, by slot. Merely worn costs nothing yet.
static func weakened(a: SimActor) -> Dictionary:
	var out := {}
	for slot: String in GameData.gear.slots:
		var i: Item = a.worn.get(slot)
		if i and i.can_wear_out() and float(i.condition().share) < 1.0:
			out[slot] = i
	return out


func _draw() -> void:
	var font := get_theme_default_font()
	var edge := _ink if _ink.a > 0.0 else BAD if _bad else GOOD
	var side := size.x if _on_board else 28.0
	var box := Rect2(0 if _on_board else 3, 0, side, side)
	draw_rect(box, Color(edge.darkened(0.75), 0.95))
	draw_rect(box.grow(-0.5), edge, false, 1.0)
	ActionIcon.paint(self, _what, box.grow(-3.0 if side > 24.0 else -2.0), edge.lightened(0.45) if _bad else ActionIcon.color_of(_what))
	var ink := BAD if _bad else ENDING if _soon else Color("c9d6e0")
	if not _on_board:
		if _stacks > 1:
			_write(font, box.position + Vector2(0, side - 3), str(_stacks), side - 3, 12, Color.WHITE)
		_write(font, Vector2(0, 40), _time, 34, 11, ink, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var high := 13 if side > 26.0 else 11 if side > 20.0 else 9
	if _power:
		_write(font, Vector2(0, side - 2), str(_power), side - 2, high, Color.WHITE)
	if _stacks > 1:
		_write(font, Vector2(2, high - 1), "x%d" % _stacks, side - 2, high - 1, Color("ffe08a"), HORIZONTAL_ALIGNMENT_LEFT)
	draw_rect(Rect2(0, side + 1, side, 2), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(0, side + 1, side * _share, 2), _ink if _ink.a > 0.0 else BAD if _bad else ENDING if _soon else GOOD)


func _write(font: Font, at: Vector2, text: String, wide: float, high: int, ink: Color, where := HORIZONTAL_ALIGNMENT_RIGHT) -> void:
	draw_string_outline(font, at, text, where, wide, high, 4, Color.BLACK)
	draw_string(font, at, text, where, wide, high, ink)
