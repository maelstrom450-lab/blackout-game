class_name Mirror
extends RefCounted
## The area you are in when someone else hosts. It plays the host's orders on a copy, and asks for the whole state if the two ever differ.

var sim: Simulation
var player_id := 0
var resyncs := 0
var ask := false  # wants the whole state again
var _queue: Array[Array] = []
var _waiting := true  # for a first or new state
var _asked := -1000


func receive(message: Array) -> void:
	_queue.append(message)


## Ticks that have arrived and not been played yet.
func waiting_ticks() -> int:
	return _queue.filter(func(m: Array) -> bool: return m[0] == "tick").size()


func has_work() -> bool:
	return not _queue.is_empty()


## Plays everything up to and including the next tick. False if there was no tick to play.
func advance() -> bool:
	while _queue:
		var m: Array = _queue.pop_front()
		match m[0]:
			"state":
				var had := sim
				sim = Snap.restore(m[1], had.arena if had else null)
				if had:
					sim.events = had.events
				_waiting = false
				if had == null or had.arena.map_id != sim.arena.map_id:
					sim.events.append({"type": "travel", "map": sim.arena.map_id, "name": sim.arena.data.name, "actor": player_id})
			"op":
				if _waiting:
					continue
				if m[1][0] == "drop" and m[1][1] == player_id:
					_waiting = true  # you left: the next state is where you are going
					continue
				sim.change(Snap.unpack(m[1]) if m[1][0] == "enter" else m[1])
			"tick":
				if _waiting:
					continue
				sim.commands.assign(m[2].map(func(c: Array) -> SimCommand: return SimCommand.unpack(c)))
				sim.step()
				sim.leaving.clear()
				sim.handed.clear()
				sim.news.clear()
				if m[3] and m[3] != Snap.check(sim) and sim.tick - _asked > Simulation.TICKS_PER_SECOND * 2:
					_asked = sim.tick
					resyncs += 1
					ask = true
				return true
	return false


## The host is gone. What is here carries on as a game of your own.
func carry_on() -> Simulation:
	for a in sim.actors.duplicate():
		if a.is_player and a.id != player_id:
			sim.change(["drop", a.id])
	sim.shared = false
	sim.commands.clear()
	sim.find(player_id).group = 0
	return sim
