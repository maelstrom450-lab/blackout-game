extends Node
## Plays the real game with synthetic keys and clicks, checks results and saves screenshots.
## Run: godot --path . res://tests/play_check.tscn -- --origin=bruiser

var game: GameMain
var origin := "bruiser"
## Plating and Mend keys for each origin.
var slots := {"bruiser": [KEY_3, KEY_4], "operator": [KEY_1, KEY_2], "breaker": [KEY_3, KEY_4]}
var failed := 0
var _left_at := Vector2.ZERO  # where the last game had a window


var _aimed: Array[Vector2] = []  # where the test itself put the mouse
var _strays := 0


## A real mouse passing over the window would pull it off the button being clicked.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and not _aimed.any(func(at: Vector2) -> bool: return at.distance_to((event as InputEventMouseMotion).global_position) < 2.0):
		_strays += 1


func _ready() -> void:
	GameData.tuning.fizzle.chance = 0  # each cast here is there to be looked at
	get_window().mouse_passthrough = true
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--origin="):
			origin = arg.trim_prefix("--origin=")
	DirAccess.make_dir_recursive_absolute("res://screenshots")
	# Silent however it was started, and your own sound setting stays as it is.
	Sounds.settings = "user://test_settings_%d.cfg" % OS.get_process_id()
	var quiet := ConfigFile.new()
	quiet.set_value("sound", "muted", true)
	quiet.save(Sounds.settings)
	game = (load("res://game/main.tscn") as PackedScene).instantiate()
	game.auto_origin = origin
	add_child(game)
	_run()


func check(ok: bool, text: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + text)
	failed += 0 if ok else 1


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func key(code: Key, down: bool, shift := false) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	e.shift_pressed = shift
	Input.parse_input_event(e)


func tap(code: Key, shift := false) -> void:
	key(code, true, shift)
	await wait(0.05)
	key(code, false, shift)
	await wait(0.1)


func mouse(at: Vector2, down: bool) -> void:
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	Input.parse_input_event(m)
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = at
	e.global_position = at
	e.pressed = down
	Input.parse_input_event(e)


func click(at: Vector2) -> void:
	mouse(at, true)
	await wait(0.05)
	mouse(at, false)
	await wait(0.15)


func press(text: String) -> void:
	for b: Button in game.find_children("*", "Button", true, false):
		if (b.text == text or (text.ends_with("...") and b.text.begins_with(text.trim_suffix("...")))) and b.is_visible_in_tree():
			await click(b.get_global_rect().get_center() * get_viewport().get_screen_transform().get_scale())
			return
	check(false, "Button not found: " + text)


func screen(a: SimActor) -> Vector2:
	return game.camera.unproject_position(GameMain.to_world(a.pos) + Vector3.UP * 0.9) * get_viewport().get_screen_transform().get_scale()


func shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screenshots/%s_%s.png" % [origin, label])


## Measures what the player sees: input delay in frames, and evenness of drawn movement.
func _check_smoothness() -> void:
	var view: ActorView = game.views[game.player_id]
	game.player().pos = Vector2(-16, -7)
	await wait(0.5)
	var last := view.position
	var expected := game.player().speed
	key(KEY_D, true)
	var frames := 0
	while view.position.distance_to(last) < 0.002 and frames < 30:
		await get_tree().process_frame
		frames += 1
	check(frames <= 2, "Movement shows %d frames after the key" % frames)
	await wait(0.15)
	await get_tree().process_frame
	await get_tree().process_frame
	var before := 0
	var fps := 0.0
	var worst := 1.0
	var start := game.player().pos
	# Three windows at once make the computer stutter now and then. A real tick would show in every try.
	for attempt in 6:
		if worst < 0.25:
			break
		if attempt:
			game.player().pos = start
			await wait(0.3)
			await get_tree().process_frame
		last = view.position
		before = Time.get_ticks_usec()
		var speeds: Array[float] = []
		var took := get_process_delta_time()  # the frame that starts now, whose step shows at the next one
		for i in 60:
			await get_tree().process_frame
			speeds.append(view.position.distance_to(last) / took)
			took = get_process_delta_time()
			last = view.position
		fps = 60.0 / ((Time.get_ticks_usec() - before) / 1000000.0)
		# Two stray frames are the computer being busy with the other tests. A visible tick would upset about seven.
		var off: Array = speeds.map(func(s: float) -> float: return absf(s - expected) / expected)
		off.sort()
		worst = off[-3]
	key(KEY_D, false)
	check(worst < 0.25, "Drawn speed is %.0f%% off steady at worst (limit 25%%), at %.0f frames per second" % [worst * 100, fps])
	await wait(0.4)
	check(view.position.distance_to(GameMain.to_world(game.player().pos)) < 0.05, "Drawn position settles on the real one")
	# Click with a ready swing and time the blade.
	# The training Stray must not wander into this.
	for a in game.sim.actors:
		if a.team == 1:
			a.pos = game.player().pos + Vector2(-14, 10)
			a.mind = SimActor.Mind.NONE
	var foe := game.sim.add(ActorFactory.enemy("regular", 0), game.player().pos + Vector2(1.4, 0))
	foe.base_health = 9999
	foe.touch()
	foe.hp = 9999
	var fights_back := game.player().fight_back
	game.player().fight_back = false  # answering a hit would use up the ready swing we time
	await wait(1.0)
	foe.pos = game.player().pos + Vector2(1.4, 0)
	await get_tree().process_frame
	game.selected_id = foe.id  # with fight back off, the first click only looks
	mouse(screen(foe), true)
	frames = 0
	while view._swing_time > 0.1 and frames < 30:
		await get_tree().process_frame
		frames += 1
	check(frames <= 2, "Blade moves %d frames after the click (recharge %s, stunned %s, target %s, gap %.1f m)" % [frames, game.player().cooldowns.keys(), game.player().buffs.map(func(b: Buff) -> String: return b.routine), game.selected_id == foe.id, game.player().pos.distance_to(foe.pos)])
	await wait(0.3)
	check(foe.hp < 9999 or game.hud.combat.list.get_child_count() > 0, "The click became a real attack")
	mouse(screen(foe), false)
	# One click is enough: with the button up the fight goes on, follows, survives a side step and ends when you leave.
	await wait(0.8)
	check(game.engaged and game.player().attacking, "The fight goes on after letting go of the button")
	foe.pos = game.player().pos + Vector2(4.5, 0)
	await wait(1.2)
	check(game.player().pos.distance_to(foe.pos) < game.player().reach(), "You follow your target by yourself")
	key(KEY_S, true)
	await wait(0.3)
	key(KEY_S, false)
	check(game.engaged, "A side step does not end the fight")
	foe.pos = game.player().pos + Vector2(0, 7)
	key(KEY_W, true)
	await wait(0.2)
	key(KEY_W, false)
	await wait(0.1)
	check(not game.engaged and not game.player().attacking, "Walking off ends it")
	game.player().fight_back = fights_back
	game.sim.send(SimCommand.make(SimCommand.Type.DEBUG_CLEAR, game.player_id))
	await wait(0.5)
	game.player().hp = game.player().health_max


func _run() -> void:
	await wait(0.8)
	var bar: Array = slots[origin]
	await tap(KEY_F1)
	await press("New " + origin.capitalize())
	var me := func() -> SimActor: return game.player()
	check(me.call().origin == origin, "Playing as " + origin)
	if origin == "bruiser":
		me.call().skills.sweep = 4  # learned from Sergeant Orrin, tried out below
		me.call().touch()
	var ally := game.sim.find(2)
	await click(screen(ally))
	check(game.selected_id == ally.id, "Clicking the ally selects them")
	await tap(bar[0])
	await wait(0.9)
	check(ally.find_buff("plating") != null, "A key buffs the selected ally")
	await tap(bar[0], true)
	await wait(0.9)
	check(me.call().find_buff("plating") != null, "Shift+key buffs yourself")
	await tap(KEY_G, true)
	await wait(0.9)
	check(me.call().find_buff("lamp") != null, "Lamp is on")
	await tap(KEY_G, true)
	check(me.call().find_buff("lamp") == null, "The same key puts it out")
	await tap(KEY_G, true)
	await shot("1_console")
	await tap(KEY_F1)
	await _check_stats()
	await _check_items()
	await _check_windows()
	if "--windows" in OS.get_cmdline_user_args():
		await _check_menu()
		DirAccess.remove_absolute(Sounds.settings)
		print("  ok    (stray mouse moves: %d)" % _strays)
		print("RESULT %s %d failed" % [origin, failed])
		get_tree().quit(1 if failed else 0)
		return
	var start: Vector2 = me.call().pos
	key(KEY_D, true)
	await wait(1.0)
	key(KEY_D, false)
	await wait(0.2)
	var moved: Vector2 = me.call().pos - start
	check(moved.x > 2.0 and moved.y < -0.5, "D moves right on screen: " + str(moved))
	await _check_smoothness()
	await _check_fight()
	await _check_group()
	await _check_world()
	await _check_contract()
	await _check_loom()
	await _check_descent()
	await _check_promotion()
	await _check_gate()
	await _check_ward()
	await _check_errand()
	await _check_place()
	await _check_notes()
	await _check_menu()
	DirAccess.remove_absolute(Sounds.settings)
	print("RESULT %s %d failed" % [origin, failed])
	get_tree().quit(1 if failed else 0)


func middle(c: Control) -> Vector2:
	return c.get_global_rect().get_center() * get_viewport().get_screen_transform().get_scale()


