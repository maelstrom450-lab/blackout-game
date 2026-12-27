class_name Ride
extends CanvasLayer
## A few seconds on the train: the tunnel going by outside, and somebody's reflection in the glass.

const LONG := 2.8

var _from: String
var _to: String
var _view: Control
var _time := 0.0


## Only a train ride looks like one: from the station to the Exchange's platform, or back.
static func between(a: String, b: String) -> bool:
	return (a == "station" and b == "exchange1") or (a == "exchange1" and b == "station")


static func show_ride(parent: Node, from: String, to: String) -> Ride:
	var r := Ride.new()
	r._from = from
	r._to = to
	r.layer = 60
	parent.add_child(r)
	return r


func _ready() -> void:
	_view = Control.new()
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_paint)
	add_child(_view)


func _process(delta: float) -> void:
	_time += delta
	_view.modulate.a = clampf((LONG - _time) / 0.5, 0.0, 1.0)
	_view.queue_redraw()
	if _time >= LONG:
		queue_free()


func _paint() -> void:
	var size := _view.size
	var u := size.y / 90.0
	var fast := smoothstep(0.0, 0.8, _time) * (1.0 - smoothstep(LONG - 1.1, LONG - 0.4, _time) * 0.85)
	var way := _time * 900.0 * u * 0.1
	var sway := sin(_time * 9.0) * u * 0.18 * fast
	_view.draw_rect(Rect2(Vector2.ZERO, size), Color("07080b"))
	# Outside: bricks, cables, and a lamp now and then.
	var pane := Rect2(size.x * 0.06, u * 18.0 + sway, size.x * 0.88, u * 42.0)
	_view.draw_rect(pane, Color("0d0e13"))
	for i in 5:
		_view.draw_rect(Rect2(pane.position.x, pane.position.y + u * (6.0 + i * 8.0) + sin(way * 0.002 + i) * u, pane.size.x, u * 0.5), Color("1c1f27"))
	for i in 9:
		var gap := size.x * 0.32
		var x := fposmod(i * gap - way * 3.0, gap * 9.0) - gap
		var glow := Color("ffb45a") if i % 4 else Color("58e0ff")
		for k in 6:
			_view.draw_rect(Rect2(x - k * u * 3.0 * fast, pane.position.y + u * (9.0 - k * 0.2), u * (3.0 + 16.0 * fast), u * (2.0 + k * 0.4)), Color(glow, 0.5 / (k + 1.0)))
	# The car around it.
	var wall := Color("4a5560")
	_view.draw_rect(Rect2(0, 0, size.x, pane.position.y), wall.darkened(0.35))
	_view.draw_rect(Rect2(0, pane.end.y, size.x, size.y), wall.darkened(0.45))
	_view.draw_rect(Rect2(0, pane.end.y + u * 2.0, size.x, u * 2.4), Subway.PAINT)
	for i in 5:
		_view.draw_rect(Rect2(size.x * (i * 0.235) - size.x * 0.0, pane.position.y - u, size.x * 0.06, pane.size.y + u * 2.0), wall.darkened(0.2))
	for i in 11:  # handles on straps
		var at := Vector2(size.x * (0.05 + i * 0.09), u * 9.0)
		var tip := at + Vector2(sin(_time * 5.0 + i * 0.4) * u * 1.6 * fast, u * 8.0)
		_view.draw_line(at, tip, Color("20262d"), u * 0.7)
		_view.draw_arc(tip + Vector2(0, u * 1.8), u * 1.8, 0, TAU, 20, Color("c8a878"), u * 0.6)
	_view.draw_rect(Rect2(0, u * 7.6, size.x, u * 1.1), Color("aab4be"))
	# The line above the door: where you were, and where you will be.
	var font := ThemeDB.fallback_font
	var mid := pane.end.y + u * 15.0
	var a := Vector2(size.x * 0.27, mid)
	var b := Vector2(size.x * 0.73, mid)
	_view.draw_line(a, b, Color("6a7480"), u * 0.8)
	var at := a.lerp(b, smoothstep(0.1, LONG - 0.6, _time))
	_view.draw_line(a, at, Color("ffb03a"), u * 1.0)
	for p: Array in [[a, GameData.maps[_from].name], [b, "Dead Exchange" if _to == "exchange1" else "Lantern Station"]]:
		var text := str(p[1]) if _from == "station" or p[0] == b else "Dead Exchange"
		_view.draw_circle(p[0], u * 1.8, Color("f4f0e0"))
		_view.draw_string(font, p[0] + Vector2(-size.x * 0.2, u * 7.0), text, HORIZONTAL_ALIGNMENT_CENTER, size.x * 0.4, int(u * 3.4), Color("f4f0e0"))
	_view.draw_circle(at, u * 1.3, Color("ffb03a"))
	# Lights that never quite agree with each other.
	if fast > 0.5 and int(_time * 11.0) % 13 == 0:
		_view.draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.45))