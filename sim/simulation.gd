class_name Simulation
extends RefCounted
## The only place game state changes. Runs at a fixed rate and needs no scene.

const TICKS_PER_SECOND := 20
const DT := 1.0 / TICKS_PER_SECOND
const REBUFF: Array[String] = ["overclock", "plating", "sharpen", "quicken", "aftershock", "arc_field"]  # what the Rebuff key renews

var tick := 0
var rng := RandomNumberGenerator.new()
var arena: Arena  # null means an open field with no cover, used by tests
var actors: Array[SimActor] = []
var by_id: Dictionary = {}
var commands: Array[SimCommand] = []
var events: Array[Dictionary] = []
var record_events := true
var regen_enabled := true
var respawn_players := true
var positions_enabled := true
var waves: Array = []
var wave_timer := 0
var endless := false  # keep sending groups at the player's rank
var wave_number := 0
var loot: Array[Dictionary] = []
var resale: Array[Dictionary] = []  # what the shop bought: {item, price}
var next_loot := 1
var cleared: Dictionary = {}  # map and spawn number to the tick its enemies return
var groups: Array[Dictionary] = []  # this map's living groups: {spawn, ids}
var contract: Dictionary = {}  # the running contract, if any
var relays: Dictionary = {}  # map to its switched relays
var unlocked: Dictionary = {}  # opened locked doors
var caches: Dictionary = {}  # opened cache to the tick it refills
var power_until: Dictionary = {}  # map to the tick its lights go out
var depth := 1  # the Shaft: the next boss
var place: Dictionary = {}  # what is going on in a place with a job of its own, see Errands
var entrances := false  # whether big bosses introduce themselves, see Entrances
var entrance: Dictionary = {}
var shared := false  # several players, some in other areas: see World
var came_from := ""
var item_id := 0  # the next item made here, when shared
var leaving: Array[Dictionary] = []  # shared: who walks out after this tick, {id, map, to_start}
var grid := {"woken": [], "needed": 0, "crowd": 0}  # the one surge of all the Dims, wherever you are: see Surge
var news: Array[Array] = []  # shared: what the Grid did here this tick, for the other areas
var handed: Array[Dictionary] = []  # shared: quests handed in this tick, {group, quest, by}
var route := Callable()  # takes orders elsewhere when this is only a copy, or one area of many
var speaker := 0  # whose doing it is right now, so messages find the right player
var _going_home := false
var _next_id := 1


func _init(rng_seed: int, with_arena := false, empty_arena := false, map := "yard") -> void:
	rng.seed = rng_seed
	if with_arena:
		arena = Arena.new(empty_arena, map)


func add(a: SimActor, at := Vector2.ZERO) -> SimActor:
	a.id = _next_id
	_next_id += 1
	a.pos = at
	a.prev_pos = at
	a.home = at
	actors.append(a)
	by_id[a.id] = a
	return a


func find(id: int) -> SimActor:
	return by_id.get(id)


func send(c: SimCommand) -> void:
	if route.is_valid():
		route.call(c)
	else:
		commands.append(c)


func start_waves() -> void:
	endless = true
	wave_number = 0
	waves = []
	for a in actors:
		if a.is_player and a.rank() == 0:
			waves = GameData.enemies.starter_waves.duplicate()
	wave_timer = GameData.ticks(GameData.num("wave_delay"))


func living_enemies() -> int:
	var n := 0
	for a in actors:
		if a.team == 1 and a.alive:
			n += 1
	return n


func step() -> void:
	_with_own_ids(_step)


## Every copy of a shared area has to give new items the same ids.
func _with_own_ids(work: Callable) -> void:
	if not shared:
		work.call()
		return
	var elsewhere := Item._next_id
	Item._next_id = item_id
	work.call()
	item_id = Item._next_id
	Item._next_id = elsewhere


func _step() -> void:
	tick += 1
	var batch := commands
	commands = []
	for c in batch:
		speaker = c.actor_id
		_apply(c)
		if c.type >= SimCommand.Type.DEBUG_SPAWN and c.type != SimCommand.Type.DEBUG_CLEAR and find(c.actor_id):
			find(c.actor_id).tested = true
	speaker = 0
	for a in actors:
		a.prev_pos = a.pos
	var people: Array[SimActor] = actors.filter(func(a: SimActor) -> bool: return a.is_player)
	for a in actors:
		if entrance and Entrances.holds(self, a):
			a.moving = false
			continue
		if a.alive and not _asleep(a, people):
			speaker = a.id if a.is_player else a.owner_id
			_update(a)
	speaker = 0
	if place:
		Errands.step(self)
	if arena and arena.no_magic.has_area():
		Locker.step(self)
	_remove_dead()
	if _going_home:
		_going_home = false
		travel(GameData.home_map, true)
	if arena and tick % TICKS_PER_SECOND == 0:
		_check_groups()
		if arena.relays:
			Explore.check(self)
		Contracts.check(self)
		if Shaft.here(self):
			Shaft.check(self)
	if arena and tick % 10 == 0:
		for a in actors:
			if a.is_player and a.alive:
				Explore.look(self, a)
	for i in range(loot.size() - 1, -1, -1):
		loot[i].ticks -= 1
		if loot[i].ticks <= 0:
			loot.remove_at(i)
	_run_waves()


## Enemies far from every player wait, so big maps stay cheap.
func _asleep(a: SimActor, people: Array[SimActor]) -> bool:
	if a.mind != SimActor.Mind.WANDER or arena == null or (arena.spawns.is_empty() and not place.has("nodes")):
		return false
	for p in people:
		if p.pos.distance_squared_to(a.pos) < 900.0:
			return false
	return true


# --- Maps -------------------------------------------------------------------

## Why this player can't go to a map from here, or "".
func travel_blocked(a: SimActor, map: String) -> String:
	if arena == null or not GameData.maps.has(map):
		return "Nowhere to go"
	var way := arena.near(arena.exits, a.pos)
	if not way.is_empty() and Descent.behind(a, way) == map:
		if way.has("needs") and not a.knows(way.needs):
			return "Locked. Needs %s" % GameData.stat_name(way.needs)
		return "" if map == GameData.home_map else map_locked(a, map)
	var guide := arena.near(arena.npcs, a.pos)
	if not guide.is_empty() and guide.role == "beam":
		var why := Beam.blocked(a, arena.map_id, map)
		return why if why else map_locked(a, map)
	var floor_there := int(GameData.maps[map].get("lift", 0))
	if not guide.is_empty() and guide.role == "lift" and floor_there and map != arena.map_id:
		return map_locked(a, map)
	# The only line still running goes to the Dead Exchange, which has no gate in town. Everywhere else you walk.
	var goes := "transit" if floor_there == 1 else "descent" if GameData.maps[map].has("wing") or GameData.maps[map].has("shaft") else ""
	if guide.is_empty() or goes == "" or guide.role != goes:
		return "No way there from here"
	return map_locked(a, map)


## Zones open three ranks before their own.
func map_locked(a: SimActor, map: String) -> String:
	var ranks: Array = GameData.maps[map].get("ranks", [0, 0])
	var least := int(GameData.maps[map].get("least_rank", maxi(0, int(ranks[0]) - int(GameData.world.early_ranks))))
	var why := Descent.blocked(a, map) if a.rank() >= least else "Opens at %s" % GameData.rank_names[least]
	return why if why or not GameData.maps[map].has("leave_gear") else Locker.not_bare(a)


## Moves everyone to another map. What was cleared there stays cleared until it returns.
## Walking home brings you out of the door you went in by.
func travel(map: String, to_start := false) -> void:
	var from := arena.map_id if arena else came_from
	contract = {}
	arena = Arena.new(false, map)
	if from != map:
		for p in actors:
			if p.is_player:
				Locker.give_back(p)
				if arena.data.has("leave_gear"):
					Locker.leave_gear(self, p)
	place = {}
	entrance = {}
	if arena.data.has("contract"):
		contract = arena.data.contract
	for i in range(actors.size() - 1, -1, -1):
		if not actors[i].is_player and actors[i].owner_id == 0:
			by_id.erase(actors[i].id)
			actors.remove_at(i)
	loot.clear()
	for offer in resale:
		offer.price = ceili(offer.item.price() * float(GameData.gear.shop.sell_multiplier))
	waves = []
	endless = false
	depth = Shaft.first(self)
	Gates.restore(self)
	groups.clear()
	for index: int in Explore.states(self).keys():
		if not Explore.states(self)[index].lit:
			Explore.states(self).erase(index)
	_line_up(actors, from, to_start)
	if from != map:
		for p in actors:
			if p.is_player:
				Strikes.arrive(self, p)
	if arena.data.has("ally"):
		var ally := ActorFactory.player("operator")
		ally.is_player = false
		ally.display_name = "Training ally"
		add(ally, Arena.point(arena.data.ally))
	if arena.data.has("waves"):
		start_waves()
	_check_groups()
	_emit("travel", {"map": map, "name": arena.data.name})
	Errands.begin(self)


## Puts people side by side at the door they came in by.
func _line_up(who: Array[SimActor], from: String, to_start: bool) -> void:
	var beside := 0.0
	var door := arena.spawn
	for e in arena.exits:
		if (e.to == from or (e.has("next") and GameData.maps.get(from, {}).has("wing"))) and (arena.map_id == GameData.home_map or arena.data.has("exits")) and not to_start:
			door = e.pos
	if arena.data.has("lift") and GameData.maps.get(from, {}).has("lift") and from != arena.map_id and not to_start:
		for n in arena.npcs:
			if n.role == "lift":
				door = n.pos + Vector2(0, 2)
	while who.size() < actors.size() and actors.any(func(o: SimActor) -> bool: return not o in who and o.pos.distance_to(door + Vector2(beside, 0)) < 0.6):
		beside += 0.9
	for p in who:
		_stop_acting(p)
		p.move_dir = Vector2.ZERO
		p.combat_ticks = 0
		p.pos = door + Vector2(beside, 0)
		p.prev_pos = p.pos
		beside += 0.9


## Someone walks out. Alone, the whole simulation goes with them. In a shared world they leave after this tick.
func _go(a: SimActor, map: String, to_start := false) -> void:
	if shared:
		leaving.append({"id": a.id, "map": map, "to_start": to_start})
	else:
		travel(map, to_start)


# --- Shared worlds --------------------------------------------------------------

## A player and what follows them.
func party(player_id: int) -> Array[SimActor]:
	return actors.filter(func(a: SimActor) -> bool: return a.id == player_id or a.owner_id == player_id)


## Takes in someone who already has an id.
func adopt(a: SimActor) -> void:
	actors.append(a)
	by_id[a.id] = a


## A change between two ticks, made the same way in every copy of this area.
func change(op: Array) -> void:
	_with_own_ids(_change.bind(op))


func _change(op: Array) -> void:
	match op[0]:
		"enter":
			var who: Array[SimActor] = op[1]
			for a in who:
				adopt(a)
				if a.is_player:
					Locker.give_back(a)
					if arena.data.has("leave_gear"):
						Locker.leave_gear(self, a)
			_line_up(who, op[2], op[3])
			Gates.restore(self)
			for a in who:
				if a.is_player:
					Strikes.arrive(self, a)
					Errands.arrive(self, a)
					_emit("travel", {"map": arena.map_id, "name": arena.data.name, "actor": a.id, "who": a.display_name})
		"drop":
			if place.get("lamp", 0) == op[1]:
				place.lamp = 0
			for a in party(op[1]):
				actors.erase(a)
				by_id.erase(a.id)
		"home":
			var a := find(op[1])
			_line_up([a] as Array[SimActor], "", true)
		"group":
			find(op[1]).group = op[2]
		"grid":
			Surge.hear(self, op[1])
		"paid":
			Quests.pay(self, find(op[1]), op[2], op[3])


## You and the others in your group on this map, or only you.
func group_of(p: SimActor, reach := INF) -> Array[SimActor]:
	var out: Array[SimActor] = [p]
	for a in actors:
		if a != p and a.is_player and a.alive and p.group and a.group == p.group and a.pos.distance_to(p.pos) <= reach:
			out.append(a)
	return out


