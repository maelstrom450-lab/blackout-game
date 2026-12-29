class_name Sounds
extends Node
## Plays the clips from game/audio, which design/make_sounds.gd makes. A clip named hit_1, hit_2, ... is one
## sound with several takes. What happens further away is quieter, and comes from its own side of the screen.

const HOME := "res://game/audio/"
const SIDES := 3  # steps from the middle to one side
const MOODS := {
	"station": "street", "undercity": "street", "dimblocks": "street", "theatre": "hall", "yard": "street", "scrapyard": "works",
	"drains": "tunnel", "shaft": "tunnel", "canalblocks": "tunnel", "fallentower": "hall", "stadium": "street", "starport": "hall", "overlook": "street", "baths": "tunnel", "crypt": "tunnel", "exchange1": "hall", "exchange2": "works", "exchange3": "tunnel",
	"longroad": "street", "drivein": "hall", "motel": "street", "farm": "works", "mile19": "works", "dam": "tunnel", "breakwater": "street", "thegrow": "tunnel", "cornices": "street", "spincycle": "works", "sealedlot": "hall", "unbuilt": "street",
	"foundry": "works", "docks": "works", "reactor": "works", "substation": "works", "maildepot": "works",
	"wing_1": "lab", "wing_2": "hall", "wing_3": "lab", "wing_4": "hall", "wing_army": "works", "wing_noon": "works", "wing_shift": "works", "wing_waterline": "tunnel", "wing_claims": "hall", "wing_quiet": "works", "wing_pressure": "works", "wing_review": "hall", "wing_minute": "hall", "glasshouse": "lab", "butchershall": "lab",
	"archive": "hall", "dreamden": "lab", "academy": "hall", "tickethall": "hall", "oldgym": "hall",
}  # anywhere else is "deep"
const MOOD_LEVEL := -15.0
const VOLUMES := {"Effects": "Effects", "Ambience": "Background"}

static var settings := "user://settings.cfg"  # tests point this elsewhere

var main: GameMain
var _clips: Dictionary = {}  # name -> takes
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _last: Dictionary = {}  # name -> when it last played, so ten blows at once are not ten times as loud
var _moods: Array[AudioStreamPlayer] = []
var _mood := ""
var _walked := 0.0
var _walk_from := Vector2.INF
var _beat := 0.0


func _ready() -> void:
	_buses()
	for file in ResourceLoader.list_directory(HOME):
		if file.begins_with("mood_") or not file.ends_with(".res"):
			continue
		var clip := file.get_basename()
		var parts := clip.rsplit("_", true, 1)
		if parts.size() == 2 and parts[1].is_valid_int():
			clip = parts[0]
		if not _clips.has(clip):
			_clips[clip] = []
		_clips[clip].append(load(HOME + file))
	for i in 16:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Ambience"
		p.volume_db = -60.0
		add_child(p)
		_moods.append(p)
	get_tree().node_added.connect(_on_node)


## One bus for what happens, split by side, and one for the background.
static func _buses() -> void:
	var file := ConfigFile.new()
	file.load(settings)
	AudioServer.set_bus_mute(0, file.get_value("sound", "muted", false))
	if AudioServer.get_bus_effect_count(0) == 0:  # ten things at once must not crackle
		var limit := AudioEffectHardLimiter.new()
		limit.ceiling_db = -1.0
		AudioServer.add_bus_effect(0, limit)
	for bus: String in VOLUMES:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(-1 + AudioServer.bus_count, bus)
		AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(bus), clampf(file.get_value("sound", bus, 0.8), 0.0, 1.0))
	for side in range(-SIDES, SIDES + 1):
		if AudioServer.get_bus_index("Side %d" % side) < 0:
			AudioServer.add_bus()
			var at := AudioServer.bus_count - 1
			AudioServer.set_bus_name(at, "Side %d" % side)
			AudioServer.set_bus_send(at, "Effects")
			var pan := AudioEffectPanner.new()
			pan.pan = 0.92 * side / SIDES
			AudioServer.add_bus_effect(at, pan)


