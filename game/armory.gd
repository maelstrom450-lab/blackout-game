class_name Armory
extends RefCounted
## What gear there is, who can use it and where it comes from. The numbers are the game's own, so this never goes stale.

enum Show { CLASS, READY, ALL }

## Every page and the kinds on it, each with the name of its shelf.
const PAGES := {
	"For you": {},
	"Weapons": {"greatblade": "Two-handed weapons", "blade": "One-handed weapons", "knife": "Knives", "staff": "Staves", "lanternbrand": "Lanternbrand"},
	"Off hand": {"shield": "Shields", "gun": "Jacks"},
	"Armor": {"vest": "Body", "helmet": "Head", "bracers": "Arms", "cloak": "Back", "boots": "Feet"},
	"Weave armor": {"coat": "Body", "hood": "Head", "gloves": "Arms", "mantle": "Back", "shoes": "Feet"},
	"Rings": {"muscle_ring": "Muscle", "reflex_ring": "Reflex", "wits_ring": "Wits", "nerve_ring": "Nerve", "signal_ring": "Signal", "union_ring": "All five attributes",
		"cable_ring": "Cable Rings", "circuit_ring": "Circuit Rings", "core_ring": "Core Rings", "ring": "Rings with a random bonus"},
	"Belts": {"belt": "Belts with a random bonus", "rigged_belt": "Belts with many bonuses", "lamplighter_belt": "Lamplighter's Belt"},
	"Necklaces": {"special_necks": "One of a kind"},
	"Implants": {"implants": "Implants"},
	"Echo chips": {"chip": "Echo Chips"},
	"Quest rewards": {"quests": "Gear you get for quests"},
}
const ICONS := {"For you": "menu", "Weapons": "greatblade", "Off hand": "shield", "Armor": "vest", "Weave armor": "hood", "Rings": "ring", "Belts": "belt", "Necklaces": "pendant", "Implants": "wide_lens", "Echo chips": "chip", "Quest rewards": "quest"}
## The move an implant changes, for those that change one.
const IMPLANT_MOVES := {"wide_lens": ["blast"], "quick_lens": ["blast"], "running_start": ["rush"], "second_wind": ["sweep"], "loudhailer": ["warcry", "flash"], "warm_hands": ["mend"]}


## One thing in the list. `quest` is the one that pays with it, `now` what it stands for on the first page.
static func entry(item: Item, quest := "", now := "") -> Dictionary:
	return {"item": item, "quest": quest, "now": now}


## The shelves of a page: {title, note, wide, entries}. Empty ones are left out.
static func shelves(p: SimActor, page: String, which: Show) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for kind: String in PAGES[page]:
		var shelf := {"title": PAGES[page][kind], "note": "", "wide": false, "entries": []}
		match kind:
			"implants":
				shelf.wide = true
				shelf.note = "You can wear one"
				var built := Item.make(Implant.FAMILY)
				built.mods = {main_attribute(p): int(Implant.steps()[0].gives)}
				shelf.entries.append(entry(built))
				for family: String in GameData.gear.implants:
					shelf.entries.append(entry(Item.make(family)))
			"special_necks":
				shelf.wide = true
				shelf.entries = [_paid_out(p, "dreamer_collar"), _paid_out(p, "dead_channel"), entry(Item.make("deadman_tag"))]
			"lamplighter_belt":
				shelf.wide = true
				shelf.entries = [_paid_out(p, kind)]
			"quests":
				shelf.wide = true
				shelf.entries = _from_quests(p, which)
			"chip":
				shelf.note = "Tinker Brask sets them into gear"
				for level in range(1, int(GameData.gear.chips.level_max) + 1):
					shelf.entries.append(entry(Item.make_chip(main_skill(p), level)))
			"cable_ring", "circuit_ring", "core_ring":
				shelf.note = "Left: one attribute, whichever you choose. Right: all five"
				for gem: String in [main_attribute(p), "union"]:
					for tier in GameData.gear.families[kind].sizes.size():
						var item := Item.make(kind, tier)
						item.gem = gem
						shelf.entries.append(entry(item))
			_:
				var def: Dictionary = GameData.gear.families[kind]
				shelf.note = str(def.get("text", "")) if not def.has("single") else ""
				shelf.wide = def.has("single")
				for tier in range(Item.lowest(kind), 1 if def.has("single") else GameData.gear.tiers.size()):
					shelf.entries.append(entry(Item.make(kind, tier)))
		shelf.entries = shelf.entries.filter(func(e: Dictionary) -> bool: return wanted(p, e.item, which))
		if shelf.entries:
			out.append(shelf)
	return out


