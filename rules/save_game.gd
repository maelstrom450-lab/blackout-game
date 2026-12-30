class_name SaveGame
extends RefCounted
## Turns a character into plain data and back, and keeps one file per character.

const VERSION := 17
const NUMBERS: Array[String] = ["base_health", "base_charge", "credits", "amps", "xp_total", "xp_free", "deaths", "kills", "offer_seed", "contracts_done", "depth_best", "luck", "pace"]

static var folder := "user://characters"


static func pack_actor(a: SimActor) -> Dictionary:
	var d := {"version": VERSION, "origin": a.origin, "arch": a.arch, "signature": a.signature, "name": a.display_name, "face": a.face.duplicate(), "skills": a.skills.duplicate(), "attributes": a.attributes.duplicate(),
		"hp": a.hp, "charge": a.charge, "endurance": a.endurance, "mend_as_regen": a.mend_as_regen, "drone_stance": a.drone_stance, "drone_quiet": a.drone_quiet, "drone_pull": a.drone_pull, "fight_back": a.fight_back, "known_kinds": a.known_kinds.keys(), "found": a.found.keys(), "shrines": a.shrines.keys(), "strikes": a.strikes.duplicate(true), "keys": a.keys.keys(), "opened": a.opened.keys(), "wings": a.wings.keys(), "perks": a.perks.duplicate(), "explored": _squares(a), "quests": a.quests.duplicate(), "tracked": a.tracked, "body": a.body.duplicate(), "quests_done": a.quests_done.duplicate(),
		"storage": a.storage.map(func(i: Item) -> Dictionary: return i.to_dict()), "worn": {}, "spare": {}, "second": a.second, "apart": true, "tested": a.tested, "pack": a.pack.map(func(i: Item) -> Dictionary: return i.to_dict()), "buffs": []}
	for key in NUMBERS:
		d[key] = a.get(key)
	for slot: String in a.worn:
		d.worn[slot] = (a.worn[slot] as Item).to_dict()
	for slot: String in a.spare:
		d.spare[slot] = (a.spare[slot] as Item).to_dict()
	if not a.left.is_empty():
		d.left = {"worn": {}, "spare": {}, "second": a.left.second, "pack": a.left.pack.map(func(i: Item) -> Dictionary: return i.to_dict())}
		for part: String in ["worn", "spare"]:
			for slot: String in a.left[part]:
				d.left[part][slot] = (a.left[part][slot] as Item).to_dict()
	for b in a.buffs:
		d.buffs.append({"routine": b.routine, "power": b.power, "ticks_left": b.ticks_left, "heal": b.heal_per_second, "blocks": b.blocks})
	return d


static func _squares(a: SimActor) -> Dictionary:
	var out := {}
	for map: String in a.explored:
		out[map] = (a.explored[map] as Dictionary).keys()
	return out


