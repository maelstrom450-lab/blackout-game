class_name GameMain
extends Node3D
## Draws the simulation and turns input into commands. It never changes game state itself.

const ZOOM_MIN := 10.0
const ZOOM_MAX := 26.5
const TAB_REACH := 14.0  # how far away Tab still finds someone
const TAB_FIGHT := 9.0  # and while somebody is after you
const LEAVE_DISTANCE := 6.0  # walking this far from your target ends the fight
const PICK_PIXELS := 48.0
const LOOK_DISTANCE := 20.0  # past this you lose sight of someone in town
const SAVE_EVERY := 30.0

var sim: Simulation
const GREET_AGAIN := 120000  # ms before the same person greets you again

var net := Net.new()
var graphics := Graphics.new()
var mailbox := Mailbox.new()
var _greeted: Dictionary = {}  # townspeople to when they last greeted you
var _greetings := 0
var pending_lobby := 0  # an invitation accepted before picking a character
var auto_origin := ""  # tests set this to skip the menu
var auto_map := "yard"
var save_id := ""
var _tabbed: Array[int] = []  # who Tab has had already, and when it was last used
var _tabbed_at := 0
var paused := false
var player_id := 0
var selected_id := 0:
	set(id):
		selected_id = id
		if id != 0:
			looking = {}
var looking: Dictionary = {}  # a townsperson you are looking at
var hud: Hud
var camera := Camera3D.new()
var zoom := 19.0
var views: Dictionary = {}
var loot_views: Dictionary = {}
var body_views: Dictionary = {}
const BAR_KEYS := 24

var picked := {}  # "health" and "charge" to the kind of supply its button uses, as in supply_key. Without one, the biggest first
var bar: Array[String] = []  # one action for each key, the last eight in a row that starts hidden
var own_keys: Dictionary = {}  # button to the key somebody chose for it, on this computer
var _bar_origin := ""
var _menu: StartMenu
var _world: Node3D
var _world_of: Arena
var _gate_boxes: Array[Node3D] = []
var _relay_boxes: Array[MeshInstance3D] = []
var _vault_door: MeshInstance3D
var _beacons: Array[BeaconView] = []
var shrine_view: ShrineView
var _switch_boxes: Array[MeshInstance3D] = []
var _cache_boxes: Array[MeshInstance3D] = []
var _caps: Array[Node3D] = []
var _power_shown := false
var _look_ring: MeshInstance3D
var placing := false  # the next click tells your drone where to go
var _errand: ErrandView
var _place: PlaceView
var _site: SiteView
var _intro: BossIntro
var _way_signs: Dictionary = {}  # where a way out leads, to the signs over it that tell its ranks
var _signs_in := 0.0  # until those and the quest marks are looked at again
var _marks: Dictionary = {}  # quest giver to the mark over them
var _save_in := SAVE_EVERY
var _threats: Dictionary = {}  # enemy to [level, when to look again]
var engaged := false  # fighting the target until it is dead or you leave it
var _hit_at := -10000  # when you last hit someone or were hit, in milliseconds
var _unseen := 0.0
var _accumulator := 0.0
var _last_move := Vector2.ZERO
var _closing := false
var _resend := 0.0  # a guest repeats an order only when there was time to see it done
var _fought_at := Vector2.ZERO  # where you were in this fight a frame ago
var _steps: Array[Array] = []  # a guest's last steps: [time, way]
var _shake := 0.0
var shakes := false  # whether the picture shakes on heavy blows, chosen in the menu
var sounds := Sounds.new()


## Wet ground would mirror every lamp as a white ball. Portraits have a stage of their own and keep the shine.
func _dull(node: Node) -> void:
	if node is OmniLight3D and node.get_viewport() == get_viewport():
		(node as OmniLight3D).light_specular = 0.0


func _ready() -> void:
	get_tree().node_added.connect(_dull)
	if DisplayServer.get_name() != "headless":
		Ui.dress()
		Screen.restore()
	_bind_keys()
	get_tree().auto_accept_quit = false
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.far = 120.0
	add_child(camera)
	camera.make_current()
	sounds.main = self
	add_child(sounds)
	graphics.too_slow.connect(func() -> void: net.say("Running slowly? Esc, then Graphics, has a low setting"))
	add_child(graphics)
	net.main = self
	add_child(net)
	add_child(mailbox)
	mailbox.arrived.connect(func() -> void: net.say("Your feedback has arrived. Thank you!"))
	if auto_origin != "":
		begin({"origin": auto_origin, "map": auto_map}, "")
	else:
		_menu = StartMenu.new()
		_menu.main = self
		add_child(_menu)


## Starts playing a saved character, or a new one when the data only names an origin.
func begin(data: Dictionary, id: String) -> void:
	save_id = id
	sim = Simulation.new(randi(), true, false, GameData.home_map)
	sim.entrances = true
	var hero := SaveGame.unpack_actor(data.actor) if data.has("actor") else ActorFactory.newcomer(data.origin)
	if data.get("name", "") != "":
		hero.display_name = data.name
	if data.has("face"):
		hero.face = Looks.tidy(data.face, hero.origin)
	player_id = sim.add(hero, sim.arena.spawn).id
	sim.travel(data.get("map", GameData.home_map))
	_reset_bar()
	picked = data.get("picked", {})
	if data.has("bar") and data.bar.size() >= 16:
		bar.assign(data.bar)
		bar.resize(BAR_KEYS)
		for i in bar.size():
			if hero.origin == "paragon" and bar[i] in ["rush", "taunt", "warcry"] and not hero.can_use(bar[i]):
				bar[i] = ""
	hud = Hud.new()
	hud.main = self
	add_child(hud)
	if not data.has("actor"):
		sim._emit("info", {"text": "Walk with WASD. Click someone to look at them, and again to fight or talk. H opens the field guide."})
	if data.has("actor") and int(data.actor.version) < 5:
		sim._emit("info", {"text": "Skills and stats have new prices, so all your XP is free to spend again (C)"})
	if hero.has_meta("unhoned"):
		var news: Dictionary = hero.get_meta("unhoned")
		sim._emit("info", {"text": "Honing and Echo Chips no longer give Weapon Skill. It came off %d of your things. You got back %d credits%s" % [news.pieces, news.credits,
			" and %d %s, which Tinker Brask tunes to another skill for free" % [news.chips, "chip" if news.chips == 1 else "chips"] if news.chips else ""]})
	_show_world()
	if _menu:
		_menu.queue_free()
		_menu = null
	save()
	if pending_lobby:
		net.steam.join(pending_lobby)
		pending_lobby = 0


