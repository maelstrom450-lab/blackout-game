class_name Timed
extends RefCounted
## Work that takes a moment with both hands: pulling a plug, shutting off a machine. A hit doesn't stop it, but
## walking off or striking does. Whoever is at it is in the place's `tasks`.


static func text(sim: Simulation, a: SimActor) -> Dictionary:
	if not sim.place.tasks.has(a.id):
		return {}
	var t: Dictionary = sim.place.tasks[a.id]
	return {"text": "%s, %d%%" % [t.text, roundi(100.0 * (1.0 - t.left / float(t.of)))]}


static func start(sim: Simulation, a: SimActor, what: String, n: int, seconds: float, words: String) -> void:
	sim._stop_acting(a)
	var time := GameData.ticks(seconds)
	sim.place.tasks[a.id] = {"do": what, "n": n, "left": time, "of": time, "text": words}


## Calls finish(sim, actor, task) for everything that is done now.
static func step(sim: Simulation, finish: Callable) -> void:
	for id: int in sim.place.tasks.keys():
		var a := sim.find(id)
		var t: Dictionary = sim.place.tasks[id]
		if a:
			sim._stop_answering(a)
		if a == null or not a.alive or a.moving or a.attacking or a.cast_routine != "" or a.dash_target != 0 or a.stun_ticks > 0:
			sim.place.tasks.erase(id)
			continue
		t.left -= 1
		if t.left <= 0:
			sim.place.tasks.erase(id)
			finish.call(sim, a, t)