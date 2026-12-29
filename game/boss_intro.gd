class_name BossIntro
extends CanvasLayer
## Everything stops, the lights go out, and a boss gets a card with its name on it. Each card has its own picture behind it and its own way to end.
## Any key or click skips it. After the first time it is only a glimpse. When and for whom is up to Entrances.

signal over

const WIDE := Vector2(1600, 900)
const CUT_AT := 2.72
const LONG := 3.2
const COLD := Color("cfe6f0")

var boss_name := ""
var saying := ""
var place := ""
var hue: Color
var hot: Color
var back := ""
var cut := ""
var long := true
var real := 0.0  # seconds on the screen, while "time" is how far the card is
var time := 0.0
var _card := SubViewport.new()
var _stage := SubViewport.new()
var _figure: Figure
var _face := Control.new()
var _halves := Control.new()
var _chopped := false
var _font: Font


func _init(boss: SimActor, how: Dictionary, whole := true) -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	boss_name = str(how.title).to_upper()
	saying = how.words
	place = str(how.where).to_upper()
	hue = Color(str(how.hue))
	hot = hue.lightened(0.42)
	back = how.back
	cut = how.cut
	long = whole
	_card.size = Vector2i(WIDE)
	_card.transparent_bg = true
	_card.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_card)
	_face.size = WIDE
	_face.draw.connect(_draw_card)
	_card.add_child(_face)
	_stage.size = Vector2i(1000, 1000)
	_stage.own_world_3d = true
	_stage.transparent_bg = true
	_stage.msaa_3d = Viewport.MSAA_4X
	_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_stage)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8fa8c8")
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var around := WorldEnvironment.new()
	around.environment = env
	_stage.add_child(around)
	_light(Vector3(-1.8, 2.6, 2.4), Color("d8e8f8"), 1.9, 8.0)
	_light(Vector3(1.9, 1.9, -1.3), hot, 7.0, 6.0)
	_light(Vector3(-1.7, 1.2, -1.4), hot, 5.0, 6.0)
	_figure = Figure.new(Wardrobe.of(boss, ActorView.COLORS.regular, "intro " + boss.look + boss.display_name))
	_figure.rotation.y = PI + 0.3
	_stage.add_child(_figure)
	var camera := Camera3D.new()
	camera.fov = 33.0
	camera.position = Vector3(0.05, 1.42, 2.75 * float(how.get("near", 1.0)))
	camera.rotation.x = -0.01
	_stage.add_child(camera)
	camera.make_current()
	_halves.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_halves.draw.connect(_draw_halves)
	add_child(_halves)


