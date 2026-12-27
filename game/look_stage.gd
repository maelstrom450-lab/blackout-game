class_name LookStage
extends Control
## A wet street corner behind the title screen, where your characters stand. Drag to turn the one in front.

const SPOTS: Array[Vector3] = [Vector3.ZERO, Vector3(-1.0, 0, -1.35), Vector3(1.05, 0, -1.6), Vector3(0.1, 0, -2.1)]

var close := false  # near enough to see a face
var _world := SubViewport.new()
var _camera := Camera3D.new()
var _sign := Label3D.new()
var _figures: Array[Figure] = []
var _shown: Array[String] = []
var _turn := 0.0
var _lamp: OmniLight3D
var _time := 0.0


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := SubViewportContainer.new()
	frame.stretch = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(frame)
	_world.own_world_3d = true
	_world.msaa_3d = Viewport.MSAA_4X
	_world.gui_disable_input = true
	frame.add_child(_world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("05070a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("7f93b8")
	env.ambient_light_energy = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	var around := WorldEnvironment.new()
	around.environment = env
	_world.add_child(around)
	Surface.box(_world_root(), Rect2(-9, -3.4, 22, 12), -0.1, 0.1, "paving", Color("3a4150"), 1.0, 0.7)
	Surface.box(_world_root(), Rect2(-9, -3.8, 22, 0.4), 0.0, 6.0, "bricks", Color("3c3440"), 1.0, 0.2)
	Surface.box(_world_root(), Rect2(-9, -3.42, 22, 0.1), 0.0, 0.5, "concrete", Color("2c313a"))
	_sign.text = "BLACKOUT"
	_sign.font_size = 150
	_sign.pixel_size = 0.0052
	_sign.outline_size = 0
	_sign.shaded = false
	_sign.position = Vector3(0.0, 2.72, -3.3)
	_world.add_child(_sign)
	for strip: Array in [[Vector3(-2.3, 1.7, -3.34), Color("ff4fa0"), Vector3(0.06, 2.6, 0.06)], [Vector3(2.35, 1.7, -3.34), Color("35d8e8"), Vector3(0.06, 2.6, 0.06)]]:
		var bar := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = strip[2]
		bar.mesh = box
		bar.position = strip[0]
		var mat := StandardMaterial3D.new()
		mat.albedo_color = strip[1]
		RoomBuilder._glow_material(mat, strip[1], 3.0)
		bar.material_override = mat
		_world.add_child(bar)
		_light(strip[0] + Vector3(0, 0, 0.5), strip[1], 2.6, 5.0)
	_light(Vector3(-1.6, 2.6, 2.6), Color("ffe4c0"), 2.7, 7.0).shadow_enabled = true
	_light(Vector3(2.4, 1.7, 1.6), Color("8fb8ff"), 1.7, 6.0)
	_lamp = _light(Vector3(0, 2.1, -1.5), Color.WHITE, 3.0, 4.0)  # from behind, in the color of the class
	_camera.fov = 29.0
	_world.add_child(_camera)
	_camera.make_current()
	_aim(1.0)


func _world_root() -> Node3D:
	var root := Node3D.new()
	_world.add_child(root)
	return root


func _light(at: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	_world.add_child(l)
	return l


## Puts these on the street, the first of them in front. Does nothing if they already stand there.
func present(who: Array[SimActor], together := false) -> void:
	var names: Array[String] = []
	for a in who.slice(0, SPOTS.size()):
		names.append(ActorView.outfit(a) + a.display_name + str(together))
	if names == _shown:
		return
	_shown = names
	for f in _figures:
		f.queue_free()
	_figures.clear()
	for i in names.size():
		var color: Color = ActorView.COLORS.get(who[i].origin, Color.WHITE)
		var f := Figure.new(Wardrobe.of(who[i], color, names[i]))
		f.position = Vector3(-0.32 + (i - (names.size() - 1) / 2.0) * 0.88, 0, -1.3 if i == 0 else -0.5) if together else SPOTS[i]
		_world.add_child(f)
		_figures.append(f)
	if names:
		var main: Color = ActorView.COLORS.get(who[0].origin, Color.WHITE)
		_lamp.light_color = main
		_sign.modulate = main.lightened(0.15) * 1.6


## The one in front shows off a move.
func show_off(skill: String) -> void:
	if _figures:
		_figures[0].act(Gestures.SKILLS[skill])
		if Gestures.LIGHTS.has(skill):
			Effects.glow(_figures[0], _figures[0], Gestures.LIGHTS[skill], 0.5)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_turn += event.relative.x * 0.01


## The figure stands left of the middle, since the menu is on the right.
func _aim(weight: float) -> void:
	var goal := Vector3(0.62, 1.55, 2.75) if close else Vector3(1.42, 1.5, 6.3)
	_camera.position = _camera.position.lerp(goal, weight)
	_camera.rotation.x = lerpf(_camera.rotation.x, -0.02 if close else -0.055, weight)


func _process(delta: float) -> void:
	_time += delta
	_aim(1.0 - exp(-6.0 * delta))
	for i in _figures.size():
		_figures[i].rotation.y = PI + 0.3 + (_turn if i == 0 else 0.0) - (0.25 * i if i else 0.0)
		_figures[i].pose(delta, 0.0, 1.0, 0.9, false)
	_sign.visible = not close
	_sign.transparency = 0.35 if fmod(_time, 7.3) < 0.07 or absf(fmod(_time, 7.3) - 0.2) < 0.04 else 0.0  # an old sign