func _check_stats() -> void:
	var grouped: Array = []
	for group: String in StatsPanel.GROUPS:
		grouped.append_array(StatsPanel.GROUPS[group])
	var every: Array = GameData.skills.keys()
	grouped.sort()
	every.sort()
	check(grouped == every, "Every skill is in one group of the skills list")
	# A new Breaker can't afford weapon skill yet.
	var stat := "barrier" if origin == "breaker" else game.player().weapon_skill()
	var before: int = game.player().skills[stat]
	await click(middle(game.hud.stats.rows[stat][3]))
	await wait(0.2)
	check(game.player().skills[stat] == before and game.hud.stats.queued.get(stat) == 1, "A raise is queued, not spent")
	check(game.hud.stats.preview.text.contains("You last"), "Hovering a stat shows what it changes")
	await shot("1_raise")
	await click(middle(game.hud.stats.update_button))
	await wait(0.1)
	check(game.player().skills[stat] == before + 1 and game.hud.stats.queued.is_empty(), "Update buys it")
	# + and - with Shift and Ctrl, as in the original.
	var had := game.player().xp_free
	game.player().xp_free = 300000
	await wait(0.1)
	var row: Array = game.hud.stats.rows[stat]
	check(row[4].disabled, "Nothing planned, so no -")
	key(KEY_SHIFT, true)
	await click(middle(row[3]))
	check(game.hud.stats.queued.get(stat) == 10, "Shift+click plans 10")
	await click(middle(row[3]))
	key(KEY_SHIFT, false)
	await click(middle(row[4]))
	check(game.hud.stats.queued.get(stat) == 19, "- takes one back")
	await shot("1_points")
	key(KEY_SHIFT, true)
	await click(middle(row[4]))
	key(KEY_SHIFT, false)
	check(game.hud.stats.queued.get(stat) == 9, "Shift+click on - takes back 10")
	key(KEY_CTRL, true)
	await click(middle(row[3]))
	await click(middle(row[3]))
	check(row[3].disabled and (game.hud.stats.queued.get(stat) + before + 1 == game.player().stat_cap(stat) or game.hud.stats._cost > 20000), "Ctrl+click goes as far as you can pay")
	await click(middle(row[4]))
	key(KEY_CTRL, false)
	check(game.hud.stats.queued.is_empty() and game.player().xp_free == 300000, "All taken back, nothing spent")
	game.player().xp_free = had
	await wait(0.1)


var shifted := false  # with Shift held


## Drags the way a hand does, in small steps. Points are in the units windows use.
func drag(from: Vector2, to: Vector2) -> void:
	var share := get_viewport().get_screen_transform().get_scale()
	mouse(from * share, true)
	await get_tree().process_frame
	for i in range(1, 7):
		var m := InputEventMouseMotion.new()
		m.position = from.lerp(to, i / 6.0) * share
		m.global_position = m.position
		m.button_mask = MOUSE_BUTTON_MASK_LEFT
		m.shift_pressed = shifted
		Input.parse_input_event(m)
		await get_tree().process_frame
	mouse(to * share, false)
	await wait(0.15)


func _handle(w: HudWindow) -> Vector2:
	return w._handle.get_global_rect().position + Vector2(w._handle.size.x * (0.75 if w.key == "log" else 0.6), w._handle.size.y / 2)


func _touching() -> String:
	var seen: Array = game.hud.windows.values().filter(func(w: HudWindow) -> bool: return w.visible)
	for a: HudWindow in seen:
		if not get_viewport().get_visible_rect().encloses(a.get_rect()):
			return a.key + " leaves the screen"
		for b: HudWindow in seen:
			if a != b and a.get_rect().intersects(b.get_rect()):
				return "%s covers %s, %s and %s" % [a.key, b.key, a.get_rect(), b.get_rect()]
	return ""


func _check_windows() -> void:
	var all: Dictionary = game.hud.windows
	var stats: HudWindow = all.stats
	var pack: HudWindow = all.pack
	var target: HudWindow = all.target
	var logs: HudWindow = all.log
	game.selected_id = 0
	await wait(0.4)
	check(_touching() == "", "No window covers another. " + _touching())
	check(game.hud._name.text.contains("Wren") or game.hud._name.text.contains(game.player().display_name), "Your name is over your health: " + game.hud._name.text)
	check(not target.visible, "With nobody chosen there is no nameplate")
	check(all.worn.get_rect().end.y > 885.0 and all.worn.get_rect().end.x < all.me.position.x and stats.get_rect().end.y < all.worn.position.y, "The left column reaches the bottom: %s" % all.worn.get_rect())
	await shot("14_windows")
	game.selected_id = 2
	await wait(0.3)
	check(target.visible and target.position.y < 20 and _touching() == "", "Whoever you choose shows at the top. " + _touching())
	var mini: Minimap = all.map.stretch
	var world_zoom := game.zoom
	var close := mini.scale_now
	for direction: int in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_DOWN]:
		for down: bool in [true, false]:
			var turn := InputEventMouseButton.new()
			turn.button_index = direction
			turn.pressed = down
			turn.position = middle(mini)
			turn.global_position = turn.position
			Input.parse_input_event(turn)
		await wait(0.1)
		if direction == MOUSE_BUTTON_WHEEL_UP:
			check(mini.scale_now > close, "The wheel zooms the small map in")
	check(mini.scale_now < close and game.zoom == world_zoom, "and out, and leaves the world alone")
	await click(middle(mini.keys.get_child(1)))
	await click(middle(mini.keys.get_child(1)))
	await wait(0.1)
	await shot("14_map_far")
	for i in 5:
		await click(middle(mini.keys.get_child(0)))
	await wait(0.1)
	check(mini.scale_now > close, "Its buttons do the same")
	await shot("14_map_close")
	mini.scale_now = close
	for damage: float in [3.0, 0.0, 4.0]:
		Effects.tally(game, "check", Vector3.ZERO, damage, false, Color.WHITE)
	check((Effects._running.check.label as Label3D).text == "3+4", "Quick hits on the same body share one number, and a miss adds nothing")
	var crate := LootView.new()
	game.add_child(crate)
	var pile := {"pos": game.player().pos, "items": [Item.make("blade", 1), Item.make("blade", 1), Item.make("blade", 1), Item.make("blade", 1)] as Array[Item]}
	crate.sync(pile, game.player(), false, true)
	var hidden := not crate._label.visible
	crate.sync(pile, game.player(), true, true)
	var told := crate._label.visible and crate._label.text.count("\n") == 3
	crate.sync(pile, game.player(), false, false)
	check(hidden and told and crate._label.visible and crate._label.text.count("\n") == 2, "Loot keeps quiet in a fight unless you point at it: " + crate._label.text)
	crate.queue_free()
	game.selected_id = game.sim.actors.filter(func(a: SimActor) -> bool: return a.team == 1)[0].id
	await wait(0.2)
	await click(middle(game.hud._target_more))
	check(game.hud.details, "Its button shows the full numbers")
	await click(middle(game.hud._target_more))
	check(not game.hud.details, "and hides them")
	var caster := game.sim.add(ActorFactory.enemy("elite", 8), game.player().pos + Vector2(30, 0))
	caster.skills.curse = maxi(1, int(caster.skills.get("curse", 0)))
	caster.charge = caster.charge_max * 0.4
	game.selected_id = caster.id
	await wait(0.2)
	var blue: ProgressBar = game.hud._target_charge
	check(blue.visible and blue.size.y < 10 and blue.size.y >= 5 and absf(blue.value / blue.max_value - caster.charge / caster.charge_max) < 0.02, "A slim bar shows the Charge of whoever casts: %s, %.0f of %.0f" % [blue.size, blue.value, blue.max_value])
	await shot("14_charge")
	caster.skills.clear()
	await wait(0.2)
	check(not blue.visible, "and there is none for those who don't")
	caster.alive = false
	game.selected_id = 2
	var tall := logs.size.y
	await click(middle(all.map._arrow))
	check(all.map.folded and all.map.size.y < 50 and absf(all.goals.position.y - all.map.position.y - all.map.size.y - HudWindow.GAP) < 1.5, "Folding closes up what is joined below")
	check(logs.size.y > tall + 80, "The log takes the room a folded window leaves")
	await click(middle(stats._arrow))
	await shot("14_folded")
	await tap(KEY_C)
	check(not stats.folded and stats.visible, "C unfolds a folded window")
	await tap(KEY_C)
	check(not stats.visible, "C hides it")
	await tap(KEY_C)
	check(stats.visible, "C brings it back")
	await click(middle(all.map._arrow))
	await wait(0.2)
	check(not all.map.get_rect().intersects(all.log.get_rect()), "Unfolding the map pushes the log down again")
	var before := game.selected_id
	var was_at := pack.position
	await drag(_handle(pack), _handle(pack) + Vector2(-240, -60))
	check(pack.position.x < was_at.x - 200 and pack.on == "", "A window goes where you drag it: %s" % pack.position)
	await drag(_handle(pack), _handle(pack) - pack.position + all.bar.position + Vector2(4, -pack.size.y - 9))
	check(pack.on == "bar" and pack.position.x == all.bar.position.x, "Dropped just over another it lines up and stacks (on %s)" % pack.on)
	var room: Vector2 = all.map.size
	await drag(all.map._grip.get_global_rect().get_center(), all.map._grip.get_global_rect().get_center() + Vector2(-80, 40))
	check(all.map.size.x > room.x + 60 and all.map.get_rect().end.x > 1585, "Pulling its corner makes the map bigger: %s" % all.map.size)
	check(game.selected_id == before and not game.engaged, "None of that clicked the world behind")
	await _check_joining()
	await shot("14_moved")
	await tap(KEY_L)
	await drag(game.hud.quest_log.position + Vector2(200, 16), game.hud.quest_log.position + Vector2(300, 100))
	check(game.hud.quest_log.position.x > 390, "The quest log can be dragged too")
	await tap(KEY_L)
	await _check_pieces()
	game.hud._set_lock(true)
	var at := pack.position
	await drag(_handle(pack), _handle(pack) + Vector2(-200, -100))
	check(pack.position == at, "Locked windows stay put")
	game.hud._set_lock(false)
	game.hud.reset_windows()
	await wait(0.3)
	check(pack.on == "" and pack.position.distance_to(was_at) < 2.0 and _touching() == "", "Everything can be put back. " + _touching())
	# The menu bar opens and closes the same windows as the keys.
	for entry: Array in [[2, "armory", KEY_K], [3, "quest_log", KEY_L], [4, "zone_map", KEY_M], [5, "journal", KEY_J], [6, "group_window", KEY_P], [7, "guide_window", KEY_H]]:
		var w: HudWindow = game.hud.get(entry[1])
		await click(middle(game.hud._menu_tiles[entry[0]]))
		var opened := w.visible
		await click(middle(game.hud._menu_tiles[entry[0]]))
		check(opened and not w.visible and game.hud._menu_tiles[entry[0]].tooltip_text.contains("("), "The menu bar opens and closes: " + game.hud._menu_tiles[entry[0]].tooltip_text)
	# Every piece in the Armory can be clicked, and says what it asks for.
	await tap(KEY_K)
	var armory := game.hud.armory
	check(armory.visible and armory.position.x + armory.size.x <= game.hud.windows.map.position.x, "K opens the Armory, beside the side columns")
	await click(middle(armory._pages["Rings"]))
	await wait(0.2)
	await click(middle(armory.tiles[2]))
	check(armory.page == "Rings" and armory.picked == armory.tiles[2].entry, "A click picks a ring: " + str(armory.picked.item.title()))
	await click(middle(armory._filters[Armory.Show.READY]))
	await wait(0.2)
	check(armory.tiles.all(func(t: ArmoryTile) -> bool: return t.ready_now), "It can show only what you can wear now")
	await tap(KEY_K)
	check(not armory.visible, "K closes it")
	await drag(_handle(pack), _handle(pack) + Vector2(-60, -190))  # away from the log, which is not as tall in the next game
	await click(middle(logs._arrow))
	_left_at = pack.position
	await tap(KEY_I)
	check(not pack.visible, "I puts the pack away: %s, folded %s, was at %s" % [pack.position, pack.folded, _left_at])
	game.selected_id = 0