## Draws the map you are on, replacing the last one.
func _show_world() -> void:
	if _world:
		_world.queue_free()
	_world_of = sim.arena
	_world = RoomBuilder.build(sim.arena)
	add_child(_world)
	_marks.clear()
	_way_signs.clear()
	_signs_in = 0.0
	for e in sim.arena.exits:
		var to := Descent.behind(player(), e)
		if Threat.advice(to) != "":
			var note := RoomBuilder._sign(_world, e.pos, (GameData.maps[to].name + "\n" if e.has("next") else "") + Threat.advice(to), Color.WHITE, 0.85)
			note.font_size = 32
			_way_signs[to] = [note]
			var marks := Threat.marks(to)
			if marks:
				var insignia := Sprite3D.new()
				insignia.texture = RankMark.icon(marks[0], marks[1], 64)
				insignia.pixel_size = 0.0065
				insignia.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				insignia.no_depth_test = true
				insignia.position = Vector3(e.pos.x, 0.42, e.pos.y)
				_world.add_child(insignia)
				_way_signs[to].append(insignia)
	_relay_boxes = RoomBuilder.relay_boxes(_world, sim.arena)
	_beacons = RoomBuilder.beacons(_world, sim.arena)
	_switch_boxes = RoomBuilder.switch_boxes(_world, sim.arena)
	_cache_boxes = RoomBuilder.cache_boxes(_world, sim.arena)
	_caps = RoomBuilder.glowcaps(_world, sim.arena)
	_vault_door = RoomBuilder.vault(_world, sim.arena)
	_gate_boxes = RoomBuilder.gates(_world, sim.arena)
	_power_shown = false
	_errand = ErrandView.make(self, _world)
	NeedMarks.make(self, _world)
	RiftView.make(self, _world)
	AscentView.make(self, _world)
	shrine_view = ShrineView.make(self, _world)
	_place = PlaceView.make(self, _world)
	_site = SiteView.make(self, _world)
	for n in sim.arena.npcs:
		if n.role == "quests" or GameData.quests.values().any(func(q: Dictionary) -> bool: return q.giver == n.key):
			_marks[n.key] = RoomBuilder._sign(_world, n.pos, "", Color("ffd23f"), 3.2)
			(_marks[n.key] as Label3D).font_size = 130
	var torus := TorusMesh.new()
	torus.inner_radius = 0.72
	torus.outer_radius = 0.84
	_look_ring = Scenery._mesh(_world, torus, Vector3.ZERO, Color("9fd8ff"))
	RoomBuilder._glow(_look_ring, Color("9fd8ff"), 1.6)
	_look_ring.visible = false
	looking = {}
	selected_id = 0
	engaged = false
	var view: ActorView = views.get(player_id)
	if view:
		view.position = to_world(player().pos)
	_place_camera(1.0)


## Relays glow green once lit. With all of them lit the whole zone brightens.
func _show_relays() -> void:
	var states := Explore.states(sim)
	var power := Explore.has_power(sim)
	for i in _relay_boxes.size():
		var on: bool = power or (states.has(i) and states[i].lit)
		var mat := _relay_boxes[i].material_override as StandardMaterial3D
		mat.emission = Color("5dff9a") if on else Color("ff8a3c")
		mat.emission_energy_multiplier = 1.6 if on else 0.5 + 0.4 * sin(Time.get_ticks_msec() / 300.0)
	for b in _beacons:
		b.show_state(player().found.has(b.key), get_process_delta_time())
	for i in _switch_boxes.size():
		var used := Gates.is_open(sim.arena, sim.arena.switches[i].key)
		(_switch_boxes[i].material_override as StandardMaterial3D).emission = Color("5dff9a") if used else Color("ffb13c")
	for i in _cache_boxes.size():
		_cache_boxes[i].visible = int(sim.caches.get(sim.arena.caches[i].key, 0)) <= sim.tick
	for i in _caps.size():
		var ripe := Glowcaps.is_ripe(sim, Glowcaps.all(sim.arena)[i])
		_caps[i].scale = _caps[i].scale.lerp(Vector3.ONE * (1.0 if ripe else 0.2), 0.1)
	for i in _gate_boxes.size():
		if sim.arena.lock(sim.arena.gates[i].key).has("drives"):  # what blocks a road drives off
			_gate_boxes[i].position.z = lerpf(_gate_boxes[i].position.z, -40.0 if sim.arena.gates[i].open else 0.0, 0.015)
			_gate_boxes[i].visible = _gate_boxes[i].position.z > -36.0
			continue
		if sim.arena.lock(sim.arena.gates[i].key).has("lifts"):
			_gate_boxes[i].position.y = lerpf(_gate_boxes[i].position.y, 7.0 if sim.arena.gates[i].open else 0.0, 0.02)
			_gate_boxes[i].visible = _gate_boxes[i].position.y < 6.5
			continue
		_gate_boxes[i].position.y = lerpf(_gate_boxes[i].position.y, -2.2 if sim.arena.gates[i].open else 0.0, 0.03 if sim.arena.gates[i].wet else 0.12)
		_gate_boxes[i].visible = _gate_boxes[i].position.y > -2.0
	if _vault_door:
		_vault_door.visible = int(sim.caches.get(sim.arena.vault.key, 0)) <= sim.tick
	if power != _power_shown:
		_power_shown = power
		for child in _world.get_children():
			if child is WorldEnvironment:
				(child as WorldEnvironment).environment.ambient_light_energy = 0.6 if power else 0.16


## Characters started by tests have no id and are never saved.
func save() -> void:
	_save_in = SAVE_EVERY
	if save_id == "" or sim == null:
		return
	var ok := SaveGame.write(save_id, {"actor": SaveGame.pack_actor(player()), "bar": bar, "picked": picked, "time": Time.get_unix_time_from_system()})
	if not ok:
		hud.add_event({"type": "info", "text": "Saving failed. Your last save is still there."})


func leave() -> void:
	if _closing:
		return
	_closing = true
	save()
	await net.goodbye()
	save()
	save_id = ""
	get_tree().reload_current_scene()


## The X of the window, Alt+F4 and Quit all come here. In a game it asks for feedback first; a second time it just goes.
func quit() -> void:
	if _closing:
		return
	if sim == null or hud.farewell.visible:
		close_game()
		return
	save()
	hud.farewell.ask()


func close_game() -> void:
	if _closing:
		return
	_closing = true
	save()
	if sim:
		await net.goodbye()
		save()
	get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit()


func _bind_keys() -> void:
	var keys: Dictionary = GameData.controls.keys.duplicate()
	var file := ConfigFile.new()
	file.load(Sounds.settings)
	for i in BAR_KEYS:
		var chosen: Variant = file.get_value("keys", "button_%d" % i, "?")
		if chosen is String and chosen != "?" and (chosen == "" or _key_event(chosen).physical_keycode != KEY_NONE):
			own_keys[i] = chosen
		_bind_slot(i)
	for action: String in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		InputMap.action_add_event(action, _key_event(keys[action]))


## "Ctrl+1" and the like.
static func _key_event(words: String) -> InputEventKey:
	var e := InputEventKey.new()
	var parts := words.split("+")
	e.ctrl_pressed = "Ctrl" in parts
	e.alt_pressed = "Alt" in parts
	e.physical_keycode = OS.find_keycode_from_string(parts[-1])
	return e


func slot_key(slot: int) -> String:
	return own_keys.get(slot, GameData.controls.slot_keys[slot])


func _bind_slot(slot: int) -> void:
	var action := "slot_%d" % slot
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	InputMap.action_erase_events(action)
	if slot_key(slot):
		InputMap.action_add_event(action, _key_event(slot_key(slot)))


## Gives a button the key you want. Returns why not, or "". A key another button had moves over.
func choose_key(slot: int, event: InputEventKey) -> String:
	var code := event.physical_keycode if event.physical_keycode else event.keycode
	var key := OS.get_keycode_string(code)
	if code == KEY_DELETE or code == KEY_BACKSPACE:
		key = ""
	else:
		if not event.ctrl_pressed and not event.alt_pressed:
			for action: String in GameData.controls.keys:
				if GameData.controls.keys[action] == key:
					return "%s already does something else: %s" % [key, action.replace("_", " ")]
		key = ("Ctrl+" if event.ctrl_pressed else "") + ("Alt+" if event.alt_pressed else "") + key
	for i in BAR_KEYS:
		if i != slot and key and slot_key(i) == key:
			own_keys[i] = ""
			_bind_slot(i)
	own_keys[slot] = key
	_bind_slot(slot)
	var file := ConfigFile.new()
	file.load(Sounds.settings)
	for i: int in own_keys:
		file.set_value("keys", "button_%d" % i, own_keys[i])
	file.save(Sounds.settings)
	return ""