## Unknown items or skills are skipped, so an older save still loads after data changes.
static func unpack_actor(d: Dictionary) -> SimActor:
	var a := ActorFactory.player(d.origin)
	a.display_name = d.name
	a.face = Looks.tidy(d.get("face"), a.origin)
	var arch: String = "headliner" if d.get("arch", "") == "juggernaut" else d.get("arch", "")  # its name until version 13
	if GameData.paths.has(arch):
		a.arch = arch
	a.signature = d.get("signature", "")
	a.tested = d.get("tested", false) == true
	for key in NUMBERS:
		a.set(key, int(d.get(key, a.get(key))))
	for s: String in d.skills:
		if GameData.skills.has(s):
			a.skills[s] = int(d.skills[s])
	for s: String in d.attributes:
		if a.attributes.has(s):
			a.attributes[s] = int(d.attributes[s])
	if d.get("body", {}):
		a.body = {"map": d.body.map, "x": d.body.x, "y": d.body.y, "total": int(d.body.total), "free": int(d.body.free)}
		if d.body.map == "dimblocks" and int(d.version) < 17:  # a street and a library were added in the south
			a.body.x -= 32.0
			a.body.y -= 32.0
		elif d.body.map in ["burntblocks", "liveblocks"]:  # both are gone, so nobody could walk back to it
			a.xp_total += a.body.total
			a.xp_free += a.body.free
			a.body = {}
	for kind: String in d.get("known_kinds", []):
		a.known_kinds[Folk.family(kind.trim_suffix(" Gunner"))] = true  # older saves told weak, strong and armed ones apart
	for map: String in d.get("strikes", {}):
		if GameData.maps.has(map):
			a.strikes[map] = {}
			for key: String in d.strikes[map]:
				a.strikes[map][key] = int(d.strikes[map][key])
	for key: String in d.get("found", []):
		a.found[key] = true
	for map: String in d.get("shrines", []):
		map = GameData.shrines.moved.get(map, map)
		if GameData.shrines.places.has(map) or map in GameData.shrines.retired:
			a.shrines[map] = true
	for key: String in d.get("keys", []):
		if GameData.maps.has(key.get_slice(" ", 0)):
			a.keys[key] = true
	for id: String in d.get("opened", []):
		a.opened[id] = true
	for map: String in d.get("wings", []):
		if GameData.maps.has(map):
			a.wings[map] = true
	for id: String in d.get("perks", {}):
		if GameData.descent.perks.has(id):
			a.perks[id] = int(d.perks[id])
	for map: String in d.get("explored", {}):
		if int(d.version) < 2 and GameData.plans.has(map):
			continue  # these zones were rebuilt by hand since
		if not d.has("shrines") and GameData.maps.has(map) and GameData.maps[map].has("generate") and GameData.shrines.places.has(map):
			continue  # these grew an edge for their red door, so the squares lie differently
		if int(d.version) < 16 and map in GameData.shrines.retired and GameData.maps.has(map) and GameData.maps[map].has("generate"):
			continue  # and these lost that edge again
		if int(d.version) < 17 and map == "dimblocks" or not GameData.maps.has(map) and map in ["burntblocks", "liveblocks"]:
			continue  # one grew, the others made room for new places
		a.explored[map] = {}
		for square: float in d.explored[map]:
			a.explored[map][int(square)] = true
	for q: String in d.get("quests", {}):
		if GameData.quests.has(q):
			a.quests[q] = int(d.quests[q])
	a.tracked = d.get("tracked", "") if GameData.quests.has(d.get("tracked", "")) else ""
	for q: String in d.get("quests_done", {}):
		a.quests_done[q] = int(d.quests_done[q])
	if int(d.version) < 3 and not a.knows("recall"):
		a.skills.recall = int(GameData.quest_rules.new_skill)  # everyone had it before it became a skill
	# Moves added to an arch class since this save was made.
	for s: String in GameData.paths.get(a.arch, {}).get("skills", []):
		if not a.knows(s):
			a.skills[s] = int(GameData.quest_rules.new_skill)
	# Focus came later: some classes start with it, and one quest teaches it.
	if int(d.version) < 6 and not a.knows("focus") and (GameData.origins[a.origin].start.has("focus") or a.quests_done.has("hot_water")):
		a.skills.focus = int(GameData.quest_rules.new_skill)
	# The drone became something these classes start with.
	if int(d.version) < 7 and GameData.origins[a.origin].start.has("drone"):
		a.skills.drone = maxi(a.stat_base("drone"), int(GameData.origins[a.origin].start.drone))
	# Resistance used to do the work of both, so whoever trained it keeps both.
	if int(d.version) < 8 and a.knows("resistance") and not a.knows("immunity") and a.origin != "breaker":
		a.skills.immunity = a.stat_base("resistance")
	a.mend_as_regen = d.get("mend_as_regen", false)
	a.fight_back = d.get("fight_back", a.fight_back)
	a.drone_stance = d.get("drone_stance", "defend") if d.get("drone_stance", "defend") in Drone.STANCES else "defend"
	a.drone_quiet = d.get("drone_quiet", false)
	a.drone_pull = int(d.get("drone_pull", 0)) if int(d.get("drone_pull", 0)) in Drone.PULLS else 0
	a.credits += _gone(d)
	a.worn = _items(d.worn)
	a.spare = _items(d.spare)
	a.second = d.get("second", false)
	if not d.has("apart"):
		a.second = _own_sets(a.worn, a.spare, a.second)
	a.pack.clear()
	for i: Dictionary in d.pack:
		if Item.known(i):
			Item.put(a.pack, Item.from_dict(i))
	for i: Dictionary in d.get("storage", []):
		if Item.known(i):
			Item.put(a.storage, Item.from_dict(i))
	# Saved inside the last lab: a loaded game starts at home, so what waited at the door comes back.
	if d.has("left"):
		var waiting: Array[Item] = []
		for i: Dictionary in d.left.pack:
			if Item.known(i):
				waiting.append(Item.from_dict(i))
		a.left = {"worn": _items(d.left.worn), "spare": _items(d.left.spare), "second": d.left.get("second", false), "pack": waiting}
		if not d.has("apart"):
			a.left.second = _own_sets(a.left.worn, a.left.spare, a.left.second)
		Locker.give_back(a)
	for saved: Dictionary in d.get("buffs", []):
		if GameData.routines.has(saved.routine):
			var b := Buff.make(saved.routine, 0, int(saved.power))
			b.ticks_left = int(saved.ticks_left)
			b.heal_per_second = float(saved.heal)
			b.blocks.assign(saved.get("blocks", []))
			a.buffs.append(b)
	if int(d.version) < 10 and d.skills.has("armor"):
		_to_mastery(a, int(d.skills.armor))
	if int(d.version) < 11:
		_catch_up(a)
	if int(d.version) < 9:
		_split_weapons(a)
	if int(d.version) < 5:
		_respec(a)
	if int(d.version) < 13 and a.arch:
		_sort_out(a)
	if int(d.version) < 14 and a.origin == "paragon":
		_to_both_hands(a, int(d.version) >= 9)
	if int(d.version) < 15 and a.origin == "paragon":
		_leave_to_bruisers(a)
	if a.origin == "paragon":
		Paths.grow_blade(a)  # the shrines count, whatever was saved with the sword
	_unhone(a)
	a.xp_total = Rules.whole_xp(a.xp_total)  # older saves held fractions
	a.xp_free = Rules.whole_xp(a.xp_free)
	a.touch()
	a.hp = clampf(float(d.hp), 1.0, a.health_max)
	a.charge = clampf(float(d.charge), 0.0, a.charge_max)
	a.endurance = clampf(float(d.endurance), 0.0, a.endurance_max)
	return a