func _check_items() -> void:
	var p := game.player()
	p.pack.clear()
	await tap(KEY_I)
	check(game.hud.windows.pack.visible, "I opens your pack")
	var left: StatsPanel = game.hud.stats
	check(game.hud.windows.stats.visible and left.worn.is_visible_in_tree() and left.worn.global_position.y >= left.scroll.get_global_rect().end.y and left.worn.get_global_rect().end.y <= left._fight.Damage[0].global_position.y, "What you wear sits under the skills and above the combat numbers")
	check(left.update_button.global_position.y >= left.scroll.get_global_rect().end.y and left.update_button.get_global_rect().end.y <= left.worn.global_position.y, "Your XP and Update sit right under the skills")
	var short := left.scroll.custom_minimum_size
	left.scroll.custom_minimum_size.y = 80
	game.hud.windows.stats.fills = false
	await wait(0.2)
	check(left.scroll.get_v_scroll_bar().visible, "The skills scroll when there are more than fit")
	left.scroll.custom_minimum_size = short
	game.hud.windows.stats.fills = true
	var blade := Item.make(p.main_item().family)
	blade.mods = {"muscle": 20}
	p.pack.append(blade)
	p.pack.append(Item.make("ring", 2))
	p.pack[1].mods = {"health": 15}
	p.pack.append(Item.make("greatblade", 3))
	p.pack.append(Item.make("med_gel"))
	p.pack[-1].count = 7
	p.pack.append(Item.make("vial"))
	p.pack[-1].count = 10
	await wait(0.2)
	var old := p.main_item()
	mouse(middle(game.hud.gear.pack_slots[0]), true)
	mouse(middle(game.hud.gear.pack_slots[0]), false)
	await wait(0.2)
	check(p.main_item() == blade and p.pack[0] == old, "Clicking an item puts it on and returns the old one")
	check(game.hud.gear.info.text.contains("Weapon value"), "Hovering an item explains it")
	await shot("1_items")
	await click(middle(game.hud.gear.pack_slots[1]))
	await wait(0.1)
	check(p.worn.has("ring_left") and p.health_max == 65, "The ring adds health")
	await click(middle(game.hud.gear.pack_slots[1]))
	await wait(0.1)
	check(p.main_item() == blade, "A weapon you lack the skill for stays in the pack")
	mouse(Vector2(800, 500), false)


func _stage(foe: SimActor, at: Vector2) -> void:
	foe.pos = at
	foe.prev_pos = at
	foe.home = at
	foe.path.clear()


## Y turns fighting back on and off. Off, you stand and parry while they swing.
func _check_ground() -> void:
	var p := game.player()
	var before := p.fight_back
	await tap(KEY_Y)
	check(p.fight_back != before, "Y switches fighting back")
	if p.fight_back:
		await tap(KEY_Y)
	var keep := [p.hp, p.xp_total, p.xp_free, p.base_health]
	game.sim.send(SimCommand.spawn(game.player_id, "regular", 0, 1, "melee"))
	await wait(0.2)
	var foe: SimActor = game.sim.actors[-1]
	_stage(foe, p.pos + Vector2(1.5, 0))
	foe.skills.blades = 1
	foe.touch()
	p.base_health = 5000
	p.touch()
	p.hp = 3000
	var skill := p.weapon_skill()
	p.skills[skill] = int(p.skills[skill]) + 30
	p.touch()
	game.sim._notice(foe, p)
	var parried := false
	for i in 120:
		await wait(0.05)
		if game.hud.combat.list.get_child_count() and (game.hud.combat.list.get_child(-1).get_child(0) as Button).text.contains(" parries "):
			parried = true
			break
	await wait(0.05)
	await shot("2c_parry")
	check(parried and foe.hp == foe.health_max and p.stance() == SimActor.Stance.STANDING, "Standing your ground parries, heals in full and hits nobody")
	p.skills[skill] = int(p.skills[skill]) - 30
	p.base_health = keep[3]
	p.touch()
	p.hp = keep[0]
	p.xp_total = keep[1]
	p.xp_free = keep[2]
	p.combat_ticks = 0
	if p.fight_back != before:
		await tap(KEY_Y)
	foe.alive = false
	await wait(0.1)


func _check_fight() -> void:
	# Stage a fight in the open, since spawns are random.
	game.sim.send(SimCommand.make(SimCommand.Type.DEBUG_CLEAR, game.player_id))
	game.sim.send(SimCommand.spawn(game.player_id, "stray", 0, 1, "melee"))
	await wait(0.2)
	var foe: SimActor
	for a in game.sim.actors:
		if a.team == 1:
			foe = a
	game.player().pos = Vector2(-10, -4)
	_stage(foe, Vector2(-3, -7))
	foe.mind = SimActor.Mind.WANDER
	foe.facing = Vector2.RIGHT
	await wait(0.6)
	await tap(KEY_TAB)
	check(game.selected_id == foe.id, "Tab selects the visible enemy")
	# Two on you and one farther off: Tab goes back and forth between the two, and nobody runs at what is out of sight.
	var here := game.player().pos
	var second := game.sim.add(ActorFactory.enemy("stray", 0), here + Vector2(3, 0))
	var third := game.sim.add(ActorFactory.enemy("stray", 0), here + Vector2(0, 11))
	var hold := foe.pos
	for who: SimActor in [foe, second, third]:
		who.mind = SimActor.Mind.NONE
	foe.pos = here + Vector2(-3, 1)
	for who: SimActor in [foe, second]:
		who.target_id = game.player_id
		who.attacking = true
	await wait(0.1)
	var tabbed: Array[int] = []
	for i in 4:
		await tap(KEY_TAB)
		tabbed.append(game.selected_id)
	check(tabbed.count(foe.id) == 2 and tabbed.count(second.id) == 2 and not third.id in tabbed, "In a fight Tab only goes through those who are on you: %s" % str(tabbed))
	third.pos = here + Vector2(60, 60)
	game.selected_id = third.id
	game._engage()
	check(not game.engaged, "Nobody runs at an enemy they can't see")
	for who: SimActor in [second, third]:
		who.alive = false
	foe.attacking = false
	foe.target_id = 0
	foe.pos = hold
	foe.mind = SimActor.Mind.WANDER
	game.selected_id = foe.id
	await wait(0.2)
	if origin == "breaker":
		await tap(KEY_2)
		await wait(0.9)
		check(game.player().barrier > 0.0, "Barrier is up")
	check(not game.engaged and not game.player().attacking, "Looking at it starts nothing")
	await shot("2_look")
	mouse(screen(foe), true)
	key(KEY_1, true)
	await wait(0.12)
	await shot("2a_opening")
	key(KEY_1, false)
	await wait(0.9)
	if origin == "breaker":
		check(game.player().cooldowns.has("blast"), "Key 1 uses Spike")
	if origin == "operator":
		check(game.player().find_buff("plating") != null and not game.player().knows("sharpen"), "Key 1 puts Plating on, and Sharpen is still to be learned")
	var guard := 0
	while foe.alive and guard < 600:
		await wait(0.05)
		guard += 1
		if guard == 6:
			await shot("2_fight")
	mouse(Vector2(800, 450), false)
	await _check_ground()
	check(not foe.alive and game.player().xp_total >= 2250 and game.player().xp_total < 2500, "Stray killed: 9 XP, 25 times that for the first one, and a little for the damage: %.1f in all, dead %s" % [game.player().xp_total / 10.0, not foe.alive])
	if game.sim.loot.is_empty():
		var items: Array[Item] = [Item.make("blade")]
		Gear.place(game.sim, foe.pos, "Stray", items)
	else:
		game.sim.loot[0].items.append(Item.make("blade"))
	game.player().pos = game.sim.loot[0].pos + Vector2(1, 0)
	await wait(0.4)
	await shot("2b_loot")
	var had := game.player().pack.size()
	await tap(KEY_F)
	check(game.player().pack.size() > had and game.sim.loot.is_empty(), "F takes the loot")
	for entry in game.hud.combat.list.get_children():
		if entry.get_child_count() > 1 and ((entry.get_child(0) as Button).text.contains(" hits ")):
			(entry.get_child(0) as Button).pressed.emit()
			break