## The buttons a key press means. With Ctrl or Alt only those that ask for it. Shift means yourself, and never counts.
func _pressed_slots(event: InputEventKey) -> Array:
	var plain := event.duplicate() as InputEventKey
	plain.shift_pressed = false
	var exact := range(BAR_KEYS).filter(func(i: int) -> bool: return plain.is_action("slot_%d" % i, true))
	return exact if exact or event.ctrl_pressed or event.alt_pressed else range(BAR_KEYS).filter(func(i: int) -> bool: return plain.is_action("slot_%d" % i))


func player() -> SimActor:
	return sim.find(player_id)


func target() -> SimActor:
	return sim.find(selected_id)


func command(type: SimCommand.Type, key := "", target_id := 0, amount := 0) -> void:
	sim.send(SimCommand.make(type, player_id, key, target_id, amount))


func _process(delta: float) -> void:
	if sim == null:
		return
	net.poll(delta)
	if paused and net.mode == Net.Mode.ALONE and not net.is_joining():
		return
	_save_in -= delta
	if _save_in <= 0.0:
		save()
	if net.mode != Net.Mode.ALONE:
		hud.console_panel.visible = false
	_read_held_input()
	_keep_fighting(delta)
	_accumulator = minf(_accumulator + delta, 0.25)
	_resend -= delta
	var played := net.play(_accumulator)
	_accumulator = played[1]
	for e: Dictionary in played[0]:
		_show_event(e)
	if sim.arena != _world_of:
		_show_world()
	if player().origin != _bar_origin:
		_reset_bar()
	if selected_id != 0 and target() == null:
		selected_id = 0
	if selected_id == 0 and looking.is_empty() and player().attacking:  # you hit back at the next one, so that is your target now
		selected_id = player().target_id
	if looking and looking.pos.distance_to(player().pos) > LOOK_DISTANCE:
		looking = {}
	_look_ring.visible = not looking.is_empty()
	if looking:
		_look_ring.position = Vector3(looking.pos.x, 0.05, looking.pos.y)
	_predict_player(delta)
	_sync_views(_accumulator / Simulation.DT, delta)
	hud.cast_bar.show_cast(player(), action_name(player().spell) if player().spell else "", _accumulator / Simulation.DT)
	_show_relays()
	_signs_in -= delta
	if _signs_in <= 0.0:
		_signs_in = 0.1  # both take a while to work out, and nobody sees a tenth of a second
		_refresh_signs()
	_place_camera(1.0 - exp(-10.0 * delta))
	_shake = maxf(0.0, _shake - delta * 1.6) if shakes else 0.0
	camera.h_offset = randf_range(-1, 1) * _shake * _shake * 1.4
	camera.v_offset = randf_range(-1, 1) * _shake * _shake * 1.4


## What waits at each person, and how dangerous each way out is.
func _refresh_signs() -> void:
	for to: String in _way_signs:
		for s: Node3D in _way_signs[to]:
			s.set("modulate", Threat.COLORS[Threat.of_place(player().rank(), to)])
	for key: String in _marks:
		(_marks[key] as Label3D).text = Quests.mark(player(), key)


func _predict_player(delta: float) -> void:
	var p := player()
	var view: ActorView = views.get(player_id)
	if view == null or view.shown_outfit != ActorView.outfit(p):
		return
	var velocity := Vector2.ZERO
	if p.alive and p.stun_ticks == 0 and not Entrances.holds(sim, p):
		if p.dash_target != 0 or (_last_move == Vector2.ZERO and p.move_dir == Vector2.ZERO and p.moving):
			velocity = (p.pos - p.prev_pos) / Simulation.DT
		else:
			velocity = _last_move * p.speed * sim._speed_share(p, null)
	var ahead := velocity * _accumulator
	if net.mode == Net.Mode.GUEST:
		# The host has not seen your last steps yet, so they are added to where it has you.
		var now := Time.get_ticks_msec() / 1000.0
		_steps.append([now, velocity * delta])
		while _steps and _steps[0][0] < now - net.lag - Simulation.DT:
			_steps.pop_front()
		for step: Array in _steps:
			ahead += step[1]
		# Where the host has you moves once a tick, so it is spread over the frames between.
		ahead += p.prev_pos.lerp(p.pos, _accumulator / Simulation.DT) - p.pos - velocity * _accumulator
	var bodies: Array[Vector2] = []
	for e in sim.actors:
		if e.team != p.team and e.alive and p.dash_target == 0 and e.pos.distance_to(p.pos) < 3.0:
			bodies.append(e.pos)
	view.predict(p, velocity, ahead, sim.arena, delta, net.mode == Net.Mode.GUEST, bodies)


## Is this enemy already fighting you, your drone or your group?
func after_us(e: SimActor) -> bool:
	if e == null or not e.alive or e.team != 1 or not (e.attacking or e.mind == SimActor.Mind.CHASE):
		return false
	var prey := sim.find(e.target_id)
	return prey != null and (prey.id == player_id or prey.owner_id == player_id or (player().group != 0 and prey.group == player().group))


func _nearest_foe(reach: float) -> SimActor:
	var out: SimActor = null
	for a in sim.actors:
		if after_us(a) and a.pos.distance_to(player().pos) < reach and sim.can_see(player(), a):
			reach = a.pos.distance_to(player().pos)
			out = a
	return out


## How dangerous an enemy is to you. Looked at again twice a second.
func threat(e: SimActor) -> int:
	var now := Time.get_ticks_msec()
	if not _threats.has(e.id) or now >= int(_threats[e.id][1]):
		_threats[e.id] = [Threat.of(player(), e, Drone.of(sim, player())), now + 500 + e.id % 7 * 20]
	return _threats[e.id][0]


## Once started, a fight goes on by itself: the simulation walks up, around corners if need be, and swings.
## A click on empty ground only ever takes on someone who is already after you.
func _engage(ground := false) -> void:
	var p := player()
	var t := target()
	if ground and not (after_us(t) and sim.can_see(p, t)):
		t = _nearest_foe(6.0)
		if t == null:
			return
		selected_id = t.id
	engaged = t != null and t.alive and t.team == 1 and sim.can_see(p, t)  # nobody runs at what they can't see
	_fought_at = p.pos
	_unseen = 0.0
	if engaged:
		command(SimCommand.Type.ATTACK, "", t.id)


func _disengage() -> void:
	if engaged:
		engaged = false
		command(SimCommand.Type.STOP_ATTACK)


## Stepping aside does not end a fight, so you can dodge and carry on. Walking well away does, and so does losing sight.
func _keep_fighting(delta: float) -> void:
	if not engaged:
		return
	var p := player()
	var t := target()
	if t == null or not t.alive or t.team != 1 or not p.alive:
		_disengage()
		return
	# Waking up in the safe zone, or coming home, ends the fight. Nobody walks back out by themselves.
	if p.pos.distance_to(_fought_at) > 4.0:
		_disengage()
		return
	_fought_at = p.pos
	_unseen = 0.0 if sim.can_see(p, t) else _unseen + delta
	if _unseen > 1.5 or (_last_move != Vector2.ZERO and p.pos.distance_to(t.pos) > LEAVE_DISTANCE):
		_disengage()
	elif (p.answering or not p.attacking or p.target_id != t.id) and _may_repeat():
		command(SimCommand.Type.ATTACK, "", t.id)