## Seconds until these come back, where the area has no time of its own. Bosses, Cold Sites and the Threshold take longer.
func _usual_wait(s: Dictionary) -> Array:
	return GameData.world.respawn_slow if s.tier == "boss" or arena.data.has("wing") or arena.data.has("keeper") else GameData.world.respawn


## Someone a quest is about, who comes back sooner than the rest.
func _is_quest_foe(s: Dictionary) -> bool:
	return (s.tier == "boss" or s.has("wanted")) and not contract and Quests.back_after(arena.map_id) > 0.0


## Fills every spawn that has none of its enemies and whose time has come.
func _check_groups() -> void:
	for i in range(groups.size() - 1, -1, -1):
		var ids: Array = groups[i].ids
		if not ids.any(func(id: int) -> bool: return by_id.has(id)):
			var back: Array = arena.spawns[groups[i].spawn].get("back", arena.data.get("respawn", _usual_wait(arena.spawns[groups[i].spawn])))
			if arena.spawns[groups[i].spawn].has("seals"):
				Gates.open_all(self, arena.spawns[groups[i].spawn].seals)
			var id := "%s %d" % [arena.map_id, groups[i].spawn]
			cleared[id] = 1 << 60 if contract else tick + GameData.ticks(rng.randf_range(back[0], back[1]))
			if _is_quest_foe(arena.spawns[groups[i].spawn]):
				if int(cleared.get(id + " full", 0)) <= tick:
					cleared[id + " full"] = cleared[id]
				cleared[id] = mini(cleared[id], tick + GameData.ticks(Quests.back_after(arena.map_id)))
			groups.remove_at(i)
	for n in arena.spawns.size():
		if groups.any(func(g: Dictionary) -> bool: return g.spawn == n) or n in place.get("absent", []) or int(cleared.get("%s %d" % [arena.map_id, n], 0)) > tick:
			continue
		var s := arena.spawns[n]
		if s.has("wakes") and not Gates.is_open(arena, s.wakes):
			continue
		if tick > 0 and actors.any(func(p: SimActor) -> bool: return p.is_player and p.pos.distance_to(s.pos) < GameData.num("spawn_min_distance")) and cleared.has("%s %d" % [arena.map_id, n]):
			continue  # never return right on top of someone
		groups.append({"spawn": n, "ids": _place_group(s.tier, int(s.rank), int(s.count), s.get("style", "melee"), s.pos, s.get("name", ""), s.get("folk", ""))})
		for id: int in groups[-1].ids:
			for hex: String in ([] if not s.has("hex") else s.hex if s.hex is Array else [s.hex]):
				ActorFactory.teach_hex(find(id), hex)
			if s.has("statue"):
				find(id).statue = s.statue
				find(id).patrols = false
			if s.has("look"):
				ActorFactory.give_look(find(id), s.look)
			if s.tier == "boss" and arena.data.has("keeper"):
				ActorFactory.make_keeper(find(id), arena.data.keeper)
		var again := cleared.erase("%s %d" % [arena.map_id, n])
		if _is_quest_foe(s):
			for id: int in groups[-1].ids:
				find(id).early = int(cleared.get("%s %d full" % [arena.map_id, n], 0)) > tick
		if again and (s.tier == "boss" or s.has("wanted")):
			Gates.relock(self)
		if s.get("holds", "vault") != "vault":
			Vault.crown(self, find(groups[-1].ids[0]), s.holds)
		elif arena.vault and n == Vault.holder_spawn(arena):
			Vault.crown(self, find(groups[-1].ids[0]))


func _emit(type: String, data: Dictionary) -> void:
	if record_events:
		if speaker and type in ["info", "xp", "raise", "promotion"] and not data.has("actor"):
			data.actor = speaker
		data.type = type
		data.tick = tick
		events.append(data)


func _reject(a: SimActor, reason: String) -> void:
	_emit("rejected", {"actor": a.id, "reason": reason})


# --- Commands ---------------------------------------------------------------

func _apply(c: SimCommand) -> void:
	var a := find(c.actor_id)
	if a == null or not a.alive:
		return
	if c.type == SimCommand.Type.SKIP:
		Entrances.skip(self, a)
		return
	if entrance and Entrances.holds(self, a) and not c.type in [SimCommand.Type.MOVE, SimCommand.Type.STOP_ATTACK]:
		return
	if Gear.handle(self, a, c) or Trade.handle(self, a, c) or Quests.handle(self, a, c):
		return
	match c.type:
		SimCommand.Type.MOVE:
			a.move_dir = c.direction.limit_length(1.0) if c.direction.is_finite() else Vector2.ZERO
			if a.move_dir != Vector2.ZERO:
				_stop_answering(a)
		SimCommand.Type.ATTACK:
			var t := find(c.target_id)
			if t == null or not t.alive or t.team == a.team:
				_reject(a, "No enemy targeted")
			else:
				a.target_id = t.id
				a.attacking = true
				a.answering = false
		SimCommand.Type.STOP_ATTACK:
			a.attacking = false
			a.answering = false
		SimCommand.Type.FIGHT_BACK:
			a.fight_back = not a.fight_back
			_stop_answering(a)
			_emit("info", {"text": "You hit back when attacked" if a.fight_back else "You stand your ground and only parry"})
		SimCommand.Type.CAST:
			if c.key == "identify":
				Moves.identify(self, a, find(c.target_id), c.amount)
			else:
				_request_cast(a, c.key, find(c.target_id))
		SimCommand.Type.DRONE:
			Drone.order(self, a, c)
		SimCommand.Type.REFRESH_BUFFS:
			for routine in REBUFF:
				if a.knows(routine):
					Spells.ask(self, a, routine, a, true)
		SimCommand.Type.RAISE:
			for i in clampi(c.amount, 1, 100):
				if not _raise(a, c.key):
					break
		SimCommand.Type.TOGGLE_MEND:
			if not can_switch_mend(a):
				_reject(a, "You can only switch the kind of healing on safe ground")
				return
			a.mend_as_regen = not a.mend_as_regen
			_emit("info", {"text": "Mend now %s" % ("regenerates health over time" if a.mend_as_regen else "heals at once")})
		SimCommand.Type.PACE:
			a.pace = clampi(c.amount, 0, GameData.tuning.paces.size() - 1)
			_emit("info", {"text": "Pace: %s" % GameData.tuning.paces[a.pace].name})
		SimCommand.Type.CONTRACT_START:
			Contracts.start(self, a, c.amount)
		SimCommand.Type.LOOM:
			Loom.use(self, a, Trade.owned(a, c.amount), c.key)
		SimCommand.Type.PERK:
			Descent.choose(self, a, c.key)
		SimCommand.Type.PROMOTE:
			Paths.promote(self, a, c.key)
		SimCommand.Type.OPEN_CACHE:
			Explore.open_cache(self, a)
		SimCommand.Type.PICK_CAP:
			Glowcaps.pick(self, a)
		SimCommand.Type.OPEN_VAULT:
			Vault.open(self, a)
		SimCommand.Type.OPEN_GATE:
			Gates.use(self, a)
		SimCommand.Type.USE_SWITCH:
			Gates.pull(self, a)
		SimCommand.Type.ERRAND:
			Errands.use(self, a)
		SimCommand.Type.USE_RELAY:
			Explore.use(self, a)
		SimCommand.Type.BUY_AMPS:
			AmpShop.buy(self, a, c.key)
		SimCommand.Type.TRAVEL:
			var refusal := travel_blocked(a, c.key)
			if refusal != "":
				_reject(a, refusal)
			else:
				var guide := arena.near(arena.npcs, a.pos)
				_go(a, c.key, guide.get("role", "") == "beam" and Beam.maps().has(c.key))
		SimCommand.Type.BEAM:
			Beam.switch_on(self, a)
		SimCommand.Type.DEBUG_ITEM:
			if GameData.gear.families.has(c.key) and Gear.room(a) > 0:
				var item := Item.make(c.key, c.rank)
				_emit("info", {"text": "Received: %s" % item.title()})
				Item.put(a.pack, item)
		SimCommand.Type.DEBUG_SPAWN:
			if GameData.enemies.tiers.has(c.key):
				_spawn_group(c.key, clampi(c.rank, 0, 24), clampi(c.amount, 1, 5), c.style)
		SimCommand.Type.DEBUG_BUILD:
			_set_origin(a, a.origin, clampi(c.rank, 0, 24))
		SimCommand.Type.DEBUG_CREDITS:
			if c.key == "amps":
				a.amps += maxi(0, c.amount)
			else:
				a.credits += maxi(0, c.amount)
		SimCommand.Type.DEBUG_GEAR:
			_test_set(a, c.rank)
		SimCommand.Type.DEBUG_CLEAR:
			for e in actors:
				if e.team == 1:
					e.alive = false
			waves = []
			endless = false
		SimCommand.Type.DEBUG_GRANT_XP:
			_emit("info", {"text": "Granted %d XP" % maxi(0, c.amount)})
			_grant_xp(a, maxi(0, c.amount) * 10)
		SimCommand.Type.DEBUG_SET_ORIGIN:
			if GameData.origins.has(c.key):
				_set_origin(a, c.key)
			elif GameData.paths.has(c.key):
				_set_origin(a, GameData.paths[c.key].origin)
				var fresh := find(a.id)
				for stat: String in GameData.paths[c.key].needs:
					fresh.add_base(stat, maxi(0, int(GameData.paths[c.key].needs[stat]) - fresh.stat_base(stat)))
				Paths.take(fresh, c.key, int(GameData.quest_rules.new_skill))
		SimCommand.Type.DEBUG_BUFFS:
			for routine: String in ["overclock", "plating", "sharpen"]:
				apply_buff(a, a, routine, clampi(c.amount, 0, 1000))
		SimCommand.Type.DEBUG_TEACH:
			_emit("info", {"text": "Learned: %s" % ", ".join(Quests.teach_all(a).map(func(s: String) -> String: return GameData.stat_name(s) if GameData.skills.has(s) else GameData.move_name(s)))})


## For testing: a full plain set of one tier, with the attributes and skills it asks for, and any other weapons the class can use in the pack.
## Below tier 0: the best that you can use now. What you wore goes to the pack or storage.
func _test_set(a: SimActor, tier: int) -> void:
	var weapons: Array = GameData.gear.amp_shop.weapons[a.origin]
	var families: Array = ActorFactory.outfit_for(a).duplicate()
	for f: String in weapons + ActorFactory.outfit(a.origin, "shield"):
		if not f in families:
			families.append(f)
	var old: Array = a.worn.values()
	a.worn.clear()
	for item: Item in old:
		if Gear.room(a) > families.size():
			a.pack.append(item)
		else:
			a.storage.append(item)
	for family: String in families:
		if tier >= 0 and tier < Item.lowest(family):
			continue
		var item := Item.make(family, tier if tier >= 0 else GameData.gear.tiers.size() - 1)
		if item.need_skill() != "" and not a.knows(item.need_skill()):
			continue
		var needs := item.needs() if tier >= 0 else {}
		for stat: String in needs:
			a.add_base(stat, maxi(0, mini(int(needs[stat]), a.stat_cap(stat)) - a.stat_base(stat)))
		while item.tier > Item.lowest(family) and a.cannot_use(item) != "":
			item.tier -= 1
		var slot := item.slots()[0]
		if a.worn.has(slot) or (slot == "off" and a.worn.has("main") and a.main_item().def().has("two_handed")):
			if Gear.room(a) > 0:
				a.pack.append(item)
		else:
			a.worn[slot] = item
	a.touch()
	_emit("info", {"text": "Test set: %s, One-Hand %d, Two-Hand %d, Muscle %d, Reflex %d" % [a.weapon_name(), a.stat_base("blades"), a.stat_base("two_hand"), a.stat_base("muscle"), a.stat_base("reflex")]})


