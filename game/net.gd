class_name Net
extends Node
## Playing with others. One of you hosts: their computer runs the world. Friends send orders and get everyone's orders back.
## It works the same over Steam and over a plain address.

enum Mode { ALONE, HOST, GUEST }

const PORT := 24680
const LONGEST_LINE := 200
const PATIENCE := 12.0  # seconds to wait for a host

signal changed

var main: GameMain
var mode := Mode.ALONE
var world: World
var mirror: Mirror
var peer: MultiplayerPeer
var steam := SteamLink.new()
var feedback := Feedback.new()
var _open: Array[int] = []  # connections, also of those who are not in the game
var _barred: Array[String] = []  # who was removed since the game was opened
var roster: Array = []
var text := ""  # what is going on, for the group window
var lag := 0.0  # seconds from an order to seeing it
var _players: Dictionary = {}  # connection to player
var _joining := 0.0  # seconds left to get in
var _greeted := false
var _next_roster := 0.0
var _next_ping := 0.0
static var _version := ""


func _ready() -> void:
	steam.net = self
	feedback.net = self
	add_child(steam)


## Everyone needs the same rules and numbers, or the worlds would drift apart.
static func version() -> String:
	if _version == "":
		var all := str(Engine.get_version_info().string) + str(Snap.fields(SimActor)) + str(Snap.fields(Simulation)) + str(SimCommand.Type.keys())
		for folder: String in ["res://data", "res://data/plans"]:
			var files := Array(DirAccess.get_files_at(folder))
			files.sort()
			for file: String in files:
				if file.get_extension() == "json" and not file in ["controls.json", "seal.json"]:
					all += FileAccess.get_file_as_string(folder.path_join(file)).replace("\r", "").md5_text()
		_version = all.md5_text()
	return _version


## The number of this release, as in updates.json.
static func number() -> String:
	return str(Updater.read(FileAccess.get_file_as_string("res://updates.json")).get("version", ""))


## The few letters friends can compare to see whether they have the same game.
static func version_name() -> String:
	var day := ""
	if FileAccess.file_exists("res://data/build.json"):
		day = str(GameData.read("build").day) + ", "
	return "Version %s (%s%s)" % [number(), day, version().left(6)]


func is_joining() -> bool:
	return _joining > 0.0


func say(what: String) -> void:
	text = what
	if main.hud:
		main.hud.add_event({"type": "info", "text": what})
	changed.emit()


## Something you say. Everyone in the game reads it.
func chat(words: String) -> void:
	words = tidy(words)
	if words == "":
		return
	main.hud.messages.to_end()  # you want to see what you said
	main.hear_say(main.player_id, main.player().display_name, words)
	if mode == Mode.HOST:
		_spread(main.player_id, main.player().display_name, words)
	elif mode == Mode.GUEST:
		_send(1, ["say", words])


## One plain line of a sensible length, whatever came in.
static func tidy(words: String) -> String:
	return words.strip_escapes().strip_edges().left(LONGEST_LINE)


## The host passes it on to everyone but the one who said it.
func _spread(who: int, called: String, words: String) -> void:
	for id: int in _players:
		if _players[id] != who:
			_send(id, ["say", who, called, words])


# --- Opening and joining --------------------------------------------------------

## Opens your game to friends by address. Steam hands over a connection of its own.
func host(made: MultiplayerPeer = null) -> bool:
	if mode != Mode.ALONE or is_joining():
		return false
	if alone_only(main.player()):
		say(alone_only(main.player()))
		return false
	if made == null:
		var plain := ENetMultiplayerPeer.new()
		if plain.create_server(PORT, World.MOST_PLAYERS - 1) != OK:
			say("Port %d is in use, so the game can't be opened" % PORT)
			return false
		made = plain
	_use(made)
	world = World.new(main.sim, main.player_id)
	mode = Mode.HOST
	main.sim.route = world.order
	say("Your game is open. Friends can join at any time")
	return true


func join(address: String) -> void:
	var plain := ENetMultiplayerPeer.new()
	var parts := address.strip_edges().split(":")
	if plain.create_client(parts[0], int(parts[1]) if parts.size() > 1 else PORT) != OK:
		say("That address doesn't work")
		return
	join_with(plain)


func join_with(made: MultiplayerPeer) -> void:
	if mode != Mode.ALONE or is_joining():
		return
	if alone_only(main.player()):
		say(alone_only(main.player()))
		return
	_use(made)
	_joining = PATIENCE
	_greeted = false
	say("Looking for your friend's game...")


func _use(made: MultiplayerPeer) -> void:
	peer = made
	peer.peer_disconnected.connect(_on_left)
	peer.peer_connected.connect(_on_came)
	_open.clear()
	_barred.clear()


