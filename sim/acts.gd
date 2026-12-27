class_name Acts
extends RefCounted
## Bosses that change how they fight as they lose health. The acts are in the map's data.


static func check(sim: Simulation, e: SimActor) -> void:
	var acts: Array = sim.arena.data.get("acts", [])
	if e.act >= acts.size() or e.hp > e.health_max * float(acts[e.act].below):
		return
	var now: Dictionary = acts[e.act]
	e.act += 1
	e.tempo *= float(now.get("tempo", 1.0))
	e.speed *= float(now.get("speed", 1.0))
	if now.has("hex"):
		ActorFactory.teach_hex(e, now.hex)
	sim._emit("act", {"actor": e.id, "text": now.text, "detail": now.detail})
	# Help comes from the wings, never right beside anyone.
	for call: Array in now.get("calls", []):
		var side := e.home + Vector2(9.0 if e.pos.x < e.home.x else -9.0, 0)
		for id in sim._place_group(call[0], int(call[1]), int(call[2]), "melee", side):
			var helper := sim.find(id)
			helper.mind = SimActor.Mind.CHASE
			helper.target_id = e.target_id