func _light(at: Vector3, color: Color, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	_stage.add_child(l)


func _ready() -> void:
	_font = ThemeDB.fallback_font
	_figure.act("show", 3.0)


func _input(event: InputEvent) -> void:
	if real > 0.5 and (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		_end()


func _process(delta: float) -> void:
	real += delta
	time = real
	if not long:  # straight to the name, and out again
		time = lerpf(0.15, 1.06, real / 0.25) if real < 0.25 else lerpf(1.06, 1.5, (real - 0.25) / 0.45) if real < 0.7 else CUT_AT + (real - 0.7) * 1.6
	_figure.pose(delta, 0.0, 1.0, 0.0, true)
	if time > CUT_AT - 0.14 and not _chopped:
		_chopped = true
		_figure.stop(true)
		_figure.act("chop")
	if time > LONG:
		queue_free()
		return
	_face.queue_redraw()
	_halves.queue_redraw()


func _end() -> void:
	over.emit()
	queue_free()


## How far along something is that runs from one moment to another.
func _part(from: float, to: float) -> float:
	return clampf((time - from) / (to - from), 0.0, 1.0)


## Comes in fast, goes a little too far and settles.
static func _back(t: float) -> float:
	return 1.0 + 2.6 * pow(t - 1.0, 3.0) + 1.6 * pow(t - 1.0, 2.0)


static func _out(t: float) -> float:
	return 1.0 - pow(1.0 - t, 4.0)


func _slab(top: float, tall: float, left: float, right: float, color: Color) -> void:
	var lean := 0.16  # every edge rises to the right by this much
	var y := func(x: float) -> float: return 450.0 - (x - 800.0) * lean
	_face.draw_colored_polygon(PackedVector2Array([Vector2(left, y.call(left) + top), Vector2(right, y.call(right) + top), Vector2(right, y.call(right) + top + tall), Vector2(left, y.call(left) + top + tall)]), color)


func _draw_card() -> void:
	var dark := 1.0 if time > 0.05 and time < 0.1 else _part(0.0, 0.2) * 0.9  # the lights fail with a flicker
	_face.draw_rect(Rect2(Vector2.ZERO, WIDE), Color(0.01, 0.012, 0.02, dark))
	var open := _out(_part(0.2, 0.42))
	if open <= 0.0:
		return
	var reach := lerpf(-40.0, 1640.0, open)
	_slab(-262.0, 560.0, -40.0, reach, hue.darkened(0.88))
	_slab(-236.0, 508.0, -40.0, reach, hue.darkened(0.45))
	_behind(reach, open)
	_slab(196.0, 60.0, -40.0, reach, Color(hue.darkened(0.93), 0.55))
	_slab(-252.0, 7.0, -40.0, reach, hot)
	_slab(281.0, 7.0, 1600.0 - reach, 1640.0, hot)
	var slide := _back(_part(0.38, 0.78))
	var big := 1010.0 + time * 14.0
	var at := Vector2(lerpf(1700.0, 700.0, slide) - time * 9.0, 900.0 - big + 40.0)
	_face.draw_texture_rect(_stage.get_texture(), Rect2(at + Vector2(-34, 12), Vector2(big, big)), false, Color(0.02, 0.01, 0.02, 0.65))
	_face.draw_texture_rect(_stage.get_texture(), Rect2(at, Vector2(big, big)), false)
	# The name lands like a stamp, over his shoulder.
	var landed := _part(0.82, 0.98)
	if landed > 0.0:
		var size := lerpf(2.1, 1.0, landed * landed)
		var lines := boss_name.rsplit(" ", true, 1)
		_face.draw_set_transform_matrix(Transform2D(Vector2(1.0, -0.16) * size, Vector2(-0.14, 1.0) * size, Vector2(96.0 + time * 9.0, 520.0)))
		if lines.size() > 1:
			_words(lines[0], Vector2(6, -118), 74, COLD, landed)
		_words(lines[-1], Vector2(0, 40), mini(178, int(178.0 * 980.0 / _font.get_string_size(lines[-1], HORIZONTAL_ALIGNMENT_LEFT, -1, 178).x)), Color.WHITE, landed)
		_face.draw_rect(Rect2(4, 66, 660 * _out(_part(1.0, 1.3)), 9), hot)
		_words(saying, Vector2(6, 122), 38, hue.lightened(0.8), _part(1.15, 1.4))
		_face.draw_set_transform_matrix(Transform2D.IDENTITY)
	if time > 0.98 and time < 1.06:
		_face.draw_rect(Rect2(Vector2.ZERO, WIDE), Color(hue.lightened(0.8), 0.22))
	_face.draw_string(_font, Vector2(60, 858), place, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(COLD, 0.75 * _part(1.2, 1.5)))
	_face.draw_string(_font, Vector2(1240, 858), "Any key to skip", HORIZONTAL_ALIGNMENT_RIGHT, 300, 18, Color(COLD, 0.5 * _part(1.2, 1.5)))


func _words(text: String, at: Vector2, size: int, color: Color, alpha: float) -> void:
	_face.draw_string(_font, at + Vector2(7, 8), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0.08, 0.0, 0.01, 0.8 * alpha))
	_face.draw_string_outline(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, maxi(size / 9, 6), Color(0.08, 0.0, 0.01, alpha))
	_face.draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(color, alpha))