func _may_repeat() -> bool:
	if net.mode != Net.Mode.GUEST:
		return true
	if _resend > 0.0:
		return false
	_resend = net.lag + 0.15
	return true


func _read_held_input() -> void:
	var stick := Input.get_vector("move_left", "move_right", "move_down", "move_up")
	var dir := (Vector2(1, -1) * stick.x + Vector2(-1, -1) * stick.y).normalized() * minf(1.0, stick.length())
	if paused or hud.is_typing():
		dir = Vector2.ZERO
	if dir != _last_move or (dir != Vector2.ZERO and player().move_dir == Vector2.ZERO and _may_repeat()):
		_last_move = dir
		sim.send(SimCommand.move(player_id, dir))


# --- Keys and actions -------------------------------------------------------

func _reset_bar() -> void:
	_bar_origin = player().origin
	bar.assign(GameData.origins[_bar_origin].hotbar + GameData.controls.common_slots)
	bar.resize(BAR_KEYS)


func assign(slot: int, action: String) -> void:
	bar[slot] = action


static func supply_key(item: Item) -> String:
	return "%s:%d" % [item.family, item.tier]


static func supply_name(key: String) -> String:
	return Item.make(key.get_slice(":", 0), int(key.get_slice(":", 1))).title()


## Every kind you carry for a button, the biggest first.
func supplies(kind: String) -> Array[Item]:
	var out: Array[Item] = []
	for i in player().pack:
		if i.is_supply() and i.def().use == kind and not out.any(func(x: Item) -> bool: return supply_key(x) == supply_key(i)):
			out.append(i)
	out.sort_custom(func(a: Item, b: Item) -> bool: return a.amount() > b.amount())
	return out


## What the button would use now: the kind you picked, or the biggest.
func supply(kind: String) -> Item:
	for i in supplies(kind):
		if picked.get(kind, "") in ["", supply_key(i)]:
			return i
	return null


## The friend you have targeted, or yourself.
func _friend(on_self := false) -> int:
	var t := target()
	return t.id if t and t.team == 0 and not on_self else player_id


func supply_left(key: String) -> int:
	return Item.total(player().pack, func(x: Item) -> bool: return supply_key(x) == key)


func available_actions() -> Array[String]:
	var out: Array[String] = [""]
	for routine: String in GameData.routines:
		if player().can_use(routine) or GameData.skills.get(routine, {"group": ""}).group == "core":
			out.append(routine)
	out.append_array(GameData.controls.actions.keys())
	if player().can_use("drone"):
		out.append_array(GameData.controls.drone_actions.keys())
	if player().arch == "dronemaster":
		out.append_array(GameData.controls.master_actions.keys())
	return out


func action_name(action: String) -> String:
	if action == "":
		return "-"
	for list: Dictionary in [GameData.controls.actions, GameData.controls.drone_actions, GameData.controls.master_actions]:
		if list.has(action):
			return list[action]
	return GameData.move_name(action)


func trigger(slot: int, on_self: bool) -> void:
	var action := bar[slot]
	match action:
		"":
			return
		"use_health", "use_charge":
			var kind := action.trim_prefix("use_")
			var one := supply(kind)
			if one:
				command(SimCommand.Type.USE_ITEM, "", _friend(on_self) if one.is_ghost() else 0, one.id)
			elif picked.get(kind, ""):
				hud.add_event({"type": "info", "text": "You are out of %ss. Right-click the button to pick another kind" % supply_name(picked[kind])})
			else:
				command(SimCommand.Type.USE_ITEM, kind)
		"refresh":
			command(SimCommand.Type.REFRESH_BUFFS)
		"use":
			use()
		"repair_all":
			command(SimCommand.Type.REPAIR)
		"swap_set":
			command(SimCommand.Type.SWAP_SET)
		"toggle_mend":
			command(SimCommand.Type.TOGGLE_MEND)
		_ when GameData.controls.drone_actions.has(action) or GameData.controls.master_actions.has(action):
			order_drone(action.trim_prefix("drone_"))
		_:
			cast(action, on_self)


func order_drone(what: String) -> void:
	if what == "go" and Drone.of(sim, player()):
		placing = not placing
		if placing:
			hud.add_event({"type": "info", "text": "Click where your drone should go. Esc or a right-click calls it off"})
		return
	command(SimCommand.Type.DRONE, what, selected_id if what in ["attack", "guard", "shield"] else 0)


## The spot on the floor under the mouse.
func _send_drone(at: Vector2) -> void:
	placing = false
	var spot: Variant = Plane(Vector3.UP, 0.0).intersects_ray(camera.project_ray_origin(at), camera.project_ray_normal(at))
	if spot is Vector3:
		var c := SimCommand.make(SimCommand.Type.DRONE, player_id, "go")
		c.direction = Vector2(spot.x, spot.z)
		sim.send(c)


## What the Use key would do right now: loot first, then people, then ways out.
func nearby() -> Dictionary:
	var p := player()
	for pile in sim.loot:
		if pile.pos.distance_to(p.pos) <= float(GameData.gear.loot.reach):
			return {"kind": "loot", "text": "Take loot"}
	var npc := sim.arena.near(sim.arena.npcs, p.pos)
	if not npc.is_empty():
		return {"kind": "npc", "npc": npc, "text": ({"transit": "Read the ", "beam": "Use the ", "loom": "Use ", "lift": "Take the ", "amps": "Open ", "light": "Read the "}.get(npc.role, "Talk to ") as String) + str(npc.name)}
	var job := Errands.near(sim, p)
	if not job.is_empty():
		return {"kind": "errand", "text": job.text}
	var cache := Explore.near_cache(sim, p)
	if not cache.is_empty():
		var chance := Explore.open_chance(p, sim.arena)
		return {"kind": "cache", "text": "Pick the lock, %.0f%%" % (chance * 100) if chance > 0.0 else "Locked: needs more Lockwork"}
	if not Vault.near_vault(sim, p).is_empty():
		return {"kind": "vault", "text": "Open the vault" if p.keys.has(sim.arena.map_id) else "Vault: %s has the key" % Vault.holder_name(sim.arena)}
	var cap := Glowcaps.near(sim, p)
	if not cap.is_empty():
		return {"kind": "cap", "text": Glowcaps.use_text(p, cap)}
	var gate := Gates.near(sim, p)
	if not gate.is_empty():
		var why := Gates.blocked(sim.arena, p, gate)
		return {"kind": "gate", "text": why if why else "Open the shortcut" if gate.key == "" else "Open the red door" if gate.key == Shrines.KEY else "The last door" if gate.key == Locker.KEY else "Open the door", "gate": gate}
	var relay := Explore.near_relay(sim, p)
	if not relay.is_empty():
		return {"kind": "relay", "text": "Switch on the relay"}
	var pull := Gates.near_switch(sim, p)
	if not pull.is_empty():
		return {"kind": "switch", "text": pull.name}
	var way := sim.arena.near(sim.arena.exits, p.pos)
	if not way.is_empty():
		var to := Descent.behind(p, way)
		var why := sim.travel_blocked(p, to)
		var out := {"kind": "exit", "to": to, "text": "%s: %s" % [GameData.maps[to].name, why] if why else "Go to " + str(GameData.maps[to].name)}
		if Threat.advice(to) != "":
			out.text += "\n" + Threat.place_words(p.rank(), to)
			if Threat.gate(to):
				out.text += "\n" + Threat.gate_words(to)
			out.color = Threat.COLORS[Threat.of_place(p.rank(), to)]
		return out
	var closed := sim.arena.near(sim.arena.shut, p.pos)
	if not closed.is_empty():
		return {"kind": "shut", "text": "%s: boarded up for now" % closed.name}
	return {}