func _raise(a: SimActor, stat: String) -> bool:
	if not (stat in ["health", "charge"] or a.attributes.has(stat) or a.knows(stat)):
		_reject(a, "%s is not learned yet" % GameData.stat_name(stat))
		return false
	if a.stat_base(stat) >= a.stat_cap(stat):
		_reject(a, "%s is at its cap" % GameData.stat_name(stat))
		return false
	var cost := a.raise_cost(stat)
	if a.xp_free < cost * 10:
		_reject(a, "Not enough XP: %s needs %d" % [GameData.stat_name(stat), cost])
		return false
	a.xp_free -= cost * 10
	a.add_base(stat, 1)
	_emit("raise", {"stat": stat, "base": a.stat_base(stat), "cost": cost})
	return true


func _set_origin(a: SimActor, origin: String, rank := 0) -> void:
	var fresh := ActorFactory.typical(origin, rank) if rank > 0 else ActorFactory.player(origin)
	fresh.id = a.id
	fresh.pos = arena.spawn if arena else a.pos
	fresh.prev_pos = fresh.pos
	actors[actors.find(a)] = fresh
	by_id[a.id] = fresh
	for e in actors:
		if e.team == 1:
			e.alive = false
	if arena and arena.data.has("waves"):
		start_waves()
	_emit("info", {"text": "New character: %s, %s" % [fresh.display_name, GameData.rank_names[rank]]})


# --- Per-actor update -------------------------------------------------------

func _update(a: SimActor) -> void:
	_tick_timers(a)
	if not a.alive:
		return
	if a.body:
		Remains.check(self, a)
	if regen_enabled:
		var safe := arena != null and a.team == 0 and arena.is_safe(a.pos)
		var rate := a.health_max * GameData.num("safe_health_regen") if safe else a.natural_regen(SimActor.Stance.STANDING if a.team == 0 and Contracts.mod(self, "rest", 0.0) > 0.0 else a.stance())
		a.hp = minf(a.health_max, a.hp + rate * DT)
	var resting := arena != null and a.team == 0 and arena.is_safe(a.pos)
	a.charge = minf(a.charge_max, a.charge + (a.charge_max * GameData.num("safe_charge_regen") if resting else a.charge_regen(a.stance())) * DT)
	var active := a.combat_ticks > 0
	_update_endurance(a, active)
	if a.stun_ticks > 0:
		a.moving = false
		return
	if a.dash_target != 0:
		_update_dash(a)
		return
	if a.mind != SimActor.Mind.NONE and arena:
		_think(a)
	var t := find(a.target_id) if a.attacking else null
	var dir := a.move_dir if a.cast_routine == "" else Vector2.ZERO
	if a.answering and (t == null or a.pos.distance_to(t.pos) > a.reach()):
		_stop_answering(a)
		t = null
	if dir == Vector2.ZERO and a.is_player and t:
		dir = _close_in(a, t)
	a.moving = dir != Vector2.ZERO
	if a.moving:
		a.pos += dir * a.speed * _speed_share(a, t) * DT
	_look(a, t, dir)
	if arena:
		_separate(a)
		if a.pos != a.prev_pos or a.mind != SimActor.Mind.WANDER:  # an idle enemy that stands still is in no wall
			a.pos = arena.resolve(a.pos, GameData.num("actor_radius"), a.team == 1)
		if arena.no_magic.has_area() and a.team == 0:
			Locker.at_door(self, a)
			if not a.alive:
				return
	_update_wind_up(a)
	if a.is_player:
		Spells.pause(self, a)
		Spells.step(self, a)
	_update_attack(a)
	if active and a.buff_sum("arc_power") > 0:
		Signature.pulse(self, a)


## Going fast costs endurance while you move or fight. Out of breath, you drop to a steady pace until you recover.
func _update_endurance(a: SimActor, active: bool) -> void:
	var now := a.pace_now()
	if float(now.drain) > 0.0 and (active or a.moving) and not (arena and arena.is_safe(a.pos)):
		a.endurance = maxf(0.0, a.endurance - float(now.drain) * DT)
		if a.endurance <= 0.0:
			a.winded = true
			_emit("info", {"text": "Out of breath: steady pace until you recover"})
		return
	a.endurance = minf(a.endurance_max, a.endurance + a.endurance_regen() * float(now.rest) * ((GameData.num("endurance_fighting") if active else 1.0) + a.worn_regen("always")) * DT)
	if a.winded and a.endurance >= GameData.num("winded_until"):
		a.winded = false


func _stop_answering(a: SimActor) -> void:
	if a.answering:
		a.answering = false
		a.attacking = false


## Fighting back: someone hits you while you stand idle, so you hit them.
func _answer(t: SimActor, a: SimActor) -> void:
	t.foe_id = a.id
	if t.fight_back and t.alive and not t.attacking and t.move_dir == Vector2.ZERO and t.dash_target == 0 and t.pos.distance_to(a.pos) <= t.reach():
		t.target_id = a.id
		t.attacking = true
		t.answering = true


func _speed_share(a: SimActor, t: SimActor) -> float:
	if a.mind == SimActor.Mind.WANDER:
		return GameData.num("wander_speed_share")
	if a.mind == SimActor.Mind.ERRAND:
		return maxf(0.3, 1.0 - a.buff_sum("slowed") / 150.0) * (float(GameData.errands.showroom.creeps) if a.habit in ["model", "display"] else 1.0)
	if a.habit == "limp":
		return float(Fighters.habits(a).corner.speed)
	var share := a.move_share() * (float(GameData.routines.sneak.speed) if a.sneaking else 1.0) * (float(GameData.errands.coldsite.noon.slowed) if a.cooldowns.has("hot") else 1.0)
	if a.team == 1 and t and a.pos.distance_to(t.pos) > GameData.num("melee_sprint_distance"):
		return GameData.num("melee_sprint") * share
	return share


## A fighting player walks to the target unless steering by hand.
func _close_in(a: SimActor, t: SimActor) -> Vector2:
	# Nobody can fight from inside a safe zone, so being close enough only counts once you are out of it.
	var near := a.reach() * 0.85 if arena == null or not arena.is_safe(a.pos) or arena.is_safe(t.pos) else 0.3
	if not t.alive or a.pos.distance_to(t.pos) <= near:
		return Vector2.ZERO
	var goal := t.pos
	if arena and not arena.walkable(a.pos, t.pos, false):
		var route := arena.find_way(a.pos, t.pos)
		if route:
			goal = route[0]
	return (goal - a.pos).normalized()


## Enemies turn at a limited rate, so a fighter up close can circle to their side.
func _look(a: SimActor, t: SimActor, dir: Vector2) -> void:
	var want := dir
	if t and t.pos != a.pos and a.pos.distance_to(t.pos) <= a.reach() * 1.5:
		want = t.pos - a.pos
	if a.mind == SimActor.Mind.CHASE and not a.attacking:  # waiting for a place, it backs off without turning away
		var foe := find(a.target_id)
		if foe and foe.pos != a.pos and a.pos.distance_to(foe.pos) <= 6.0:
			want = foe.pos - a.pos
	# Standing still in a fight, a player keeps their guard between everyone who is on them.
	if want == Vector2.ZERO and a.is_player and a.combat_ticks > 0:
		for o in actors:
			if o.alive and o.team != a.team and (o.target_id == a.id or o.id == a.foe_id) and o.pos != a.pos and o.pos.distance_to(a.pos) <= 4.0:
				want += (o.pos - a.pos).normalized()
		if want.length() < 0.2:  # on opposite sides: no way to face both
			want = Vector2.ZERO
	if want == Vector2.ZERO or a.cast_routine in ["wide", "charge"] or a.habit == "charge":
		return
	if a.team == 1:
		var most := deg_to_rad(GameData.num("enemy_turn_rate")) * float(Fighters.habits(a).get("turns", GameData.errands.coldsite.plates.turns if a.folk.ends_with(" heavy") else 1.0)) * DT
		a.facing = a.facing.rotated(clampf(a.facing.angle_to(want), -most, most)).normalized()
	else:
		a.facing = want.normalized()


## To the station, where Recall takes you.
func send_home(a: SimActor) -> void:
	if arena and arena.map_id == GameData.home_map:
		_line_up(party(a.id), "", true)
	elif shared:
		_go(a, GameData.home_map, true)
	else:
		_going_home = true


func _tick_timers(a: SimActor) -> void:
	for i in range(a.buffs.size() - 1, -1, -1):
		var change := a.buffs[i].heal_per_second * DT
		if change < 0.0:
			_pay_damage(find(a.buffs[i].source_id), a, -change)
		a.hp = minf(a.health_max, a.hp + change)
		a.buffs[i].ticks_left -= 1
		if a.buffs[i].ticks_left <= 0:
			if a.buffs[i].routine == "recall":
				send_home(a)
			else:
				_emit("buff_end", {"target": a.display_name, "routine": a.buffs[i].routine})
			a.buffs.remove_at(i)
			a.touch()
	if a.echoes:
		Signature.land_echoes(self, a)
	if a.is_player:
		Exchange.run_down(self, a)
	if a.hp <= 0.0 and a.alive:
		var hurt_by := a.find_buff("toxin") if a.find_buff("toxin") else a.find_buff("rend")
		var source := find(hurt_by.source_id) if hurt_by else null
		_check_death(a, source if source else a)
	for key: String in a.cooldowns.keys():
		a.cooldowns[key] -= 1
		if a.cooldowns[key] <= 0:
			a.cooldowns.erase(key)
	a.barrier = maxf(0.0, a.barrier - DT)
	a.flash_ticks = maxi(0, a.flash_ticks - 1)
	a.combat_ticks = maxi(0, a.combat_ticks - 1)
	a.stun_ticks = maxi(0, a.stun_ticks - 1)
	a.acted_ticks = maxi(0, a.acted_ticks - 1)
	a.shot_wait = maxi(0, a.shot_wait - 1)
	a.combo_ticks = maxi(0, a.combo_ticks - 1)
	a.sickness_ticks = maxi(0, a.sickness_ticks - 1)
	if a.sickness_ticks == 0:
		a.sickness = 0


## Attacking, being attacked or being chased keeps both sides in combat.
func _mark_combat(a: SimActor, b: SimActor) -> void:
	a.sneaking = false
	b.sneaking = false
	a.combat_ticks = GameData.ticks(GameData.num("combat_time"))
	b.combat_ticks = a.combat_ticks
	if b.waits and b.mind != SimActor.Mind.CHASE and arena:
		_notice(b, a)  # any move against him counts


func _separate(a: SimActor) -> void:
	var widest := maxf(GameData.num("enemy_spacing"), GameData.num("actor_radius") * 2.0) ** 2
	for o in actors:
		if a.pos.distance_squared_to(o.pos) >= widest:
			continue  # nearly everybody, so first of all
		if o == a or not o.alive or (a.is_player and o.owner_id != 0 and o.team == a.team):
			continue  # your drone gives way to you
		if a.is_player and o.team != a.team:
			_shoulder(a, o)
			continue
		if a.team == 1 and o.team != 1 and a.move_dir == Vector2.ZERO:
			continue  # it has its place, and whoever wants past has to push
		if a.owner_id != 0 and o.team == a.team and a.move_dir != Vector2.ZERO:
			continue  # on its way, a drone slips past its own side, or it would jam behind you at a wall
		var gap := GameData.num("enemy_spacing") if a.team == 1 and o.team == 1 else GameData.num("actor_radius") * 2.0
		var d := a.pos - o.pos
		if d.length_squared() < gap * gap:
			var dir := d.normalized() if d != Vector2.ZERO else Vector2.RIGHT.rotated(a.id)
			a.pos += dir * (gap - d.length()) * 0.5


## An enemy is in your way: you slide around it, or lean on it and shove it along slowly. The more of them stand
## close together, the harder it gets. A boss does not budge.
func _shoulder(p: SimActor, e: SimActor) -> void:
	var share := 0.0 if e.tier == "boss" else GameData.num("shove_share")
	var over := into_body(p.pos, e.pos)
	p.pos += over * (1.0 - share)
	e.pos -= over * share