## Walks up to someone at the station and uses the key.
## Takes the quest from its giver and does the job with real keys.
func _check_errand() -> void:
	var quest: String = {"bruiser": "good_bearings", "operator": "lost_mail", "breaker": "keepers_lamp"}[origin]
	var map: String = GameData.quests[quest].goal.map
	var p := game.player()
	p.base_health = 9999
	p.touch()
	p.hp = p.health_max
	p.xp_total = maxi(p.xp_total, GameData.rank_xp[3] * 10)
	p.quests.clear()
	var giver: String = GameData.quests[quest].giver
	await talk("smith" if giver == "k" else "quests", giver)
	if giver == "k":
		await shot("12_smith_quest")
		await press("Quests...")
		await wait(0.2)
	for b: Button in game.hud.service.find_children("*", "Button", true, false):
		if b.text == "Accept":
			await click(middle(b))
			break
	await wait(0.2)
	check(p.quests.has(quest), "%s gives the quest" % giver)
	await shot("12_quest")
	await press("Close")
	for e in game.sim.arena.exits:
		if e.to == map:
			p.pos = e.pos
	await wait(0.4)
	await tap(KEY_F)
	await wait(0.8)
	check(game.sim.arena.map_id == map, "Through the door to " + map)
	await shot("12_errand_start")
	var arena := game.sim.arena
	if map == "scrapyard":
		game.sim.apply_buff(p, p, "lamp", 50)
		p.pos = arena.marks.good[0].pos + Vector2(1.4, 0)
		await wait(0.6)
		await tap(KEY_F)
		await wait(1.2)
		check(str(game.nearby().get("text", "")).begins_with("Digging"), "F starts the digging")
		await shot("12_digging")
		await wait(2.4)
		check(p.quests[quest] == 1, "and a bearing comes out")
		# Nobody else near, so that nothing stops the digging.
		for a in game.sim.actors:
			if a.team == 1:
				a.pos = arena.marks.good[0].pos
				a.mind = SimActor.Mind.NONE
				a.path.clear()
				a.move_dir = Vector2.ZERO
		p.fight_back = false  # or it may be beaten before we look
		p.pos = arena.marks.hound[0].pos + Vector2(1.4, 0)
		await wait(0.4)
		await tap(KEY_F)
		await wait(3.5)
		await shot("12_hound")
		check(game.sim.actors.any(func(a: SimActor) -> bool: return a.look == "hound" and a.mind == SimActor.Mind.CHASE), "A hound jumps out of the wrong pile")
		p.pos = arena.gates[0].pos + Vector2(0, 4.5)
		await wait(0.6)
		await shot("12_wreck")
		Gates.open_all(game.sim, "1")
		await wait(0.7)
		await shot("12_wreck_lifts")
	elif map == "maildepot":
		p.pos = arena.marks.thief[0].pos + Vector2(-7, 0)
		await wait(1.0)
		await shot("12_thief_runs")
		check(game.sim.place.running and game.sim.place.letters.size() > 1, "The thief runs and drops letters")
		p.pos = arena.marks.lever[0].pos + Vector2(0, -1.2)
		await wait(0.4)
		check(str(game.nearby().get("text", "")).begins_with("Drop"), "The lever can be pulled")
		await tap(KEY_F)
		await wait(0.8)
		check(Thief.lever_shutter(arena, arena.marks.lever[0]).down, "F drops the shutter")
		await shot("12_shutter")
		var thief := game.sim.find(game.sim.place.thief)
		p.pos = thief.pos + Vector2(-2, 0)
		thief.hp = thief.health_max * 0.45
		await wait(0.3)
		await shot("12_smoke")
		thief.hp = 1.0
		await wait(0.3)
		check(Quests.is_ready(p, quest), "The bag is back")
	else:
		var g := game.sim.find(game.sim.place.hunter)
		p.pos = arena._spot([14, 24])
		await wait(0.9)
		g.pos = arena._spot([18, 26])
		g.facing = Vector2.LEFT
		Hunter._go_on(game.sim, g)
		game.sim.place.wait = 60
		await wait(1.3)
		await shot("12_hidden")
		check(game.sim.place.hidden.get(p.id, false) and game.sim.place.mode == Hunter.Mode.WALK, "Hidden in the ferns while it looks right at you")
		key(KEY_D, true)
		await wait(0.9)
		await shot("12_spotted")
		key(KEY_D, false)
		check(game.sim.place.alert > 0.3 or game.sim.place.caught > 0, "Moving gives you away")
		await wait(3.5)
		p.pos = arena.marks.lamp[0].pos + Vector2(0, 1.6)
		await wait(0.4)
		await shot("12_lamp")
		await tap(KEY_F)
		check(game.sim.place.lamp == p.id, "F takes the lamp")
		p.pos = arena.spawn
		await wait(0.4)
		check(Quests.is_ready(p, quest), "The lamp is out")
		await shot("12_lamp_out")


## The Old Gym, Butcher's Hall and the Ticket Hall, one for each class.
func _check_place() -> void:
	var map: String = {"bruiser": "oldgym", "operator": "butchershall", "breaker": "tickethall"}[origin]
	var p := game.player()
	p.quests.clear()
	for id: String in GameData.quests:
		if GameData.quests[id].goal.map == map and (not GameData.quests[id].has("only") or origin in GameData.quests[id].only):
			p.quests[id] = 0
	var quest: String = p.quests.keys()[0]
	game.sim.travel("station")
	for e in game.sim.arena.exits:
		if e.to == map:
			p.pos = e.pos
	await wait(0.6)
	await tap(KEY_F)
	await wait(0.9)
	check(game.sim.arena.map_id == map, "Through the door to " + map)
	await shot("13_place_start")
	var arena := game.sim.arena
	if map == "oldgym":
		var dunn := Bouts.fighter(game.sim, 0)
		p.pos = dunn.pos + Vector2(-2.2, 0)
		await wait(0.5)
		await shot("13_dunn_waits")
		check(game.nearby().get("text", "") == "Fight Dunn", "Dunn can be challenged")
		await tap(KEY_F)
		for i in 60:
			await wait(0.05)
			if dunn.cast_routine == "wide" and dunn.cast_left < 8:
				break
		check(dunn.cast_routine == "wide", "The swing shows on the ground first")
		await shot("13_wide_swing")
		dunn.hp = -5.0
		game.sim._check_death(dunn, p)
		await wait(0.6)
		check(p.quests[quest] == 1 and arena.gates[0].open, "Dunn is beaten and the ball court opens")
		var nell := Bouts.fighter(game.sim, 1)
		p.pos = nell.pos + Vector2(-1.6, 0)
		await wait(0.4)
		await tap(KEY_F)
		await wait(0.7)
		check(nell.habit == "guard", "Nell guards")
		await shot("13_guard")
		p.base_health = 1
		p.hp = 0.0
		game.sim._check_death(p, nell)
		await wait(0.6)
		check(p.alive and p.pos.distance_to(arena.marks.bench[1].pos) < 1.5, "Losing puts you on the bench")
		await shot("13_bench")
		Bouts._open_next(game.sim, 1)
		p.pos = arena._spot([31, 25])
		await wait(0.9)
		await shot("13_big_ring")
	elif map == "butchershall":
		game.sim.apply_buff(p, p, "lamp", 50)
		p.pos = arena.marks.light[0].pos + Vector2(1.6, 1.0)
		await wait(0.8)
		await shot("13_dark")
		check(game.nearby().get("text", "") == "Switch the light on", "There is a switch")
		await tap(KEY_F)
		await wait(0.6)
		check(game.sim.place.lit.has(0), "F switches it on")
		await shot("13_lit")
		p.pos = arena.veils[0].get_center() + Vector2(-2.0, 0)
		await wait(0.5)
		key(KEY_D, true)
		key(KEY_S, true)
		await wait(0.55)
		key(KEY_D, false)
		key(KEY_S, false)
		await shot("13_hanging_rows")
		var man := game.sim.find(game.sim.place.butcher)
		p.pos = man.pos + Vector2(0, 4.5)
		await wait(0.9)
		await shot("13_butcher")
		man.hp = 0.0
		game.sim._check_death(man, p)
		await wait(0.3)
		check(Quests.is_ready(p, quest), "The steel is back")
	else:
		p.pos = arena.marks.bell[0].pos + Vector2(0, 1.3)
		await wait(0.6)
		await shot("13_bell")
		check(str(game.nearby().get("text", "")).begins_with("Ring the bell"), "The bell can be rung")
		await tap(KEY_F)
		await wait(1.5)
		check(game.sim.place.foes.size() == 1, "F calls the first in line")
		await shot("13_first_in_line")
		Gates.open_all(game.sim, "1")
		p.pos = arena.marks.bag[0].pos + Vector2(-0.6, 1.2)
		await wait(0.5)
		await shot("13_bag")
		await tap(KEY_F)
		await wait(0.2)
		check(p.opened.has(Bell.bag_key(game.sim)), "F takes the helmet")
		var boss: SimActor = game.sim.actors.filter(func(a: SimActor) -> bool: return a.look == "inspector")[0]
		p.pos = boss.pos + Vector2(-2.0, 0)
		for i in 60:
			await wait(0.05)
			if boss.cast_routine == "wide" and boss.cast_left < 9:
				break
		await shot("13_inspector")


func talk(role: String, who := "") -> void:
	for n in game.sim.arena.npcs:
		if n.role == role and who in ["", n.key]:
			game.player().pos = n.pos + Vector2(0, 1.5)
	await wait(0.3)
	await tap(KEY_F)
	await wait(0.3)