func use() -> void:
	if hud.journal.is_reading():
		hud.journal.hide()
		return
	var what := nearby()
	match what.get("kind", ""):
		"npc":
			hud.open_service(what.npc)
		"errand":
			command(SimCommand.Type.ERRAND)
		"cache":
			command(SimCommand.Type.OPEN_CACHE)
		"cap":
			command(SimCommand.Type.PICK_CAP)
		"vault":
			command(SimCommand.Type.OPEN_VAULT)
		"gate":
			if what.gate.key == Locker.KEY and Gates.blocked(sim.arena, player(), what.gate) == "":
				if Locker.busy(sim, player()) == "":
					hud.warn_at_door(what.gate)  # it says what that means, and asks
				else:
					command(SimCommand.Type.OPEN_GATE)  # it answers why not
			else:
				command(SimCommand.Type.OPEN_GATE)
		"relay":
			command(SimCommand.Type.USE_RELAY)
		"switch":
			command(SimCommand.Type.USE_SWITCH)
		"shut":
			pass
		"exit":
			command(SimCommand.Type.TRAVEL, what.to)
		_:
			command(SimCommand.Type.TAKE_LOOT)


func cast(routine: String, on_self: bool) -> void:
	var t := target()
	var kind: String = GameData.routines[routine].kind
	if kind in ["blast", "rush", "debuff", "rend", "strike", "toxin", "breach"]:
		if t == null or t.team != 1:
			# With nobody chosen a move goes to whoever is after you. Otherwise the first press only looks.
			t = _nearest_foe(12.0)
			if t == null:
				select_next()
				return
			selected_id = t.id
		if kind in ["rush", "breach"] and t:
			engaged = engaged or (player().fight_back and sim.can_see(player(), t))
		command(SimCommand.Type.CAST, routine, t.id if t else 0)
	elif kind == "identify":
		if looking and not on_self:
			command(SimCommand.Type.CAST, routine, 0, sim.arena.npcs.find(looking) + 1)
		else:
			command(SimCommand.Type.CAST, routine, t.id if t and not on_self else player_id)
	elif kind == "drone":
		command(SimCommand.Type.CAST, routine, t.id if t and t.team == 1 and not on_self else 0)
	else:
		var friendly := t != null and t.team == 0 and not on_self
		command(SimCommand.Type.CAST, routine, t.id if friendly else player_id)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_screen"):
		Screen.toggle(get_tree())
		return
	if hud and hud.is_typing():
		if event is InputEventKey:
			return
		if event is InputEventMouseButton and event.pressed:
			hud.stop_typing()
	if event.is_action_pressed("toggle_sound"):
		Sounds.toggle(get_tree())
		return
	if sim == null:
		return
	if hud.asking >= 0 and event.is_action_pressed("clear_target"):
		hud.asking = -1
		return
	if placing and (event.is_action_pressed("clear_target") or (event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT])):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and Drone.of(sim, player()):
			_send_drone(event.position)
		placing = false
		return
	if event.is_action_pressed("clear_target") and not paused and hud.close_popup():
		return
	if event.is_action_pressed("clear_target") and (paused or (selected_id == 0 and looking.is_empty())):
		if not hud.page_back():
			hud.toggle_menu()
		return
	if hud.asking >= 0 and event is InputEventKey and event.is_pressed() and not event.is_echo():
		if not event.physical_keycode in [KEY_CTRL, KEY_ALT, KEY_SHIFT, KEY_META]:
			var why := choose_key(hud.asking, event)
			hud.add_event({"type": "info", "text": why if why else "The key is now %s" % (slot_key(hud.asking) if slot_key(hud.asking) else "none")})
			hud.asking = -1 if why == "" else hud.asking
			hud.show_keys()
		get_viewport().set_input_as_handled()
		return
	if paused:
		return
	if event is InputEventMouseButton:
		var b := event as InputEventMouseButton
		if b.button_index == MOUSE_BUTTON_LEFT and b.pressed:
			var hit := pick(b.position)
			if hit == null and _click_loot(b.position):
				return
			var person := pick_person(b.position) if hit == null else {}
			if person:
				# In town a click only looks. Up close, a second one talks.
				if looking == person and person.pos.distance_to(player().pos) <= GameData.use_reach:
					hud.open_service(person)
				else:
					_look_at(person)
				return
			# The first click only looks, so you can size it up. A second click starts the fight.
			# Whoever is already after you needs no second click.
			var ready := hit == null or hit.id == selected_id or (player().fight_back and after_us(hit))
			if hit:
				if hit.id != selected_id:
					_disengage()
				selected_id = hit.id
			if hit != null and hit.team != 1:
				_disengage()
			elif ready and (hit != null or not engaged):
				_engage(hit == null)
				if engaged:
					_show_swing_early()
		elif b.pressed and b.button_index == MOUSE_BUTTON_RIGHT:
			var hit := pick(b.position)  # always just a look
			var person := pick_person(b.position) if hit == null else {}
			if person:
				_look_at(person)
			if hit and hit.id != selected_id:
				_disengage()
				selected_id = hit.id
		elif b.pressed and b.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and hud.over_window(b.position):
			pass  # a list that is at its end lets the wheel through, and that is not meant for the camera
		elif b.pressed and b.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom = maxf(ZOOM_MIN, zoom - 1.5)
		elif b.pressed and b.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = minf(ZOOM_MAX, zoom + 1.5)
	elif event is InputEventKey and event.is_pressed() and not event.is_echo():
		for i: int in _pressed_slots(event):
			trigger(i, (event as InputEventKey).shift_pressed)
		if event.is_action("next_target"):
			select_next()
		elif event.is_action("clear_target"):
			_disengage()
			selected_id = 0
			looking = {}
		elif event.is_action("say"):
			hud.start_typing()
			get_viewport().set_input_as_handled()
		elif event.is_action("toggle_character"):
			hud.toggle_stats()
		elif event.is_action("toggle_pack"):
			hud.toggle_pack()
		elif event.is_action("toggle_quests"):
			hud.toggle_quests()
		elif event.is_action("toggle_group"):
			hud.toggle_group()
		elif event.is_action("toggle_feedback"):
			hud.toggle_feedback()
		elif event.is_action("toggle_guide"):
			hud.toggle_guide()
		elif event.is_action("toggle_journal"):
			hud.toggle_journal()
		elif event.is_action("toggle_armory"):
			hud.toggle_armory()
		elif event.is_action("toggle_map"):
			hud.toggle_map()
		elif event.is_action("toggle_ui"):
			hud.toggle_ui()
		elif event.is_action("change_pace"):
			next_pace()
		elif event.is_action("fight_back"):
			switch_ground()


## Opened by a word in the chat line. Only for playing alone.
func toggle_console() -> void:
	if net.mode == Net.Mode.ALONE:
		hud.console_panel.visible = not hud.console_panel.visible
		hud.console_panel.to_front()
	else:
		hud.add_event({"type": "info", "text": "That only works when you play alone"})


func next_pace() -> void:
	command(SimCommand.Type.PACE, "", 0, (player().pace + 1) % GameData.tuning.paces.size())


func switch_ground() -> void:
	_disengage()
	command(SimCommand.Type.FIGHT_BACK)


## Clicking a pile takes it when you are close enough.
func _click_loot(at: Vector2) -> bool:
	for pile in sim.loot:
		if camera.unproject_position(to_world(pile.pos)).distance_to(at) < 30.0 and pile.pos.distance_to(player().pos) <= float(GameData.gear.loot.reach):
			command(SimCommand.Type.TAKE_LOOT)
			return true
	return false