## How far someone here has to step back to be out of a body there.
static func into_body(at: Vector2, body: Vector2) -> Vector2:
	var gap := GameData.num("actor_radius") * 2.0
	var d := at - body
	if d.length_squared() >= gap * gap:
		return Vector2.ZERO
	return (d.normalized() if d != Vector2.ZERO else Vector2.RIGHT) * (gap - d.length())


## Why an attack or hostile routine cannot reach right now, or "" if it can.
func blocked_reason(a: SimActor, t: SimActor, reach: float) -> String:
	if t.look == "gardener":
		return "You can't hurt it. Hide"
	if Fighters.NOT_NOW.has(t.habit):
		return Fighters.NOT_NOW[t.habit]
	if place and Site.barred(self, a, t):
		return "You can't attack from the doorway. Go inside" if Site.in_room(self, a.pos) else "You can't attack through this door"
	if a.pos.distance_to(t.pos) > reach:
		return "Out of range"
	if arena:
		if arena.is_safe(a.pos) or arena.is_safe(t.pos):
			return "No fighting through the safe zone"
		if not arena.sees(a.pos, t.pos):
			return "No line of sight"
		if a.is_player and not can_see(a, t):
			return "Too dark to see the target"
	return ""


## Defense lost to an attack from the side or from behind.
func position_penalty(a: SimActor, t: SimActor) -> int:
	if not positions_enabled or a.pos == t.pos:
		return 0
	var angle := absf(rad_to_deg(t.facing.angle_to(a.pos - t.pos)))
	if angle > GameData.num("back_arc"):
		return int(GameData.num("back_penalty"))
	return int(GameData.num("side_penalty")) if angle > GameData.num("front_arc") else 0


## Defense lost while stunned or caught idle.
func idle_penalty(t: SimActor) -> int:
	var fighting := t.stun_ticks == 0 and (t.attacking or t.stands_ground() or t.cast_routine != "" or t.dash_target != 0 or t.acted_ticks > 0)
	return 0 if fighting or not positions_enabled else int(GameData.num("idle_penalty"))


## Everything situational that changes a target's Parry against this attacker.
func defense_change(a: SimActor, t: SimActor) -> int:
	return -position_penalty(a, t) - idle_penalty(t)


## Low cover near the target takes some of a Blast.
func in_cover(a: SimActor, t: SimActor) -> bool:
	return arena != null and arena.has_cover(a.pos, t.pos)


## Players see by lamp light, a base distance plus Perception, and muzzle flashes.
func can_see(viewer: SimActor, t: SimActor) -> bool:
	if arena == null or t.team == viewer.team:
		return true
	if arena.lit or Explore.has_power(self) or (place and Butcher.is_lit(self, t.pos)):
		return arena.sees(viewer.pos, t.pos)
	var reach := GameData.num("sight_base") + GameData.num("sight_per_perception") * viewer.skill_total("perception") + Contracts.mod(self, "sight", 0.0)
	reach = maxf(reach, viewer.buff_sum("light_radius"))
	if t.flash_ticks > 0:
		reach = maxf(reach, GameData.num("muzzle_flash_range"))
	return viewer.pos.distance_to(t.pos) <= reach and arena.sees(viewer.pos, t.pos)


# --- Weapons ----------------------------------------------------------------

func _update_attack(a: SimActor) -> void:
	# A player's swing recharges all the time, so it lands the moment they make contact. So does a drone's.
	var ready := a.is_player or a.owner_id != 0
	if a.spell != "":
		return
	if ready:
		a.attack_progress = minf(TICKS_PER_SECOND, a.attack_progress + a.attack_rate())
	if not a.attacking or a.cast_routine != "":
		return
	var t := find(a.target_id)
	if t == null or not t.alive:
		a.attacking = false
		if not ready:
			a.attack_progress = 0.0
		return
	if blocked_reason(a, t, a.reach()) != "":
		return
	if not ready:
		a.attack_progress += a.attack_rate()
	if a.attack_progress >= TICKS_PER_SECOND - 0.0001:
		a.attack_progress -= TICKS_PER_SECOND
		if a.origin != "":
			_swing(a, t)
		else:
			_weapon_attack(a, t, a.attack_total(), 1.0, a.weapon_name())


## Trained fighters cut an arc: full damage to the target, part of it to others in the way.
## Each third swing in a row is a wide finisher that also staggers.
func _swing(a: SimActor, t: SimActor) -> void:
	var w := a.weapon_data()
	a.combo = a.combo + 1 if a.combo_ticks > 0 else 1
	a.combo_ticks = GameData.ticks(GameData.num("combo_time"))
	var last := a.combo >= int(GameData.num("finisher_every"))
	if last:
		a.combo = 0
	var arc := maxf(maxf(GameData.num("finisher_arc"), a.path_mod("finisher_arc", 0.0)), float(w.arc)) if last else float(w.arc)
	var damage := GameData.num("finisher_damage") if last else 1.0
	_emit("swing", {"actor": a.id, "arc": arc, "radius": w.range, "finisher": last})
	var struck: Array[SimActor] = [t]
	var aim := t.pos - a.pos
	for o in actors:
		if o != t and o.alive and o.team != a.team and float(w.cleave) > 0.0 and blocked_reason(a, o, w.range) == "" \
				and absf(rad_to_deg(aim.angle_to(o.pos - a.pos))) <= arc / 2.0:
			struck.append(o)
	for o in struck:
		_weapon_attack(a, o, a.attack_total(), damage * (1.0 if o == t else float(w.cleave)),
			"Finisher" if last else (a.weapon_name() if o == t else "Cleave"), o == t and not last)
		if last and o.alive and not Fighters.guards(o, a) and not o.cast_routine in Fighters.MARKED:  # a third hit comes about every second: no marked attack would ever land
			_stun(o, GameData.num("finisher_stun"))


func _stun(t: SimActor, seconds: float) -> void:
	t.stun_ticks = maxi(t.stun_ticks, GameData.ticks(seconds))
	_drop_cast(t)
	Spells.stop(t)


## Ends what someone was winding up for, and takes its mark off the floor.
func _drop_cast(a: SimActor) -> void:
	if a.cast_routine in Fighters.MARKED:
		_emit("wind_down", {"actor": a.id})
	a.cast_routine = ""


func _weapon_attack(a: SimActor, t: SimActor, attack: int, multiplier: float, label: String, can_crit := false) -> void:
	if a.sneaking:
		if t.mind != SimActor.Mind.CHASE:
			multiplier *= float(GameData.routines.sneak.ambush)
			label = "Ambush"
		a.sneaking = false
	_mark_combat(a, t)
	a.acted_ticks = TICKS_PER_SECOND
	var parry := t.parry_total()
	var position := position_penalty(a, t)
	var idle := idle_penalty(t)
	var chance := Rules.hit_percent(attack, parry - position - idle)
	var roll := rng.randf() * 100.0
	var hit := roll < chance
	var info := {"attacker": a.id, "target": t.id, "attacker_name": a.display_name, "target_name": t.display_name,
		"attack": attack, "parry": parry, "position": position, "idle": idle, "chance": chance, "label": label, "multiplier": multiplier, "roll": roll, "hit": hit}
	if hit:
		if position >= int(GameData.num("back_penalty")):
			multiplier *= a.path_mod("back_damage", 1.0)
			info.multiplier = multiplier
		if a.owner_id and t.machine_share != 1.0:
			multiplier *= t.machine_share
			info.multiplier = multiplier
		info.weapon = a.weapon_value()
		info.advantage = Rules.advantage(attack, parry - position - idle)
		info.luck = rng.randi_range(0, int(GameData.num("weapon_roll")))
		info.muscle_most = maxi(0, a.muscle_most() - 1)
		info.muscle = rng.randi_range(0, info.muscle_most)
		info.base = maxf(0.0, (info.weapon + info.luck + info.muscle) * multiplier + info.advantage)
		info.crit = can_crit and a.crit_chance() > 0.0 and rng.randf() * 100.0 < a.crit_chance()
		if info.crit:
			info.crit_by = a.crit_multiplier()
			info.base *= info.crit_by
		_roll_damage(t, info)
		Gear.wear_from_hit(self, a, t, info, true)
		if a.buff_sum("aftershock_power") > 0 and t.hp > 0.0:
			Signature.echo(a, t, info)
	elif t.stun_ticks == 0 and position < int(GameData.num("back_penalty")):
		info.parried = true
		if t.has_gun() and t.cooldowns.has("blast") and not t.cooldowns.has("load"):
			t.cooldowns.load = GameData.ticks(GameData.routines.blast.load_gap)  # a crowd loads it no faster than one good fight
			t.cooldowns.blast = maxi(1, int(t.cooldowns.blast) - GameData.ticks(t.parry_loads()))
			info.loaded = true
	_emit("attack", info)
	_wake(t, a)
	if hit:
		_check_death(t, a)
	_answer(t, a)


## Applies armor, then wears down a Barrier.
func _roll_damage(t: SimActor, info: Dictionary) -> void:
	var by := find(info.attacker)
	info.finesse = by.dealt_share() if by else 1.0
	info.raw = info.base * float(info.finesse)
	info.kind = info.get("kind", "hit")
	info.armor = t.armor_value()
	info.taken = t.taken_share()
	if Fighters.guards(t, by):
		info.taken *= float(Fighters.habits(t).guard.lets_through)
		info.guarded = true
	if place:
		info.taken *= Errands.shielded(self, t, by)
	info.damage = Rules.mitigate(info.raw, info.armor, info.kind) * float(info.taken)
	if info.has("at_least") and t.is_player:  # you saw it coming, so armor alone does not save you
		info.damage = maxf(info.damage, t.health_max * float(info.at_least) * float(info.taken))
	# The harder a hit would be without the Barrier, the more time it takes off it.
	info.barrier = t.barrier_armor()
	if info.barrier:
		t.barrier = maxf(0.0, t.barrier - maxf(0.0, info.raw - info.armor + info.barrier) * float(GameData.routines.barrier.hit_wear))
	_pay_damage(by, t, info.damage)
	t.hp -= info.damage
	info.hp_left = maxf(0.0, t.hp)


## Every bit of health taken pays some XP, once per point of it, so a lost fight still teaches something.
func _pay_damage(by: SimActor, t: SimActor, damage: float) -> void:
	if by and by.owner_id != 0:
		by = find(by.owner_id)
	if by == null or not by.is_player or t.team == by.team:
		return
	var counted := clampf(minf(damage, t.hp), 0.0, maxf(0.0, t.health_max - t.paid_damage))
	t.paid_damage += counted
	by.xp_owed += counted * GameData.num("damage_xp_share") * 10.0 * Rules.gap_multiplier(t.enemy_rank, by.rank()) * Contracts.mod(self, "xp", 1.0) * by.perk("xp")
	if by.xp_owed >= 10.0:
		var whole := floori(by.xp_owed / 10.0) * 10
		by.xp_owed -= whole
		by.xp_dealt += whole
		_grant_xp(by, whole)


## With enough luck, a killing blow sometimes leaves you at half health in a safe place instead.
func _lucky(t: SimActor) -> bool:
	if not t.is_player or not respawn_players or t.luck < int(GameData.num("luck_needed")) or Shaft.here(self) or Locker.here(self) or rng.randf() >= GameData.num("luck_chance"):
		return false
	@warning_ignore("integer_division")
	t.luck = t.luck / 2
	_emit("quest", {"actor": t.id, "text": "Lucky! You wake up at home with half your health", "detail": "You lost nothing. Your luck is halved to %d. Beacons and quests give more" % t.luck})
	_send_back(t)
	t.hp = t.health_max * GameData.num("luck_health")
	return true


## Puts a beaten player in the safe zone, free of everything bad.
func _send_back(t: SimActor) -> void:
	t.barrier = 0.0
	t.combat_ticks = 0
	t.stun_ticks = 0
	t.sickness = 0
	t.move_dir = Vector2.ZERO
	t.echoes.clear()
	t.buffs = t.buffs.filter(func(b: Buff) -> bool: return not b.is_bad() and b.routine != "recall")
	t.touch()
	_stop_acting(t)
	if arena:
		t.pos = Road.camp(self, t) if place.get("errand", "") == "road" else arena.spawn
		t.prev_pos = t.pos


