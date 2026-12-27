class_name BodyView
extends Node3D
## Where a player died: someone lying on the ground, with a soft light above that shows the way back.

var _label := Label3D.new()
var _body: Figure


func _init() -> void:
	var beam := CylinderMesh.new()
	beam.top_radius = 0.16
	beam.bottom_radius = 0.3
	beam.height = 5.0
	_mesh(beam, Color(0.75, 0.9, 1.0, 0.22), 0.8).position.y = 2.5
	_label.position.y = 1.3
	_label.font_size = 40
	_label.outline_size = 10
	_label.pixel_size = 0.007
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	Nameplates.adopt(_label)
	add_child(_label)


func _mesh(shape: Mesh, color: Color, glow: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = shape
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if color.a < 1.0 else BaseMaterial3D.TRANSPARENCY_DISABLED
	mat.emission_enabled = true
	mat.emission = Color(color, 1.0)
	mat.emission_energy_multiplier = glow
	m.material_override = mat
	add_child(m)
	return m


func sync(whose: SimActor, me: SimActor) -> void:
	position = GameMain.to_world(Remains.spot(whose))
	if _body == null:
		_body = Figure.new(Wardrobe.of(whose, ActorView.COLORS.get(whose.origin, Color("8fa3b5")), "lies " + ActorView.outfit(whose) + whose.display_name))
		_body.rotation = Vector3(PI / 2.0, 0.7, 0)
		_body.position.y = 0.2
		add_child(_body)
	_label.text = "Your body\n%s XP" % LogFormat.xp(int(whose.body.total)) if whose == me else "%s's body" % whose.display_name
	_label.modulate = Color("d8f0ff") if whose == me else Color(1, 1, 1, 0.6)
