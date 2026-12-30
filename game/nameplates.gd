class_name Nameplates
extends Control
## Names and signs in the world, drawn on the screen at a size you can read however far you zoom out.
## Whoever belongs here is a Label3D in the group "names" that the camera itself does not draw.

const GROUP := "names"
const HEALTH := {"bar": "life bar", "percent": "percentage", "both": "both", "none": "none"}
const DARK := Color(0.01, 0.015, 0.02, 0.92)

var main: GameMain
var health := "bar"  # what stands over the heads of players, one of HEALTH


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
	# The health of players comes before all of them: they keep off its spot, and it is drawn last, yours at the very end.
	var taken: Array[Rect2] = []
	var heads: Array[Array] = []
	for a: SimActor in (main.sim.actors if main.sim else []):
		var view: ActorView = main.views.get(a.id) if a.is_player and health != "none" else null
		var bar := view.bar_on(main.camera) if view else Rect2()
		if bar.has_area() and screen.intersects(bar):
			var percent := "%d%%" % ceili(100.0 * clampf(a.hp / a.health_max, 0.0, 1.0)) if health != "bar" else ""
			var size_now := roundi(15.0 * share)
			var plate := Vector2(font.get_string_size(percent, HORIZONTAL_ALIGNMENT_LEFT, -1, size_now).x + 8.0, size_now + 4.0)
			var number := Rect2(bar.get_center() - plate / 2.0, plate) if percent else Rect2()
			if health == "both":
				number.position.y = bar.position.y - plate.y - 1.0
			heads.append([a, bar if health != "percent" else Rect2(), number, percent, size_now])
			taken.append((bar.merge(number) if health == "both" else number if percent else bar).grow(2))
	heads.sort_custom(func(x: Array, y: Array) -> bool: return x[0].id != main.player_id and y[0].id == main.player_id)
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
	for head: Array in heads:
		var bar: Rect2 = head[1]
		if bar.has_area():
			draw_rect(bar.grow(1), Color("0b0e12"))
			var inside := bar.grow(-maxf(1.0, bar.size.y * 0.2))
			inside.size.x *= clampf(head[0].hp / head[0].health_max, 0.0, 1.0)
			draw_rect(inside, Color("5fd07a"))
		if head[3]:
			var number: Rect2 = head[2]
			draw_rect(number, Color("0b0e12"))
			draw_string(font, number.position + Vector2(0, int(head[4])), head[3], HORIZONTAL_ALIGNMENT_CENTER, number.size.x, head[4], Color("7dff9a"))