func _check_death(t: SimActor, killer: SimActor) -> void:
	if t.look in ["thief", "gardener"] and t.hp <= 0.0:
		t.hp = 1.0  # one gives up instead, the other can't be beaten
	if t.hp > 0.0 or not t.alive or (place and Errands.spared(self, t, killer)) or _lucky(t):
		return
	t.hp = 0.0
	t.deaths += 1
	@warning_ignore("integer_division")
	var lost := Rules.death_loss(t.xp_total / 10, t.rank()) if t.is_player and not Shaft.here(self) else 0
	_emit("death", {"actor": t.id, "name": t.display_name, "killer": killer.display_name, "is_player": t.is_player, "lost": lost, "gone": lost > 0 and not t.body.is_empty()})
	if t.is_player and respawn_players:
		var free := mini(t.xp_free, lost * 10)
		t.xp_total -= lost * 10
		t.xp_free -= free
		Remains.leave(self, t, arena.spawn if Locker.here(self) and arena.no_magic.has_point(t.pos) else Site.body_spot(self, t.pos), lost * 10, free)
		_send_back(t)
		t.hp = t.health_max
		if Shaft.here(self):
			Shaft.lost(self)
		if Locker.here(self):
			Locker.lost(self, t)
		return
	t.alive = false
	killer.kills += 1
	if t.owner_id != 0:
		Drone.lost(self, t)
	if t.team == 1:
		if place:
			Errands.fell(self, t)
		_share_out(killer, t)
		if Shaft.here(self):
			Shaft.won(self, t)
		elif arena and not t.refill and (not Surge.is_guard(self, t) or rng.randf() < float(Surge.rules().guard_drops)):
			Gear.drop_from(self, t)


## The kill belongs to whoever landed it, and to their group nearby. As in the original, the XP is split evenly,
## and everyone new to this kind of enemy gets the whole first kill bonus. A friend far from your rank gets a limited share.
func _share_out(killer: SimActor, t: SimActor) -> void:
	var by := find(killer.owner_id) if killer.owner_id else killer
	if by == null or not by.is_player:
		var all := actors.filter(func(p: SimActor) -> bool: return p.is_player and p.alive) as Array[SimActor]
		for p in all:
			_reward(p, t)
		if all and arena and not Shaft.here(self):
			Gear.pay_for(self, t, all[0], all)
		return
	var mates := group_of(by, GameData.num("group_reach"))
	if Site.is_boss(self, t):
		mates = [by]  # you did that alone
	if place.has("nodes"):
		Surge.on_kill(self, mates, t)
	for p in mates:
		var most := INF
		if absi(p.rank() - by.rank()) > int(GameData.num("group_ranks_apart")):
			most = maxf(30.0, p.xp_total / 100.0)
		_reward(p, t, 1.0 / mates.size(), most)
	if arena and not Shaft.here(self):  # the Shaft pays for each depth
		Gear.pay_for(self, t, by, mates)


func _reward(p: SimActor, t: SimActor, share := 1.0, most := INF) -> void:
	var tenths := Rules.kill_xp_tenths(ActorFactory.worth(t), ActorFactory.pay(t), t.enemy_rank, p.rank())
	# Every place has kinds of its own, and in the Dim Blocks every rank is one. A name or a key does not make someone a new kind of enemy.
	var kind := Folk.kind(t)
	# Under the ward the quest is the bonus for its boss, so nobody is paid twice.
	# A contract borrows its enemies from everywhere, so meeting one there neither pays the bonus nor uses it up. The Shaft pays for each new depth instead.
	var paid := arena != null and (arena.map_id == Contracts.MAP or Shaft.here(self) or t.tier == "boss" and arena.data.has("inside"))
	var first := not p.known_kinds.has(kind) and tenths > 0 and not paid
	if first:
		p.known_kinds[kind] = true
		tenths *= int(GameData.num("first_kill_multiplier"))
	elif tenths > 0 and share < 1.0:
		tenths = maxi(10, Rules.whole_xp(minf(tenths * share, most)))
	# So many guards stand so close together in the Dim Blocks that each pays less. The surge makes up for it.
	var guard := (Surge.is_guard(self, t) or t.refill) and not first
	if guard and tenths > 0:
		tenths = maxi(10, Rules.whole_xp(tenths * float(Surge.rules().guard_xp)))
	tenths = Rules.whole_xp(tenths * Contracts.mod(self, "xp", 1.0) * p.perk("xp"))
	_emit("xp", {"tenths": tenths, "name": "%s %s" % [GameData.rank_names[t.enemy_rank], t.display_name] if Folk.has_ranks(t) else t.display_name, "multiplier": Rules.gap_multiplier(t.enemy_rank, p.rank()), "first": first, "share": share, "actor": p.id, "guard": guard, "dealt": p.xp_dealt})
	p.xp_dealt = 0
	_grant_xp(p, tenths)
	Quests.on_kill(self, p, t)
	Vault.on_kill(self, p, t)
	Gates.on_kill(self, p, t)
	Strikes.on_kill(self, p, t)
	if t.tier == "boss":
		Descent.on_boss(self, p)


func _stop_acting(a: SimActor) -> void:
	a.answering = false
	a.attacking = false
	a.attack_progress = 0.0
	a.target_id = 0
	_drop_cast(a)
	Spells.stop(a)
	a.dash_target = 0


func _grant_xp(a: SimActor, tenths: int) -> void:
	var before := a.rank()
	a.xp_total += tenths
	a.xp_free += tenths
	if a.rank() > before:
		var old := Vector2(a.health_max, a.charge_max)
		a.touch()
		a.hp += a.health_max - old.x
		a.charge += a.charge_max - old.y
		_emit("promotion", {"rank": a.rank(), "actor": a.id, "name": a.display_name})


# --- Routines ---------------------------------------------------------------

func _request_cast(a: SimActor, routine: String, target: SimActor) -> void:
	if Spells.holds(self, a, routine, target):
		return
	if Spells.takes_time(self, a, routine, target):
		Spells.ask(self, a, routine, target)
		return
	var ready := not a.cooldowns.has(routine)
	cast_now(a, routine, target)
	if a.is_player and ready and a.cooldowns.has(routine) and GameData.routines[routine].has("endurance"):
		a.move_wait = GameData.ticks(GameData.num("move_pause"))


func cast_now(a: SimActor, routine: String, target: SimActor) -> void:
	if not GameData.routines.has(routine) or not a.can_use(routine):
		_reject(a, "%s is not learned yet" % GameData.stat_name(routine))
		return
	if a.stun_ticks > 0:
		_reject(a, "Stunned")
		return
	if GameData.routines[routine].kind == "sweep":
		_cast_sweep(a)
		return
	match str(GameData.routines[routine].kind):
		"shout":
			_cast_shout(a, routine)
			return
		"sneak":
			_toggle_sneak(a)
			return
		"rally":
			Paths.rally(self, a)
			return
		"drone":
			Drone.use(self, a, target)
			return
		"purge":
			Moves.purge(self, a, target)
			return
		"recall":
			Moves.recall(self, a)
			return
		"taunt":
			Signature.taunt(self, a)
			return
	if target == null or not target.alive:
		_reject(a, "No target")
		return
	match GameData.routines[routine].kind:
		"buff":
			_cast_buff(a, routine, target)
		"mend":
			_cast_buff(a, routine, target)
		"barrier":
			_cast_barrier(a)
		"rush", "breach":
			_cast_rush(a, target, routine)
		"toxin":
			Signature.toxin(self, a, target)
		"rend":
			Paths.rend(self, a, target)
		"strike":
			Moves.sunder(self, a, target)
		"debuff":
			var reason := hex_blocked(a, target, routine)
			if reason != "":
				_reject(a, reason)
			else:
				_land_hex(a, target, routine)
		"blast":
			if target.team == a.team:
				_reject(a, "Spike needs an enemy target")
			else:
				_cast_blast(a, target)


func _cast_buff(a: SimActor, routine: String, target: SimActor) -> void:
	if routine == "lamp" and target == a and a.find_buff("lamp"):
		a.buffs.erase(a.find_buff("lamp"))  # the same key puts it out again, for free
		a.touch()
		_emit("buff_end", {"target": a.display_name, "routine": "lamp"})
		return
	if GameData.routines[routine].has("self"):
		target = a
	if target.team != a.team:
		_reject(a, "That only works on allies")
		return
	if a.pos.distance_to(target.pos) > GameData.num("friendly_cast_range") or (place and Site.barred(self, a, target)):
		_reject(a, "Out of range")
		return
	if a.cooldowns.has(routine):
		_reject(a, "%s is recharging" % GameData.stat_name(routine))
		return
	var cost := a.charge_cost(routine)
	if a.charge < cost:
		_reject(a, "Not enough Charge for " + GameData.stat_name(routine))
		return
	var power := a.cast_power(routine)
	if _takes(a, target, routine, power) and Spells.fizzles(self, a, routine):
		a.charge -= cost
	elif _apply_core(a, target, routine, power):  # only on the one you chose
		a.charge -= cost
		if GameData.routines[routine].has("cooldown"):
			a.cooldowns[routine] = a.recharge(GameData.routines[routine].cooldown)
	else:
		var instant := routine == "mend" and not a.mend_as_regen
		if instant and target.hp < target.health_max:
			_reject(a, "%s already healing over time" % ("You are" if target == a else target.display_name + " is"))
		else:
			_reject(a, "Nothing to heal" if instant else "A stronger %s is already active" % GameData.stat_name(routine))


## Whether there is any point in casting this on someone, so a pointless cast costs nothing.
func _takes(source: SimActor, target: SimActor, routine: String, power: int) -> bool:
	var old := target.find_buff(routine)
	if routine == "mend":
		return source.mend_as_regen or (old == null and target.hp < target.health_max)
	return old == null or old.power <= mini(power, target.spell_cap(source == target)) or old.ticks_left <= GameData.ticks(GameData.num("buff_last_part"))


func _apply_core(source: SimActor, target: SimActor, routine: String, power: int) -> bool:
	return apply_mend(source, target, power) if routine == "mend" else apply_buff(source, target, routine, power)


## Checks shared by Rush and Sweep, then pays for the move.
func _pay_move(a: SimActor, routine: String) -> bool:
	var def: Dictionary = GameData.routines[routine]
	if a.cooldowns.has(routine):
		_reject(a, "%s is recharging" % routine.capitalize())
	elif a.endurance < float(def.endurance):
		_reject(a, "Not enough endurance for " + routine.capitalize())
	else:
		a.endurance -= float(def.endurance)
		a.cooldowns[routine] = a.recharge(float(def.cooldown) * a.path_mod(routine + "_cooldown", 1.0))
		return true
	return false


## Hits every enemy around the fighter, each with its own roll.
func _cast_sweep(a: SimActor) -> void:
	var def: Dictionary = GameData.routines.sweep
	if arena and arena.is_safe(a.pos):
		_reject(a, "No fighting through the safe zone")
		return
	if not _pay_move(a, "sweep"):
		return
	_emit("sweep", {"actor": a.id, "radius": def.radius})
	var struck: Array[SimActor] = []
	for o in actors:
		if o.alive and o.team != a.team and blocked_reason(a, o, def.radius) == "":
			struck.append(o)
	for o in struck:
		_weapon_attack(a, o, a.skill_total("sweep"), def.damage, "Sweep")


## Leaps to the target, over low cover, then strikes and stuns it.
func _cast_rush(a: SimActor, t: SimActor, move := "rush") -> void:
	var def: Dictionary = GameData.routines[move]
	if t.team == a.team:
		_reject(a, "%s needs an enemy target" % GameData.stat_name(move))
		return
	var reason := blocked_reason(a, t, def.range)
	if reason != "":
		_reject(a, reason)
		return
	if not _pay_move(a, move):
		return
	if move == "breach":
		Signature.burst(self, a)
	a.dash_move = move
	a.dash_target = t.id
	a.dash_ticks = ceili(def.range / def.speed * TICKS_PER_SECOND) + 2
	a.target_id = t.id
	_emit("rush", {"actor": a.id, "target": t.id})