## Every window has a size, a way to close it and a way back. Keys can be chosen, and skills carried onto them.
func _check_pieces() -> void:
	var hud := game.hud
	var map: HudWindow = hud.windows.map
	var x: Button = map._handle.get_children().filter(func(c: Node) -> bool: return c is Button and c.text == "x")[0]
	await click(middle(x))
	check(not map.visible and map.closed, "The x closes a window")
	map.reopen()
	await wait(0.2)
	check(map.visible, "and it comes back")
	var wears := hud.windows.worn.get_rect() as Rect2
	await tap(KEY_X)
	await wait(0.3)
	check(game.player().second and hud.windows.worn.get_rect() == wears, "Changing sets leaves the equipment window as it is: %s, %s" % [wears, hud.windows.worn.get_rect()])
	await tap(KEY_X)
	await wait(0.2)
	var me: HudWindow = hud.windows.me
	var wide := me.get_global_rect().size.x
	me.pick_size(HudWindow.ZOOM_ITEM + 125)
	await wait(0.2)
	check(absf(me.get_global_rect().size.x / wide - 1.25) < 0.02, "Your name and bars can be made bigger: %.0f to %.0f" % [wide, me.get_global_rect().size.x])
	await drag(_handle(me), _handle(me) + Vector2(60, -300))
	check(me.position.y < 560.0, "and moved on their own")
	# The chat has a menu of its own, with the same sizes in it as every other window.
	var chat: HudWindow = hud.windows.log
	wide = chat.get_global_rect().size.x
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	right.pressed = true
	var log_now: Node = hud.combat if hud.combat.visible else hud.messages
	log_now.offer(right)
	log_now._menu.id_pressed.emit(HudWindow.ZOOM_ITEM + 125)
	await wait(0.2)
	check(absf(chat.get_global_rect().size.x / wide - 1.25) < 0.02 and not log_now._menu.visible, "The chat takes the size you pick: %.0f to %.0f" % [wide, chat.get_global_rect().size.x])
	log_now.offer(right)
	log_now._menu.id_pressed.emit(HudWindow.ZOOM_ITEM + 100)
	hud._open_menu(0)
	check(hud._bar_sizes.item_count == HudWindow.ZOOMS.size(), "Right-clicking a key offers the size of the hotbar")
	wide = hud.windows.bar.get_global_rect().size.x
	hud._bar_sizes.id_pressed.emit(HudWindow.ZOOM_ITEM + 80)
	hud._menu.hide()
	await wait(0.2)
	check(absf(hud.windows.bar.get_global_rect().size.x / wide - 0.8) < 0.02, "and changes it")
	hud.windows.bar.pick_size(HudWindow.ZOOM_ITEM + 100)
	await wait(0.2)
	chat._let_go()
	chat.resize_to(Vector2(302, 100))
	await wait(0.2)
	chat.position = Vector2(1000, 250)
	chat._hold()
	await wait(0.2)
	var top := chat.position.y
	var grip := chat._grip.get_global_rect().get_center()
	await drag(grip, grip + Vector2(0, 600))
	check(absf(chat.position.y - top) < 1.5 and chat.get_global_rect().end.y <= 900.0 and chat.get_global_rect().end.y > 880.0, "Pulled past the edge of the screen it stops there: %s" % chat.get_global_rect())
	await wait(0.6)
	check(get_viewport().get_embedded_subwindows().is_empty(), "and no hint stays open after it")
	# Hidden windows: only what you ask for comes back.
	var there := func(key: String) -> bool: return hud.windows[key].visible and not hud.windows[key].veiled
	await tap(KEY_U)
	check(not there.call("log") and not there.call("stats") and not there.call("map"), "U hides the windows")
	await tap(KEY_C)
	await wait(0.2)
	check(there.call("stats") and there.call("worn") and not there.call("log") and not there.call("map") and not there.call("goals"), "C brings back the skills and the equipment, and nothing else")
	await shot("14_peek")
	await tap(KEY_C)
	check(not there.call("stats") and hud.ui_hidden, "C again puts them away")
	await tap(KEY_ENTER)
	check(there.call("log") and hud.is_typing() and not there.call("map"), "Enter brings back only the chat")
	await tap(KEY_ESCAPE)
	await wait(0.2)
	check(not there.call("log"), "until you are done typing")
	await tap(KEY_U)
	check(there.call("log") and there.call("stats") and there.call("map"), "U brings back everything")
	hud.show_third_row(true)
	await wait(0.2)
	check(hud.key_buttons[23].is_visible_in_tree(), "There is a third row of keys")
	hud._drop_action(16, {"action": "plating", "from": -1})
	hud._drop_action(17, {"action": game.bar[16], "from": 16})
	check(game.bar[16] == "" and game.bar[17] == "plating", "A skill can be dropped on a key and carried to another")
	hud._ask_key(17)
	await tap(KEY_O)
	check(game.slot_key(17) == "O" and hud.asking == -1, "You choose its key: " + game.slot_key(17))
	var p := game.player()
	# The Med Gel button uses the kind you pick, and counts only that.
	var had := p.pack.duplicate()
	p.pack.clear()
	for tier in 3:
		Item.put(p.pack, Item.make("med_gel", tier))
	var at := game.bar.find("use_health")
	check(game.supply("health").tier == 2, "The Med Gel button starts with the biggest")
	hud._open_menu(at)
	for n in hud._menu.item_count:
		if str(hud._menu.get_item_metadata(n)) == Hud.PICK + "med_gel:0":
			hud._menu.index_pressed.emit(n)
	hud._menu.hide()
	p.cooldowns.clear()
	p.hp = p.health_max * 0.5
	game.trigger(at, false)
	await wait(0.3)
	check(game.supply_left("med_gel:0") == 0 and p.pack.size() == 2, "It uses the kind you picked")
	p.cooldowns.clear()
	p.hp = p.health_max * 0.5
	game.trigger(at, false)
	await wait(0.3)
	check(p.pack.size() == 2, "and never another one when that runs out")
	game.picked.clear()
	p.pack.assign(had)
	p.charge = p.charge_max
	p.cooldowns.clear()
	p.buffs.clear()
	game.selected_id = 0
	await tap(KEY_O)
	await wait(1.0)
	check(p.find_buff("plating") != null, "and it works")
	hud._ask_key(17)
	await tap(KEY_W)
	check(game.slot_key(17) == "O", "but not one you walk with")
	hud.asking = -1
	game.own_keys.clear()
	for i in GameMain.BAR_KEYS:
		game._bind_slot(i)
	hud.show_keys()
	game.bar[17] = ""
	hud.reset_windows()
	await wait(0.3)
	await tap(KEY_I)
	await tap(KEY_I)


## Windows join on any side, follow each other, and with Shift the whole block moves.
func _check_joining() -> void:
	var all: Dictionary = game.hud.windows
	var pack: HudWindow = all.pack
	var goals: HudWindow = all.mates if not all.goals.visible else all.goals
	await drag(_handle(pack), _handle(pack) - pack.position + Vector2(500, 300))
	check(pack.on == "", "Pulled out, it is on its own")
	var chat: HudWindow = all.log
	await drag(_handle(chat), _handle(chat) + Vector2(-90, 30))  # on its own, so it no longer fills the column
	check(chat.on == "" and not chat.fills, "The log can leave its column")
	await drag(_handle(pack), _handle(pack) - pack.position + chat.position + Vector2(-pack.size.x - 9, chat.size.y - pack.size.y + 5))
	check(pack.on == "log" and pack.side == "left" and absf(pack.get_rect().end.y - chat.get_rect().end.y) < 1.5, "Dropped beside another it joins its side and lines up below: %s %s" % [pack.on, pack.side])
	var apart := chat.position - pack.position
	chat.fold()
	await wait(0.2)
	check(absf(pack.get_rect().end.y - chat.get_rect().end.y) < 1.5 and absf(chat.position.x - pack.get_rect().end.x - HudWindow.GAP) < 1.5, "Folding it keeps them together")
	chat.fold()
	await wait(0.2)
	var was := pack.position
	var from := _handle(chat)
	var held := InputEventKey.new()
	held.keycode = KEY_SHIFT
	held.physical_keycode = KEY_SHIFT
	held.pressed = true
	Input.parse_input_event(held)
	shifted = true
	await drag(from, from + Vector2(-160, -120))
	shifted = false
	var free := held.duplicate()
	free.pressed = false
	Input.parse_input_event(free)
	await wait(0.2)
	check(pack.position.distance_to(was) > 120.0 and (chat.position - pack.position).distance_to(apart) < 1.5 and pack.on == "log", "With Shift both move as one: %s to %s" % [was, pack.position])
	check(HudWindow.guides.is_empty() and goals != null, "The guide lines go out when you let go")
	await shot("14_joined")


## However much works on you, the Equipment window keeps its size.
func _check_effects() -> void:
	var p := game.player()
	var worn: HudWindow = game.hud.windows.worn
	var board := game.hud.gear.effects
	await wait(0.3)
	var before := worn.get_rect()
	await shot("5_effects_few")
	var had := p.buffs.duplicate()
	for routine: String in ["plating", "sharpen", "overclock", "lamp", "quicken", "scab", "taste", "slow", "curse", "warcry", "flash", "sunder", "toxin", "rend", "rally", "aftershock", "arc_field", "purge", "mend", "taunt"]:
		if p.find_buff(routine) == null:
			p.buffs.append(Buff.make(routine, p.id, 88))
	p.barrier = 200.0
	await wait(0.3)
	var shown := board.get_children().filter(func(t: Control) -> bool: return t.visible)
	check(shown.size() == 21 and shown.all(func(t: Control) -> bool: return board.get_global_rect().grow(1).encloses(t.get_global_rect()) and t.size.x >= 15.0), "21 effects at once all fit, %d pixels wide" % (shown[0].size.x if shown else 0))
	check(worn.get_rect() == before, "and the window keeps its size: %s" % worn.get_rect())
	await shot("5_effects_many")
	p.buffs.assign(had)
	p.barrier = 0.0
	# Worn gear shows here too, once it has got weaker.
	var held: Item = p.worn.main
	var was := held.stage
	held.stage = 1
	await wait(0.3)
	check(not board.wear.visible, "Gear that is merely worn is not worth a warning")
	held.stage = 2
	await wait(0.3)
	check(board.wear.visible and board.wear.tooltip_text.contains("Main hand") and board.wear.tooltip_text.contains("90%") and board.get_global_rect().grow(1).encloses(board.wear.get_global_rect()), "Damaged gear shows among the effects: " + board.wear.tooltip_text.replace("\n", " / "))
	await shot("5_effects_wear")
	held.stage = was
	await wait(0.3)
	check(not board.wear.visible, "and is gone once it is repaired")


