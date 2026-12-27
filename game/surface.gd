class_name Surface
extends RefCounted
## Materials for floors and walls: paving, planks, tiles and so on, all drawn by one shader.

const KINDS: Array[String] = ["paving", "planks", "tiles", "panels", "bricks", "grass", "roof", "plate", "concrete", "water", "molten"]

static var _made: Dictionary = {}


static func make(kind: String, color: Color, size := 1.0, wet := 0.0, grime := 0.5) -> ShaderMaterial:
	var key := "%s %s %.2f %.2f %.2f" % [kind, color.to_html(), size, wet, grime]
	if not _made.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = load("res://game/surface.gdshader")
		mat.set_shader_parameter("base", color)
		mat.set_shader_parameter("kind", KINDS.find(kind))
		mat.set_shader_parameter("size", size)
		mat.set_shader_parameter("wet", wet)
		mat.set_shader_parameter("grime", grime)
		_made[key] = mat
	return _made[key]


static func box(parent: Node3D, r: Rect2, bottom: float, height: float, kind: String, color: Color, size := 1.0, wet := 0.0, grime := 0.5) -> MeshInstance3D:
	var m := RoomBuilder.box(parent, r, bottom, height, color)
	m.material_override = make(kind, color, size, wet, grime)
	return m