func _update_dash(a: SimActor) -> void:
	var def: Dictionary = GameData.routines[a.dash_move]
	var t := find(a.dash_target)
	a.dash_ticks -= 1
	a.moving = true
	if t == null or not t.alive or a.dash_ticks <= 0:
		a.dash_target = 0
	else:
		var gap := a.pos.distance_to(t.pos)
		var stop := a.reach() * 0.7
		var dir := (t.pos - a.pos).normalized()
		a.facing = dir if dir != Vector2.ZERO else a.facing
		a.pos += dir * clampf(gap - stop, 0.0, def.speed * DT)
		if a.pos.distance_to(t.pos) <= stop + 0.05:
			a.dash_target = 0
			_stun(t, def.stun)
			t.attack_progress = 0.0
			if a.dash_move == "breach":
				Signature.burst(self, a)
			else:
				_weapon_attack(a, t, a.attack_total(), 1.0, "Rush")
	if a.dash_target == 0 and arena:
		a.pos = arena.resolve(a.pos, GameData.num("actor_radius"), false)


## At once or over time is a choice you make before you head out.
func can_switch_mend(a: SimActor) -> bool:
	return arena == null or arena.is_safe(a.pos)


## Heals at once, or a little less in total over time, never both on the same person. Only instant heals cause
## sickness, but it weakens the slow kind too. How good a caster you are counts on others, and on yourself for the slow kind.
func apply_mend(source: SimActor, target: SimActor, power: int) -> bool:
	var def: Dictionary = GameData.routines.mend
	if source.is_player and (source != target or source.mend_as_regen):
		power = floori(power * source.cast_share() + 0.0001)
	var used := mini(power, target.spell_cap(source == target))
	var share: float = 1.0 - def.sickness_step * target.sickness
	var extra := source.path_mod("mend_power", 1.0)
	var amount: float = def.regen_per_power * used * share * extra
	if source.mend_as_regen:
		var b := Buff.make("mend", source.id, used)
		b.heal_per_second = amount / def.duration
		var old := target.find_buff("mend")
		if old:
			if old.heal_per_second > b.heal_per_second + 0.0001:
				return false
			target.buffs.erase(old)
		target.buffs.append(b)
	else:
		if target.hp >= target.health_max or target.find_buff("mend"):
			return false
		amount = def.heal_per_power * used * share * extra
		target.sickness = mini(target.sickness + 1, int(def.sickness_max))
		target.sickness_ticks = GameData.ticks(def.sickness_time)
		target.hp = minf(target.health_max, target.hp + amount)
	_emit("mend", {"target_name": target.display_name, "amount": amount, "power": used, "share": share,
		"caster": source.id, "for": target.id, "asked": power, "over_time": source.mend_as_regen, "duration": def.duration, "per_power": def.regen_per_power if source.mend_as_regen else def.heal_per_power})
	return true


## Returns false when a stronger buff of the same kind is already on the target.
func apply_buff(source: SimActor, target: SimActor, routine: String, power: int, ghost := false) -> bool:
	var limit := target.spell_cap(source == target and not ghost)
	var used := mini(power, limit)
	var old := target.find_buff(routine)
	if old:
		# A weaker one only takes over once the stronger is about to run out.
		if old.power > used and old.ticks_left > GameData.ticks(GameData.num("buff_last_part")):
			return false
		target.buffs.erase(old)
	var b := Buff.make(routine, source.id, used, source.origin == "paragon" and not ghost)
	target.buffs.append(b)
	target.touch()
	_emit("buff", {"source_name": source.display_name, "target_name": target.display_name, "routine": routine,
		"caster": source.id, "for": target.id, "power": used, "asked": power, "limit": limit, "mods": b.mods})
	return true


## A Barrier of a fixed strength, on anyone. False if theirs is stronger.
func raise_barrier(source: SimActor, target: SimActor, power: int) -> bool:
	var used := mini(power, target.spell_cap(false))
	var full := used * float(GameData.routines.barrier.seconds_per_power)
	if target.barrier > full:
		return false
	target.barrier = full
	_emit("barrier", {"caster": target.id, "name": target.display_name, "armor": target.barrier_armor(), "seconds": target.barrier, "power": used, "asked": power, "for": target.id})
	return true


func _cast_barrier(a: SimActor) -> void:
	var def: Dictionary = GameData.routines.barrier
	var cost := a.charge_cost("barrier")
	if a.cooldowns.has("barrier"):
		_reject(a, "Barrier is recharging")
	elif a.charge < cost:
		_reject(a, "Not enough Charge for Barrier")
	else:
		a.charge -= cost
		if Spells.fizzles(self, a, "barrier"):
			return
		a.barrier = maxf(a.barrier, a.barrier_full())
		a.cooldowns.barrier = a.recharge(def.cooldown)
		_emit("barrier", {"caster": a.id, "name": a.display_name, "armor": a.barrier_armor(), "seconds": a.barrier})


# --- Sneaking ---------------------------------------------------------------

func _toggle_sneak(a: SimActor) -> void:
	if not a.sneaking and a.combat_ticks > 0:
		_reject(a, "Not while fighting")
		return
	a.sneaking = not a.sneaking
	_emit("info", {"text": "You move quietly" if a.sneaking else "You walk normally"})


## The share of their usual range at which enemies notice a sneaking player.
func sneak_share(a: SimActor) -> float:
	var def: Dictionary = GameData.routines.sneak
	return 1.0 - lerpf(def.notice_low, def.notice_high, clampf(a.skill_total("sneak") / float(def.full_at), 0.0, 1.0))


# --- Slow, Curse and shouts -------------------------------------------------

## Why a hex cannot be cast on this target, or "".
func hex_blocked(a: SimActor, t: SimActor, routine: String) -> String:
	if t.team == a.team:
		return "%s needs an enemy target" % GameData.stat_name(routine)
	if a.cooldowns.has(routine):
		return "%s is recharging" % GameData.stat_name(routine)
	if a.charge < a.charge_cost(routine):
		return "Not enough Charge for " + GameData.stat_name(routine)
	return blocked_reason(a, t, GameData.routines[routine].range)


## As in the original: an enemy renews Slow or Curse in its last quarter (not yet from Grid Marshal up, whose monsters aren't rebuilt), and saves its Charge when the odds are poor or Immunity would leave nothing of it.
func _worth_hexing(e: SimActor, t: SimActor, hex: String) -> bool:
	var on := t.find_buff(hex)
	var def: Dictionary = GameData.routines[hex]
	if on and (e.enemy_rank >= int(GameData.num("hex_renew_below")) or on.ticks_left > GameData.ticks(float(def.duration) + on.power * float(def.get("duration_per", 0.0))) / 4.0):
		return false
	return Rules.blast_power(e.cast_power(hex), t.skill_total("immunity")) > 1 and not Rules.gives_up(hex, e.skill_total(hex), t.skill_total("resistance"))


## Players cast at once. Enemies wind up, and stunning them in time spoils it.
func _start_hex(e: SimActor, t: SimActor, routine: String) -> void:
	var def: Dictionary = GameData.routines[routine]
	e.cast_routine = routine
	e.cast_target = t.id
	e.cast_left = GameData.ticks(def.aim_time)
	_emit("hexing", {"attacker": e.id, "target": t.id, "name": e.display_name, "routine": routine, "seconds": def.aim_time})


func _land_hex(a: SimActor, t: SimActor, routine: String) -> void:
	var def: Dictionary = GameData.routines[routine]
	var cost := a.charge_cost(routine)
	a.charge -= cost
	a.cooldowns[routine] = a.recharge(def.cooldown if a.is_player else def.enemy_cooldown)
	a.acted_ticks = TICKS_PER_SECOND
	if not _weaken(a, t, routine):
		a.charge += cost * float(GameData.tuning.resist.refund)
		if not a.is_player:
			a.cooldowns[routine] = GameData.ticks(GameData.tuning.resist.enemy_retry)


## Hits everyone close by. It lands on whoever is in the open around the shouter.
func _cast_shout(a: SimActor, routine: String) -> void:
	var def: Dictionary = GameData.routines[routine]
	var cost := a.charge_cost(routine)
	if arena and arena.is_safe(a.pos):
		_reject(a, "No fighting through the safe zone")
	elif a.cooldowns.has(routine):
		_reject(a, "%s is recharging" % GameData.stat_name(routine))
	elif a.charge < cost:
		_reject(a, "Not enough Charge for " + GameData.stat_name(routine))
	elif a.endurance < a.endurance_cost(routine):
		_reject(a, "Not enough endurance for " + GameData.stat_name(routine))
	else:
		a.charge -= cost
		a.endurance -= a.endurance_cost(routine)
		a.cooldowns[routine] = a.recharge(a.cooldown_of(routine))
		a.acted_ticks = TICKS_PER_SECOND
		var reach := a.shout_reach(routine)
		_emit("shout", {"actor": a.id, "radius": reach, "routine": routine})
		for o in actors:
			if o.alive and o.team != a.team and blocked_reason(a, o, reach) == "":
				_weaken(a, o, routine)


## FULL lands as it should, WEAK with less than half its power, FAILS not at all.
enum Lands { FULL, WEAK, FAILS }


## Rolls against Resistance. As in the original, an enemy only dampens a player's Slow, Curse or Toxin, but can shake off a shout.
## Either way the target knows who tried.
func resist_roll(a: SimActor, t: SimActor, routine: String) -> Lands:
	if t.buffs.any(func(b: Buff) -> bool: return routine in b.blocks):
		_emit("kept_off", {"target": t.id, "text": "Dispel keeps %s off %s" % [GameData.stat_name(routine), t.display_name]})
		_mark_combat(a, t)
		_wake(t, a)
		return Lands.FAILS
	var def: Dictionary = GameData.tuning.resist
	if not def.ease.has(routine):
		return Lands.FULL
	var shout: bool = GameData.routines[routine].kind in ["shout", "strike"]  # whatever costs endurance instead of Charge
	var easy := float(def.ease[routine]) + (float(def.shout_edge) if shout and not t.is_player else 0.0)
	var against := float(def.to_enemy if a.is_player and not t.is_player else def.to_player if t.is_player and not a.is_player else def.to_other)
	var chance := Rules.land_percent(easy, a.skill_total(routine), t.skill_total("resistance"), against, a.is_player)
	if rng.randf() * 100.0 < chance:
		return Lands.WEAK if t.is_player and not shout and t.skill_total("resistance") >= a.skill_total(routine) else Lands.FULL
	if a.is_player and not t.is_player and not shout:
		return Lands.WEAK
	_mark_combat(a, t)
	_emit("resisted", {"attacker": a.id, "target": t.id, "attacker_name": a.display_name, "target_name": t.display_name, "routine": routine,
		"total": a.skill_total(routine), "resistance": t.skill_total("resistance"), "ease": easy, "against": against, "chance": chance})
	_wake(t, a)
	return Lands.FAILS


## The power left of something that landed badly. Wits help the caster and the target.
func dampened(a: SimActor, t: SimActor, power: int) -> int:
	return maxi(1, floori((power - (power * (t.attribute_total("wits") - a.attribute_total("wits")) / 500.0 + t.skill_total("resistance") / 20.0)) / 2.0))


## Resistance decides whether it lands, and half of Immunity comes off its power. The strongest of a kind stays, and never adds up.
func _weaken(a: SimActor, t: SimActor, routine: String) -> bool:
	var lands := resist_roll(a, t, routine)
	if lands == Lands.FAILS:
		return false
	_mark_combat(a, t)
	var total := a.cast_power(routine)
	var old := t.find_buff(routine)
	if old:  # lifted first, so a Curse can't make the next one stronger
		t.buffs.erase(old)
		t.touch()
	var immunity := t.skill_total("immunity")
	var power := Rules.blast_power(total, immunity)
	if lands == Lands.WEAK:
		power = dampened(a, t, power)
	var def: Dictionary = GameData.routines[routine]
	var b := Buff.make(routine, a.id, power, false, a.origin if a.is_player else "enemy")
	if def.has("stun"):
		_stun(t, float(def.stun) + power * float(def.stun_per))
	if old:
		b.power = maxi(b.power, old.power)
		b.mods = old.mods if old.power == b.power else b.mods
	t.buffs.append(b)
	t.touch()
	_emit("weaken", {"attacker": a.id, "target": t.id, "attacker_name": a.display_name, "target_name": t.display_name, "routine": routine,
		"total": total, "immunity": immunity, "power": b.power, "mods": b.mods, "weak": lands == Lands.WEAK, "seconds": roundi(b.ticks_left * DT)})
	_wake(t, a)
	return true