## The Armor skill became Gear Mastery. Whoever has learned from Wren Hobb keeps the points in it.
## Anyone else gets back what they spent on top of the points they began with, and can still learn it.
static func _to_mastery(a: SimActor, points: int) -> void:
	if a.origin == "paragon" or a.quests_done.has("edge_work") and not "mastery" in GameData.origins[a.origin].get("never_learns", []):
		a.skills.mastery = maxi(points, int(GameData.quest_rules.new_skill))
		return
	var began: int = {"bruiser": 7, "operator": 5, "breaker": 4}[a.origin]
	for n in range(began, points):
		a.xp_free += Rules.skill_cost(n, int(a.aptitude("mastery").d)) * 10


## Skills that a class now starts with, or that a quest it has finished now teaches.
static func _catch_up(a: SimActor) -> void:
	var start: Dictionary = GameData.origins[a.origin].start
	for s: String in ["shielding", "tactics", "rest", "finesse", "bracing", "dual_wield"]:
		if start.has(s) and not a.knows(s):
			a.skills[s] = int(start[s])
	for id: String in a.quests_done:
		if GameData.quests.has(id):
			for s in Quests._new_skills(a, GameData.quests[id].reward):
				a.skills[s] = int(GameData.quest_rules.new_skill)
	if a.arch:
		Paths.take(a, a.arch, int(GameData.quest_rules.new_skill))
	if a.signature == "bracing":
		a.signature = ""  # every Paragon starts with it now, so another move may be borrowed


