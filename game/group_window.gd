class_name GroupWindow
extends HudWindow
## Who you play with: open your game, join a friend's, and the group that shares XP and quests.

var main: GameMain
var address: LineEdit
var _body: VBoxContainer
var _key := "-"
var _again := 0.0


func _init() -> void:
	setup_popup("group", Vector2(322, 222))
	custom_minimum_size = Vector2(580, 0)
	visible = false


func _ready() -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	var top := Ui.row(v)
	grab_by(top)
	Ui.label(top, "Play together", 19, Ui.GOLD).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Ui.button(top, "Close", hide)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 6)
	v.add_child(_body)


func refresh() -> void:
	if not visible:
		return
	_again -= 0.1
	var net := main.net
	if _again > 0.0:
		return
	var friends := net.steam.friends()
	_again = 0.5
	# Health changes all the time and has its own bars, so it does not rebuild the buttons under your mouse.
	var people := net.roster.map(func(r: Dictionary) -> Array: return [r.id, r.name, r.rank, r.place, r.group, r.asks])
	var here := main.sim.arena.is_safe(main.player().pos) and main.player().combat_ticks == 0
	var fresh := str([net.mode, net.is_joining(), net.text, people, friends, here])
	if fresh == _key or (address and address.has_focus()):
		return
	_key = fresh
	address = null
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	if net.text:
		Ui.label(_body, net.text, 14, Color("cfe3f2"))
	if net.is_joining():
		Ui.button(_body, "Stop looking", func() -> void: net.close("Stopped"))
	elif net.mode == Net.Mode.ALONE:
		_alone(net, friends)
	else:
		_together(net, friends)


func _alone(net: Net, friends: Array[Dictionary]) -> void:
	_note("Up to %d can play together, each with their own character. Everyone keeps their own XP, gear and quests, saved on their own computer." % World.MOST_PLAYERS)
	if net.steam.online:
		_note("Over Steam, only your Steam friends can join. Steam calls the game Spacewar.")
		_wide("Open my game on Steam", net.steam.host)
		for f in friends:
			if f.lobby:
				var row := Ui.row(_body)
				Ui.label(row, "%s has a game open" % f.name, 15, Ui.GOOD).size_flags_horizontal = Control.SIZE_EXPAND_FILL
				Ui.button(row, "Join", func() -> void: net.steam.join(f.lobby))
	else:
		_note("Steam: %s." % net.steam.problem)
	Ui.label(_body, "By address, for the same home network", 14, Color("ffd27a"))
	_wide("Open my game by address", func() -> void: net.host())
	var line := Ui.row(_body)
	address = LineEdit.new()
	address.placeholder_text = "Your friend's address, like 192.168.1.20"
	address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(address)
	var go := func() -> void:
		var to := address.text
		address.release_focus()
		net.join(to if to.strip_edges() else "127.0.0.1")
	address.text_submitted.connect(func(_t: String) -> void: go.call())
	Ui.button(line, "Join", go)


func _together(net: Net, friends: Array[Dictionary]) -> void:
	var me := main.player()
	var mine := net.roster.filter(func(r: Dictionary) -> bool: return r.id == me.id)
	for r: Dictionary in net.roster:
		var row := Ui.row(Ui.panel(_body), 8)
		var together: bool = me.group != 0 and r.group == me.group
		Ui.rank(row, r.rank).custom_minimum_size.x = 72
		var who := Ui.label(row, "%s, %s, %s\n%s%s" % [r.name, r.title, GameData.rank_names[r.rank], r.place, ", in your group" if together and r.id != me.id else ", you" if r.id == me.id else ""], 14, Color("8dffb0") if together else Color.WHITE)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if r.id == me.id:
			continue
		if net.mode == Net.Mode.HOST:
			var out := Ui.button(row, "Remove", func() -> void: pass)
			out.tooltip_text = "Takes them out of your game. They can't come back until you open it again."
			out.pressed.connect(func() -> void:
				if out.text == "Remove":
					out.text = "Sure?"
					out.add_theme_color_override("font_color", Ui.BAD)
				else:
					net.remove(r.id))
		if not together:
			Ui.button(row, "Invite to group", func() -> void: net.group("invite", r.id))
		else:
			var why := World.visit_blocked(main.sim, me, r.map)
			var b := Ui.button(row, "Go to them", func() -> void: net.group("visit", r.id))
			b.disabled = why != ""
			b.tooltip_text = why
	if mine and mine[0].asks:
		var by := net.roster.filter(func(r: Dictionary) -> bool: return r.id == mine[0].asks)
		if by:
			var row := Ui.row(_body)
			Ui.label(row, "%s asks you to join their group" % by[0].name, 15, Color("ffd27a")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			Ui.button(row, "Join", func() -> void: net.group("accept"))
			Ui.button(row, "No thanks", func() -> void: net.group("refuse"))
	_note("A group shares kills within %d m: ordinary XP and credits are split, and anyone new to an enemy gets the whole first kill bonus. One of you takes a quest or hands it in, and it counts for all of you." % int(GameData.num("group_reach")))
	if me.group:
		_wide("Leave the group", func() -> void: net.group("leave"))
	if net.mode == Net.Mode.HOST and net.steam.lobby:
		Ui.label(_body, "Invite friends", 14, Color("ffd27a"))
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size.y = minf(160.0, friends.size() * 30.0)
		_body.add_child(scroll)
		var list := VBoxContainer.new()
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(list)
		for f in friends:
			var row := Ui.row(list)
			Ui.label(row, f.name, 14).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			Ui.button(row, "Invite", func() -> void: net.steam.invite(f.id))
	elif net.mode == Net.Mode.HOST:
		var own := Array(IP.get_local_addresses()).filter(func(a: String) -> bool: return a.begins_with("192.168.") or a.begins_with("10."))
		_note("Friends on your network can join at %s" % (" or ".join(own.slice(0, 2)) if own else "your computer's address"))
	_wide("Close my game" if net.mode == Net.Mode.HOST else "Leave and play alone", func() -> void: net.close("You play alone again"))


func _wide(words: String, act: Callable) -> void:
	Ui.button(_body, words, act).custom_minimum_size.y = 34


func _note(words: String) -> void:
	var l := Ui.label(_body, words, 13, Ui.DIM)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 560
