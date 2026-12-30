class_name Graphics
extends Node
## High or low, remembered on this computer. Low draws fewer pixels and leaves out shadows, glow and most drifting particles.
## It changes only the picture, never what you can see of the fight.

const SCALE := 0.75  # of the width and height; text and windows stay sharp
const FEW := 0.35  # of the particles
const SLOW := 28.0  # frames a second that count as too slow
const PATIENCE := 12.0  # seconds of it before the game mentions the setting

signal too_slow

static var low := false

var _slow := 0.0
var _said := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var file := ConfigFile.new()
	file.load(Sounds.settings)
	low = file.get_value("view", "low", false) == true
	_said = low or file.has_section_key("view", "low")  # whoever has chosen needs no hint
	get_tree().node_added.connect(func(n: Node) -> void:
		if low and _matters(n):
			_dress.call_deferred(n))
	if low:
		_all()


func _process(delta: float) -> void:
	if _said:
		return
	_slow = _slow + delta if Engine.get_frames_per_second() < SLOW and DisplayServer.window_is_focused() else 0.0
	if _slow > PATIENCE:
		_said = true
		too_slow.emit()


func toggle() -> void:
	low = not low
	_said = true
	var file := ConfigFile.new()
	file.load(Sounds.settings)
	file.set_value("view", "low", low)
	file.save(Sounds.settings)
	_all()
	get_tree().call_group("graphics_buttons", "set_text", _title())


func _all() -> void:
	var view := get_viewport()
	view.scaling_3d_scale = SCALE if low else 1.0
	view.msaa_3d = Viewport.MSAA_DISABLED if low else ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d") as Viewport.MSAA
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if low else Viewport.SCREEN_SPACE_AA_DISABLED
	for kind: String in ["Light3D", "GPUParticles3D", "WorldEnvironment"]:
		for n in get_tree().root.find_children("*", kind, true, false):
			_dress(n)


static func _matters(n: Node) -> bool:
	return n is Light3D or n is GPUParticles3D or n is WorldEnvironment


## Takes the costly part away, or gives back what was there before.
static func _dress(n: Variant) -> void:
	if not is_instance_valid(n):
		return
	var on: Object = n.environment if n is WorldEnvironment else n
	var what := "shadow_enabled" if n is Light3D else "glow_enabled" if n is WorldEnvironment else "amount_ratio"
	if on == null:
		return
	if low:
		if not on.has_meta("full"):
			on.set_meta("full", on.get(what))
		on.set(what, on.get_meta("full") * FEW if n is GPUParticles3D else false)
	elif on.has_meta("full"):
		on.set(what, on.get_meta("full"))
		on.remove_meta("full")


static func _title() -> String:
	return "Graphics: low" if low else "Graphics: high"


static func button(parent: Node, main: GameMain) -> Button:
	var b := Ui.button(parent, _title(), func() -> void: main.graphics.toggle())
	b.tooltip_text = "Low is for slower computers: no shadows, no glow, and a slightly softer picture."
	b.add_to_group("graphics_buttons")
	return b