func blast_cost(a: SimActor) -> float:
	return a.charge_cost("blast")


## Why Blast cannot be fired, or "".
func blast_blocked(a: SimActor, t: SimActor) -> String:
	if not a.has_gun():
		return "Spike needs a two-hander, or a jack in the off hand slot" if a.origin == "paragon" else "Spike needs a jack, in the off hand slot"
	if a.cooldowns.has("blast"):
		return "Spike is recharging"
	if a.charge < blast_cost(a):
		return "Not enough Charge for Spike"
	return blocked_reason(a, t, GameData.routines.blast.range)


## Players fire at once. Enemies aim first, so you can see it coming.
func _cast_blast(a: SimActor, t: SimActor) -> void:
	var reason := blast_blocked(a, t)
	if reason != "":
		_reject(a, reason)
	elif a.is_player:
		_land_blast(a, t)
	else:
		a.cast_routine = "blast"
		a.cast_target = t.id
		a.cast_left = GameData.ticks(GameData.routines.blast.aim_time)
		_emit("aim", {"attacker": a.id, "target": t.id})


## Enemy attacks that you can see coming: aimed Blasts and ground slams.
func _update_wind_up(a: SimActor) -> void:
	if a.cast_routine == "":
		return
	a.cast_left -= 1
	if a.cast_left > 0:
		return
	var routine := a.cast_routine
	a.cast_routine = ""
	if routine == "slam":
		_land_slam(a)
		return
	if routine == "wide":
		Fighters.land_wide(self, a)
		return
	if routine == "charge":
		Fighters.start_charge(a)
		return
	if routine == "dive":
		Fighters.land_dive(self, a)
		return
	var t := find(a.cast_target)
	if t == null or not t.alive:
		return
	if routine != "blast":
		if hex_blocked(a, t, routine) == "":
			_land_hex(a, t, routine)
	elif blast_blocked(a, t) == "":
		_land_blast(a, t)


## Hits everyone still standing in the marked circle.
func _land_slam(a: SimActor) -> void:
	var def: Dictionary = GameData.routines.slam
	Fighters.space_out(a, "slam")
	a.attack_progress = minf(a.attack_progress, 0.4)
	_emit("slam", {"actor": a.id, "radius": def.radius})
	for o in actors.duplicate():
		if o.alive and o.team != a.team and o.pos.distance_to(a.pos) <= float(def.radius) and arena.sees(a.pos, o.pos):
			_mark_combat(a, o)
			var info := {"attacker": a.id, "target": o.id, "attacker_name": a.display_name, "target_name": o.display_name, "hit": true,
				"weapon": a.heavy_value(), "multiplier": def.damage, "base": a.heavy_value() * float(def.damage), "label": "Slam", "at_least": def.health}
			_roll_damage(o, info)
			Gear.wear_from_hit(self, a, o, info, false)
			_emit("slam_hit", info)
			_check_death(o, a)


func _land_blast(a: SimActor, t: SimActor) -> void:
	var def: Dictionary = GameData.routines.blast
	var total := a.blast_total()
	var cost := blast_cost(a)
	a.charge -= cost
	if Spells.fizzles(self, a, "blast"):
		return
	a.cooldowns.blast = a.recharge(float(def.cooldown) * a.path_mod("blast_cooldown", 1.0))
	a.acted_ticks = TICKS_PER_SECOND
	a.flash_ticks = GameData.ticks(GameData.num("muzzle_flash_time"))
	var struck: Array[SimActor] = [t]
	for o in actors:
		if o != t and o.alive and o.team == t.team and not Fighters.NOT_NOW.has(o.habit) and o.pos.distance_to(t.pos) <= float(def.splash_radius) * a.path_mod("blast_radius", 1.0) \
				and (arena == null or (arena.sees(t.pos, o.pos) and not arena.is_safe(o.pos))):
			struck.append(o)
	if a.team == 1:
		t.shot_wait = GameData.ticks(GameData.tuning.resist.turn)
	for o in struck:
		_mark_combat(a, o)
		var cover := in_cover(a, o)
		var share: float = (1.0 if o == t else a.path_mod("blast_splash", float(def.splash_share))) * (float(def.cover_share) if cover else 1.0)
		var immunity := o.skill_total("immunity")
		var power := Rules.blast_power(total, immunity)
		var info := {"attacker": a.id, "target": o.id, "attacker_name": a.display_name, "target_name": o.display_name,
			"total": total, "immunity": immunity, "power": power, "share": share, "splash": o != t, "cover": cover, "hit": true,
			"base": def.damage_per_power * power * share * a.blast_share(), "drone_out": a.drone_out, "cost": cost, "kind": "shot", "spike": a.spikes(), "first": t.id}
		_roll_damage(o, info)
		Gear.wear_from_hit(self, a, o, info, false)
		_emit("blast", info)
		_wake(o, a)
		_check_death(o, a)

# --- Enemy minds ------------------------------------------------------------

func _wake(t: SimActor, by: SimActor) -> void:
	if t.team != 1:
		return  # players and drones decide for themselves
	if place.has("dressed"):
		Chores.unmask(self, by)
	if not Drone.keeps_quiet(self, by):
		_turn_to(t, by)
	if place and t.mind == SimActor.Mind.ERRAND:
		Errands.struck(self, t, by)
	if not t.mind in [SimActor.Mind.NONE, SimActor.Mind.CHASE, SimActor.Mind.ERRAND] and arena:
		_notice(t, by)


## An enemy turns on whoever hurts it from closer than the one it was after. That is how someone holds the front.
func _turn_to(t: SimActor, by: SimActor) -> void:
	by = _blames(t, by)
	if t.mind != SimActor.Mind.CHASE or t.target_id == by.id or t.cast_routine != "":
		return
	var now := find(t.target_id)
	if now and now.alive and (now.find_buff("taunt") or t.pos.distance_to(now.pos) <= t.pos.distance_to(by.pos) + GameData.num("turn_margin")):
		return
	t.target_id = by.id
	t.path.clear()
	t.lost_ticks = 0


## The Gatekeeper goes for whoever built the drone, not for the drone.
func _blames(e: SimActor, by: SimActor) -> SimActor:
	var owner := find(by.owner_id) if e.waits else null
	return owner if owner and owner.alive else by


## Someone else worth fighting when its target falls.
func _next_foe(e: SimActor) -> SimActor:
	var best: SimActor = null
	for o in actors:
		if o.alive and o.team != e.team and _blames(e, o) == o and not arena.is_safe(o.pos) and o.pos.distance_to(e.pos) <= GameData.num("notice_range") and arena.sees(e.pos, o.pos) \
				and (best == null or o.pos.distance_squared_to(e.pos) < best.pos.distance_squared_to(e.pos)):
			best = o
	return best


## Wakes an enemy and the packmates who can see it. A boss only joins when it notices you itself.
func _notice(e: SimActor, p: SimActor) -> void:
	p = _blames(e, p)
	if e.tier == "boss" or e.look:
		Entrances.start(self, e, p)
	_emit("notice", {"actor": e.id, "name": e.display_name})
	for o in actors:
		if o.alive and o.team == e.team and not o.mind in [SimActor.Mind.CHASE, SimActor.Mind.ERRAND] and (o == e or
				(o.tier != "boss" and not o.statue and o.ignore_ticks == 0 and o.pos.distance_to(e.pos) <= GameData.num("pack_alert_range") and arena.sees(o.pos, e.pos))):
			o.mind = SimActor.Mind.CHASE
			o.target_id = p.id
			o.path.clear()
			o.lost_ticks = 0


func _notices(e: SimActor, p: SimActor) -> bool:
	if ActorFactory.leaves_alone(e, p) or Chores.fooled(self, e, p):
		return false
	var reach := GameData.num("notice_range")
	if p.buff_sum("light_radius") > 0:
		reach *= GameData.num("notice_lamp_multiplier")
	if e.statue:
		reach = 0.0 if e.statue == "asleep" else GameData.num("statue_range")
	var to := p.pos - e.pos
	# With the lights on, everything in the room sees you.
	if place and Butcher.is_lit(self, p.pos) and Butcher.is_lit(self, e.pos) and to.length() <= float(Errands.rules("butcher").lit_notice) and arena.sees(e.pos, p.pos):
		return true
	if p.sneaking:
		reach *= sneak_share(p)
	reach *= float(p.pace_now().notice)
	if e.facing.dot(to.normalized()) < 0.0:
		reach *= GameData.num("notice_rear_share")
	return to.length() <= reach and not arena.is_safe(p.pos) and arena.sees(e.pos, p.pos) and not (Errands.kind(self) == "surge" and Surge.is_away(self, e, p))


func _think(e: SimActor) -> void:
	if e.mind == SimActor.Mind.FOLLOW:
		Drone.think(self, e)
		return
	if e.mind == SimActor.Mind.ERRAND:
		Errands.think(self, e)
		_follow_path(e)
		return
	e.ignore_ticks = maxi(0, e.ignore_ticks - 1)
	if e.mind == SimActor.Mind.CHASE:
		e.statue = ""
		_chase(e)
	else:
		if not e.waits and e.ignore_ticks == 0 and (tick + e.id) % 4 == 0:
			for p in actors:
				if p.is_player and p.alive and _notices(e, p):
					_notice(e, p)
					return
		if e.path.is_empty():
			e.mind = SimActor.Mind.WANDER
			if e.waits or e.statue:
				return
			if e.wards and (tick + e.id) % 200 == 0:
				ActorFactory.ward_up(e)
			e.wait_ticks -= 1
			if e.wait_ticks <= 0:
				e.wait_ticks = GameData.ticks(rng.randf_range(GameData.num("wander_pause_min"), GameData.num("wander_pause_max")))
				var r := GameData.num("wander_radius")
				var goal := e.home + Vector2(rng.randf_range(-r, r), rng.randf_range(-r, r))
				if e.patrols and rng.randf() < 0.7:
					goal = _patrol_stop(e)
				e.path = arena.find_path(e.pos, goal)
	_follow_path(e)


## Patrols walk between their own room and others nearby.
func _patrol_stop(e: SimActor) -> Vector2:
	var stops: Array[Vector2] = [e.home]
	for s in arena.spawns:
		if s.tier != "boss" and s.pos.distance_to(e.home) <= float(GameData.enemies.patrol.range):
			stops.append(s.pos)
	return stops[rng.randi_range(0, stops.size() - 1)]


## Whoever you pull stays on you, however far you run, until it hasn't seen you for 30 seconds, as in the original. It gives up
## much sooner where it can't follow. The guards of the Dims never follow anyone into the hall of another rank.
func _lets_go(e: SimActor, t: SimActor) -> bool:
	if Errands.kind(self) == "surge" and Surge.is_away(self, e, t):
		return true
	if e.lost_ticks <= GameData.ticks(GameData.num("lose_reach_time")):
		return false
	return e.lost_ticks > GameData.ticks(GameData.num("lose_sight_time")) or e.path.is_empty() or e.path[-1].distance_to(t.pos) > 3.0


