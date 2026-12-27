class_name CastBar
extends Control
## A slim bar over the skill keys: which spell you are casting, how far it is, and how many wait behind it.

const WIDE := 260.0

var _name: Label
var _share := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	offset_left = -WIDE / 2.0
	offset_right = WIDE / 2.0
	offset_top = -222
	offset_bottom = -192
	_name = Ui.label(self, "", 14, Color("e8f4ff"))
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.position = Vector2(0, -2)
	_name.custom_minimum_size.x = WIDE


func show_cast(p: SimActor, words: String, part: float) -> void:
	visible = p != null and p.spell != ""
	if not visible:
		return
	_name.text = words + ("   +%d" % p.spells.size() if p.spells else "")
	_share = clampf(1.0 - (p.spell_left - part) / float(maxi(1, p.spell_of)), 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	var back := Rect2(0, 20, WIDE, 8)
	draw_rect(back.grow(2), Color(0.02, 0.04, 0.07, 0.85))
	draw_rect(back, Color(0.1, 0.16, 0.22, 0.9))
	draw_rect(Rect2(0, 20, WIDE * _share, 8), Color("59c8ff"))
	draw_rect(Rect2(maxf(0.0, WIDE * _share - 2.0), 18, 2, 12), Color("e8f4ff"))