## The log says what a first kill paid and can be filtered, and nothing on the right side moves by itself.
func _check_log() -> void:
	var hud := game.hud
	var p := game.player()
	var kills := hud.combat.list.get_children().filter(func(c: Node) -> bool: return (c.get_child(0) as Button).text.begins_with("First kill: "))
	check(kills.size() > 0 and (kills[0].get_child(0) as Button).text.ends_with(" XP"), "The log names a first kill and its XP: " + ((kills[0].get_child(0) as Button).text if kills else "none"))
	var boxes := func() -> Array: return [hud.windows.map, hud.windows.log, hud.windows.stats, hud.windows.worn, hud.windows.me, hud.windows.bar, hud.windows.menu].map(func(w: HudWindow) -> Rect2: return w.get_global_rect())
	p.buffs.clear()
	game.selected_id = 0
	await wait(0.4)
	var still: Array = boxes.call()
	var moved := []
	for a in game.sim.actors.filter(func(x: SimActor) -> bool: return x.alive).slice(0, 8):
		game.selected_id = a.id
		await wait(0.2)
		if not moved and boxes.call() != still:
			moved = ["looking at " + a.display_name, boxes.call()]
	for routine: String in ["plating", "sharpen", "overclock"]:
		game.sim.apply_buff(p, p, routine, 20)
	var had := p.xp_free
	p.xp_free = 0 if had else 90000000
	await wait(0.4)
	if not moved and boxes.call() != still:
		moved = ["with %s XP to spend" % LogFormat.xp(p.xp_free), boxes.call()]
	p.xp_free = had
	var values := hud.gear.values
	check(values.weapon_value[0].text == str(p.weapon_value()) and values.armor_value[0].text == str(p.armor_value()) and values.armor_value[1].text.begins_with("+"), "Equipment shows weapon and armor: %s %s, %s %s" % [values.weapon_value[0].text, values.weapon_value[1].text, values.armor_value[0].text, values.armor_value[1].text])
	await _check_effects()
	check(moved.is_empty(), "The windows on the right stay put whoever you target %s" % ("" if not moved else str([moved, still])))
	if hud.windows.log.folded:
		await click(middle(hud.windows.log._arrow))
	await click(middle(hud.log_tabs.Combat))
	await wait(0.2)
	check(hud.combat.is_visible_in_tree() and not hud.messages.visible, "The Combat tab shows the fights")
	await shot("5_log_combat")
	var kinds := func(l: Node) -> Array: return l.list.get_children().map(func(c: Node) -> String: return c.get_meta("kind"))
	check(kinds.call(hud.combat).all(func(k: String) -> bool: return LogFormat.COMBAT.has(k)) and "Fights" in kinds.call(hud.combat) and "XP" in kinds.call(hud.combat), "Fights and XP go to the combat window")
	check(kinds.call(hud.messages).size() > 0 and kinds.call(hud.messages).all(func(k: String) -> bool: return LogFormat.MESSAGES.has(k)), "and everything else to the messages")
	hud.combat.toggle("Fights")
	check(hud.combat.list.get_children().all(func(c: Control) -> bool: return c.visible == (c.get_meta("kind") != "Fights")), "Fights can be left out")
	hud.combat.toggle("Fights")
	check(hud.combat.list.get_children().all(func(c: Control) -> bool: return c.visible), "and shown again")
	hud.add_event({"type": "speak", "name": "Test", "text": "Psst"})
	check(hud.log_tabs.Messages.text == "Messages *", "The other tab says that something new is there")
	await click(middle(hud.log_tabs.Messages))
	await wait(0.2)
	check(hud.messages.is_visible_in_tree() and not hud.combat.visible and hud.log_tabs.Messages.text == "Messages", "A click on it shows the messages")
	for i in 30:
		hud.add_event({"type": "speak", "name": "Test", "text": "Line %d" % i})
	await wait(0.3)
	var bar: VScrollBar = hud.messages.get_v_scroll_bar()
	check(bar.max_value > bar.page and bar.value >= bar.max_value - bar.page - 2, "New messages scroll into view")
	var over := InputEventMouseButton.new()
	over.button_index = MOUSE_BUTTON_WHEEL_UP
	over.pressed = true
	over.position = middle(hud.messages)
	over.global_position = over.position
	for i in 4:
		Input.parse_input_event(over)
		var up := over.duplicate()
		up.pressed = false
		Input.parse_input_event(up)
		await wait(0.05)
	var at := bar.value
	var zoomed := game.zoom
	hud.add_event({"type": "speak", "name": "Test", "text": "One more"})
	await wait(0.2)
	check(at < bar.max_value - bar.page - 30 and bar.value == at, "The wheel scrolls back, and a new line does not pull you down again")
	check(game.zoom == zoomed, "without zooming the world")
	hud.messages.to_end()
	var stood := p.pos
	await tap(KEY_ENTER)
	check(hud.is_typing(), "Enter starts a line")
	hud._say.text = "Hello there"
	await tap(KEY_D)
	await wait(0.4)
	check(p.pos.distance_to(stood) < 0.05, "The keys do not walk while you type")
	await tap(KEY_ENTER)
	await wait(0.3)
	check(not hud.is_typing() and hud.messages.last_line.begins_with(p.display_name + ": Hello there"), "Enter again says it: " + hud.messages.last_line)
	check(bar.value >= bar.max_value - bar.page - 1, "and it is in view: %s of %s" % [bar.value, bar.max_value - bar.page])
	await shot("5_logs")
	p.buffs.clear()
	game.selected_id = 0


## A note by the entrance of the first Cold Site.
func _check_notes() -> void:
	game.sim.travel("wing_1")
	var p := game.player()
	p.pos = game.sim.arena.marks.note[0].pos + Vector2(0.9, 0.4)
	await wait(0.6)
	await tap(KEY_F)
	await wait(0.2)
	check(game.hud.journal.visible and Notes.has(p, "wing_1", 0), "F opens a note, and it goes into the journal")
	await shot("15_note")
	await tap(KEY_F)
	await wait(0.2)
	check(not game.hud.journal.visible, "F again puts it down")
	await tap(KEY_J)
	await wait(0.2)
	check(game.hud.journal.visible, "J opens the journal anywhere")
	await tap(KEY_ESCAPE)
	check(not game.hud.journal.visible and not game.paused, "Esc closes it before anything else")
	game.sim.travel("station")
	await wait(0.4)


## People in town can be looked at, talked to with a second click, and identified.
func _check_looking() -> void:
	var p := game.player()
	var old: Dictionary = game.sim.arena.npcs.filter(func(n: Dictionary) -> bool: return n.key == "teodor")[0]
	var spot := func() -> Vector2: return game.camera.unproject_position(game.to_world(old.pos) + Vector3.UP * 0.9)
	p.pos = old.pos + Vector2(0, 5.0)
	await wait(0.8)
	await click(spot.call())
	await wait(0.2)
	check(game.looking.get("key", "") == "teodor" and not game.engaged and not is_instance_valid(game.hud.service), "Clicking someone in town only looks at them")
	await shot("5_looking")
	check(not "identify" in game.available_actions(), "Identify is not there before it is learned")
	p.quests_done["old_eyes"] = 1
	check("identify" in game.available_actions(), "Old eyes teaches it")
	var full := p.charge
	game.cast("identify", false)
	await wait(0.4)
	check(game.hud.identify_window.visible and game.hud.identify_window._name.text == old.name and p.charge < full, "Identify opens their sheet")
	await shot("5_identify")
	await wait(0.4)
	game.cast("identify", true)
	await wait(0.4)
	check(game.hud.identify_window._name.text == p.display_name, "With Shift you see yourself")
	await shot("5_identify_self")
	game.hud.identify_window.hide()
	p.pos = old.pos + Vector2(0, 1.8)
	await wait(0.8)
	await click(spot.call())
	await wait(0.3)
	check(is_instance_valid(game.hud.service), "A second click up close talks to them")
	check(game.hud.messages.last_line.begins_with("Old Teodor: "), "and they have a word for you: " + game.hud.messages.last_line)
	await shot("5_talking")
	await tap(KEY_ESCAPE)
	await tap(KEY_ESCAPE)
	check(game.looking.is_empty(), "Escape looks away")
	if game.paused:
		await tap(KEY_ESCAPE)
	p.quests_done.erase("old_eyes")


## The goal is met out in the field, then the quest is handed in: big letters both times, one after the other.
func _check_quest_banner() -> void:
	var p := game.player()
	var banner := game.hud.strike_banner
	var kept := [p.quests.duplicate(), p.quests_done.duplicate(), p.xp_total, p.xp_free, p.credits, p.pack.duplicate(), p.skills.duplicate()]
	game.sim.travel("station")
	banner._waiting.clear()
	banner.hide()
	p.quests_done.erase("clean_filters")
	p.quests = {"clean_filters": 0, "long_road": 1}
	await wait(0.4)
	check(not banner.visible, "A quest that starts out ready says nothing")
	p.quests.clean_filters = int(Quests.quest("clean_filters").goal.count)
	await wait(0.6)
	check(banner.visible and banner._big.text == "OBJECTIVE COMPLETE" and "Doctor Quill" in banner._small.text, "Meeting the goal: %s, %s" % [banner._big.text, banner._small.text])
	await shot("13_objective")
	for n in game.sim.arena.npcs:
		if n.key == "m":
			p.pos = n.pos + Vector2(0, 1.5)
	await wait(0.2)
	game.command(SimCommand.Type.QUEST_FINISH, "clean_filters")
	await wait(0.2)
	check(banner._waiting.size() == 1, "The next one waits its turn")
	await wait(3.6)
	check(banner.visible and banner._big.text == "QUEST COMPLETE" and "Clean filters" in banner._small.text and "XP" in banner._small.text, "Handing it in: %s, %s" % [banner._big.text, banner._small.text.replace("\n", ", ")])
	await shot("13_quest")
	banner._waiting.clear()
	banner.hide()
	p.quests = kept[0]; p.quests_done = kept[1]; p.xp_total = kept[2]; p.xp_free = kept[3]; p.credits = kept[4]; p.pack.assign(kept[5]); p.skills = kept[6]
	p.touch()


