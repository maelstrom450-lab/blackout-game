extends Node
## Saves one wide picture of each hand-made place, brightened and labeled. Pass "-- --maps=crypt,baths" for only some.


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://screenshots")
	var ids: Array = ["foundry", "archive", "undercity", "station", "maildepot", "scrapyard", "glasshouse", "tickethall", "oldgym", "butchershall", "crypt", "baths", "theatre", "substation"]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--maps="):
			ids = arg.trim_prefix("--maps=").split(",")
	for id: String in ids:
		await _picture(id)
	get_tree().quit()


func _picture(id: String) -> void:
	var game: GameMain = (load("res://game/main.tscn") as PackedScene).instantiate()
	game.auto_origin = "bruiser"
	game.auto_map = id
	add_child(game)
	await get_tree().create_timer(0.6).timeout
	# With every quest here taken, so whoever belongs to it shows up.
	for q: String in GameData.quests:
		if GameData.quests[q].goal.map == id:
			game.player().quests[q] = 0
	game.sim.travel(id)
	await get_tree().create_timer(0.4).timeout
	game.set_process(false)
	game.hud.visible = false
	var arena := game.sim.arena
	var diagonal := arena.half * 2.0 * sqrt(2.0)
	var back := Vector3(1, sqrt(2.0) * tan(deg_to_rad(35.264)), 1) * diagonal
	game.camera.far = diagonal * 5.0
	# Centered on the part of the map that is really there.
	var used := Rect2()
	var least := Vector2(INF, INF)  # the same on the screen: to the right, and down
	var most := -least
	var rows: Array = GameData.plans[id].rows
	for y in rows.size():
		for x in str(rows[y]).length():
			if rows[y][x] != " ":
				var tile := Rect2(Vector2(x, y) * Arena.CELL - Vector2(arena.half, arena.half), Vector2(Arena.CELL, Arena.CELL))
				used = used.merge(tile) if used.has_area() else tile
				var c := tile.get_center()
				var on := Vector2(c.x - c.y, (c.x + c.y) * 0.57735) * sqrt(0.5)
				least = least.min(on)
				most = most.max(on)
	var across := (used.size.x + used.size.y) * sqrt(0.5)
	game.camera.position = back + GameMain.to_world(used.get_center())
	game.camera.size = maxf(across / 1.6, across * 0.62) * 1.06
	diagonal = across * 1.05
	if GameData.maps[id].get("errand", "") == "coldsite":
		var mid := (least + most) / 2.0 / sqrt(0.5)
		var sum := mid.y / 0.57735
		game.camera.position = back + Vector3((sum + mid.x) / 2.0, 0, (sum - mid.x) / 2.0)
		game.camera.size = maxf((most.x - least.x) / 1.7778, most.y - least.y) + 9.0
		diagonal = game.camera.size * 1.7
	print("%s half=%.0f cell=%.1f enemies=%d relays=%d caches=%d" % [id, arena.half, Arena.CELL, game.sim.actors.filter(func(a: SimActor) -> bool: return a.team == 1).size(), arena.relays.size(), arena.caches.size()])
	for child in game._world.get_children():
		if child is Atmosphere:
			child.visible = false  # clouds would lie over everything
		if child is WorldEnvironment and arena.data.has("inside"):
			child.environment.ambient_light_energy = 2.2
		elif child is WorldEnvironment and not arena.lit:
			child.environment.ambient_light_energy = 0.9
		if child is Label3D:
			child.pixel_size = diagonal * 0.00022
	_label(game, game.player().pos, "Start", Color.WHITE, diagonal)
	for a in game.sim.actors:
		var view: ActorView = game.views.get(a.id)
		if view:
			view.sync(a, 1.0, true, false, 0.5)
		if a.team == 1:
			print("  enemy ", a.display_name, " rank ", a.rank(), " at ", a.pos)
			if a.look in ["thief", "gardener", "inspector", "dunn", "nell", "marrow", "butcher"] or a.display_name == "Old Rust" or a.tier == "boss" or a.holds_key or a.gate_key != "":
				_label(game, a.pos, a.display_name + (" (boss)" if a.tier == "boss" else " (key)" if a.look == "" else ""), Color("ff8a70"), diagonal)
	for l in ([] as Array[Dictionary] if Errands.kind(game.sim) == "coldsite" else arena.landmarks):
		print("  landmark ", l)
		_label(game, l.pos, str(l.get("name", "Landmark")), Color("8fe8ff"), diagonal)
	for s in arena.switches:
		_label(game, s.pos, s.name, Color("ffb13c"), diagonal)
	for l: Dictionary in arena.marks.get("lever", []):
		_label(game, l.pos, "Shutter lever", Color("ffb13c"), diagonal)
	for l: Dictionary in ([] if Errands.kind(game.sim) == "coldsite" else arena.marks.get("lamp", [])):
		_label(game, l.pos, "Hob's lamp", Color("ffd23f"), diagonal)
	for kind: Array in [["bell", "Counter bell"], ["window", "Ticket window"], ["bag", "Lost property: helmet"], ["bench", "Bench"], ["light", "Light switch"], ["butcher", "Knife block"], ["radio", "Transmitter"], ["cell", "Power cell"], ["shutter", "Shutter crank"], ["wheel", "Water wheel"], ["switch", "Light switch"], ["clock", "Clock"],
			["valve1", "Valve 1"], ["valve2", "Valve 2"], ["valve3", "Valve 3"], ["box", "Black box"], ["shelf", "Shelf"], ["override", "Boss door"]]:
		for l: Dictionary in arena.marks.get(kind[0], []):
			_label(game, l.pos, kind[1], Color("ffe3a0"), diagonal)
	if Errands.kind(game.sim) == "coldsite":
		for n in 3:
			for id_of: int in game.sim.place.who[n]:
				var e := game.sim.find(id_of)
				if e:
					_label(game, e.pos, e.display_name, Color(str(ColdSite.tasks(game.sim)[n].color)), diagonal)
	for pile: Dictionary in game.sim.place.get("piles", []):
		_label(game, pile.pos, {"good": "Bearing", "hound": "Hound!", "junk": "Parts"}[pile.kind], {"good": Color("9fe8ff"), "hound": Color("ff7a90"), "junk": Color("d8b070")}[pile.kind], diagonal)
	for r in ([] as Array[Dictionary] if Errands.kind(game.sim) == "coldsite" else arena.relays):
		_label(game, r.pos, "Relay", Color("ffb070"), diagonal)
	for c in ([] as Array[Dictionary] if Errands.kind(game.sim) == "coldsite" else arena.caches):
		_label(game, c.pos, "Cache", Color("ffe080"), diagonal)
	await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://screenshots/overview_%s.png" % id)
	game.queue_free()
	await get_tree().process_frame


func _label(game: GameMain, at: Vector2, text: String, color: Color, diagonal: float) -> void:
	var l := RoomBuilder._sign(game._world, at, text, color, 3.0)
	l.remove_from_group(Nameplates.GROUP)  # drawn in the picture itself, not on the screen
	l.layers = 1
	l.render_priority = 60  # over the water
	l.outline_render_priority = 59
	l.pixel_size = diagonal * (0.00034 if GameData.maps[game.sim.arena.map_id].get("errand", "") == "coldsite" else 0.00022)