## One skill once covered every weapon. Whoever may use two-handers now keeps it for both kinds.
## Others get the one-handed weapon of the same tier.
static func _split_weapons(a: SimActor) -> void:
	if a.knows("two_hand"):
		a.skills.two_hand = a.stat_base("blades")
		return
	for held: Dictionary in [a.worn, a.spare]:
		for item: Item in held.values():
			if item.family == "greatblade":
				item.family = "blade"


## Skills and stats changed price, so everything goes back to where it started and all XP is free to spend.
## Gear the class can no longer reach goes to storage. The rest stays on.
static func _respec(a: SimActor) -> void:
	var start: Dictionary = GameData.origins[a.origin].start
	if a.origin == "operator" and a.arch != "saboteur":
		a.skills.erase("blast")  # only a Saboteur shoots now
	for s: String in start:
		if not a.knows(s):
			a.skills[s] = int(start[s])
	for s: String in a.skills:
		a.skills[s] = int(start.get(s, mini(a.skills[s], int(GameData.quest_rules.new_skill))))
	for s: String in a.attributes:
		a.attributes[s] = int(GameData.num("attribute_start"))
	a.base_health = int(GameData.num("pool_start"))
	a.base_charge = int(GameData.num("pool_start"))
	a.xp_free = a.xp_total + int(GameData.num("starting_xp")) * 10
	for held: Dictionary in [a.worn, a.spare]:
		for slot: String in held.keys():
			var item: Item = held[slot]
			if not a.could_use(item):
				a.storage.append(item)
				held.erase(slot)


## The arch classes traded moves and caps. A move that went to another class, and points above a cap, are paid back in full.
static func _sort_out(a: SimActor) -> void:
	for s: String in {"headliner": ["breach"], "blademaster": ["aftershock"], "stormcaller": ["flash"]}.get(a.arch, []):
		while a.stat_base(s) > int(GameData.quest_rules.new_skill):
			a.skills[s] -= 1
			a.xp_free += a.raise_cost(s) * 10
		a.skills.erase(s)
	for stat: String in a.skills.keys() + a.attributes.keys() + ["health", "charge"]:
		while a.stat_base(stat) > a.stat_cap(stat):
			a.add_base(stat, -1)
			a.xp_free += a.raise_cost(stat) * 10


## The Lanternbrand became a two-handed sword. What went into One-Hand and Shield is paid back in full, to spend on Two-Hand.
## Before version 9 One-Hand had already been copied into Two-Hand, so there is nothing to pay back then.
static func _to_both_hands(a: SimActor, pays: bool) -> void:
	for s: String in ["blades", "shielding"]:
		while a.stat_base(s) > int(GameData.origins.paragon.start[s]):
			a.skills[s] -= 1
			if pays or s != "blades":
				a.xp_free += a.raise_cost(s) * 10
	for held: Dictionary in [a.worn, a.spare]:
		for slot: String in ["main", "off"]:
			if held.has(slot) and (a.cannot_use(held[slot]) != "" or slot == "off" and held.has("main") and (held.main as Item).def().has("two_handed")):
				_put_away(a, held[slot])
				held.erase(slot)
	if a.worn.has("main"):
		return
	for list: Array[Item] in [a.pack, a.storage]:
		for item in list:
			if item.family == "lanternbrand":
				list.erase(item)
				a.worn.main = item
				if a.worn.has("off"):
					_put_away(a, a.worn.off)
					a.worn.erase("off")
				return