func _check_world() -> void:
	await _check_log()
	game.sim.travel("scrapyard")
	var lamp: Dictionary = game.sim.arena.landmarks[0]
	game.player().pos = lamp.pos + Vector2(3.4, 0)
	await wait(0.6)
	await shot("12_beacon")
	check(not game.player().found.has(lamp.key), "A beacon waits in the corner of the scrapyard")
	game.player().pos = lamp.pos + Vector2(1.5, 0)
	await wait(1.0)
	check(game.player().found.has(lamp.key), "Walking up to it lights it")
	check(game.hud.strike_banner.visible and game.hud.strike_banner._big.text == "BEACON LIT" and lamp.name in game.hud.strike_banner._small.text, "and it says so in big letters: " + game.hud.strike_banner._small.text)
	await shot("12_beacon_lit")
	await _check_quest_banner()
	game.sim.travel("station")
	await wait(0.4)
	await shot("5_station")
	game.player().credits = 50000
	game.player().pack.append(Item.make("boots", 1))
	await _check_looking()
	await talk("shop")
	var told := 0
	var vault := AmpWindow.new()
	vault.main = game
	for family: String in GameData.gear.families:  # every kind of thing explains itself in both shops
		if family == "fists":  # an empty hand is not for sale
			told += 1
			continue
		var thing := Item.make(family, 0)
		told += 1 if (game.hud.service as ShopWindow).describe(thing, 1) != "" and vault._describe({"item": thing, "text": "", "price": 1}) != "" else 0
	vault.free()
	check(told == GameData.gear.families.size(), "Both shops can describe all %d kinds of things" % told)
	var shelved := []
	for shelf: Dictionary in ShopWindow.SHELVES.values():
		shelved += shelf.keys()
	check(GameData.gear.shop.stock.all(func(f: String) -> bool: return f in shelved), "Everything the shop sells has a shelf")
	var before := game.player().pack.size()
	await click(middle((game.hud.service as ShopWindow).offers[1]))
	check(game.player().pack.size() == before + 1 and game.player().credits < 50000, "The shop sells")
	await click(middle(game.hud.gear.pack_slots[0]))
	check(game.player().pack.size() == before and game.sim.resale.size() == 1, "The shop buys")
	await shot("5_shop")
	await talk("storage")
	await click(middle(game.hud.gear.pack_slots[0]))
	check(game.player().storage.size() == 1, "Storage takes an item")
	await shot("5_storage")
	await talk("quests", "q")
	await shot("5_quests")
	await press("Accept")
	check(game.player().quests.size() == 1, "A quest can be accepted")
	await tap(KEY_L)
	await wait(0.2)
	await press("Track")
	check(game.player().tracked == game.player().quests.keys()[0], "Track in the quest log picks what the arrow follows")
	await shot("5_quest_log")
	await press("Recommended order")
	await wait(0.2)
	await shot("5_quest_order")
	await press("My quests")
	await press("Tracking")
	check(game.player().tracked == "", "and once more lets the arrow pick")
	await tap(KEY_L)
	await wait(0.3)
	var todo: TodoPanel = game.hud.todo
	var lines := todo._rows.filter(func(r: TodoPanel.Row) -> bool: return r.visible and str(r.entry.key).begins_with("quest "))
	check(lines.size() == 1, "The quest is in the To do window")
	await click(lines[0].get_global_rect().position + Vector2(60, 8))
	check(game.player().tracked == lines[0].entry.quest, "A click there follows it with the arrow")
	todo._asked = lines[0].entry.quest
	todo._picked(TodoPanel.Do.HIDE)
	await wait(0.2)
	check(game.player().tracked == "" and game.player().quests.size() == 1 and not todo._rows.any(func(r: TodoPanel.Row) -> bool: return r.visible and str(r.entry.key).begins_with("quest ")), "Hiding it only takes it off the list")
	todo._picked(TodoPanel.Do.SHOW_ALL)
	await tap(KEY_H)
	for page in GameData.guide.topics.size():
		game.hud.guide_window.topic = page
		await wait(0.2)
		if page in [2, 6, 7]:
			await shot("5_guide_%d" % page)
	check(game.hud.guide_window.visible and not game.hud.quest_log.visible, "H opens the field guide, in place of the quest log")
	await tap(KEY_H)
	await talk("smith")
	game.player().pack.append(Item.make_chip("mastery", 2))
	game.player().pack.append(Item.make_chip("barrier", 2))
	var glass := Item.make("ghostglass", 0)
	glass.count = 20
	game.player().pack.append(glass)
	game.player().credits += 300
	await wait(0.3)
	var had_implant := game.player().rank() >= int(Implant.steps()[0].rank)
	check((game.hud.service as SmithWindow)._build.disabled != had_implant, "The Tinker offers to build an implant from Sergeant on")
	if had_implant:
		await click(middle((game.hud.service as SmithWindow)._build))
		check(Implant.of(game.player()) != null, "and builds it")
	check(not (game.hud.service as SmithWindow)._chips[0].is_visible_in_tree(), "Chips have a tab of their own")
	await press("Echo chips")
	(game.hud.service as SmithWindow).chosen = game.player().main_item()
	await wait(0.2)
	await click(middle((game.hud.service as SmithWindow)._chips[0]))
	check(game.player().main_item().mods.has("chip"), "A chip goes into the weapon")
	await shot("5_smith")
	for way in game.sim.arena.exits:
		if way.to in ["foundry", "dimblocks"]:
			var from := game.player().pos
			game.player().pos = way.pos + Vector2(0.5, 0)
			await wait(0.6)
			await shot("5_way_" + str(way.to))
			game.player().pos = from
			await wait(0.3)
	await talk("transit")
	await shot("5_transit")
	var offered := game.hud.service.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text != "Close").map(func(b: Button) -> String: return b.text)
	check(offered.size() == 1 and offered[0].begins_with("Dead Exchange"), "The transit board only goes to the Dead Exchange: %s" % [offered])
	game.hud.close_popup()
	game.sim.travel("drains")
	await wait(0.5)
	check(game.sim.arena.map_id == "drains" and game.sim.living_enemies() > 10, "The Drains are full of trouble")
	await shot("6_drains")
	game.sim.apply_buff(game.player(), game.player(), "lamp", 50)
	for s in game.sim.arena.spawns:
		if s.tier == "boss":
			game.player().pos = s.pos + Vector2(5, 0)
	await wait(0.6)
	await tap(KEY_TAB)
	var trick: String = {"bruiser": "warcry", "operator": "flash", "breaker": "slow"}[origin]
	game.player().skills[trick] = 30
	game.player().touch()
	# It can resist, so there is more than one try.
	for go in 6:
		if game.target() != null:  # Flash reaches 4.5 m, and the boss may not have seen you
			game.player().pos = game.target().pos + (game.player().pos - game.target().pos).limit_length(3.0)
		game.player().cooldowns.erase(trick)
		game.player().endurance = game.player().endurance_max
		game.player().charge = game.player().charge_max
		game.cast(trick, false)
		await wait(1.1)  # Slow takes 0.8 s to aim
		if game.target() != null and game.target().find_buff(trick) != null:
			break
	check(game.target() != null and game.target().find_buff(trick) != null, "The boss is hit by %s (%s)" % [trick, "no target" if game.target() == null else "%s, %.1f m, buffs %s, stunned %s" % [game.target().display_name, game.target().pos.distance_to(game.player().pos), game.target().buffs, game.player().stun_ticks]])
	await wait(1.1)
	await shot("6_boss")
	game.sim.power_until["drains"] = game.sim.tick + 1000
	for i in 40:  # any key only skips the card of a boss
		if get_tree().root.find_children("*", "BossIntro", true, false).is_empty():
			break
		await wait(0.25)
	await tap(KEY_M)
	await wait(0.3)
	check(game.hud.zone_map.visible, "M opens the map")
	await shot("7_map")
	await tap(KEY_M)
	check(not game.hud.zone_map.visible, "M closes the map")
	game.player().pos = game.sim.arena.relays[0].pos + Vector2(1.5, 0)
	await wait(0.4)
	await shot("7_power")
	game.sim.power_until.clear()
	await tap(KEY_F)
	await wait(0.2)
	check(Explore.states(game.sim).size() == 1, "F switches a relay on")


## Opens a real door with the Use key.
func _check_gate() -> void:
	game.sim.travel({"bruiser": "foundry", "operator": "archive", "breaker": "undercity"}[origin])
	var p := game.player()
	p.hp = p.health_max
	var g: Dictionary = game.sim.arena.gates[0]
	p.pos = g.pos - g.inward * 2.2
	await wait(0.5)
	check(str(game.nearby().get("text", "")).begins_with("Locked"), "A locked door says who has its key")
	await shot("10_door")
	p.keys[Gates.key_name(game.sim.arena, g.key)] = true
	await tap(KEY_F)
	await wait(0.5)
	check(g.open, "The Use key opens it")
	await shot("10_door_open")


## Through a door in the ward, past what makes that place different, and back out.
func _check_ward() -> void:
	var map: String = {"bruiser": "crypt", "operator": "baths", "breaker": "theatre"}[origin]
	var who: String = {"bruiser": "maren", "operator": "dov", "breaker": "vesper"}[origin]
	game.sim.travel("station")
	var p := game.player()
	p.hp = p.health_max
	await wait(0.4)
	check(p.pos.distance_to(game.sim.arena.spawn) < 2.0 or p.pos != Vector2.ZERO, "Back in the ward")
	await talk("quests", who)
	await shot("11_giver")
	await press("Accept")
	await press("Close")
	await wait(0.2)
	check(Quests.lead(game.sim, p).get("text", "") == GameData.maps[map].name, "The arrow points at the door")
	await tap(KEY_M)
	await wait(0.3)
	await shot("11_ward_map")
	await tap(KEY_M)
	for e in game.sim.arena.exits:
		if e.to == map:
			p.pos = e.pos + Vector2(1.0 if e.pos.x < 60 else -1.0, 0)
	await wait(0.9)
	await shot("11_door")
	await tap(KEY_F)
	await wait(0.6)
	check(game.sim.arena.map_id == map, "The Use key goes through the door")
	await shot("11_inside")
	game.sim.apply_buff(p, p, "lamp", 50)
	p.base_health = 9999
	p.touch()
	p.hp = p.health_max
	if origin == "operator":
		p.pos = game.sim.arena.gates[0].pos + Vector2(10, 0)
		await wait(0.8)
		await shot("11_pool")
		p.pos = game.sim.arena.switches[0].pos + Vector2(0, 1.2)
		await wait(0.3)
		check(game.nearby().get("kind", "") == "switch", "The valve can be turned")
		await shot("11_valve")
		await tap(KEY_F)
		p.pos = game.sim.arena.gates[0].pos + Vector2(10, 0)
		await wait(2.0)
		check(game.sim.arena.gates[0].open, "The pool drains")
		await shot("11_drained")
	else:
		var boss := Gates.guard(game.sim)
		p.pos = boss.pos + Vector2(4, 0)
		game.sim._notice(boss, p)
		await wait(0.6)
		if not Entrances.of(boss).is_empty():
			check(is_instance_valid(game._intro) and Entrances.on(game.sim), "The boss introduces itself")
			await wait(0.8)  # keys count only after half a second, or you would skip it by accident in a fight
			await shot("11_intro")
			await tap(KEY_SPACE)
			await wait(0.6)
			check(not Entrances.on(game.sim), "A key skips that")
		boss.hp = boss.health_max * 0.6
		await wait(0.6)
		await shot("11_boss")
		check(origin == "bruiser" or boss.act >= 1, "The boss changes its act")
	p.pos = game.sim.arena.spawn
	await wait(0.4)
	await tap(KEY_F)
	await wait(0.5)
	check(game.sim.arena.map_id == "station" and p.pos != game.sim.arena.spawn, "And out again by the same door")