# --- Settings -------------------------------------------------------------------------------

static func muted() -> bool:
	return AudioServer.is_bus_mute(0)


## Remembered on this computer, for every character.
static func toggle(tree: SceneTree) -> void:
	AudioServer.set_bus_mute(0, not muted())
	_remember("muted", muted())
	tree.call_group("mute_buttons", "set_text", _title())


static func _remember(key: String, value: Variant) -> void:
	var file := ConfigFile.new()
	file.load(settings)
	file.set_value("sound", key, value)
	file.save(settings)


static func _title() -> String:
	return "Sound: off (N)" if muted() else "Sound: on (N)"


static func mute_button(parent: Node) -> Button:
	var b := Ui.button(parent, _title(), func() -> void: toggle(parent.get_tree()))
	b.add_to_group("mute_buttons")
	return b


static func volume_sliders(parent: Node) -> void:
	for bus: String in VOLUMES:
		var row := HBoxContainer.new()
		parent.add_child(row)
		Ui.label(row, VOLUMES[bus], 14).custom_minimum_size.x = 110
		var slider := HSlider.new()
		slider.max_value = 1.0
		slider.step = 0.05
		slider.value = AudioServer.get_bus_volume_linear(AudioServer.get_bus_index(bus))
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slider.focus_mode = Control.FOCUS_NONE
		slider.value_changed.connect(func(v: float) -> void:
			AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(bus), v)
			_remember(bus, v))
		row.add_child(slider)


# --- Playing --------------------------------------------------------------------------------

func play(clip: String, loudness := -3.0, side := 0.0) -> void:
	var now := Time.get_ticks_msec()
	if now - int(_last.get(clip, -1000)) < 45 or not _clips.has(clip):
		return
	_last[clip] = now
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = (_clips[clip] as Array).pick_random()
	p.volume_db = loudness
	p.bus = "Side %d" % roundi(clampf(side, -1.0, 1.0) * SIDES)
	p.pitch_scale = randf_range(0.94, 1.07)
	p.play()


## Plays from one side: -1 is left, 1 is right.
func play_from(clip: String, side: float, loudness: float) -> void:
	play(clip, loudness, side)


## Plays where it happens, as heard from where you stand.
func play_at(clip: String, pos: Vector2, loudness := -3.0) -> void:
	var to := pos - main.player().pos
	play(clip, loudness - to.length() * 1.1, to.dot(Vector2(1, -1).normalized()) / 14.0)


func has(clip: String) -> bool:
	return _clips.has(clip)


