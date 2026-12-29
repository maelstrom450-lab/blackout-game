class_name DronePanel
extends VBoxContainer
## The Drone's window: how it is doing, what it is up to, your orders to it and when it should fight.

const ORDERS := [["attack", "Attack", "Sends it at your target"], ["follow", "Follow", "Calls it back to your side"],
	["wait", "Wait", "It holds the spot it is on, and fights only what comes to it"], ["away", "Away", "Shuts it down. Building the next one takes as long as if it had been destroyed"]]
const STANCES := [["defend", "Defend", "It fights whatever attacks you or it, and whatever you fight"], ["assist", "Assist", "It fights only what you are fighting, or what you send it at"],
	["passive", "Passive", "It stops fighting at once, and starts again only when you send it at something"]]
const MASTER := [["guard", "Guard", "It stays with the friend you have targeted, and fights whatever attacks them"], ["go", "Go there", "Then click a spot: it goes there and holds it"],
	["shield", "Shield", "It shields the friend you have targeted, or you: extra armor for 8 seconds. Costs 25 Charge"]]
const QUIET := "On, the enemies it hits turn on it if it stands closer to them than you.\nOff, its hits leave them on whoever they are after, so a friend can hold them"
const PULL := "Hurt this much, it comes back to you by itself and fights nobody until it is repaired, or until you send it again"
const LOW := 0.3
const COLOR := Color("3f9a59")

static var ABOUT: Dictionary = _about()

var main: GameMain
var window: HudWindow
var _health: ProgressBar
var _doing: Label
var _effects: HFlowContainer
var _tiles: Dictionary = {}
var _quiet: Button
var _master: VBoxContainer
var _pull: Button
var _post: MeshInstance3D
var _was_low := false
var _known := 0  # the drone it showed last
var _wait_of := 0.0  # how long the next one takes


func _init(m: GameMain, w: HudWindow) -> void:
	main = m
	window = w
	add_theme_constant_override("separation", 4)
	_health = Ui.bar(self, COLOR, 20)
	_health.mouse_filter = Control.MOUSE_FILTER_STOP
	_health.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_health.tooltip_text = "Click to target your drone, for Mend and your buffs"
	_health.gui_input.connect(_on_health)
	_doing = Ui.label(self, "", 12, Color("cdd8e0"))
	_doing.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_effects = HFlowContainer.new()
	_effects.add_theme_constant_override("h_separation", 2)
	_effects.custom_minimum_size.y = 30
	add_child(_effects)
	_row(self, ORDERS)
	_master = VBoxContainer.new()
	_master.add_theme_constant_override("separation", 4)
	add_child(_master)
	_row(_master, MASTER)
	_pull = Ui.button(_master, "", func() -> void: main.order_drone("pull"))
	_pull.add_theme_font_size_override("font_size", 12)
	_pull.tooltip_text = PULL
	Ui.label(self, "When it fights", 11, Color("8fa6b8"))
	_row(self, STANCES)
	_quiet = Ui.button(self, "", func() -> void: main.order_drone("quiet"))
	_quiet.add_theme_font_size_override("font_size", 12)
	_quiet.tooltip_text = QUIET


static func _about() -> Dictionary:
	var out := {"drone_quiet": QUIET, "drone_pull": PULL}
	for entry: Array in ORDERS + STANCES + MASTER:
		out["drone_" + str(entry[0])] = entry[2]
	return out


func _row(into: Container, entries: Array) -> void:
	var row := Ui.row(into, 3)
	for entry: Array in entries:
		var b := KeyTile.new("", func() -> void: main.order_drone(entry[0]))
		b.custom_minimum_size = Vector2(54, 46)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var action: String = "drone_" + str(entry[0])
		b.show_action(action, entry[1], "", 0.0, true, entry[2] + "\nDrag it onto one of your keys to use it from there")
		b.set_drag_forwarding(func(_at: Vector2) -> Variant: return Hud.carry(action, main.action_name(action), -1, b), Callable(), Callable())
		row.add_child(b)
		_tiles[entry[0]] = b


func _on_health(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_health.accept_event()
		var d := Drone.of(main.sim, main.player())
		if d:
			main.selected_id = d.id
			main.engaged = false


## Called ten times a second.
func refresh(p: SimActor) -> void:
	var d := Drone.of(main.sim, p) if p.alive else null
	if d and d.id != _known:  # a new one brings its window back, even if you closed it for the last one
		if window.closed:
			window.reopen()
		_known = d.id
	var wait: float = p.cooldowns.get("drone", 0) * Simulation.DT
	_wait_of = maxf(_wait_of, wait) if wait > 0.0 else 0.0
	window.visible = (d != null or wait > 0.0) and p.knows("drone") and not window.closed
	_mark(d)
	for key: String in _tiles:
		var tile: KeyTile = _tiles[key]
		var stance: bool = key in Drone.STANCES
		tile.show_action(tile.action, tile.title, "", int(p.cooldowns.get(tile.action, 0)) * Simulation.DT, d != null or stance, tile.tooltip_text)
		tile.light(p.drone_stance == key if stance else d != null and (_order(d) == key or (key == "go" and main.placing)), false)
	_master.visible = p.arch == "dronemaster"
	_pull.text = "Comes back when hurt: %s" % ("at %d%%" % p.drone_pull if p.drone_pull else "never")
	_quiet.text = "Draws enemies: %s" % ("off" if p.drone_quiet else "on")
	EffectTile.fill(_effects, d.buffs if d else [], 26.0)
	if d == null:
		_was_low = false
		Ui.paint_bar(_health, Color("4a5a68"))
		Ui.set_bar(_health, _wait_of - wait, maxf(_wait_of, 0.1), "Ready in %d s" % ceili(wait))
		_doing.text = "You can build another one then"
		_health.modulate = Color.WHITE
		return
	var low := d.hp < d.health_max * LOW
	if low and not _was_low:
		main.sounds.play("alarm", -8.0)
	_was_low = low
	Ui.paint_bar(_health, Color("b0402f") if low else COLOR)
	_health.modulate = Color(1.6, 1.6, 1.6) if low and Time.get_ticks_msec() % 600 < 300 else Color.WHITE
	Ui.set_bar(_health, d.hp, d.health_max, "%d / %d" % [ceili(d.hp), d.health_max])
	_doing.text = _says(d)


static func _order(d: SimActor) -> String:
	return "attack" if d.order_id else "wait" if d.holding else "guard" if d.guard_id else "follow"


func _says(d: SimActor) -> String:
	var t := main.sim.find(d.target_id)
	if t and d.attacking:
		return "Fighting %s" % t.display_name
	if d.resting:
		return "Hurt, waiting for repairs"
	var friend := main.sim.find(d.guard_id)
	return "Holding its spot" if d.holding else "Looking after %s" % friend.display_name if friend else "Following you"


## A ring on the ground where it waits.
func _mark(d: SimActor) -> void:
	if _post == null or not is_instance_valid(_post):
		var torus := TorusMesh.new()
		torus.inner_radius = 0.5
		torus.outer_radius = 0.58
		_post = Scenery._mesh(main, torus, Vector3.ZERO, Color("7fffd0"))
		RoomBuilder._glow(_post, Color("7fffd0"), 1.4)
	_post.visible = d != null and d.holding
	if _post.visible:
		_post.position = GameMain.to_world(d.post) + Vector3(0, 0.05, 0)
