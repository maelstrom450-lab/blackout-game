extends Node
## Plays together for real: two games on this computer, one hosting, one joining through a line as slow as the internet.
## Started by coop_check.ps1. The two agree on what to do by the clock of the shared world.

const LINE := 24690
const DELAY := 0.05  # seconds each way

var game: GameMain
var hosting := false
var failed := 0
var _server := UDPServer.new()
var _ends: Array[Dictionary] = []  # {guest, host}
var _held: Array[Array] = []  # [time, to, packet]


func _ready() -> void:
	GameData.tuning.fizzle.chance = 0  # each cast here is there to be looked at
	hosting = "--host" in OS.get_cmdline_user_args()
	SaveGame.folder = "user://coop_check_%d" % OS.get_process_id()
	Sounds.settings = "user://test_settings_%d.cfg" % OS.get_process_id()
	var quiet := ConfigFile.new()
	quiet.set_value("sound", "muted", true)
	quiet.save(Sounds.settings)
	if hosting:
		_server.listen(LINE)
	game = (load("res://game/main.tscn") as PackedScene).instantiate()
	add_child(game)
	game.begin({"origin": "bruiser" if hosting else "operator", "name": "Ash" if hosting else "Bo"}, "coop_test")
	_run()


## The slow line.
func _process(_delta: float) -> void:
	if not hosting:
		return
	_server.poll()
	while _server.is_connection_available():
		var to := PacketPeerUDP.new()
		to.connect_to_host("127.0.0.1", Net.PORT)
		_ends.append({"guest": _server.take_connection(), "host": to})
	var now := Time.get_ticks_msec() / 1000.0
	for e in _ends:
		for way: Array in [["guest", "host"], ["host", "guest"]]:
			while e[way[0]].get_available_packet_count() > 0:
				_held.append([now + DELAY, e[way[1]], e[way[0]].get_packet()])
	while _held and _held[0][0] <= now:
		var next: Array = _held.pop_front()
		(next[1] as PacketPeerUDP).put_packet(next[2])


func check(ok: bool, text: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + ("host   " if hosting else "guest  ") + text)
	failed += 0 if ok else 1


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Waits until something is true, and says whether it ever was.
func until(what: Callable, seconds := 15.0) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < end:
		if what.call():
			return true
		await get_tree().process_frame
	return false