## Taunt is for Bruisers, and a Paragon now learns Warcry and Precision much later, from quests. What went into them is paid back in full.
static func _leave_to_bruisers(a: SimActor) -> void:
	var early := a.rank() < int(GameData.path_rules.from_rank)
	for s: String in ["taunt", "warcry"] + (["precision"] if early else []):
		if a.knows(s):
			while a.stat_base(s) > int(GameData.quest_rules.new_skill):
				a.skills[s] -= 1
				a.xp_free += a.raise_cost(s) * 10
			a.skills.erase(s)
	for q: String in a.quests.keys() + a.quests_done.keys():
		if not GameData.quests.has(q):
			continue
		var early_pick: bool = early and GameData.quests[q].reward.get("skill", "") in GameData.path_rules.signatures
		if GameData.quests[q].has("no_paragon") or early_pick:
			a.quests.erase(q)
		if early_pick and not GameData.quests[q].has("no_paragon"):
			a.quests_done.erase(q)  # so it can be done again when the time comes


## What honing cost: a flat price and a share of what the piece was worth new.
const HONE_FLAT := 20
const HONE_SHARE := 0.5


## Honing and Echo Chips no longer give Weapon Skill. What they put on gear comes off, the credits for honing are paid back, and the chip
## can be tuned to another skill. The bonus of a special find stays. Gear without such a mark is left alone, so this only happens once.
static func _unhone(a: SimActor) -> void:
	var news := {"pieces": 0, "credits": 0, "chips": 0}
	for item: Item in a.worn.values() + a.spare.values() + a.pack + a.storage:
		var parts := _skill_added(item)
		if parts.hone + parts.chip == 0:
			continue
		news.pieces += 1
		item.mods.blades = int(item.mods.blades) - parts.hone - parts.chip
		if item.mods.blades <= 0:
			item.mods.erase("blades")
		if parts.hone:
			item.mods.erase("honed")
			item.mods.erase("value")
			var fresh := item.copy()
			fresh.stage = 0
			news.credits += HONE_FLAT + ceili(fresh.price() * HONE_SHARE)
		if parts.chip:
			item.mods.erase("chip")
			news.chips += 1
			_put_away(a, Item.make_chip("blades", parts.chip))
	if news.pieces:
		a.credits += news.credits
		a.set_meta("unhoned", news)


## How much of the Weapon Skill on a piece came from honing and how much from a chip. Only their marks were saved, not the amounts.
static func _skill_added(item: Item) -> Dictionary:
	var out := {"hone": 0, "chip": 0}
	var left := int(item.mods.get("blades", 0))
	if left <= 0 or item.is_fixed() or item.is_chip():
		return out
	if "blades" in item.affixes:
		left -= mini(left, int(GameData.gear.special.most.blades) * (2 if item.def().has("two_handed") else 1))
	if item.mods.has("honed"):
		var amount := 2 if int(item.mods.get("value", 0)) < 0 else 1
		var was_parry := int(item.mods.get("parry", 0)) >= amount and not "parry" in item.affixes
		if not was_parry:
			out.hone = mini(left, amount)
			left -= out.hone
	if item.mods.has("chip") and left > 0:
		var other: bool = GameData.gear.chips.skills.any(func(s: String) -> bool: return item.mods.has(s) and not s in item.affixes)
		if not other:
			out.chip = mini(left, int(GameData.gear.chips.level_max))
	return out


## Into the pack, or into storage if that is full.
static func _put_away(a: SimActor, item: Item) -> void:
	if a.pack.size() < int(GameData.gear.pack_size):
		a.pack.append(item)
	else:
		a.storage.append(item)


## Gear that no longer exists, and what the shop would have paid for it.
const GONE := {"vital_loop": 120}


static func _gone(d: Dictionary) -> int:
	var all: Array = d.worn.values() + d.spare.values() + d.pack + d.get("storage", [])
	if d.has("left"):
		all += d.left.worn.values() + d.left.spare.values() + d.left.pack
	var sum := 0
	for i: Dictionary in all:
		sum += int(GONE.get(i.family, 0))
	return sum


