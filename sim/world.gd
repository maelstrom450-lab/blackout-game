class_name World
extends RefCounted
## Several players in one game. Each area with someone in it runs a simulation of its own, on the host.
## Everyone else runs a copy of the area they are in (see Mirror): the host only sends what players ordered, never where things are.

const MOST_PLAYERS := 4
const ORDERS_PER_TICK := 24

var tick := 0
var sims: Dictionary = {}  # map to Simulation
var at: Dictionary = {}  # player to map
var remote: Dictionary = {}  # players on other computers
var stale: Dictionary = {}  # of those, who needs the whole state
var invites: Dictionary = {}  # player to who asked them into a group
var outbox: Array[Array] = []  # [player, message]
var events: Array[Dictionary] = []  # what the player on this computer sees
var host_id := 0
var entrances := false
var rng := RandomNumberGenerator.new()
var _crowd := 0  # how many of you the surge counts on
var _orders: Dictionary = {}  # player to how many this tick
var _opened := 1  # areas so far, so ids never meet
var _next_player := 900_000_001
var _next_group := 1
var _keep: Dictionary = {}  # what outlives an empty area: {cleared, relays, unlocked, caches, power_until}
var _resale: Array[Dictionary] = []


## Opens a game that is already being played.
func _init(sim: Simulation, player_id: int) -> void:
	host_id = player_id
	tick = sim.tick
	rng.randomize()
	for key: String in ["cleared", "relays", "unlocked", "caches", "power_until"]:
		_keep[key] = sim.get(key)
	sim.shared = true
	entrances = sim.entrances
	sim.item_id = 1_000_000_000
	_crowd = sim.grid.crowd
	sims[sim.arena.map_id] = sim
	at[player_id] = sim.arena.map_id
	sim.find(player_id).group = 0


func sim_of(player_id: int) -> Simulation:
	return sims.get(at.get(player_id, ""))


func actor(player_id: int) -> SimActor:
	var sim := sim_of(player_id)
	return sim.find(player_id) if sim else null


# --- Coming and going ---------------------------------------------------------

## A friend brings their own character. They start at home, in the group of whoever opened the game.
func join(hero: SimActor) -> int:
	hero.id = _next_player
	_next_player += 1
	hero.group = 0
	remote[hero.id] = true
	_put([hero] as Array[SimActor], hero.id, GameData.home_map, "", true, {})
	_together(host_id, hero.id)
	return hero.id


func quit(player_id: int) -> void:
	if not at.has(player_id):
		return
	_leave_group(player_id)
	var map: String = at[player_id]
	_do(map, ["drop", player_id])
	for book: Dictionary in [at, remote, stale, invites, _orders]:
		book.erase(player_id)
	_close_empty()


func _put(party: Array[SimActor], player_id: int, map: String, from: String, to_start: bool, contract: Dictionary) -> void:
	at[player_id] = map
	if remote.has(player_id):
		stale[player_id] = true
	if sims.has(map):
		_do(map, ["enter", party, from, to_start])
		return
	var sim := Simulation.new(rng.randi())
	sim.shared = true
	sim.entrances = entrances
	sim.tick = tick
	sim.item_id = 1_000_000_000 * (_opened + 1)
	sim._next_id = 1_000_000 * _opened
	_opened += 1
	for key: String in _keep:
		sim.set(key, _keep[key])
	if map == GameData.home_map:
		sim.resale = _resale
	if contract:
		Contracts.prepare(contract)
		Contracts.forget(sim)
	sim.came_from = from
	for a in party:
		a.explored.erase(Contracts.MAP if contract else "")
		sim.adopt(a)
	sim.grid = (sims.values()[0] as Simulation).grid.duplicate(true)
	sim.travel(map, to_start)
	if contract:
		Contracts.begin(sim, contract)
	sims[map] = sim


func _move(player_id: int, map: String, to_start := false, contract := {}) -> void:
	if contract and sims.has(Contracts.MAP):
		return
	var from: String = at[player_id]
	if from == map:
		_do(map, ["home", player_id])
		return
	var party := sims[from].party(player_id) as Array[SimActor]
	_do(from, ["drop", player_id])
	_put(party, player_id, map, from, to_start, contract)
	_close_empty()


func _close_empty() -> void:
	for map: String in sims.keys():
		if not map in at.values():
			if map == GameData.home_map:
				_resale = sims[map].resale
			sims.erase(map)


## Changes an area between two ticks, here and in every copy of it.
func _do(map: String, op: Array) -> void:
	var packed: Variant = Snap.pack(op) if op[0] == "enter" else op
	(sims[map] as Simulation).change(op)
	_tell(map, ["op", packed])


func _tell(map: String, message: Array) -> void:
	for id: int in remote:
		if at[id] == map and not stale.has(id):
			outbox.append([id, message])


# --- Orders -------------------------------------------------------------------

## An order from another computer. It can only ever be for their own character.
func receive(player_id: int, c: SimCommand) -> void:
	_orders[player_id] = int(_orders.get(player_id, 0)) + 1
	if c == null or _orders[player_id] > ORDERS_PER_TICK or c.type >= SimCommand.Type.DEBUG_SPAWN or not at.has(player_id):
		return
	c.actor_id = player_id
	order(c)


## The test console is for playing alone. Nobody gets to use it here, not even the host.
func order(c: SimCommand) -> void:
	if c.type >= SimCommand.Type.DEBUG_SPAWN:
		_note(c.actor_id, "The test console only works when you play alone")
		return
	if c.type == SimCommand.Type.CONTRACT_START and sims.has(Contracts.MAP):
		_note(c.actor_id, "Someone is on a contract already. Join their group and go to them")
		return
	var sim := sim_of(c.actor_id)
	if sim:
		sim.commands.append(c)