## What hangs, floats or turns behind the boss.
func _behind(reach: float, open: float) -> void:
	var pale := Color(hue.lightened(0.45), 0.2)
	var dark := hue.darkened(0.8)
	match back:
		"hooks":  # cold room curtains and meat hooks, still swinging
			for i in 27:
				var x := -40.0 + i * 64.0 + fposmod(time * 14.0, 64.0)
				if x + 30.0 < reach:
					_slab(-236.0, 508.0, x, x + 30.0, Color(1.0, 0.2, 0.18, 0.13))
			for i in 5:
				var top := Vector2(150.0 + i * 190.0, 0.0)
				var end := top + Vector2(sin(time * 2.2 + i * 1.7) * 26.0, 205.0 + (i % 3) * 46.0 - (1.0 - open) * 400.0)
				_face.draw_line(top, end, dark, 5.0, true)
				_face.draw_arc(end + Vector2(0, 26), 26.0, -PI * 0.5, PI * 0.85, 20, dark, 9.0, true)
		"bubbles":
			for i in 34:
				var x := float(hash(i * 7) % 1600)
				var y := 690.0 - fposmod(time * (60.0 + i % 5 * 26.0) + float(hash(i * 13) % 520), 520.0) - (x - 800.0) * 0.16
				if x < reach:
					_face.draw_arc(Vector2(x, y), 9.0 + i % 7 * 7.0, 0.0, TAU, 24, Color(pale, 0.45), 3.0, true)
		"tags":  # price tags on their strings
			for i in 11:
				var x := 80.0 + i * 150.0
				if x > reach:
					break
				var from := Vector2(x, 0)
				var end := from + Vector2(sin(time * 2.0 + i * 1.3) * 20.0, 250.0 + i % 3 * 60.0 - (x - 800.0) * 0.16 - (1.0 - open) * 400.0)
				_face.draw_line(from, end, dark, 3.0, true)
				_face.draw_set_transform(end, sin(time * 2.0 + i) * 0.25)
				_face.draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(32, 26), Vector2(32, 112), Vector2(-32, 112), Vector2(-32, 26)]), Color(hue.lightened(0.55), 0.55))
				_face.draw_string(_font, Vector2(-26, 84), "-%d%%" % (30 + i * 7 % 60), HORIZONTAL_ALIGNMENT_CENTER, 54, 24, dark)
				_face.draw_set_transform(Vector2.ZERO)
		"sheets":  # paperwork, blown about
			for i in 22:
				var x := fposmod(float(hash(i * 5) % 1700) + time * (90.0 + i % 4 * 40.0), 1700.0) - 50.0
				var y := 240.0 + float(hash(i * 11) % 440) - (x - 800.0) * 0.16
				if x < reach:
					_face.draw_set_transform(Vector2(x, y), sin(time * 1.6 + i) * 0.7)
					_face.draw_rect(Rect2(-34, -46, 68, 92), Color(hue.lightened(0.7), 0.34))
					for k in 5:
						_face.draw_rect(Rect2(-24, -32 + k * 14, 48 if k % 3 else 30, 4), Color(dark, 0.6))
					_face.draw_set_transform(Vector2.ZERO)
		"waves":  # what it hears
			for row in 4:
				var line := PackedVector2Array()
				for k in 81:
					var x := k * 20.0
					if x <= reach:
						var loud := 0.3 + 0.7 * absf(sin(k * 0.21 + row * 2.0 - time * 3.0))
						line.append(Vector2(x, 330.0 + row * 90.0 - (x - 800.0) * 0.16 + sin(k * 1.9 + time * 24.0) * 34.0 * loud))
				if line.size() > 1:
					_face.draw_polyline(line, Color(hue.lightened(0.5), 0.5 - row * 0.08), 5.0, true)
		"ranks":  # a company standing to attention
			for row in 3:
				for i in 18:
					var x := 20.0 + i * 92.0 + row * 46.0
					if x > reach:
						break
					var foot := 706.0 - (2 - row) * 118.0 - (x - 800.0) * 0.16
					var tone := Color(dark, 0.45 + row * 0.18)
					_face.draw_circle(Vector2(x, foot - 150.0), 20.0, tone)
					_face.draw_colored_polygon(PackedVector2Array([Vector2(x - 38, foot - 122), Vector2(x + 38, foot - 122), Vector2(x + 26, foot), Vector2(x - 26, foot)]), tone)
					_face.draw_rect(Rect2(x - 11, foot - 156, 22, 7), Color(hot, 0.3 + row * 0.25))
		"rays":
			var sun := Vector2(1040, 380)
			for i in 20:
				var turn := i * TAU / 20.0 + time * 0.18
				var far := Vector2.RIGHT.rotated(turn) * 1500.0
				var next := Vector2.RIGHT.rotated(turn + 0.15) * 1500.0
				_clipped(PackedVector2Array([sun, sun + far, sun + next]), reach, Color(hue.lightened(0.5), 0.3))
			for i in 4:
				_face.draw_circle(sun, 250.0 - i * 42.0 + sin(time * 5.0) * 5.0, Color(hue.lightened(0.3 + i * 0.2), 0.5))
		"halves":  # day on one side, night on the other
			_slab(-236.0, 508.0, -40.0, minf(reach, 800.0), Color("d89a3a"))
			if reach > 800.0:
				_slab(-236.0, 508.0, 800.0, reach, Color("241c4a"))
			for i in 12:
				var turn := i * TAU / 12.0 + time * 0.2
				_face.draw_line(Vector2(330, 480) + Vector2.RIGHT.rotated(turn) * 120.0, Vector2(330, 480) + Vector2.RIGHT.rotated(turn) * 165.0, Color(1, 0.95, 0.7, 0.35 * open), 12.0, true)
			_face.draw_circle(Vector2(330, 480), 100.0, Color(1, 0.95, 0.7, 0.35 * open))
			if reach > 1400.0:
				_face.draw_circle(Vector2(1370, 300), 74.0, Color("c8c4f0"))
				_face.draw_circle(Vector2(1402, 282), 66.0, Color("241c4a"))
		"depth":  # light from far above, and what drifts in it
			for i in 7:
				var x := i * 250.0 - 60.0 + sin(time * 0.7 + i) * 30.0
				_clipped(PackedVector2Array([Vector2(x, -60), Vector2(x + 90, -60), Vector2(x - 60, 960), Vector2(x - 260, 960)]), reach, Color(hue.lightened(0.5), 0.16))
			for i in 40:
				var x := fposmod(float(hash(i * 5) % 1600) + sin(time + i) * 24.0, 1600.0)
				if x < reach:
					_face.draw_circle(Vector2(x, 250.0 + fposmod(float(hash(i * 11) % 460) - time * 18.0, 460.0) - (x - 800.0) * 0.16), 2.0 + i % 4, Color(1, 1, 1, 0.35))
		"smoke":
			for i in 26:
				var x := fposmod(float(hash(i * 5) % 1700) + time * 40.0, 1700.0) - 50.0
				if x < reach:
					_face.draw_circle(Vector2(x, 560.0 + float(hash(i * 3) % 110) - (x - 800.0) * 0.16 + sin(time * 1.4 + i) * 16.0), 70.0 + i % 5 * 20.0, Color(dark, 0.22))
			for i in 40:
				var x := float(hash(i * 17) % 1600)
				if x < reach:
					_face.draw_circle(Vector2(x + sin(time * 2.0 + i) * 16.0, 690.0 - fposmod(time * (90.0 + i % 4 * 40.0) + float(hash(i * 13) % 500), 500.0) - (x - 800.0) * 0.16), 2.5 + i % 3, Color(hot, 0.8))
		"curtain":  # the folds of it, a row of footlights, and the two masks of the house
			for i in 14:
				var x := i * 122.0
				if x + 61.0 < reach:
					_slab(-236.0, 508.0, x, x + 61.0, Color(dark, 0.45))
			for i in 2:
				var at := Vector2(395.0 + i * 112.0, 322.0 - i * 20.0 + sin(time * 1.6 + i * 2.0) * 4.0)
				if at.x + 60.0 > reach:
					continue
				_face.draw_set_transform(at, -0.17 + (0.1 if i else -0.1), Vector2.ONE * 0.42)
				var mask := PackedVector2Array()
				for k in 21:
					var turn := PI * k / 20.0
					mask.append(Vector2(cos(turn) * 88.0, sin(turn) * 122.0 - 20.0))
				mask.append(Vector2(-88, -76))
				mask.append(Vector2(88, -76))
				_face.draw_colored_polygon(mask, Color("f2e6cf"))
				for side: float in [-1.0, 1.0]:
					var lean := 12.0 if i else -12.0
					_face.draw_line(Vector2(side * 56.0, -30.0 + lean), Vector2(side * 20.0, -30.0 - lean), dark, 15.0, true)
				_face.draw_arc(Vector2(0, 74) if i else Vector2(0, 14), 42.0, PI * 1.12 if i else PI * 0.12, PI * 1.88 if i else PI * 0.88, 20, dark, 14.0, true)
			_face.draw_set_transform(Vector2.ZERO)
			for i in 14:
				if 40.0 + i * 120.0 < reach:
					_face.draw_circle(Vector2(40.0 + i * 120.0, 712.0 - i * 20.4), 15.0, Color(1.0, 0.9, 0.6, 0.55 + 0.25 * sin(time * 5.0 + i)))
		"frames":  # pictures on a wall
			for i in 9:
				var r := Rect2(60.0 + i * 175.0, 280.0 + (i % 2) * 190.0 - i * 27.0, 128, 160)
				if r.end.x < reach:
					_face.draw_rect(r.grow(10), Color(hue.lightened(0.4), 0.5))
					_face.draw_rect(r, dark)
					_face.draw_circle(r.get_center() + Vector2(0, -18), 26.0, Color(pale, 0.35))
					_face.draw_colored_polygon(PackedVector2Array([r.get_center() + Vector2(-44, 78), r.get_center() + Vector2(-28, 18), r.get_center() + Vector2(28, 18), r.get_center() + Vector2(44, 78)]), Color(pale, 0.35))
		"bars":  # a gate, or the ropes and lights of a ring
			for i in 18:
				var x := 10.0 + i * 92.0
				if x + 20.0 < reach:
					_slab(-236.0, 508.0, x, x + 20.0, Color(dark, 0.75))
			for y: float in [-120.0, 40.0]:
				_slab(y, 18.0, -40.0, reach, Color(dark, 0.75))
		"moths":
			for i in 30:
				var x := float(hash(i * 5) % 1600) + sin(time * 3.0 + i * 2.0) * 40.0
				var y := 240.0 + float(hash(i * 11) % 440) - (x - 800.0) * 0.16 + cos(time * 4.0 + i) * 24.0
				if x < reach:
					var wing := 12.0 + 16.0 * absf(sin(time * 16.0 + i))
					for side: float in [-1.0, 1.0]:
						_face.draw_colored_polygon(PackedVector2Array([Vector2(x, y - 6), Vector2(x + side * wing, y - 20), Vector2(x + side * wing * 0.8, y + 12)]), Color(hue.lightened(0.6), 0.5))


