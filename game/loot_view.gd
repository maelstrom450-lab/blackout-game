class_name LootView
extends Node3D
## A crate on the ground with what is inside written above it.

var _label := Label3D.new()


func _init() -> void:
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.5, 0.3, 0.36)
	m.mesh = box
	m.position.y = 0.15
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("caa24a")
	mat.emission_enabled = true
	mat.emission = Color("ffd966")
	mat.emission_energy_multiplier = 0.5
	m.material_override = mat
	add_child(m)
	_label.position.y = 0.9
	_label.font_size = 40
	_label.outline_size = 10
	_label.pixel_size = 0.007
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	Nameplates.adopt(_label)
	add_child(_label)


const MOST := 3  # lines, unless you point at it


## In a fight only the crate you point at says what is inside.
func sync(pile: Dictionary, p: SimActor, pointed := false, fight := false) -> void:
	position = GameMain.to_world(pile.pos)
	var gap := p.pos.distance_to(pile.pos)
	visible = gap < 14.0
	_label.visible = pointed or gap < 6.0 and not fight
	if not _label.visible:
		return
	var lines: Array[String] = []
	for i: Item in pile.items:
		if Compare.is_better(p, i):
			lines.push_front("^ " + i.title())
		else:
			lines.append(i.title())
	if lines.size() > MOST and not pointed:
		var more := lines.size() - MOST + 1
		lines.resize(MOST - 1)
		lines.append("and %d more" % more)
	_label.text = "\n".join(lines)
	_label.modulate = Color("fff0c0") if gap <= float(GameData.gear.loot.reach) else Color(1, 1, 1, 0.55)