func shot(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screenshots/coop_%s_%s.png" % ["host" if hosting else "guest", label])


func friend() -> SimActor:
	for a in game.sim.actors:
		if a.is_player and a.id != game.player_id:
			return a
	return null


func _run() -> void:
	await wait(1.0)
	if hosting:
		await _host()
	else:
		await _guest()
	for file in DirAccess.get_files_at(SaveGame.folder):
		DirAccess.remove_absolute(SaveGame.folder + "/" + file)
	DirAccess.remove_absolute(SaveGame.folder)
	DirAccess.remove_absolute(Sounds.settings)
	print("RESULT %s %d failed" % ["host" if hosting else "guest", failed])
	get_tree().quit(1 if failed else 0)


func _host() -> void:
	game.hud.toggle_group()
	await wait(0.7)
	await shot("1_alone")
	check(game.net.host(), "The game opens")
	check(await until(func() -> bool: return friend() != null, 25.0), "A friend comes in")
	check(friend().display_name == "Bo" and friend().origin == "operator" and friend().group == game.player().group and friend().group != 0, "with their own character, in the same group")
	check(await until(func() -> bool: return game.hud.messages.last_line == "Bo: Hi Ash"), "What the friend says arrives")
	game.net.chat("Hi Bo")
	await wait(1.0)
	await shot("2_together")
	game.hud.toggle_group()
	# The guest walks. Do we see it?
	var was := friend().pos
	check(await until(func() -> bool: return friend().pos.distance_to(was) > 2.0), "The host sees them walk")
	# One takes a quest, the other has it too.
	var varn: Dictionary = game.sim.arena.npcs.filter(func(n: Dictionary) -> bool: return n.key == "q")[0]
	game.player().pos = varn.pos
	game.net.world.stale[friend().id] = true  # moved by hand, so the other copy has to hear of it at once
	game.command(SimCommand.Type.QUEST_ACCEPT, "first_light")
	check(await until(func() -> bool: return friend().quests.has("first_light")), "A quest taken by one belongs to both")
	# Into a dungeon alone, then the guest follows.
	var id := friend().id
	game.net.world._move(game.player_id, "drains", true)
	await wait(0.5)
	check(game.sim.arena.map_id == "drains" and game.net.world.sims.size() == 2 and friend() == null, "The host goes ahead, and the friend stays in the ward")
	check(await until(func() -> bool: return friend() != null), "The friend comes after them")
	# Nobody can be hurt in the safe zone, so the enemy stands just outside it, with no others about.
	for a in game.sim.actors.duplicate():
		if a.team == 1:
			a.pos = game.sim.arena.spawn + Vector2(500, 500)
			a.mind = SimActor.Mind.NONE
	var spot := Vector2.INF
	for x in range(-60, 61):
		for y in range(-60, 61):
			var at: Vector2 = game.sim.arena.spawn + Vector2(x, y) * 0.5
			if not game.sim.arena.is_safe(at) and not game.sim.arena.is_safe(at + (at - game.sim.arena.spawn).normalized() * -1.0) and game.sim.arena.sees(game.sim.arena.spawn, at) and at.distance_to(game.sim.arena.spawn) < spot.distance_to(game.sim.arena.spawn):
				spot = at
	var foe := game.sim.add(ActorFactory.enemy("stray", 0), spot)
	foe.waits = true
	foe.display_name = "Dummy"
	for a: SimActor in [game.player(), friend()]:
		a.known_kinds.clear()
	game.net.world.stale[id] = true
	var before := [game.player().xp_total, friend().xp_total]
	check(await until(func() -> bool: return game.sim.find(foe.id) == null, 40.0), "The friend beats an enemy")
	var gains := [game.player().xp_total - before[0], friend().xp_total - before[1]]
	# Whoever does the hitting also earns a little for each hit.
	check(gains[0] > 1000 and gains[1] >= gains[0] and gains[1] < gains[0] * 1.1, "and both get the whole first kill bonus: %d and %d tenths" % gains)
	await wait(0.3)
	await shot("3_fight")
	check(await until(func() -> bool: return game.net.world.at.size() == 1, 30.0), "The friend leaves")
	await wait(0.5)
	check(game.player().group == 0 and friend() == null, "and is gone")
	# They come back, and this time the host closes the game.
	check(await until(func() -> bool: return game.net.world.at.size() == 2, 25.0), "The friend comes back")
	await wait(1.0)
	var began := Time.get_ticks_msec()
	await game.net.goodbye()
	check(Time.get_ticks_msec() - began < 1400, "Saying goodbye takes %d ms, because the friend hangs up first" % (Time.get_ticks_msec() - began))
	check(game.net.mode == Net.Mode.ALONE and game.sim.arena.map_id == "drains", "The host can go on alone")
	var tick := game.sim.tick
	await wait(0.5)
	check(game.sim.tick > tick, "and the world still runs")


func _guest() -> void:
	await wait(2.0)
	var had := game.player().xp_total
	var home := game.sim
	game.hud.toggle_group()
	game.net.join("127.0.0.1:%d" % LINE)
	check(await until(func() -> bool: return game.net.mode == Net.Mode.GUEST), "Getting in")
	check(game.sim != home and game.player().display_name == "Bo" and game.player().xp_total == had, "Same character, another world")
	check(friend() != null and friend().display_name == "Ash", "The host is there")
	game.net.chat("  Hi Ash  ")
	check(game.hud.messages.last_line == "Bo: Hi Ash", "You see what you say at once")
	check(await until(func() -> bool: return game.hud.messages.last_line == "Ash: Hi Bo"), "and the answer comes")
	await wait(1.5)
	await shot("1_joined")
	await until(func() -> bool: return game.net.lag < 0.3, 15.0)  # a busy computer slows the first answers; a slow line stays slow
	check(game.net.lag > 0.08 and game.net.lag < 0.3, "The line takes %.0f ms there and back" % (game.net.lag * 1000))
	game.hud.toggle_group()
	# Walking has to feel like playing alone, however slow the line is.
	var view: ActorView = game.views[game.player_id]
	await wait(0.5)
	var last := view.position
	var press := InputEventKey.new()
	press.physical_keycode = KEY_D
	press.pressed = true
	Input.parse_input_event(press)
	var frames := 0
	while view.position.distance_to(last) < 0.002 and frames < 60:
		await get_tree().process_frame
		frames += 1
	check(frames <= 3, "Your own steps show after %d frames" % frames)
	await wait(0.4)
	var speeds: Array[float] = []
	await get_tree().process_frame
	last = view.position
	var took := get_process_delta_time()  # the frame that starts now, whose step shows at the next one
	for i in 45:
		await get_tree().process_frame
		speeds.append(view.position.distance_to(last) / took)
		took = get_process_delta_time()
		last = view.position
	speeds.sort()
	check(speeds[3] > 4.0 and speeds[-4] < 6.0, "and stay even: %.1f to %.1f m a second" % [speeds[3], speeds[-4]])
	var release := press.duplicate()
	release.pressed = false
	var stop := view.position
	Input.parse_input_event(release)
	await wait(0.8)
	check(view.position.distance_to(stop) < 0.6, "Letting go stops you where you are (%.2f m off)" % view.position.distance_to(stop))
	check(view.position.distance_to(GameMain.to_world(game.player().pos)) < 0.1, "and that is where the host has you too")
	check(await until(func() -> bool: return game.player().quests.has("first_light")), "The host's quest is yours too")
	check(await until(func() -> bool: return friend() == null, 20.0), "The host walks off to another area")
	await wait(1.2)
	game.net.group("visit", game.net.roster.filter(func(r: Dictionary) -> bool: return r.id != game.player_id)[0].id)
	check(await until(func() -> bool: return friend() != null and game.sim.arena.map_id == "drains"), "You can go straight to them")
	var dummy := func() -> SimActor:
		for a in game.sim.actors:
			if a.display_name == "Dummy":
				return a
		return null
	check(await until(func() -> bool: return dummy.call() != null), "An enemy the host sees is there for you")
	had = game.player().xp_total
	var foe: SimActor = dummy.call()
	game.selected_id = foe.id
	game._engage()
	check(await until(func() -> bool: return game.player().attacking), "One order starts the fight")
	await shot("2_fight")
	check(await until(func() -> bool: return game.sim.find(foe.id) == null, 35.0), "and it goes on by itself until they are down")
	check(game.player().xp_total > had, "XP arrives")
	# A click on the friend's bar, and a buff that lands on them alone.
	for down: bool in [true, false]:
		var press_bar := InputEventMouseButton.new()
		press_bar.button_index = MOUSE_BUTTON_LEFT
		press_bar.position = game.hud._mates[0].get_global_rect().get_center() * get_viewport().get_screen_transform().get_scale()
		press_bar.global_position = press_bar.position
		press_bar.pressed = down
		Input.parse_input_event(press_bar)
		await get_tree().process_frame
	check(game.selected_id == friend().id and not game.engaged, "A click on a friend's bar targets them")
	game.cast("plating", false)
	check(await until(func() -> bool: return friend().find_buff("plating") != null, 5.0) and game.player().find_buff("plating") == null, "and a buff lands on them, not on you")
	await wait(1.0)
	check(game.net.mirror.resyncs == 0, "The two worlds never differed")
	had = game.player().xp_total
	game.net.close("Alone again")
	await wait(0.5)
	check(game.net.mode == Net.Mode.ALONE and game.player().xp_total == had and friend() == null, "Leaving keeps everything you gained")
	game.save()
	check(int(SaveGame.read("coop_test").actor.xp_total) == had, "and it is saved here, on your own computer")
	var tick := game.sim.tick
	await wait(0.4)
	check(game.sim.tick > tick, "The game goes on")
	await _walks("After leaving you still walk")
	game.net.join("127.0.0.1:%d" % LINE)
	check(await until(func() -> bool: return game.net.mode == Net.Mode.GUEST), "Coming back in")
	DirAccess.remove_absolute(SaveGame.folder + "/coop_test.json")
	check(await until(func() -> bool: return game.net.mode == Net.Mode.ALONE), "The host closes their game, and yours goes on")
	await wait(0.2)
	check(SaveGame.read("coop_test").has("actor") and int(SaveGame.read("coop_test").actor.xp_total) == had, "Your character is saved at once, on your own computer")
	await _walks("and you still walk")


func _walks(text: String) -> void:
	var from := game.player().pos
	var ok := false
	for key: Key in [KEY_D, KEY_A]:
		var press := InputEventKey.new()
		press.physical_keycode = key
		press.pressed = true
		Input.parse_input_event(press)
		await wait(0.6)
		ok = ok or game.player().pos.distance_to(from) > 1.0
		var release := press.duplicate()
		release.pressed = false
		Input.parse_input_event(release)
		await wait(0.2)
	check(ok, text)