## The simulation will land a ready swing within 50 ms, so the blade starts moving now.
func _show_swing_early() -> void:
	var p := player()
	var t := target()
	if t and t.team == 1 and p.stun_ticks == 0 and p.dash_target == 0 and views.has(player_id) \
			and p.attack_progress + p.attack_rate() >= Simulation.TICKS_PER_SECOND \
			and sim.blocked_reason(p, t, p.reach()) == "":
		(views[player_id] as ActorView).swing_now()


func _look_at(person: Dictionary) -> void:
	_disengage()
	selected_id = 0
	looking = person


## The townsperson, or thing with a purpose, under the mouse.
func pick_person(at: Vector2) -> Dictionary:
	var best := {}
	var best_distance := PICK_PIXELS
	for n in sim.arena.npcs:
		var dist := camera.unproject_position(to_world(n.pos) + Vector3.UP * 0.9).distance_to(at)
		if dist < best_distance and n.pos.distance_to(player().pos) <= LOOK_DISTANCE:
			best = n
			best_distance = dist
	return best


## Whether you see somebody. Asked several times a frame about everyone, but nobody moves between two ticks,
## and whoever stood behind a wall mostly still does: that wall is tried first.
func sees(a: SimActor) -> bool:
	var stamp := [sim.tick, player_id, sim.arena, sim.arena.tall.size() if sim.arena else 0]
	if stamp != _sight_of:
		if _sight_of.is_empty() or stamp[1] != _sight_of[1] or stamp[2] != _sight_of[2] or stamp[3] != _sight_of[3]:
			_behind.clear()
		_sight_of = stamp
		_sight.clear()
	if not _sight.has(a.id):
		_sight[a.id] = _look_for(a)
	return _sight[a.id]


## Whether somebody stands inside the picture. In a lit area you see along a whole hall, far past its edge.
func on_screen(a: SimActor) -> bool:
	return get_viewport().get_visible_rect().has_point(camera.unproject_position(to_world(a.pos) + Vector3.UP))

func _look_for(a: SimActor) -> bool:
	var p := player()
	if sim.arena == null or a.team == p.team:
		return true
	if _behind.has(a.id) and Arena.crossing(p.pos, a.pos, _behind[a.id]).x >= 0.0:
		return false
	_behind.erase(a.id)
	if sim.can_see(p, a):
		return true
	for r in sim.arena.tall:
		if Arena.crossing(p.pos, a.pos, r).x >= 0.0:
			_behind[a.id] = r
			break
	return false


func pick(at: Vector2) -> SimActor:
	var best: SimActor = null
	var best_distance := PICK_PIXELS
	for a in sim.actors:
		if a.id == player_id:
			continue
		var dist := camera.unproject_position(to_world(a.pos) + Vector3.UP * 0.9).distance_to(at)
		if a.owner_id != 0:
			dist += PICK_PIXELS * 0.6  # in a scuffle the click is meant for the enemy
		if dist < best_distance and sees(a):
			best = a
			best_distance = dist
	return best


## Tab goes through the enemies close by, nearest first, and starts over when it has had them all. In a fight it stays with
## those who are after you, so it never sends you off to somebody far away.
func select_next() -> void:
	var p := player()
	var near: Array[SimActor] = []
	for a in sim.actors:
		if a.team == 1 and a.alive and a.pos.distance_to(p.pos) <= TAB_REACH and _plainly_seen(a):
			near.append(a)
	var fight := near.filter(func(a: SimActor) -> bool: return a.id == selected_id and engaged or after_us(a) and a.pos.distance_to(p.pos) <= TAB_FIGHT)
	if fight:
		near.assign(near.filter(func(a: SimActor) -> bool: return a in fight or a.pos.distance_to(p.pos) <= 4.0))
	if near.is_empty():
		return
	near.sort_custom(func(a: SimActor, b: SimActor) -> bool:
		return a.pos.distance_squared_to(p.pos) < b.pos.distance_squared_to(p.pos))
	var now := Time.get_ticks_msec()
	if now - _tabbed_at > 4000:
		_tabbed.clear()
	_tabbed_at = now
	var fresh := near.filter(func(a: SimActor) -> bool: return a.id != selected_id and not a.id in _tabbed)
	if fresh.is_empty():
		_tabbed.clear()
		fresh = near.filter(func(a: SimActor) -> bool: return a.id != selected_id or near.size() == 1)
	if selected_id:
		_tabbed.append(selected_id)
	selected_id = fresh[0].id


## Seen by your own eyes and on your screen. A shot lights up whoever fires for a moment, also when they fire at a friend:
## that is not enough to go after them.
func _plainly_seen(a: SimActor) -> bool:
	var at := to_world(a.pos) + Vector3.UP * 0.9
	return sim.can_see(player(), a) and (a.flash_ticks == 0 or after_us(a)) \
			and not camera.is_position_behind(at) and get_viewport().get_visible_rect().has_point(camera.unproject_position(at))

static func to_world(p: Vector2) -> Vector3:
	return Vector3(p.x, 0.0, p.y)


func _place_camera(weight: float) -> void:
	var view: ActorView = views.get(player_id)
	var focus := view.position if view else to_world(player().pos)
	var goal := focus + Vector3(24, 24.0 * sqrt(2.0) * tan(deg_to_rad(35.264)), 24)
	camera.position = camera.position.lerp(goal, weight)
	camera.rotation_degrees = Vector3(-35.264, 45, 0)
	camera.size = lerpf(camera.size, zoom, weight)


## Whether you are in a fight, so everything that isn't part of it can step back.
func fighting() -> bool:
	return engaged or Time.get_ticks_msec() - _hit_at < 3000


var _sight: Dictionary[int, bool] = {}  # who you see this tick
var _sight_of: Array = []  # the tick, person and place that holds for
var _behind: Dictionary[int, Rect2] = {}  # the wall between you and somebody


func _sync_views(alpha: float, delta: float) -> void:
	var fight := fighting()
	var pointed := pick(get_viewport().get_mouse_position())
	var frame := get_viewport().get_visible_rect().grow(260.0)  # room for tall ones, long blades and bosses
	for a in sim.actors:
		if not views.has(a.id):
			var v := ActorView.new()
			add_child(v)
			v.setup(a, a.id == player_id)
			views[a.id] = v
		var view: ActorView = views[a.id]
		# Off the screen nobody would notice it standing still. Those of plywood are always there, so these must be too.
		var seen := (a.id == player_id or frame.has_point(camera.unproject_position(to_world(a.pos) + Vector3.UP))) and (sees(a) or a.look == "target dummy")
		if seen and view.shown_outfit != ActorView.outfit(a):
			view.setup(a, a.id == player_id)
		if a.team == 1 and seen:
			view.sync(a, alpha, seen, a.id == selected_id, delta, threat(a), a.id == selected_id or a == pointed, fight)
		else:
			view.sync(a, alpha, seen, a.id == selected_id, delta)
	for id: int in views.keys():
		if sim.find(id) == null:
			(views[id] as ActorView).leave()
			views.erase(id)
			_threats.erase(id)
	_sync_loot()