## Closes the connection. A guest carries on alone from where they are.
func close(why := "") -> void:
	if peer:
		peer.peer_disconnected.disconnect(_on_left)
		peer.peer_connected.disconnect(_on_came)
		peer.close()
		peer = null
	steam.leave_lobby()
	_joining = 0.0
	feedback.forget_all()
	_players.clear()
	roster.clear()
	if mode == Mode.GUEST:
		main.sim = mirror.carry_on()
		main.sim.route = Callable()  # your orders are your own again
		mirror = null
	elif mode == Mode.HOST:
		for id: int in world.remote.keys():
			world.quit(id)
		main.sim = world.sim_of(main.player_id)
		main.sim.shared = false
		main.sim.route = Callable()
		main.player().group = 0
		world = null
	mode = Mode.ALONE
	if why:
		say(why)
	changed.emit()


## Before your game closes: everyone in it hears so, saves on their own computer and carries on alone.
func goodbye() -> void:
	if peer and mode == Mode.HOST:
		for id: int in _players:
			_send(id, ["bye"])
		# They hang up themselves once they have saved. Nobody waits long for someone who does not answer.
		var end := Time.get_ticks_msec() + 1500
		while peer and not _players.is_empty() and Time.get_ticks_msec() < end:
			await get_tree().process_frame
	elif peer:
		_send(1, ["bye"])
		peer.poll()
		await get_tree().create_timer(0.1).timeout
	close()
	# Steam finishes hanging up before the game goes away.
	for i in 3:
		await get_tree().process_frame


func _on_came(id: int) -> void:
	_open.append(id)


func _on_left(id: int) -> void:
	_open.erase(id)
	if mode == Mode.HOST:
		if _players.has(id):
			var who := world.actor(_players[id])
			_gone(id, who)
	elif id == 1:
		_lost.call_deferred()


func _gone(id: int, who: SimActor, why := "%s left the game") -> void:
	say(why % who.display_name)
	world.quit(_players[id])
	feedback.forget(id)
	_players.erase(id)


## Takes someone out of your game, and they don't get back in until you open it anew. Their character is theirs and stays as it is.
func remove(who: int) -> void:
	var id: Variant = _players.find_key(who)
	if mode != Mode.HOST or id == null:
		return
	if _whence(id):
		_barred.append(_whence(id))
	_send(id, ["out"])
	_gone(id, world.actor(who), "%s was removed from the game")
	# They hang up themselves once they have saved. Whoever does not is cut off.
	var line := peer
	await get_tree().create_timer(1.5).timeout
	if peer == line and peer != null and id in _open:
		peer.disconnect_peer(id)


## The same person again, whatever number their new connection has.
func _whence(id: int) -> String:
	if peer is ENetMultiplayerPeer:
		var line := (peer as ENetMultiplayerPeer).get_peer(id)
		return line.get_remote_address() if line else ""
	return str(peer.call("get_steam_id_for_peer_id", id)) if peer.has_method("get_steam_id_for_peer_id") else ""


func _lost(why := "The host is gone. You carry on by yourself, with everything you have") -> void:
	if mode == Mode.GUEST:
		close(why)
		main.save()
	elif is_joining():
		close("Couldn't get in")


# --- Every frame ------------------------------------------------------------------

func poll(delta: float) -> void:
	if peer == null:
		return
	peer.poll()
	while peer and peer.get_available_packet_count() > 0:
		var from := peer.get_packet_peer()
		var m: Variant = bytes_to_var(peer.get_packet())
		if m is Array and m.size() > 0 and m[0] is String:
			_hear(from, m)
	if peer == null:
		return
	if is_joining():
		_joining -= delta
		var state := peer.get_connection_status()
		if state == MultiplayerPeer.CONNECTION_CONNECTED and not _greeted:
			_greeted = true
			main.save()
			_send(1, ["hello", version(), SaveGame.pack_actor(main.player())])
		elif _joining <= 0.0 or state == MultiplayerPeer.CONNECTION_DISCONNECTED:
			close("Couldn't reach your friend's game")
			return
	if mode != Mode.ALONE:
		feedback.poll(delta, _players.keys() if mode == Mode.HOST else [1])
	_next_ping -= delta
	if mode == Mode.GUEST and _next_ping <= 0.0:
		_next_ping = 1.0
		_send(1, ["ping", Time.get_ticks_msec()])
	_next_roster -= delta
	if mode == Mode.HOST and _next_roster <= 0.0:
		_next_roster = 0.5
		roster = world.roster()
		for id: int in _players:
			_send(id, ["roster", roster])
		changed.emit()


func _send(to: int, m: Array) -> void:
	if peer == null or peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	peer.set_target_peer(to)
	peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE
	peer.put_packet(var_to_bytes(m))


func _hear(from: int, m: Array) -> void:
	if str(m[0]).begins_with("fb_"):
		if _players.has(from) or (mode == Mode.GUEST and from == 1):
			feedback.hear(from, m)
	elif mode == Mode.HOST:
		_hear_guest(from, m)
	elif from == 1:
		_hear_host(m)


