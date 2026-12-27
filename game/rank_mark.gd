class_name RankMark
extends Node3D
## The insignia over an enemy's head. The shape and the number of marks give its rank, the color says how dangerous it is to you.
## Five ranks to a shape: chevrons, bars, diamonds, stars, rings.

const STEP := 0.27
const BAND := 5

static var _icons: Dictionary = {}

var _paint: StandardMaterial3D
var _edge: StandardMaterial3D
var _name: Label3D


func _init(rank: int, tier: String) -> void:
	_paint = _flat(Color.WHITE, 6)
	var dark := _flat(Color(0.02, 0.03, 0.04, 0.85), 5)
	_edge = dark
	var count := rank % BAND + 1
	for i in count:
		var x := _offset(i, count)
		@warning_ignore("integer_division")
		var outline := shape(rank / BAND)
		_piece(outline, Vector2(x, 0), dark, 0.05)
		_piece(outline, Vector2(x, 0), _paint, 0.0)
	if tier == "boss":  # a crown
		var crown := PackedVector2Array([Vector2(-0.34, 0), Vector2(-0.34, 0.24), Vector2(-0.17, 0.1), Vector2(0, 0.3), Vector2(0.17, 0.1), Vector2(0.34, 0.24), Vector2(0.34, 0)])
		_piece(crown, Vector2(0, 0.2), dark, 0.05)
		_piece(crown, Vector2(0, 0.2), _paint, 0.0)
	elif tier == "elite":  # a line over the marks
		var line := PackedVector2Array([Vector2(-0.36, 0), Vector2(-0.36, 0.07), Vector2(0.36, 0.07), Vector2(0.36, 0)])
		_piece(line, Vector2(0, 0.2), dark, 0.05)
		_piece(line, Vector2(0, 0.2), _paint, 0.0)
	_name = Label3D.new()
	_name.font_size = 40
	_name.outline_size = 14
	_name.position.y = 0.85 if tier == "boss" else 0.62 if tier == "elite" else 0.52
	_name.no_depth_test = true
	_name.render_priority = 7
	_name.outline_render_priority = 6
	_name.visible = false
	Nameplates.adopt(_name)
	add_child(_name)


static func _offset(i: int, count: int) -> float:
	return (i - (count - 1) / 2.0) * STEP


## The same insignia as a flat white picture to tint, for windows and signs. With two ranks it reads "from - to".
static func icon(from: int, to := -1, height := 18) -> Texture2D:
	var key := Vector3i(from, to if to > from else from, height)
	if _icons.has(key):
		return _icons[key]
	var parts := ""
	var x := 0.0
	for rank: int in ([from] if key.y == from else [from, key.y]):
		if x > 0.0:
			parts += "<path d='M%.3f 0H%.3f' stroke='#fff' stroke-width='0.04'/>" % [x + 0.05, x + 0.17]
			x += 0.22
		var count := rank % BAND + 1
		@warning_ignore("integer_division")
		var outline := shape(rank / BAND)
		for i in count:
			var at := x + STEP / 2.0 + i * STEP
			var points := " ".join(Array(outline).map(func(p: Vector2) -> String: return "%.3f,%.3f" % [at + p.x, -p.y]))
			parts += "<polygon points='%s' fill='#fff' stroke='#05070a' stroke-width='0.05' stroke-linejoin='round' paint-order='stroke'/>" % points
		x += count * STEP
	var image := Image.new()
	image.load_svg_from_string("<svg xmlns='http://www.w3.org/2000/svg' width='%.2f' height='0.36' viewBox='0 -0.18 %.2f 0.36'>%s</svg>" % [x, x, parts], height / 0.36)
	_icons[key] = ImageTexture.create_from_image(image)
	return _icons[key]


static func shape(band: int) -> PackedVector2Array:
	match band:
		0:
			return PackedVector2Array([Vector2(-0.11, -0.1), Vector2(-0.11, 0.0), Vector2(0, 0.12), Vector2(0.11, 0.0), Vector2(0.11, -0.1), Vector2(0, 0.02)])
		1:
			return PackedVector2Array([Vector2(-0.045, -0.13), Vector2(-0.045, 0.13), Vector2(0.045, 0.13), Vector2(0.045, -0.13)])
		2:
			return PackedVector2Array([Vector2(0, -0.14), Vector2(-0.1, 0), Vector2(0, 0.14), Vector2(0.1, 0)])
	var out := PackedVector2Array()
	var sides := 10 if band == 3 else 14
	for i in sides:
		out.append(Vector2.UP.rotated(TAU * i / sides) * -(0.06 if band == 3 and i % 2 else 0.14 if band == 3 else 0.11))
	return out


## Says who it is, for whoever you point at or have chosen. During a fight the others' marks step back.
func show_threat(level: int, who: String, named: bool, back := false) -> void:
	_paint.albedo_color = Color(Threat.COLORS[level], 0.6 if back else 1.0)
	_edge.albedo_color.a = 0.45 if back else 0.85
	scale = Vector3.ONE * (0.7 if back else 1.0)
	_name.visible = named
	if named:
		_name.text = who
		_name.modulate = Threat.COLORS[level]


static func _flat(color: Color, order: int) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = true
	m.render_priority = order
	return m


func _piece(outline: PackedVector2Array, at: Vector2, material: Material, grow: float) -> void:
	var points := outline
	if grow > 0.0:
		var grown := Geometry2D.offset_polygon(outline, grow)
		if grown:
			points = grown[0]
	var corners := PackedVector3Array()
	for i in Geometry2D.triangulate_polygon(points):
		corners.append(Vector3(points[i].x + at.x, points[i].y + at.y, 0))
	if corners.is_empty():
		return
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = corners
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = material
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)