func _note(player_id: int, text: String) -> void:
	if remote.has(player_id):
		outbox.append([player_id, ["note", text]])
	else:
		events.append({"type": "info", "text": text, "actor": player_id})


func step() -> void:
	tick += 1
	_orders.clear()
	for map: String in sims:
		var sim: Simulation = sims[map]
		sim.record_events = at[host_id] == map
		var orders := sim.commands.map(func(c: SimCommand) -> Array: return c.pack())
		sim.step()
		_tell(map, ["tick", sim.tick, orders, Snap.check(sim) if tick % Simulation.TICKS_PER_SECOND == 0 else 0])
	_take_events()
	_spread_grid()
	for map: String in sims.keys():
		var sim: Simulation = sims[map]
		var leaving := sim.leaving.duplicate()
		var handed := sim.handed.duplicate()
		sim.leaving.clear()
		sim.handed.clear()
		for h: Dictionary in handed:
			for id: int in at:
				var mate := actor(id)
				if at[id] != map and mate.group == h.group and Quests.is_ready(mate, h.quest):
					_do(at[id], ["paid", id, h.quest, h.by])
		for l: Dictionary in leaving:
			if at.get(l.id, "") == map:
				_move(l.id, l.map, l.to_start, l.get("contract", {}))
	_take_events()
	send_states()


## There is one surge for all the Dims, so every area hears what the others did this tick, and how many of you are in there.
func _spread_grid() -> void:
	var surge := []
	for map: String in sims:
		for news: Array in sims[map].news:
			if news[0] == "surged" and surge.is_empty():
				surge = [map, news]
	for map: String in sims:
		for news: Array in sims[map].news:
			for other: String in sims:
				if other != map and news[0] != "surged" and not (news[0] == "woke" and surge):
					_do(other, ["grid", news.duplicate(true)])
	for map: String in sims:
		sims[map].news.clear()
		if surge and map != surge[0]:
			_do(map, ["grid", surge[1].duplicate(true)])
	if tick % Simulation.TICKS_PER_SECOND != 0:
		return
	var crowd := 0
	for id: int in at:
		var hero := actor(id)
		crowd += 1 if GameData.maps[at[id]].get("errand", "") == "surge" and hero and hero.alive else 0
	if crowd == 0 or crowd == _crowd:
		return
	_crowd = crowd
	var needed := maxi(Surge.roll(rng, crowd), Surge.awake(sims.values()[0]) + 1)
	for map: String in sims:
		_do(map, ["grid", ["crowd", crowd, needed]])


## The whole area, for whoever just came in or lost step.
func send_states() -> void:
	for id: int in stale:
		outbox.append([id, ["state", Snap.save(sim_of(id))]])
	stale.clear()


func _take_events() -> void:
	var sim := sim_of(host_id)
	events.append_array(sim.events)
	for map: String in sims:
		sims[map].events.clear()


# --- Groups -------------------------------------------------------------------

func group_order(from: int, what: String, to: int) -> void:
	var me := actor(from)
	if me == null:
		return
	match what:
		"invite":
			var them := actor(to)
			if them == null or them == me or (me.group and me.group == them.group):
				return
			invites[to] = from
			_note(to, "%s asks you to join their group (%s)" % [me.display_name, GameData.controls.keys.toggle_group])
			_note(from, "You asked %s to join you" % them.display_name)
		"accept":
			if invites.has(from) and actor(invites[from]):
				_leave_group(from)
				_together(invites[from], from)
			invites.erase(from)
		"refuse":
			if invites.has(from):
				_note(invites[from], "%s would rather not" % me.display_name)
			invites.erase(from)
		"leave":
			_leave_group(from)
		"visit":
			_visit(me, to)


func _together(first: int, second: int) -> void:
	var group := actor(first).group
	if group == 0:
		group = _next_group
		_next_group += 1
		_do(at[first], ["group", first, group])
	_do(at[second], ["group", second, group])
	for id: int in at:
		if id != second and actor(id).group == group:
			_note(id, "%s is in your group" % actor(second).display_name)
	_note(second, "You are in %s's group" % actor(first).display_name)


func _leave_group(player_id: int) -> void:
	var group := actor(player_id).group
	if group == 0:
		return
	_do(at[player_id], ["group", player_id, 0])
	var left := at.keys().filter(func(id: int) -> bool: return actor(id).group == group)
	for id: int in left:
		_note(id, "%s left your group" % actor(player_id).display_name)
		if left.size() == 1:
			_do(at[id], ["group", id, 0])


## Why you can't go straight to someone in your group, or "".
static func visit_blocked(sim: Simulation, me: SimActor, map: String) -> String:
	if map == sim.arena.map_id:
		return "They are here"
	if not sim.arena.is_safe(me.pos) or me.combat_ticks > 0:
		return "Only from a safe place"
	return "" if map == GameData.home_map or not GameData.maps.has(map) or map == Contracts.MAP else sim.map_locked(me, map)


func _visit(me: SimActor, to: int) -> void:
	var them := actor(to)
	if them == null or me.group == 0 or them.group != me.group:
		return
	var why := visit_blocked(sim_of(me.id), me, at[to])
	if why:
		_note(me.id, why)
	else:
		_move(me.id, at[to], true)


## Everyone in the game, for the group window.
func roster() -> Array:
	var out := []
	for id: int in at:
		var a := actor(id)
		out.append({"id": id, "name": a.display_name, "title": a.class_title(), "rank": a.rank(), "map": at[id], "place": sims[at[id]].arena.data.name,
			"health": a.hp / a.health_max, "group": a.group, "asks": invites.get(id, 0)})
	return out
