class_name Snap
extends RefCounted
## Turns a whole simulation into plain data and back, so another computer can carry on from exactly the same moment.

static var KINDS: Array[Script] = [SimActor, Item, Buff]
const OBJECT := "~o"
const TYPED := "~t"
## What is rebuilt, belongs to one computer, or is handled on its own.
const SKIP: Array[String] = ["_cache", "arena", "by_id", "commands", "events", "record_events", "rng", "route", "leaving", "handed", "speaker"]

static var _fields: Dictionary = {}  # script to the names of its variables


static func fields(script: Script) -> Array:
	if not _fields.has(script):
		var out := []
		for p in script.get_script_property_list():
			if int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE and not p.name in SKIP:
				out.append(p.name)
		_fields[script] = out
	return _fields[script]


static func pack(v: Variant) -> Variant:
	match typeof(v):
		TYPE_OBJECT:
			if v == null:
				return null
			var script: Script = v.get_script()
			return {OBJECT: KINDS.find(script), "v": fields(script).map(func(f: String) -> Variant: return pack(v.get(f)))}
		TYPE_ARRAY:
			var list: Array = v
			var out := []
			for x: Variant in list:
				out.append(pack(x))
			return {TYPED: [list.get_typed_builtin(), KINDS.find(list.get_typed_script())], "v": out} if list.is_typed() else out
		TYPE_DICTIONARY:
			var out := {}
			for key: Variant in v:
				out[key] = pack(v[key])
			return out
	return v


static func unpack(v: Variant) -> Variant:
	if v is Array:
		var out := []
		for x: Variant in v:
			out.append(unpack(x))
		return out
	if not v is Dictionary:
		return v
	if v.has(OBJECT):
		var o: RefCounted = KINDS[v[OBJECT]].new()
		var names := fields(KINDS[v[OBJECT]])
		for i in names.size():
			o.set(names[i], unpack(v.v[i]))
		return o
	if v.has(TYPED):
		var script: Script = KINDS[v[TYPED][1]] if int(v[TYPED][1]) >= 0 else null
		return Array(unpack(v.v), v[TYPED][0], &"RefCounted" if script else &"", script)
	var out := {}
	for key: Variant in v:
		out[key] = unpack(v[key])
	return out


static func save(sim: Simulation) -> PackedByteArray:
	var d := {"seed": sim.rng.seed, "state": sim.rng.state, "map": sim.arena.map_id, "tall": sim.arena.tall, "pits": sim.arena.pits,
		"gates": sim.arena.gates.map(func(g: Dictionary) -> bool: return g.open), "shutters": sim.arena.shutters.map(func(s: Dictionary) -> bool: return s.down), "sim": {}}
	if sim.place.has("lamps_on"):
		d.lamps_on = sim.place.lamps_on
	if sim.arena.map_id == Contracts.MAP:
		d.zone = sim.arena.data
	for f: String in fields(Simulation):
		d.sim[f] = pack(sim.get(f))
	var bytes := var_to_bytes(d)
	var out := bytes.compress(FileAccess.COMPRESSION_ZSTD)
	out.resize(out.size() + 4)
	out.encode_u32(out.size() - 4, bytes.size())
	return out


## Hand over the arena in use to keep it when the map is still the same, so nothing has to be drawn again.
static func restore(bytes: PackedByteArray, had: Arena = null) -> Simulation:
	var d: Dictionary = bytes_to_var(bytes.slice(0, -4).decompress(mini(bytes.decode_u32(bytes.size() - 4), 32_000_000), FileAccess.COMPRESSION_ZSTD))
	var sim := Simulation.new(0)
	sim.rng.seed = d.seed
	sim.rng.state = d.state
	if d.has("zone") and (had == null or str(had.data) != str(d.zone)):
		GameData.maps[Contracts.MAP] = d.zone
		Arena._made.erase(Contracts.MAP)
		had = null
	if had and d.has("lamps_on"):
		had = null  # its lamps may stand differently
	sim.arena = had if had and had.map_id == d.map else Arena.new(false, d.map)
	for i: int in d.get("lamps_on", []):
		sim.arena.light_road(i)
	for i in d.gates.size():
		sim.arena.gates[i].open = d.gates[i]
		sim.arena.grid.fill_solid_region(Rect2i(sim.arena.gates[i].rect), not d.gates[i])
	for i in d.shutters.size():
		sim.arena.shutters[i].down = d.shutters[i]
		sim.arena.grid.fill_solid_region(Rect2i(sim.arena.shutters[i].rect), d.shutters[i])
	sim.arena.tall.assign(d.tall)
	sim.arena.pits.assign(d.pits)
	for f: String in d.sim:
		sim.set(f, unpack(d.sim[f]))
	for a in sim.actors:
		sim.by_id[a.id] = a
	return sim


## Two simulations with the same number here are in step.
static func check(sim: Simulation) -> int:
	var facts := [sim.rng.state, sim.loot.size()]
	for a in sim.actors:
		facts.append_array([a.id, a.pos, a.hp, a.charge, a.xp_total])
	return hash(var_to_bytes(facts))