static func wanted(p: SimActor, item: Item, which: Show) -> bool:
	match which:
		Show.CLASS:
			return suits(p, item)
		Show.READY:
			return suits(p, item) and p.cannot_use(item) == ""
	return true


## Whether this class has any use for a kind of gear, now or later.
static func suits(p: SimActor, item: Item) -> bool:
	var origin: Dictionary = GameData.origins[p.origin]
	if item.def().get("needs", "") in origin.get("not_sold", []):
		return false
	if item.family == "lanternbrand":
		return item.family in origin.gear
	if item.need_skill() != "" and GuideWindow.source(p, item.need_skill()) == "":
		return false
	if IMPLANT_MOVES.has(item.family):
		return IMPLANT_MOVES[item.family].any(func(move: String) -> bool: return p.can_use(move) or GuideWindow.source(p, move) != "")
	return true


## Whether this class can reach what it asks for in the end, promoted and at the highest rank.
static func in_reach(p: SimActor, item: Item) -> bool:
	if p.cannot_use(item) == "":
		return true
	var c := p.copy()
	if c.arch == "" and GameData.origins[c.origin].has("path"):
		c.arch = GameData.origins[c.origin].path
	c.xp_total = GameData.rank_xp[-1] * 10
	var needs := item.needs()
	return needs.keys().all(func(stat: String) -> bool: return (GuideWindow.source(p, stat) != "" or not GameData.skills.has(stat)) and int(needs[stat]) <= c.stat_cap(stat))


static func worn(p: SimActor, item: Item) -> bool:
	return p.worn.values().any(func(w: Item) -> bool: return w.family == item.family and w.tier == item.tier and w.gem == item.gem and not item.def().has("single"))


## The attribute and the skill a class leans on most.
static func main_attribute(p: SimActor) -> String:
	return _heaviest(p, GameData.attributes)


static func main_skill(p: SimActor) -> String:
	return _heaviest(p, GameData.gear.chips.skills)


static func _heaviest(p: SimActor, among: Array) -> String:
	var build: Dictionary = GameData.origins[p.origin].build
	var best: String = among[0]
	for stat: String in among:
		if float(build.get(stat, 0.0)) > float(build.get(best, 0.0)):
			best = stat
	return best


## One of a kind, the way its quest gives it.
static func _paid_out(p: SimActor, family: String) -> Dictionary:
	return _from_quests(p, Show.ALL).filter(func(e: Dictionary) -> bool: return e.item.family == family)[0]


## What someone pays with. The same quest gives a Breaker weave where others get plate.
static func _from_quests(p: SimActor, which: Show) -> Array:
	var out := []
	for id: String in GameData.quests:
		var q: Dictionary = GameData.quests[id]
		var r: Dictionary = q.reward.get("item", {})
		if r.is_empty() or GameData.gear.families[r.family].get("slot", "none") == "none" or (which != Show.ALL and q.has("only") and not p.origin in q.only):
			continue
		var item := Item.make(ActorFactory.suited(p, r.family), int(r.tier))
		for mod: String in r.mods:
			item.mods[mod] = int(r.mods[mod])
		out.append(entry(item, id))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(GameData.quests[a.quest].rank) < int(GameData.quests[b.quest].rank))
	return out


# --- The first page ---------------------------------------------------------

## For every place that has a ladder of gear: what you wear, the best you could put on now, and what to work toward.
static func ladder(p: SimActor) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for slot: String in ["main", "off", "head", "body", "arms", "back", "feet", "ring_left", "ring_right"]:
		var has: Item = p.worn.get(slot)
		if slot == "off" and has == null and p.worn.has("main") and p.main_item().def().has("two_handed"):
			continue
		var family := _family_for(p, slot, has)
		if family == "":
			continue
		var best: Item = null
		var next: Item = null
		for tier in GameData.gear.tiers.size():
			var item := Item.make(family, tier)
			if p.cannot_use(item) == "":
				best = item
			elif next == null or next.tier < (best.tier if best else 0):
				next = item
		var entries := []
		if has:
			entries.append(entry(has, "", "You wear"))
		if best and (has == null or best.tier > has.tier or has.family != best.family):
			entries.append(entry(best, "", "Wear this now"))
		if next and in_reach(p, next):
			entries.append(entry(next, "", "Work toward"))
		if entries:
			out.append({"title": GameData.gear.slot_names[slot], "note": "", "entries": entries})
	return out


static func _family_for(p: SimActor, slot: String, has: Item) -> String:
	if has and not has.def().has("single") and (has.def().has("ranks") or not has.def().has("bonus")):
		return has.family
	if slot.begins_with("ring"):
		return main_attribute(p) + "_ring"
	for family: String in ActorFactory.outfit_for(p):
		if GameData.gear.families[family].slot == slot:
			return family
	return ""


