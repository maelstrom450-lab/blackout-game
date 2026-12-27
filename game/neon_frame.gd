class_name NeonFrame
extends StyleBox
## The look of every panel, button and bar: a dark plate with two cut corners and a line of light.

var top := Color("0f1620")
var bottom := Color("0a0e14")
var line := Color("2a3a4a")
var accent := Color(0, 0, 0, 0)  # a bright line around the cut corner
var cut := 9.0
var both := true  # cuts the lower right corner too


static func make(from: Color, to: Color, edge: Color, corner: float, margin: float, light := Color(0, 0, 0, 0)) -> NeonFrame:
	var f := NeonFrame.new()
	f.top = from
	f.bottom = to
	f.line = edge
	f.cut = corner
	f.accent = light
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		f.set_content_margin(side, margin)
	return f


func _draw(on: RID, r: Rect2) -> void:
	if r.size.x < 1.0 or r.size.y < 1.0:
		return
	var c := minf(cut, minf(r.size.x, r.size.y) * 0.5)
	var d := c if both else 0.0
	var a := r.position
	var b := r.end
	var points := PackedVector2Array([Vector2(a.x + c, a.y), Vector2(b.x, a.y), Vector2(b.x, b.y - d), Vector2(b.x - d, b.y), Vector2(a.x, b.y), Vector2(a.x, a.y + c)])
	if d < 0.5:
		points.remove_at(3)
	if c < 0.5:
		points.remove_at(points.size() - 1)
	var colors := PackedColorArray()
	for p in points:
		colors.append(top.lerp(bottom, (p.y - a.y) / r.size.y))
	RenderingServer.canvas_item_add_polygon(on, points, colors)
	if line.a > 0.0:
		points.append(points[0])
		RenderingServer.canvas_item_add_polyline(on, points, PackedColorArray([line]), 1.0, true)
	if accent.a > 0.0:
		var far := minf(r.size.x * 0.4, 46.0)
		var down := minf(r.size.y * 0.4, 20.0)
		RenderingServer.canvas_item_add_polyline(on, PackedVector2Array([Vector2(a.x, a.y + c + down), Vector2(a.x, a.y + c), Vector2(a.x + c, a.y), Vector2(a.x + c + far, a.y)]), PackedColorArray([Color(accent, 0.0), accent, accent, Color(accent, 0.0)]), 2.0, true)
		if d > 0.5:
			RenderingServer.canvas_item_add_polyline(on, PackedVector2Array([Vector2(b.x, b.y - d - down), Vector2(b.x, b.y - d), Vector2(b.x - d, b.y), Vector2(b.x - d - far, b.y)]), PackedColorArray([Color(accent, 0.0), Color(accent, 0.6), Color(accent, 0.6), Color(accent, 0.0)]), 1.5, true)