## Set 2 used to borrow what it had nothing of its own for. Those pieces belong to set 1, so that is the one put on.
static func _own_sets(worn: Dictionary, spare: Dictionary, second: bool) -> bool:
	if second:
		for slot: String in spare.keys():
			var old: Item = spare[slot]
			spare.erase(slot)
			if worn.has(slot):
				spare[slot] = worn[slot]
			worn[slot] = old
		if worn.has("off") and worn.has("main") and (worn.main as Item).def().has("two_handed"):
			spare.off = worn.off
			worn.erase("off")
	if spare.has("implant") and not worn.has("implant"):
		worn.implant = spare.implant
		spare.erase("implant")
	return false


static func _items(from: Dictionary) -> Dictionary:
	var out := {}
	for slot: String in from:
		if Item.known(from[slot]) and slot in GameData.gear.slots:
			out[slot] = Item.from_dict(from[slot])
	return out


## Writes to a second file first and keeps the previous save, so a crash can't lose both.
## A character from before the seal moves to the folder "before_seal" once its sealed file is safe.
static func write(id: String, data: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(folder)
	var path := "%s/%s%s" % [folder, id, ".save" if Seal.has_key() else ".json"]
	var file := FileAccess.open(path + ".new", FileAccess.WRITE)
	if file == null:
		return false
	if Seal.has_key():
		file.store_buffer(Seal.close(JSON.stringify(data)))
	else:
		file.store_string(JSON.stringify(data, "\t"))
	var bad := file.get_error() != OK
	file.close()
	if bad or not _parse(path + ".new").has("actor"):
		return false
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(path, path + ".old")
	if DirAccess.rename_absolute(path + ".new", path) != OK:
		return false
	if Seal.has_key():
		for end: String in [".json", ".json.old"]:
			if FileAccess.file_exists("%s/%s%s" % [folder, id, end]):
				DirAccess.make_dir_recursive_absolute(folder + "/before_seal")
				DirAccess.rename_absolute("%s/%s%s" % [folder, id, end], "%s/before_seal/%s%s" % [folder, id, end])
	return true


## The save, or the one before it if this one can't be read. Empty if neither can.
static func read(id: String) -> Dictionary:
	for end: String in [".save", ".save.old", ".json", ".json.old"]:
		var data := _parse("%s/%s%s" % [folder, id, end])
		if data.has("actor"):
			return data
	return {}


static func _parse(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var bytes := FileAccess.get_file_as_bytes(path)
	var text := ""
	if bytes.slice(0, 4).get_string_from_ascii() == Seal.HEAD:
		text = Seal.open(bytes)
	elif Seal.TAKES_PLAIN or not Seal.has_key():
		text = bytes.get_string_from_utf8()
	var json := JSON.new()
	if text == "" or json.parse(text) != OK:
		return {}
	return json.data if json.data is Dictionary else {}


## Every readable character, most recently played first.
static func list() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not DirAccess.dir_exists_absolute(folder):
		return out
	var ids := {}
	for file in DirAccess.get_files_at(folder):
		ids[file.get_slice(".", 0)] = true
	for id: String in ids:
		var data := read(id)
		if data.has("actor"):
			out.append({"id": id, "data": data})
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x.data.get("time", 0)) > float(y.data.get("time", 0)))
	return out


## Takes a character off the list. The files move to a "deleted" folder, in case it was a mistake.
static func remove(id: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder + "/deleted")
	for end: String in [".save", ".save.old", ".json", ".json.old"]:
		var file := id + end
		if FileAccess.file_exists("%s/%s" % [folder, file]):
			DirAccess.rename_absolute("%s/%s" % [folder, file], "%s/deleted/%s" % [folder, file])


static func new_id() -> String:
	return "%d_%04d" % [int(Time.get_unix_time_from_system()), randi() % 10000]