## The sound that goes with what just happened. Places with their own rules play theirs themselves.
func hear(e: Dictionary) -> void:
	var me: int = main.player_id
	var mine: bool = e.get("actor", me) == me
	var own: bool = mine and e.get("attacker", me) == me and e.get("caster", me) == me
	var who := main.sim.find(e.get("caster", e.get("attacker", e.get("actor", me))))
	var at: Vector2 = who.pos if who else main.player().pos
	var hit := main.sim.find(e.target) if e.get("target") is int else null
	if e.has("sound") and e.type != "site":
		if mine:
			play(e.sound)
		return
	match str(e.type):
		"note":
			if mine:
				play("page")
		"swing":
			play_at("swing_big" if e.finisher else "swing", at, -3.0 if own else -8.0)
		"sweep", "wide":
			play_at("swing_big", at)
		"act", "slam":
			play_at("slam", at)
		"shout":
			play_at("shout", at)
		"pulse":
			play_at("hit", at)
		"blast":
			if not e.splash:
				play_at("spike" if e.spike else "shot", at)
		"buff":
			play_at("buff", at, -6.0 if own else -12.0)
		"mend":
			play_at("mend", at, -5.0 if own else -11.0)
		"barrier":
			play_at("barrier", at, -5.0 if own else -11.0)
		"weaken":
			play_at("hex", at, -5.0)
		"toxin":
			play_at("toxin", at, -5.0)
		"fizzle":
			play_at("dispel", at, -3.0 if own else -10.0)
		"dispel":
			play_at("dispel", at, -5.0)
		"identified":
			if mine:
				play("scan", -6.0)
		"recall":
			play_at("recall", at, -5.0)
		"info":
			if e.has("caster"):
				play_at("drone", at, -6.0)
		"loot":
			if mine:
				play("coins" if str(e.text).ends_with(" credits") else "loot", -6.0)
		"raise":
			if mine:
				play("raise", -5.0)
		"promotion":
			if mine:
				play("promotion")
		"site_done":
			if mine:
				play("strike", -1.0)
		"strike":
			if mine and e.left == 0:
				play("strike", -1.0)
		"quest":
			if mine:
				var text := str(e.text)
				play("beacon" if text.begins_with("Beacon lit") else "done" if text.begins_with("Finished") or " handed in: " in text or text.begins_with("Contract fulfilled") else "quest", -5.0)
		"shrine":
			if mine:
				play("strike", -2.0)
		"red_door":
			if mine:
				play("beacon", -3.0 if not e.known else -9.0)
		"relay":
			play("beacon" if str(e.text).begins_with("Relay lit") else "power")
		"travel":
			if mine:
				play("door", -7.0)
		"death":
			if e.actor == me:
				play("death")
			elif main.views.has(e.actor):
				var view: ActorView = main.views[e.actor]
				play_at("fall", Vector2(view.position.x, view.position.z))
	if e.type in ["attack", "blast", "slam_hit", "shock"] and hit:
		if e.has("parried"):
			play_at("parry", hit.pos, -5.0 if hit.id == me or own else -11.0)
		elif e.get("hit", false):
			var heavy: bool = e.type == "blast" or e.get("crit", false) or e.get("label", "") in ["Finisher", "Rush", "Slam", "Rend", "Sunder", "Breach"]
			if e.type == "shock":
				play_at("zap", hit.pos, -7.0)
			elif hit.id == me:
				play("hurt")
			else:
				play_at("heavy" if heavy else "hit", hit.pos, -3.0 if own else -8.0)
		if e.get("label", "") in ["Rush", "Breach"]:
			play_at("rush", at, -6.0)


# --- All the time ----------------------------------------------------------------------------

## A button that nobody can hear feels broken.
func _on_node(node: Node) -> void:
	if node is BaseButton and not node is KeyTile:
		(node as BaseButton).pressed.connect(func() -> void: play("click", -8.0))


func _process(delta: float) -> void:
	var here := ""
	if main and main.sim:
		here = MOODS.get(main.sim.arena.map_id, "deep")
		if not main.paused:
			_walk(main.player())
			_heartbeat(main.player(), delta)
	if here != _mood:
		_mood = here
		_moods.reverse()
		_moods[0].stop()
		if here:
			_moods[0].stream = load(HOME + "mood_%s.res" % here)
			_moods[0].volume_db = -50.0
			_moods[0].play()
	_moods[0].volume_db = move_toward(_moods[0].volume_db, MOOD_LEVEL if _mood else -60.0, delta * 25.0)
	_moods[1].volume_db = move_toward(_moods[1].volume_db, -60.0, delta * 25.0)
	if _moods[1].volume_db <= -60.0 and _moods[1].playing:
		_moods[1].stop()


func _walk(p: SimActor) -> void:
	if _walk_from == Vector2.INF or _walk_from.distance_to(p.pos) > 3.0:
		_walk_from = p.pos
	_walked += _walk_from.distance_to(p.pos)
	_walk_from = p.pos
	if _walked > 1.35 and p.alive:
		_walked = 0.0
		play("step", -26.0 if p.sneaking else -18.0)


## Below a third of your health you hear your own heart.
func _heartbeat(p: SimActor, delta: float) -> void:
	_beat -= delta
	if p.alive and p.hp < p.health_max * 0.3 and _beat <= 0.0:
		_beat = lerpf(0.65, 1.05, clampf(p.hp / (p.health_max * 0.3), 0.0, 1.0))
		play("heart", -2.0)