## A crate and a label for each pile you can see.
func _sync_loot() -> void:
	var seen := {}
	for pile in sim.loot:
		seen[pile.id] = true
		if not loot_views.has(pile.id):
			loot_views[pile.id] = LootView.new()
			add_child(loot_views[pile.id])
		var pointed := camera.unproject_position(to_world(pile.pos)).distance_to(get_viewport().get_mouse_position()) < 30.0
		(loot_views[pile.id] as LootView).sync(pile, player(), pointed, fighting())
	for id: int in loot_views.keys():
		if not seen.has(id):
			loot_views[id].queue_free()
			loot_views.erase(id)
	for a in sim.actors:
		if Remains.here(sim, a):
			if not body_views.has(a.id):
				body_views[a.id] = BodyView.new()
				add_child(body_views[a.id])
			(body_views[a.id] as BodyView).sync(a, player())
	for id: int in body_views.keys():
		if sim.find(id) == null or not Remains.here(sim, sim.find(id)):
			body_views[id].queue_free()
			body_views.erase(id)


## Whoever does something shows it.
func _move_bodies(e: Dictionary) -> void:
	var by: ActorView = views.get(e.get("caster", e.get("actor", e.get("attacker", 0))))
	if by == null:
		return
	match e.type:
		"buff":
			if not e.routine in ["rally", "taunt"]:  # those came with a shout
				by.perform(e.routine, 0.0, e.caster != e.for)
		"mend":
			by.perform("mend", 0.0, e.caster != e.for)
		"barrier", "sweep":
			if e.get("move", "") != "breach":
				by.perform(e.type)
			elif sim.find(e.actor) and sim.find(e.actor).dash_target == 0:
				by.gesture("chop")  # coming down again
		"swing":
			if e.has("move"):
				by.perform(e.move)
			elif e.finisher:
				by.gesture("finish")
		"shout":
			by.perform(e.routine)
		"weaken", "resisted":
			if e.routine in ["slow", "curse"]:
				by.perform(e.routine)
		"toxin":
			by.perform("toxin")
		"blast":
			if not e.splash:
				if e.spike:
					by.gesture("spike")
				else:
					by.perform("blast")
		"dispel":
			by.perform("purge")
		"identified":
			by.perform("identify")
		"recall":
			by.perform("recall", e.seconds)
		"info":
			by.perform("drone")
		"hexing":
			by.gesture("weave", e.seconds)
		"aim":
			by.gesture("aim", GameData.routines.blast.aim_time)
		"wind_up":
			by.gesture("raise", e.seconds)
		"slam":
			by.gesture("chop")
		"wide":
			by.gesture("finish")


## Someone in your game says something.
func hear_say(who: int, called: String, words: String) -> void:
	hud.add_event({"type": "say", "actor": who, "name": called, "text": words})
	if views.has(who):
		_bubble(views[who], Vector3.UP * 3.0, words, Color("eaf6ff"))


## Whoever you walk up to has a word for you, though not every time you turn round.
func greet(npc: Dictionary) -> void:
	var lines: Array = People.greetings(npc, player().quests_done)
	var now := Time.get_ticks_msec()
	if lines.is_empty() or (_greeted.has(npc.key) and now - _greeted[npc.key] < GREET_AGAIN):
		return
	_greeted[npc.key] = now
	_greetings += 1
	npc_says(npc, lines[_greetings % lines.size()], true)


func npc_says(npc: Dictionary, words: String, aloud: bool) -> void:
	hud.add_event({"type": "speak", "name": npc.name, "text": words})
	if aloud:
		_bubble(self, to_world(npc.pos) + Vector3.UP * 3.0, words, Color("e3c8ff"))


## The giver tells you what a quest is about as you take it, so you can read it again later, and thanks you after.
func _quest_words(e: Dictionary) -> void:
	var id: String = e.get("begins", e.get("ends", ""))
	if id == "" or e.actor != player_id:
		return
	for npc in sim.arena.npcs:
		if npc.key == Quests.quest(id).giver:
			var words: String = Quests.words(player(), id) if e.has("begins") else People.about(npc).get("thanks", "")
			if words:
				npc_says(npc, words, e.has("ends"))


## Words over someone's head for a few seconds.
func _bubble(parent: Node3D, at: Vector3, words: String, color: Color) -> void:
	for old in get_tree().get_nodes_in_group("bubbles"):
		if old.get_parent() == parent:
			old.queue_free()
	var rows: Array[String] = [""]
	for word in words.split(" ", false):
		if rows[-1] and rows[-1].length() + word.length() > 34:
			rows.append("")
		rows[-1] += (" " if rows[-1] else "") + word
	var l := Label3D.new()
	l.text = "\n".join(rows)
	l.font_size = 40
	l.modulate = color
	l.position = at
	Nameplates.adopt(l)
	l.add_to_group("bubbles")
	parent.add_child(l)
	var t := l.create_tween()
	t.tween_interval(3.0 + words.length() * 0.05)
	t.tween_callback(l.queue_free)


var _was_on := "station"  # the map before this one


## The card of a boss that has just seen you, or the end of it when somebody skipped it.
func _introduce(e: Dictionary) -> void:
	if is_instance_valid(_intro):
		_intro.queue_free()
	if e.type != "entrance" or not player_id in e.who:
		return
	var boss := sim.find(e.boss)
	if boss == null:
		return
	_intro = BossIntro.new(boss, Entrances.of(boss), e.long)
	_intro.over.connect(command.bind(SimCommand.Type.SKIP))
	add_child(_intro)
	sounds.play("slam")


func _show_event(e: Dictionary) -> void:
	if e.type.begins_with("entrance"):
		_introduce(e)
		return
	if e.type == "quest":
		_quest_words(e)
	elif e.type == "travel" and e.get("actor", player_id) == player_id:
		for old in get_tree().get_nodes_in_group("bubbles"):
			old.queue_free()
		if Ride.between(_was_on, e.map):
			Ride.show_ride(self, _was_on, e.map)
		_was_on = e.map
	hud.add_event(e)
	sounds.hear(e)
	_draw_event(e)
	if e.type != "info" or e.has("caster"):
		_move_bodies(e)  # after the blow itself, which ends whatever they were doing