## A shape, only as far as the card has opened and inside its band.
func _clipped(shape: PackedVector2Array, reach: float, color: Color) -> void:
	var y := func(x: float) -> float: return 450.0 - (x - 800.0) * 0.16
	var band := PackedVector2Array([Vector2(-40, y.call(-40.0) - 236.0), Vector2(reach, y.call(reach) - 236.0), Vector2(reach, y.call(reach) + 272.0), Vector2(-40, y.call(-40.0) + 272.0)])
	for part in Geometry2D.intersect_polygons(shape, band):
		if part.size() >= 3 and not Geometry2D.triangulate_polygon(part).is_empty():
			_face.draw_colored_polygon(part, color)


## A piece of the card, moved by a share of the screen.
func _show_piece(corners: PackedVector2Array, push := Vector2.ZERO, tint := Color.WHITE) -> void:
	var points := PackedVector2Array()
	for c in corners:
		points.append((c + push) * _halves.size)
	_halves.draw_colored_polygon(points, tint, corners, _card.get_texture())


static func _quad(left: float, top: float, right: float, bottom: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(left, top), Vector2(right, top), Vector2(right, bottom), Vector2(left, bottom)])


## The card, whole until the boss ends it.
func _draw_halves() -> void:
	var full := _halves.size
	var gone := _part(CUT_AT + 0.09, LONG)
	gone = gone * gone
	var whole := _quad(0, 0, 1, 1)
	if time < CUT_AT:
		_show_piece(whole)
		return
	match cut:
		"wipe":  # one sweep, and the glass is clean
			var edge := _part(CUT_AT, LONG) * 1.3
			var left := PackedVector2Array([Vector2(minf(edge, 1.0), 0), Vector2(1, 0), Vector2(1, 1), Vector2(clampf(edge - 0.25, 0.0, 1.0), 1)])
			if edge < 0.98:
				_show_piece(left)
			_halves.draw_line(Vector2(edge, 0) * full, Vector2(edge - 0.25, 1) * full, Color(1, 1, 1, 0.9), 22.0, true)
		"shut":  # like a shop: the shutter goes up
			_show_piece(_quad(0, 0, 1, 1), Vector2(0, -gone * 1.05))
			for i in 12:
				_halves.draw_line(Vector2(0, (i / 12.0 - gone) * full.y), Vector2(full.x, (i / 12.0 - gone) * full.y), Color(0, 0, 0, minf(gone * 8.0, 0.5)), 3.0)
		"static":
			for i in 30:
				if float(hash(i * 31) % 100) / 100.0 > gone * 1.15 - 0.05:
					_show_piece(_quad(0, i / 30.0, 1, (i + 1) / 30.0), Vector2(randf_range(-0.12, 0.12) * minf(1.0, gone * 3.0 + 0.2), 0), Color(1, 1, 1, 1.0 - gone * 0.5))
		"burn":
			_show_piece(whole, Vector2.ZERO, Color(1, 1, 1, 1.0 - gone))
			_halves.draw_rect(Rect2(Vector2.ZERO, full), Color(1, 0.96, 0.84, sin(_part(CUT_AT, LONG) * PI) * 0.95))
		"lights":  # click, click
			if time < CUT_AT + 0.12:
				_show_piece(_quad(0, 0, 0.5, 1))
			if time < CUT_AT + 0.3:
				_show_piece(_quad(0.5, 0, 1, 1))
			var out := 1.0 - _part(CUT_AT + 0.3, LONG)
			_halves.draw_rect(Rect2(0, 0, full.x * 0.5, full.y), Color(0, 0, 0, out if time >= CUT_AT + 0.12 else 0.0))
			_halves.draw_rect(Rect2(full.x * 0.5, 0, full.x * 0.5, full.y), Color(0, 0, 0, out if time >= CUT_AT + 0.3 else 0.0))
		"flood":
			for i in 40:
				var left := i / 40.0
				_show_piece(_quad(left, 0, left + 0.025, 1), Vector2(0, gone * 1.15 + sin(i * 0.5 + time * 14.0) * 0.02 * minf(1.0, gone * 6.0)))
			_halves.draw_rect(Rect2(0, full.y * (1.0 - _part(CUT_AT, LONG)), full.x, full.y), Color(hue, 0.5 * (1.0 - gone)))
		"drop":  # the whole thing falls over backwards
			_show_piece(_quad(0, 0, 1, 1), Vector2(gone * 0.1, gone * 1.1), Color.WHITE)
		_:
			var top := Vector2(0.66, 0.0)
			var low := Vector2(0.38, 1.0)
			_show_piece(PackedVector2Array([Vector2.ZERO, top, low, Vector2(0, 1)]), Vector2(-0.82, -0.12) * gone)
			_show_piece(PackedVector2Array([top, Vector2.RIGHT, Vector2.ONE, low]), Vector2(0.82, 0.12) * gone)
			var line := _part(CUT_AT, CUT_AT + 0.07)
			if gone < 0.5:
				var fade := 1.0 - gone * 2.0
				_halves.draw_line(top * full, top.lerp(low, line) * full, Color(hot, 0.6 * fade), 26.0 * fade, true)
				_halves.draw_line(top * full, top.lerp(low, line) * full, Color(1, 1, 1, fade), 9.0 * fade, true)