func _check_promotion() -> void:
	game.sim.travel("station")
	var p := game.player()
	p.xp_total = GameData.rank_xp[14] * 10
	p.wings["wing_review"] = true
	p.touch()
	game.sim.travel("wing_minute")
	await wait(0.6)
	p = game.player()
	p.pos = game.sim.arena.marks[{"bruiser": "headliner", "operator": "blademaster", "breaker": "dronemaster"}[origin]][0].pos
	await wait(0.4)
	await shot("9_promotion")
	var path: String = {"bruiser": "headliner", "operator": "blademaster", "breaker": "dronemaster"}[origin]
	check(Paths.lacking(p, path) != "", "Promotion asks for more of its main stats")
	for need: String in GameData.paths[path].needs:
		p.attributes[need] = int(GameData.paths[path].needs[need])
	p.touch()
	await wait(0.3)
	for i in 2:
		game.sim.send(SimCommand.make(SimCommand.Type.ERRAND, p.id))
		await wait(0.4)
	check(p.arch != "", "Promotion works")
	game.sim.travel("undercity")
	p.skills["drone"] = 40
	if origin == "operator":
		p.worn.off = Item.make("blade", 3)
	p.touch()
	p.charge = p.charge_max
	await wait(0.3)
	if origin == "breaker":
		game.cast("drone", true)
		await wait(1.0)
		var mate := Drone.of(game.sim, p)
		for i in 5:
			if mate == null:  # the cast can fail
				p.cooldowns.clear()
				p.charge = p.charge_max
				game.cast("drone", true)
				await wait(1.0)
				mate = Drone.of(game.sim, p)
		p.pos = game.sim.arena.center(game.sim.arena.nearest_open(p.pos + Vector2(6, 0)))
		check(not game.sim.arena.is_safe(p.pos), "Out of the safe zone")
		var prey := game.sim.add(ActorFactory.enemy("regular", 8), p.pos + Vector2(3.5, 0))
		game.selected_id = prey.id
		game.cast("drone", false)
		for i in 12:
			if prey.hp >= prey.health_max:
				await wait(0.4)
		check(mate.attacking and prey.hp < prey.health_max, "The Drone key sends it into a fight")
		var pet: HudWindow = game.hud.windows.drone
		check(pet.visible and game.hud.drone_panel._master.visible, "Its window is there, with what only a Dronemaster can ask for")
		await click(middle(game.hud.drone_panel._tiles.passive))
		check(p.drone_stance == "passive" and not mate.attacking, "A click there ends its fight")
		await click(middle(game.hud.drone_panel._tiles.defend))
		check(not game.hud._to_drone.visible, "With its window open there is no button for it")
		pet.close()
		await wait(0.3)
		check(not pet.visible and game.hud._to_drone.visible, "Closed, a Drone button stands by your health")
		await shot("9_drone_button")
		await click(middle(game.hud._to_drone))
		await wait(0.3)
		check(pet.visible and not pet.closed and not game.hud._to_drone.visible, "and brings it back")
		await shot("9_drone")
		prey.alive = false
		game.selected_id = 0
	await wait(0.8)
	check(origin == "breaker" or not game.hud.windows.drone.visible, "Without a drone there is no drone window")
	check(origin != "breaker" or game.sim.actors.any(func(a: SimActor) -> bool: return a.owner_id == p.id), "The drone is out")
	await shot("9_promoted")


func _check_loom() -> void:
	game.sim.travel("station")
	await wait(0.4)
	await talk("loom")
	var item: Item = game.player().worn.values()[0]
	(game.hud.service as LoomWindow).chosen = item
	game.player().credits += 5000
	await wait(0.3)
	await shot("9_loom")
	if Loom.is_off():
		check(game.hud.service is LoomWindow and not item.mods.has("imprinted"), "The Loom says it is out of order")
	else:
		await press("Nerve")
		check(item.mods.has("imprinted"), "The Loom imprints an item")
	await press("Close")


func _check_descent() -> void:
	game.sim.travel("station")
	await wait(0.4)
	game.player().wings["wing_1"] = true
	await talk("descent")
	await shot("9_descent")
	await press("Learn Thick Blood")
	check(game.player().perks.get("health", 0) == 1, "A perk can be learned")
	await press("Close")
	game.sim.travel("shaft")
	await wait(0.4)
	game.player().pos = Vector2(4, -4)
	await wait(1.6)
	check(game.sim.living_enemies() == 1, "The Shaft sends a boss")
	await shot("9_shaft")
	game.sim.travel("station")
	await wait(0.3)


func _check_contract() -> void:
	game.sim.travel("station")
	await wait(0.4)
	if game.player().rank() < 8:
		game._accumulator = 0.0
		game.player().xp_total = GameData.rank_xp[10] * 10
		game.player().touch()
	await talk("contracts")
	await shot("8_contracts")
	await press("Take it")
	await wait(0.5)
	check(game.sim.arena.map_id == "contract" and not game.sim.contract.is_empty(), "A contract starts")
	await shot("8_contract")


func _check_menu() -> void:
	SaveGame.folder = "user://test_play_%d" % OS.get_process_id()
	game.queue_free()
	await wait(0.3)
	game = (load("res://game/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await wait(0.4)
	await shot("0_menu")
	await press("New character")
	await press(origin.capitalize())
	await press("Surprise me")
	var face: Dictionary = game._menu._face.duplicate()
	check(game._menu._create.disabled, "A character needs a name")
	await click(middle(game._menu.name_edit))
	for letter in "Wren":
		for down: bool in [true, false]:
			var e := InputEventKey.new()
			e.keycode = OS.find_keycode_from_string(letter.to_upper())
			e.unicode = letter.unicode_at(0)
			e.pressed = down
			Input.parse_input_event(e)
		await wait(0.05)
	await shot("0_create")
	await press("Create")
	await wait(2.0)
	check(game.sim == null and game.get_children().any(func(c: Node) -> bool: return c is Opening), "The opening plays before a new character begins")
	await shot("0_opening")
	await tap(KEY_SPACE)
	await wait(0.4)
	check(game.sim != null and game.sim.arena.map_id == "station" and game.player().origin == origin and game.player().display_name == "Wren", "A new character starts at the station, under its own name")
	check(game.player().face == face, "It has the face that was picked")
	game.player().credits = 77
	check(game.hud.windows.pack.position.distance_to(_left_at) < 2.0, "Windows are where you left them, in the next game too")
	await tap(KEY_ESCAPE)
	check(game.paused, "Esc pauses")
	var remembered := ConfigFile.new()
	check(Sounds.muted(), "The game starts muted when it was left muted")
	if AudioServer.get_driver_name() == "Dummy":  # only ever turned on where nothing can be heard
		await tap(KEY_N)
		remembered.load(Sounds.settings)
		check(not Sounds.muted() and remembered.get_value("sound", "muted") == false, "N turns the sound on and remembers it")
		await click(middle(get_tree().get_nodes_in_group("mute_buttons").back()))  # the one in the pause menu
		remembered.load(Sounds.settings)
		check(Sounds.muted() and remembered.get_value("sound", "muted") == true, "The button turns it off again")
	await press("Put windows back")
	await wait(0.1)
	check(game.hud.windows.pack.position.distance_to(_left_at) > 100.0, "The menu puts windows back")
	await press("Save")
	await shot("0_pause")
	await press("Resume")
	check(not game.paused, "Resume continues")
	game.queue_free()
	await wait(0.3)
	game = (load("res://game/main.tscn") as PackedScene).instantiate()
	add_child(game)
	await wait(0.3)
	await shot("0_title")
	await press("Watch the opening")
	await wait(0.6)
	await tap(KEY_ESCAPE)
	await wait(0.9)
	check(game.sim == null and game._menu != null and not game.get_children().any(func(c: Node) -> bool: return c is Opening), "The title screen shows the opening again, and any key skips it")
	await press("Characters")
	await wait(0.2)
	await shot("0_characters")
	await press("Delete")
	await press("Back")
	check(SaveGame.list().size() == 1, "One click on Delete only asks")
	await press("Continue")
	await wait(0.3)
	check(game.sim != null and game.player().credits == 77 and game.player().display_name == "Wren", "Continue loads the saved character")
	game.save_id = ""
	for file in DirAccess.get_files_at(SaveGame.folder):
		DirAccess.remove_absolute(SaveGame.folder + "/" + file)
	DirAccess.remove_absolute(SaveGame.folder)


func _check_group() -> void:
	await tap(KEY_F1)
	await press("Teach routines")
	await tap(KEY_F1)
	game.player().charge = game.player().charge_max
	var stood := game.player().pos
	game.player().pos = game.sim.arena.safe_zone.get_center()
	await tap(KEY_V)
	await wait(0.2)
	game.player().pos = stood
	await tap(slots[origin][1], true)
	await wait(0.9)
	check(game.player().find_buff("mend") != null, "Mend works as regeneration")
	var build := SimCommand.make(SimCommand.Type.DEBUG_BUILD, game.player_id)
	build.rank = 8
	game.sim.send(build)
	await wait(0.3)
	game.sim.send(SimCommand.make(SimCommand.Type.DEBUG_CLEAR, game.player_id))
	game.sim.apply_buff(game.player(), game.player(), "lamp", 50)
	game.player().pos = Vector2(-9, -4)
	game.player().prev_pos = game.player().pos
	game.sim.send(SimCommand.spawn(game.player_id, "regular", 8, 3, "melee"))
	await wait(0.2)
	var i := 0
	for a in game.sim.actors:
		if a.team == 1:
			_stage(a, Vector2(-5 + i * 2, 2))
			a.facing = (game.player().pos - a.pos).normalized()
			i += 1
	await wait(1.0)
	await tap(KEY_TAB)
	mouse(Vector2(800, 520), true)
	for n in 6:
		await wait(0.17)
		await shot("3_swing_%d" % n)
	if origin == "bruiser":
		await tap(KEY_2)
		await shot("3_sweep")
	mouse(Vector2(800, 520), false)
	await shot("3_group")
	var early := "%d deaths and %.0f health before it was lowered" % [game.player().deaths, game.player().hp]
	if game.player().deaths == 0:  # three at once sometimes manage it without help
		game.player().hp = minf(game.player().hp, 5.0)
	var guard := 0
	while game.player().deaths == 0 and guard < 300:
		await wait(0.1)
		guard += 1
	check(game.player().deaths == 1 and game.sim.arena.is_safe(game.player().pos) and game.player().hp == game.player().health_max, "Death wakes the player in the safe zone at full health (%d deaths, %.1f of %d health, safe %s; %s, after %.1f s)" % [game.player().deaths, game.player().hp, game.player().health_max, game.sim.arena.is_safe(game.player().pos), early, guard * 0.1])
	check(game.player().xp_total >= GameData.rank_xp[8] * 10 and game.player().worn.size() > 5, "Gear is kept, and the rank too")
	await wait(1.2)
	check(not game.engaged and game.sim.arena.is_safe(game.player().pos), "and you stay there until you decide to go back")
	await shot("4_after")
