class_name Nameplates
extends Control
## Names and signs in the world, drawn on the screen at a size you can read however far you zoom out.
## Whoever belongs here is a Label3D in the group "names" that the camera itself does not draw.

const GROUP := "names"
const DARK := Color(0.01, 0.015, 0.02, 0.92)

var main: GameMain


## Hands a label over to be drawn here.
static func adopt(l: Label3D) -> void:
	l.layers = 0
	l.add_to_group(GROUP)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	var screen := get_viewport_rect().grow(-4)
	var share := clampf(pow(19.0 / main.camera.size, 0.3), 0.86, 1.1)
	var all: Array[Array] = []
	for l: Label3D in get_tree().get_nodes_in_group(GROUP):
		if l.text == "" or not l.is_visible_in_tree() or l.is_queued_for_deletion():
			continue
		var at := main.camera.unproject_position(l.global_position)
		if not screen.has_point(at):
			continue
		all.append([at, l])
	# Whoever stands nearest to you on the screen keeps the best spot. The others make room above.
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0].y > b[0].y)
	# Your own life bar comes before all of them: they keep off its spot, and it is drawn last.
	var me: ActorView = main.views.get(main.player_id)
	var bar := me.bar_on(main.camera) if me else Rect2()
	var taken: Array[Rect2] = []
	if bar.has_area():
		taken.append(bar.grow(2))
	for entry: Array in all:
		var l: Label3D = entry[1]
		var big := l.font_size >= 100  # the mark over someone with work for you
		var points := roundi((34.0 if big else 15.0 if l.font_size >= 38 else 13.0) * share)
		var lines := l.text.split("\n")
		var wide := 0.0
		for line in lines:
			wide = maxf(wide, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x)
		var tall := points + 3.0
		var box := Rect2(entry[0] - Vector2(wide / 2.0, tall * lines.size()), Vector2(wide, tall * lines.size()))
		var lifted := 0
		for other in taken:
			if box.grow(1).intersects(other):
				box.position.y = other.position.y - box.size.y - 1.0
				lifted += 1
		if lifted > 5:
			continue
		taken.append(box)
		if not big:
			draw_rect(box.grow_individual(4, 0, 4, 1), Color(0.02, 0.03, 0.045, 0.5 * l.modulate.a))
		var ink := l.modulate if big else l.modulate.lightened(0.25)
		for i in lines.size():
			var from := box.position + Vector2(0, tall * i + points - 1.0)
			draw_string_outline(font, from, lines[i], HORIZONTAL_ALIGNMENT_CENTER, wide, points, 5, Color(DARK, l.modulate.a))
			draw_string(font, from, lines[i], HORIZONTAL_ALIGNMENT_CENTER, wide, points, ink)
	if bar.has_area():
		draw_rect(bar.grow(1), Color("0b0e12"))
		var inside := bar.grow(-maxf(1.0, bar.size.y * 0.2))
		inside.size.x *= clampf(main.player().hp / main.player().health_max, 0.0, 1.0)
		draw_rect(inside, Color("5fd07a"))
