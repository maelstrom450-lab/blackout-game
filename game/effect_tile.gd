class_name EffectTile
extends Control
## A buff or debuff: its picture, how long it still lasts, and in the wide form its name, power and what it adds. Hover for all of it.

const BAD := Color("ff6a5a")
const GOOD := Color("4fb0e0")
const ENDING := Color("ffb15e")

var _what := ""
var _bad := false
var _stacks := 1
var _time := ""
var _power := 0
var _adds := ""
var _soon := false
var _wide := false


func _init(wide: bool) -> void:
	_wide = wide
	custom_minimum_size = Vector2(148, 32) if wide else Vector2(34, 42)
	mouse_filter = Control.MOUSE_FILTER_STOP


## Shows a list of effects, the bad ones first, reusing the tiles that are there.
static func fill(box: Container, effects: Array, wide: bool) -> void:
	var list := effects.filter(func(b: Buff) -> bool: return b.is_bad())
	list.append_array(effects.filter(func(b: Buff) -> bool: return not b.is_bad()))
	while box.get_child_count() < list.size():
		box.add_child(EffectTile.new(wide))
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
	_what = b.routine
	_bad = b.is_bad()
	_stacks = b.stacks
	_time = time
	_power = b.power
	_adds = "%+.1f/s" % b.heal_per_second if b.heal_per_second != 0.0 else LogFormat.mod_short(b.mods.keys()[0], b.mods.values()[0]) if b.mods else "%+d armor" % b.power if b.routine == "barrier" else ""
	_soon = seconds < 60
	var lines: Array[String] = ["%s%s" % [GameData.stat_name(b.routine), ": +%d armor value" % b.power if b.routine == "barrier" else ", power %d" % b.power if b.power else ""], "%s left" % time]
	for key: String in b.mods:
		lines.append(LogFormat.mod_text(key, b.mods[key]))
	if b.heal_per_second != 0.0:
		lines.append("%+.2f health/s" % b.heal_per_second)
	tooltip_text = "\n".join(lines)
	queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	var edge := BAD if _bad else GOOD
	var side := 29.0 if _wide else 28.0
	var box := Rect2(0 if _wide else 3, 0, side, side)
	draw_rect(box, Color(edge.darkened(0.75), 0.95))
	draw_rect(box.grow(-0.5), edge, false, 1.0)
	ActionIcon.paint(self, _what, box.grow(-3), edge.lightened(0.45) if _bad else ActionIcon.color_of(_what))
	if _stacks > 1:
		draw_string_outline(font, box.position + Vector2(0, side - 3), str(_stacks), HORIZONTAL_ALIGNMENT_RIGHT, side - 3, 12, 4, Color.BLACK)
		draw_string(font, box.position + Vector2(0, side - 3), str(_stacks), HORIZONTAL_ALIGNMENT_RIGHT, side - 3, 12)
	var ink := BAD if _bad else ENDING if _soon else Color("c9d6e0")
	if _wide:
		draw_string(font, Vector2(35, 12), GameData.stat_name(_what), HORIZONTAL_ALIGNMENT_LEFT, 74, 13, BAD.lightened(0.3) if _bad else Color.WHITE)
		draw_string(font, Vector2(104, 12), _time, HORIZONTAL_ALIGNMENT_RIGHT, 44, 12, ink)
		if _power and _what != "barrier":
			draw_string(font, Vector2(35, 26), "power %d" % _power, HORIZONTAL_ALIGNMENT_LEFT, 60, 11, Ui.DIM)
		draw_string(font, Vector2(88, 26), _adds, HORIZONTAL_ALIGNMENT_RIGHT, 60, 11, BAD.lightened(0.3) if _bad else Ui.GOOD)
	else:
		draw_string_outline(font, Vector2(0, 40), _time, HORIZONTAL_ALIGNMENT_CENTER, 34, 11, 4, Color.BLACK)
		draw_string(font, Vector2(0, 40), _time, HORIZONTAL_ALIGNMENT_CENTER, 34, 11, ink)
