class_name StairsView
extends RefCounted
## Stairs between floors, and the railings around places where you look down to the floor below.

const LIGHT := Color("6ff0d8")
const SHUT := Color("ff9a3c")


static func dress(parent: Node3D, arena: Arena) -> void:
	for s in arena.stairs:
		if s.hidden:
			continue
		_flight(parent, s.pos, s.name.get_slice(",", 0), SHUT if s.far else LIGHT)


## Low steps between two railings. You walk right over them: press the use key to take them.
static func _flight(parent: Node3D, at: Vector2, text: String, color: Color) -> void:
	var d := Detail.new()
	for i in 5:
		var y := 0.03 + i * 0.045
		d.box(Vector3(at.x, y, at.y + 0.72 - i * 0.36), Vector3(1.6, 0.05 + i * 0.045, 0.36), Color("59636e").lightened(i * 0.05))
		d.lit(Vector3(at.x, y * 2.0 + 0.02, at.y + 0.89 - i * 0.36), Vector3(1.5, 0.025, 0.05), color, 1.5)
	for x: float in [-0.9, 0.9]:
		for z: float in [-0.85, 0.0, 0.85]:
			d.rod(Vector3(at.x + x, 0.5, at.y + z), 0.035, 1.0, Color("aeb8c2"))
		d.rod(Vector3(at.x + x, 1.0, at.y), 0.045, 1.8, Color("c8d2dc"), "z")
		d.rod(Vector3(at.x + x, 0.55, at.y), 0.025, 1.8, Color("aeb8c2"), "z")
	d.build(parent, true)
	RoomBuilder._sign(parent, at, text, color.lightened(0.4), 1.7)
	var light := OmniLight3D.new()
	light.position = Vector3(at.x, 1.2, at.y)
	light.light_color = color
	light.light_energy = 1.3
	light.omni_range = 4.0
	parent.add_child(light)


## You look down on the floor below: a dark drop with a railing, and the lights of the room under it.
static func drop(parent: Node3D, r: Rect2, color: Color) -> void:
	var hole := RoomBuilder.box(parent, r, 0.0, 0.02, Color("07080c"))
	(hole.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var d := Detail.new()
	for y in int(r.size.y / 2.0):
		for x in int(r.size.x / 2.0):
			var at := r.position + Vector2(x * 2.0 + 1.0, y * 2.0 + 1.0)
			var pick := absi(hash(at))
			d.lit(Vector3(at.x, 0.024, at.y), Vector3(1.5, 0.008, 1.5), color.darkened(0.86 + pick % 4 * 0.03), 0.5)
			if pick % 3 == 0:
				d.lit(Vector3(at.x + 0.2, 0.03, at.y), Vector3(0.7, 0.008, 0.1), color.darkened(0.45), 0.8)
	var a := r.position
	var b := r.end
	var middle := r.get_center()
	for z: float in [a.y, b.y]:
		for high: float in [0.45, 0.95]:
			d.rod(Vector3(middle.x, high, z), 0.035, r.size.x, Color("b4bec8"), "x")
		for i in int(r.size.x / 2.0) + 1:
			d.rod(Vector3(a.x + i * 2.0, 0.48, z), 0.04, 0.95, Color("8d97a2"))
	for x: float in [a.x, b.x]:
		for high: float in [0.45, 0.95]:
			d.rod(Vector3(x, high, middle.y), 0.035, r.size.y, Color("b4bec8"), "z")
		for i in int(r.size.y / 2.0) + 1:
			d.rod(Vector3(x, 0.48, a.y + i * 2.0), 0.04, 0.95, Color("8d97a2"))
	d.build(parent, false)