func _draw_event(e: Dictionary) -> void:
	if e.type == "identified":
		if e.actor == player_id:
			hud.show_identified(e)
		return
	if e.type == "note":
		if e.actor == player_id:
			hud.show_note(e)
		return
	if e.type == "swing" or e.type == "sweep":
		var view: ActorView = views.get(e.actor)
		var who := sim.find(e.actor)
		if view and who:
			view.swing()
			var wide: bool = e.type == "sweep" or e.finisher
			Effects.arc(self, view.position + Vector3.UP * 0.9, who.facing, e.radius, e.get("arc", 360.0), Color("ffd27a") if wide else Color("e8f4ff"))
		return
	if e.type == "quest" and e.has("skill") and GameData.routines.has(e.skill) and e.actor == player_id and not e.skill in bar:
		sim._emit("info", {"text": "Right-click a key at the bottom of the screen to put %s there" % GameData.move_name(e.skill)})
	if e.type == "hexing" and views.has(e.attacker) and views.has(e.target):
		Effects.aim(self, views[e.attacker], views[e.target], e.seconds)
		return
	if e.type == "weaken" and views.has(e.target):
		Effects.number(self, (views[e.target] as ActorView).position + Vector3.UP * 2.5, GameData.stat_name(e.routine) + (", mostly resisted" if e.get("weak", false) else ""), Color("c58bff"))
		return
	if e.type == "fizzle" and views.has(e.actor):
		Effects.number(self, (views[e.actor] as ActorView).position + Vector3.UP * 3.0, "%s failed!" % GameData.stat_name(e.routine), Color("ff7a5a") if e.actor == player_id else Color("9aa3ad"), 60)
		return
	if e.type == "resisted" and views.has(e.target):
		Effects.number(self, (views[e.target] as ActorView).position + Vector3.UP * 2.5, "Resisted", Color("9aa3ad"))
		return
	if e.type == "act" and views.has(e.actor):
		Effects.number(self, (views[e.actor] as ActorView).position + Vector3.UP * 3.0, e.text, Color("ffb0a0"), 60)
		Effects.arc(self, (views[e.actor] as ActorView).position + Vector3.UP * 0.2, Vector2.RIGHT, 5.0, 360.0, Color("ffb0a0"))
		_shake = maxf(_shake, 0.5)
		return
	if e.type in ["smoke", "corner", "spotted", "caught", "node", "surge", "crash", "shock", "sip", "cannon", "lamps", "chore", "find", "wakes", "tide"]:
		_errand.show_event(e)
		return
	if e.type == "site":
		_site.show_event(e)
		return
	if e.type in ["bell", "climb", "bout_won", "bout_lost", "lights", "knife"]:
		_place.show_event(e)
		return
	if e.type == "habit" and views.has(e.actor):
		var said: String = {"guard": "Guard up", "opens": "Now!", "open": "Open!", "back": "Backing up!", "shove": "Shove!", "limp": "Limping", "rest": "Resting", "blocked": "Blocked!", "walled": "Walk around!", "found": "Found!"}.get(e.habit, "")
		Effects.number(self, (views[e.actor] as ActorView).position + Vector3.UP * 2.7, said, Color("8dffb0") if e.habit in ["opens", "open", "blocked", "found"] else Color("ffd23f"), 60)
		if e.habit == "shove":
			(views[e.actor] as ActorView).swing()
		return
	if e.type == "wide" and views.has(e.actor):
		Effects.arc(self, (views[e.actor] as ActorView).position + Vector3.UP * 0.5, sim.find(e.actor).facing if sim.find(e.actor) else Vector2.DOWN, e.radius, e.arc, Color("ff7a4d"))
		(views[e.actor] as ActorView).swing()
		return
	if e.type == "call" and views.has(e.actor):
		Effects.number(self, (views[e.actor] as ActorView).position + Vector3.UP * 2.6, "Help!", Color("ffd23f"), 60)
		return
	if e.type == "shout" and views.has(e.actor):
		Effects.arc(self, (views[e.actor] as ActorView).position + Vector3.UP * 0.3, Vector2.RIGHT, e.radius, 360.0, Color("fff3c0") if e.routine == "flash" else Color("ff9a4d"))
		return
	if e.type == "echo" and views.has(e.target):
		Effects.tally(self, "echo %d" % e.target, (views[e.target] as ActorView).position + Vector3.UP * 1.0 + Effects.RIGHT * 0.8, e.damage, false, Color("9fe8ff"), 38)
		return
	if e.type == "toxin" and views.has(e.target):
		Effects.number(self, (views[e.target] as ActorView).position + Vector3.UP * 2.5, "Toxin" + (" x%d" % e.stacks if e.stacks > 1 else ""), Color("8dff6a"))
		return
	if e.type == "pulse" and views.has(e.actor):
		Effects.arc(self, (views[e.actor] as ActorView).position + Vector3.UP * 0.2, Vector2.RIGHT, e.radius, 360.0, Color("8fb4ff"))
		return
	if e.type == "recall" and views.has(e.actor):
		Effects.warning(self, (views[e.actor] as ActorView).position, 1.4, e.seconds)
		return
	if e.type == "dive":
		Effects.warning(self, GameMain.to_world(e.pos), e.radius, e.seconds, e.actor)
		if views.has(e.actor):
			(views[e.actor] as ActorView).soar(e.seconds, GameMain.to_world(e.pos))
		return
	if e.type == "dove":
		Effects.arc(self, GameMain.to_world(e.pos) + Vector3.UP * 0.2, Vector2.RIGHT, e.radius, 360.0, Color("ffd8a0"))
		return
	if e.type == "wind_up" and e.has("arc") and views.has(e.actor):
		Effects.warning_fan(self, (views[e.actor] as ActorView).position, e.facing, e.radius, e.arc, e.seconds, e.actor)
		return
	if e.type == "wind_up" and views.has(e.actor):
		Effects.warning(self, (views[e.actor] as ActorView).position, e.radius, e.seconds, e.actor)
		return
	if e.type == "wind_down" or e.type == "death":
		Effects.unmark(self, e.actor)
		if e.type == "wind_down":
			return
	if e.type == "slam" and views.has(e.actor):
		Effects.arc(self, (views[e.actor] as ActorView).position + Vector3.UP * 0.2, Vector2.RIGHT, e.radius, 360.0, Color("ff7a4d"))
		(views[e.actor] as ActorView).swing()
		_shake = maxf(_shake, 0.5)
		return
	if not e.type in ["attack", "blast", "aim", "slam_hit", "shock"]:
		return
	var from: ActorView = views.get(e.attacker)
	var to: ActorView = views.get(e.target)
	if from == null or to == null:
		return
	if e.type == "aim":
		Effects.aim(self, from, to, GameData.routines.blast.aim_time)
		return
	if player_id in [e.attacker, e.target]:
		_hit_at = Time.get_ticks_msec()
	var mate := sim.find(e.attacker) != null and sim.find(e.attacker).team == 0
	var color := Color("5fd7ff") if e.attacker == player_id else Color("7fffd0") if mate else Color("ff6a4d")
	var shot: bool = e.type == "blast"
	var heavy: bool = shot or e.label in ["Finisher", "Rush", "Slam", "Rend", "Sunder", "Breach"] or e.get("crit", false)
	if shot:
		if not e.splash:
			var reach := float(GameData.routines.blast.splash_radius) * (sim.find(e.attacker).path_mod("blast_radius", 1.0) if sim.find(e.attacker) else 1.0)
			if e.spike:
				Effects.spike(self, from.muzzle(), to.position, reach)
			else:
				Effects.pistol_shot(self, from.muzzle(), to.position + Vector3.UP * 1.0, reach)
		elif e.spike and views.has(e.first):
			Effects.spike_on(self, (views[e.first] as ActorView).position, to.position)
	elif e.type == "attack":
		var attacker := sim.find(e.attacker)
		if attacker == null or attacker.origin == "" or e.label == "Rush":
			from.swing()
	if e.hit:
		to.struck(from.position, heavy)
		if e.attacker == player_id and e.type != "shock":
			_shake = maxf(_shake, 0.45 if heavy else 0.25)
		elif e.target == player_id:
			_shake = maxf(_shake, 0.3)
	if e.has("parried"):
		var mine: bool = e.target == player_id
		Effects.sparks(self, (from.position + to.position) / 2.0 + Vector3.UP * 1.1, 5 if mine else 3)
		to.parried()
		Effects.number(self, to.position + Vector3.UP * 2.8, "Parry", Color("ffe9a8") if mine else Color(0.7, 0.7, 0.7))
		return
	if e.has("guarded"):
		Effects.number(self, to.position + Vector3.UP * 2.1, "Guarded", Color("9fb4c8"))
		return
	# What you deal stands to the right of whoever you hit, what you take to your left. Friends' numbers are extra.
	var yours: bool = e.attacker == player_id or (sim.find(e.attacker) != null and sim.find(e.attacker).owner_id == player_id)
	if not yours and e.target != player_id and not hud.details:
		return
	var side := -Effects.RIGHT * 0.9 if e.target == player_id else Effects.RIGHT * 0.8
	var crit: bool = e.get("crit", false)
	Effects.tally(self, "%s %d" % [e.attacker if mate else "taken", e.target], to.position + Vector3.UP * 1.5 + side, e.damage if e.hit else 0.0, crit, Color("ffd23f") if crit and e.attacker == player_id else color, 46 if yours or e.target == player_id else 34)