func _chase(e: SimActor) -> void:
	var t := find(e.target_id)
	if t == null or not t.alive:
		t = _next_foe(e)
		e.target_id = t.id if t else 0
	var in_sight := t != null and arena.sees(e.pos, t.pos)
	e.lost_ticks = 0 if in_sight else e.lost_ticks + 1
	if t == null or not t.alive or arena.is_safe(t.pos) or _lets_go(e, t):
		if t and Errands.kind(self) == "surge":
			Surge.let_go(self, t)
		_stop_acting(e)
		if e.habit == "charge":
			e.habit = ""
		e.mind = SimActor.Mind.RETURN
		e.ignore_ticks = GameData.ticks(GameData.num("return_ignore_time"))
		e.path = arena.find_path(e.pos, Surge.stroll(self, e, t.pos) if t and Errands.kind(self) == "surge" else e.home)
		_emit("give_up", {"actor": e.id, "name": e.display_name})
		return
	var held := e.attacking  # it already has one of the places around you
	e.attacking = true
	_mark_combat(e, t)
	if e.tier == "boss" and arena.data.has("acts"):
		Acts.check(self, e)
	if e.cast_routine != "" or (e.look and Fighters.act(self, e, t)):
		return
	if not e.has_gun() and _is_full(e, t, held):
		_stand_back(e, t)
		return
	var gap := e.pos.distance_to(t.pos)
	if gap <= float(GameData.routines.slam.radius) * 0.8 and GameData.enemies.tiers.get(e.tier, {}).has("slam") and not e.cooldowns.has("slam"):
		e.cast_routine = "slam"
		e.cast_left = GameData.ticks(GameData.routines.slam.wind_up)
		e.cooldowns.slam = GameData.ticks(GameData.routines.slam.cooldown)
		e.path.clear()
		_emit("wind_up", {"actor": e.id, "radius": GameData.routines.slam.radius, "seconds": GameData.routines.slam.wind_up})
		return
	if in_sight and gap <= float(GameData.routines.blast.range) and e.has_gun() and Forecast.uses_blast(e, t) and blast_blocked(e, t) == "" and not _someone_casts(e, t, "blast"):
		_cast_blast(e, t)
		return
	if (e.wards or e.heals_below > 0.0) and _ward(e):
		return
	for hex: String in ["slow", "curse"]:
		if in_sight and e.knows(hex) and _worth_hexing(e, t, hex) and hex_blocked(e, t, hex) == "" and not _someone_casts(e, t, hex):
			_start_hex(e, t, hex)
			return
	_maybe_call(e, t)
	var turn := _crowding(e, t) if gap < 3.0 else 0.0
	var slot := t.pos + (e.pos - t.pos).normalized().rotated(turn) * e.reach() * 0.8
	if absf(turn) > 0.1 and arena.walkable(e.pos, slot, true):
		e.path = [slot]
	elif gap <= e.reach() * 0.85:
		e.path.clear()
	elif arena.walkable(e.pos, t.pos, true):
		e.path = [t.pos]
	elif (tick + e.id) % 4 == 0 or e.path.is_empty():
		e.path = arena.find_path(e.pos, t.pos)


## Enemies take turns: nobody starts what a friend is already casting at the same person. After a shot they also wait a moment.
func _someone_casts(e: SimActor, t: SimActor, routine: String) -> bool:
	if routine == "blast" and t.shot_wait > 0:
		return true
	return actors.any(func(o: SimActor) -> bool: return o != e and o.alive and o.team == e.team and o.cast_routine == routine and o.cast_target == t.id)


## Some protect themselves as well as any player: one routine every two seconds, while their Charge lasts.
func _ward(e: SimActor) -> bool:
	if e.cooldowns.has("ward"):
		return false
	var next := ""
	if e.hp < e.health_max * e.heals_below and e.knows("mend") and e.sickness < int(GameData.routines.mend.sickness_max) and e.charge >= e.charge_cost("mend"):
		next = "mend"
	for routine: String in e.wards:
		if next == "" and e.charge >= e.charge_cost(routine) and (e.barrier <= 0.0 if routine == "barrier" else e.find_buff(routine) == null):
			next = routine
	if next == "":
		return false
	e.cooldowns.ward = GameData.ticks(2.0)
	e.charge -= e.charge_cost(next)
	if next == "barrier":
		e.barrier = e.barrier_full()
		_emit("barrier", {"caster": e.id, "name": e.display_name, "armor": e.barrier_armor(), "seconds": e.barrier})
	else:
		_apply_core(e, e, next, e.cast_power(next))
	return true


## A hurt enemy may shout once. The nearest idle ones in earshot come running.
func _maybe_call(e: SimActor, t: SimActor) -> void:
	var help: Dictionary = GameData.enemies.help
	if e.called or arena.spawns.is_empty() or not e.tier in help.tiers or e.rank() < int(help.from_rank) or e.hp > e.health_max * float(help.below_health):
		return
	var near: Array[SimActor] = []
	for o in actors:
		if o != e and o.alive and o.team == e.team and not o.waits and not o.statue and o.mind in [SimActor.Mind.WANDER, SimActor.Mind.RETURN] and o.tier != "boss" and o.pos.distance_to(e.pos) <= float(help.range):
			near.append(o)
	if near.is_empty():
		return  # nobody shouts to an empty room
	e.called = true
	if rng.randf() >= float(help.chance) or Contracts.mod(self, "no_help", 0.0) > 0.0:
		return
	near.sort_custom(func(x: SimActor, y: SimActor) -> bool: return x.pos.distance_squared_to(e.pos) < y.pos.distance_squared_to(e.pos))
	for o in near.slice(0, int(help.most)):
		o.mind = SimActor.Mind.CHASE
		o.target_id = t.id
		o.path.clear()
		o.lost_ticks = 0
		o.ignore_ticks = 0
	_emit("call", {"actor": e.id, "name": e.display_name, "count": mini(near.size(), int(help.most))})


## Only so many can fight one person hand to hand. Whoever has a place keeps it while close, so nobody swaps out just
## because you moved. The nearest ones get the rest; a boss always finds one.
func _is_full(e: SimActor, t: SimActor, held: bool) -> bool:
	if e.tier == "boss":
		return false
	var keeps := GameData.num("melee_wait") ** 2
	var gap := e.pos.distance_squared_to(t.pos) - (1000.0 if held and e.pos.distance_squared_to(t.pos) < keeps else 0.0)
	var ahead := 0
	for o in actors:
		if o == e or not o.alive or o.team != e.team or o.mind != SimActor.Mind.CHASE or o.target_id != t.id or o.has_gun():
			continue
		var theirs := o.pos.distance_squared_to(t.pos)
		theirs -= 1000.0 if o.attacking and theirs < keeps else 0.0
		if o.tier == "boss" or theirs < gap or (theirs == gap and o.id < e.id):
			ahead += 1
	return ahead >= int(GameData.num("melee_most"))


## The rest keep a few steps away and move in as soon as a place opens up.
func _stand_back(e: SimActor, t: SimActor) -> void:
	e.attacking = false
	var room := GameData.num("melee_wait")
	var gap := e.pos.distance_to(t.pos)
	if gap > room + 0.8 or not arena.sees(e.pos, t.pos):
		if (tick + e.id) % 4 == 0 or e.path.is_empty():
			e.path = arena.find_path(e.pos, t.pos)
		return
	e.path.clear()
	if gap < room - 0.4:
		var back := t.pos + (e.pos - t.pos).normalized() * room
		if arena.walkable(e.pos, back, true):
			e.path = [back]


## How far (radians) a melee enemy should shift around its target to give packmates room.
func _crowding(e: SimActor, t: SimActor) -> float:
	var room := deg_to_rad(GameData.num("surround_angle"))
	var turn := 0.0
	for o in actors:
		if o == e or not o.alive or o.team != e.team or o.pos.distance_to(t.pos) > 3.0:
			continue
		var apart := (o.pos - t.pos).angle_to(e.pos - t.pos)
		if absf(apart) < room:
			var side := signf(apart) if absf(apart) > 0.01 else signf(float(e.id - o.id))
			turn += side * (room - absf(apart))  # the whole way: they push each other round until the ring is even
	return clampf(turn, -room, room)


func _follow_path(e: SimActor) -> void:
	while e.path and e.pos.distance_to(e.path[0]) < 0.25:
		e.path.pop_front()
	if e.mind != SimActor.Mind.CHASE and e.path.size() > 1 and e.pos.distance_to(e.path[0]) < 1.5 and arena.walkable(e.pos, e.path[1], true):
		e.path.pop_front()  # a group on one path would push each other off this very point forever
	e.move_dir = (e.path[0] - e.pos).normalized() if e.path else Vector2.ZERO


# --- Spawning ---------------------------------------------------------------

func _spawn_group(tier: String, rank: int, count: int, style := "melee") -> void:
	if arena == null:
		return
	var avoid: Array[Vector2] = []
	for a in actors:
		if a.is_player:
			avoid.append(a.pos)
	var spot := Vector2(12, -12)
	for attempt in 40:
		var p := Vector2(rng.randf_range(-17, 17), rng.randf_range(-17, 17))
		var clear := arena.is_open(arena.cell(p)) and p.distance_to(arena.safe_zone.get_center()) > GameData.num("spawn_min_distance")
		for q in avoid:
			clear = clear and p.distance_to(q) > GameData.num("spawn_min_distance")
		if clear:
			spot = p
			break
	_place_group(tier, rank, count, style, spot)
	_emit("info", {"text": "%d x %s %s somewhere in the dark" % [count, GameData.rank_names[rank], GameData.enemies.tiers[tier].name]})


## Puts a group around a spot and returns their ids.
func _place_group(tier: String, rank: int, count: int, style: String, spot: Vector2, named := "", crew := "") -> Array[int]:
	var ids: Array[int] = []
	for i in count:
		var offset := Vector2.ZERO if i == 0 else Vector2(1.5, 0).rotated(TAU * i / count)
		# Mixed groups are melee, with one gunner now and then.
		var gun := style == "guns" or (style == "mixed" and i == count - 1 and rank >= int(GameData.enemies.gunners_from) and rng.randf() < GameData.num("gunner_chance"))
		var e := add(ActorFactory.enemy(tier, rank, gun, rng, Folk.breed(arena, tier)), Arena.center(arena.nearest_open(spot + offset)))
		e.facing = Vector2.RIGHT.rotated(rng.randf() * TAU)
		Folk.settle(e, Folk.place_of(arena), named != "", crew)
		var variants: Dictionary = GameData.enemies.variants
		if named != "":
			e.display_name = named
		elif i == 0:
			if Contracts.mod(self, "hexers", 0.0) > 0.0:
				ActorFactory.teach_hex(e, "slow" if rng.randf() < 0.5 else "curse")
			e.patrols = count == 1 and rng.randf() < float(GameData.enemies.patrol.chance)
			if tier == "elite" and arena.data.get("errand", "") == "cleanroom":
				e.patrols = false  # a job needs this officer, so it has to be where the job is
			if rank >= int(variants.from_rank) and rng.randf() < float(variants.chance) * Contracts.mod(self, "variants", 1.0):
				ActorFactory.make_variant(e, variants.kinds.keys()[rng.randi_range(0, variants.kinds.size() - 1)])
		if contract or arena.data.has("mods"):
			Contracts.shape(self, e)
		ids.append(e.id)
	return ids

func _remove_dead() -> void:
	for i in range(actors.size() - 1, -1, -1):
		if not actors[i].alive and (actors[i].team == 1 or actors[i].owner_id != 0):
			by_id.erase(actors[i].id)
			actors.remove_at(i)


func _run_waves() -> void:
	if living_enemies() > 0 or (waves.is_empty() and not endless):
		return
	wave_timer -= 1
	if wave_timer <= 0:
		if waves.is_empty():
			_spawn_next()
		else:
			var w: Dictionary = waves.pop_front()
			_spawn_group(w.tier, int(w.rank), int(w.count))
		wave_timer = GameData.ticks(GameData.num("wave_delay"))


## The next group in a repeating cycle, matched to the highest-ranked player.
func _spawn_next() -> void:
	var rank := 0
	for a in actors:
		if a.is_player:
			rank = maxi(rank, a.rank())
	var cycle: Array = GameData.enemies.waves if rank >= 2 else GameData.enemies.recruit_waves
	var w: Dictionary = cycle[wave_number % cycle.size()]
	wave_number += 1
	_spawn_group(w.tier, clampi(rank + int(w.offset), 0, 24), int(w.count), "mixed")