# --- In words ---------------------------------------------------------------

static func a_class(p: SimActor) -> String:
	return ("an " if p.class_title().left(1) in "AEIOU" else "a ") + p.class_title()

## The name under a picture. The shelf already says what kind it is.
static func caption(item: Item) -> String:
	if item.is_chip():
		return "Level %d" % item.chip_level()
	if item.def().has("sizes"):
		return Item.gem_size(int(item.def().sizes[item.tier])) + " gem"
	return item.title() if item.look() or item.def().has("single") or item.affixes else str(item.tier_data().name)


## What it does, the main thing first.
static func gains(item: Item) -> Array[String]:
	var out: Array[String] = []
	if item.is_weapon():
		out.append("Weapon %d" % item.weapon_value())
	if item.armor_value():
		out.append("Armor %d" % item.armor_value())
	if item.blast_value():
		out.append("Spike +%d" % item.blast_value())
	if item.def().has("sizes"):
		var what := "all five" if item.gem == "union" else GameData.stat_name(item.gem)
		out.append("+%d %s" % [int(item.def()["all" if item.gem == "union" else "one"][item.tier]), what])
		out.append("+%d switched on" % int(item.def()["all_on" if item.gem == "union" else "one_on"][item.tier]))
		return out
	if not item.def().has("single") and item.def().has("bonus") and item.mods.is_empty() and not item.def().has("gives"):
		out.append("+%d" % Gear.most("muscle", int(GameData.gear.bonus_high[item.tier]) + 1))
		out.append("one bonus")
	out.append_array(item.bonus_text().map(func(s: String) -> String: return s.replace("to all attributes", "all five")))
	return out


## Where to get it, one way per line.
static func sources(p: SimActor, e: Dictionary) -> Array[String]:
	var item: Item = e.item
	var out: Array[String] = []
	if e.quest:
		var q: Dictionary = GameData.quests[e.quest]
		out.append("The quest %s, from %s, for %s%s" % [q.name, Quests.giver(e.quest).name, GameData.rank_names[int(q.rank)], ". You have done it" if p.quests_done.has(e.quest) else ""])
		return out
	var per := int(GameData.gear.loot.ranks_per_tier)
	var around: String = GameData.rank_names[mini(item.tier * per, GameData.rank_names.size() - 1)]
	var tough := "From enemies of about %s and up" % around if item.tier else "From enemies of any rank"
	match item.family:
		"lanternbrand":
			return ["Every Paragon starts with it. If you lose it, any shrine gives you another, for %d luck" % int(GameData.shrines.new_blade_luck)]

		"deadman_tag":
			return ["At the end of the old police academy"]
		"cable_ring", "circuit_ring", "core_ring":
			return ["Professor Crumb makes it from a %s and a %s gem. You find both in the Dead Exchange" % [GameData.gear.families[item.family.replace("_ring", "_band")].name, Item.gem_size(int(item.def().sizes[item.tier]))]]
		"chip":
			return ["Loot, caches and vaults. Two chips of one level merge into the next", "Brask can tune a chip to another skill"]
		"ring", "belt":
			return ["Now and then from enemies with a name of their own, %s" % ("about %s and up" % around if item.tier else "of any rank")]
		"rigged_belt":
			return ["Rare loot, and vaults. The higher the rank of the enemy, the more bonuses it has and the more it asks for", "At best +%d to an attribute and +%d to a skill" % [GameData.gear.rigged.attribute[1], GameData.gear.rigged.skill[1]]]
	if item.family == Implant.FAMILY:
		return ["Tinker Brask builds it for Ghostglass from the Dead Exchange and credits", "He raises it step by step, up to +%d" % int(Implant.steps()[-1].gives)]
	if item.family in GameData.gear.implants:
		return ["Only from a vault", "The Vault in the Dim Blocks sells it for %s Amps" % LogFormat.xp(int(GameData.gear.amp_shop.implant) * 10)]
	if item.family in GameData.gear.rings:
		return ["Rare loot, and vaults. " + tough]
	if item.family in GameData.gear.shop.stock:
		out.append("Quartermaster Ode sells it, about %s credits" % LogFormat.xp(Trade.buy_price(item, p) * 10))
		if p.cannot_use(item) != "":
			out[0] += ". Shops show gear one step past what you can wear"
	if item.family == "staff":
		return out + ["The Vault in the Dim Blocks sells it for Amps", "No enemy carries one. Once you fight with a staff, vaults and contracts can bring you better ones"]
	out.append(tough + ", bosses most of all")
	out.append("Rare finds have extra bonuses, and a name to match")
	return out