func _hear_guest(from: int, m: Array) -> void:
	if m[0] == "hello" and not _players.has(from) and m.size() == 3:
		var why := ""
		if not m[1] is String or m[1] != version():
			why = "Your friend has a different version of the game. You both need the same one"
		elif _whence(from) in _barred:
			why = "The host has removed you from that game"
		elif world.at.size() >= World.MOST_PLAYERS:
			why = "That game is full"
		elif not _fits(m[2]):
			why = "Your character couldn't be read"
		var hero: SimActor = SaveGame.unpack_actor(m[2]) if why == "" else null
		if hero:
			why = alone_only(hero)
		if why:
			_send(from, ["no", why])
			return
		_players[from] = world.join(hero)
		_send(from, ["welcome", hero.id])
		say("%s joins you" % hero.display_name)
		world.send_states()
		_flush()
		return
	if not _players.has(from):
		return
	var who: int = _players[from]
	match m[0]:
		"do":
			if m.size() == 2 and m[1] is Array:
				world.receive(who, SimCommand.unpack(m[1]))
		"say":
			if m.size() == 2 and m[1] is String and tidy(m[1]) and world.actor(who):
				main.hear_say(who, world.actor(who).display_name, tidy(m[1]))
				_spread(who, world.actor(who).display_name, tidy(m[1]))
		"again":
			world.stale[who] = true
		"group":
			if m.size() == 3 and m[1] is String and m[2] is int:
				world.group_order(who, m[1], m[2])
				world.send_states()
		"bye":
			_gone(from, world.actor(who))
		"ping":
			_send(from, ["pong", m[1]])


## Why this character may not play with others, or "".
static func alone_only(a: SimActor) -> String:
	if a.tested:
		return "This character used the test console, so they only play alone"
	var odd := Legit.odd(a)
	return "This character doesn't add up (%s), so they only play alone. If that is wrong, tell us with F2" % odd if odd else ""


## Enough of a character to be read.
static func _fits(d: Variant) -> bool:
	return d is Dictionary and d.get("origin") is String and GameData.origins.has(d.origin) and d.get("name") is String and d.name.length() <= 24 \
		and ["skills", "attributes", "worn", "spare"].all(func(key: String) -> bool: return d.get(key) is Dictionary) and d.get("pack") is Array \
		and ["version", "hp", "charge", "endurance"].all(func(key: String) -> bool: return d.get(key) is int or d.get(key) is float)


func _hear_host(m: Array) -> void:
	match m[0]:
		"no":
			close.call_deferred(m[1])
		"bye":
			_lost.call_deferred("Your friend closed their game. Your character is saved, and you carry on by yourself")
		"out":
			_lost.call_deferred("The host has removed you from their game. Your character is saved, and you carry on by yourself")
		"welcome":
			mirror = Mirror.new()
			mirror.player_id = m[1]
		"roster":
			roster = m[1]
			changed.emit()
		"pong":
			var took := (Time.get_ticks_msec() - int(m[1])) / 1000.0
			lag = took if lag == 0.0 else lerpf(lag, took, 0.6 if took < lag else 0.2)  # one slow answer is soon forgotten
		"say":
			if m.size() == 4 and m[1] is int and m[2] is String and m[3] is String:
				main.hear_say(m[1], m[2].left(24), tidy(m[3]))
		"note":
			say(m[1])
		_:
			if mirror:
				mirror.receive(m)
				if mode == Mode.ALONE and m[0] == "state":
					_enter()


## The host's world is here: leave your own behind.
func _enter() -> void:
	mirror.advance()
	mode = Mode.GUEST
	_joining = 0.0
	main.player_id = mirror.player_id
	main.paused = false
	main.sim = mirror.sim
	main.sim.route = give
	say("You are in")


## A guest's order goes to the host. It happens here when it comes back.
func give(c: SimCommand) -> void:
	_send(1, ["do", c.pack()])


func group(what: String, to := 0) -> void:
	if mode == Mode.HOST:
		world.group_order(main.player_id, what, to)
		_settle()
	elif mode == Mode.GUEST:
		_send(1, ["group", what, to])


func _flush() -> void:
	for m in world.outbox:
		var to: Variant = _players.find_key(m[0])
		if to != null:
			_send(to, m[1])
	world.outbox.clear()


## The host may just have walked into another area.
func _settle() -> void:
	world.send_states()
	_flush()
	main.sim = world.sim_of(main.player_id)
	main.sim.route = world.order


## Runs the world for the time that has passed and returns what happened. Gives back the time left over.
func play(time: float) -> Array:
	var events: Array[Dictionary] = []
	match mode:
		Mode.ALONE:
			while time >= Simulation.DT:
				time -= Simulation.DT
				main.sim.step()
				events.append_array(main.sim.events)
				main.sim.events.clear()
		Mode.HOST:
			while time >= Simulation.DT:
				time -= Simulation.DT
				world.step()
				_flush()
			_settle()
			events.append_array(world.events)
			world.events.clear()
		Mode.GUEST:
			# A few late ticks are made up for by going a little faster.
			var behind := mirror.waiting_ticks() - 1
			if behind > 1:
				time += Simulation.DT * (behind - 1 if behind > 12 else 0.05 * behind)
			while time >= Simulation.DT:
				if not mirror.advance():
					time = Simulation.DT * 0.999
					break
				time -= Simulation.DT
				events.append_array(mirror.sim.events)
				mirror.sim.events.clear()
			main.sim = mirror.sim
			main.sim.route = give
			if mirror.ask:
				mirror.ask = false
				_send(1, ["again"])
	return [events, time]
