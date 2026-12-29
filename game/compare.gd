class_name Compare
extends RefCounted
## Text that says what a change to a character would do in the next fight.


static func _opponent(main: GameMain) -> SimActor:
	var t := main.target()
	return t if t and t.team == 1 else ActorFactory.enemy("regular", main.player().rank())


static func fight(main: GameMain, before: SimActor, after: SimActor) -> Array[String]:
	var t := _opponent(main)
	var mine := main.sim.defense_change(before, t) if t.id else 0
	var its := main.sim.defense_change(t, before) if t.id else 0
	var a0 := Forecast.attack(before, t, mine)
	var a1 := Forecast.attack(after, t, mine)
	var d0 := Forecast.attack(t, before, its)
	var d1 := Forecast.attack(t, after, its)
	var out: Array[String] = []
	var add := func(what: String, a: float, b: float, unit: String, up: bool, always := false) -> void:
		if Hud.details or always or absf(a - b) >= 0.05:
			out.append(change(what, a, b, unit, up))
	add.call("Your hit chance", a0.hit, a1.hit, "%", true)
	add.call("Your damage per hit", a0.average, a1.average, "", true)
	if a0.blast > 0.0 or a1.blast > 0.0:
		add.call("Your Spike", a0.blast, a1.blast, "", true)
	add.call("Its hit chance", d0.hit, d1.hit, "%", false)
	add.call("Its damage per hit", d0.average, d1.average, "", false)
	var fair := func(s: float) -> float: return s if s < 3600.0 else INF  # an hour for one enemy is never
	add.call("You win in", fair.call(a0.time), fair.call(a1.time), " s", false, true)
	add.call("You last", fair.call(d0.time), fair.call(d1.time), " s", true, true)
	out[-1] = out[-1].replace("never", "forever")
	out.push_front("Against %s:" % (t.display_name if t.id else "a Regular of your rank"))
	out.push_front("")
	return out


## One line of it, green when it helps you and red when it doesn't.
static func change(what: String, before: float, after: float, unit: String, more_is_good := true) -> String:
	if not is_finite(before) or not is_finite(after):
		return "%s: %s to %s" % [what, Ui.seconds(before), Ui.seconds(after)] if is_finite(before) or is_finite(after) else "%s: never" % what
	if absf(before - after) < 0.05:
		return "%s: %.1f%s" % [what, before, unit]
	return Ui.ink("%s: %.1f to %.1f%s" % [what, before, after, unit], Ui.GOOD if (after > before) == more_is_good else Ui.BAD)

## The character with an item put on, or null if it can't be worn.
static func wearing(p: SimActor, item: Item, slot := "") -> SimActor:
	var slots := p.slots_for(item)
	if slots.is_empty() or p.cannot_use(item) != "":
		return null
	var c := p.copy()
	var where := slot if slot in slots else slots[0]
	if slot == "":
		for s in slots:
			if not c.worn.has(s):
				where = s
				break
	if item.def().has("two_handed"):
		c.worn.erase("off")
	elif where == "off" and c.worn.has("main") and c.main_item().def().has("two_handed"):
		c.worn.erase("main")
	c.worn[where] = item
	c.touch()
	return c


static func is_better(p: SimActor, item: Item) -> bool:
	var slots := item.slots()
	if slots.is_empty() or p.cannot_use(item) != "" or not (item.is_weapon() or item.can_wear_out() or item.blast_value() > 0):
		return false
	if not p.worn.has(slots[0]):
		return not (slots[0] == "off" and p.worn.has("main") and p.main_item().def().has("two_handed"))
	var old: Item = p.worn[slots[0]]
	if item.is_weapon():
		if item.def().has("two_handed") != old.def().has("two_handed"):
			return false
		var held := wearing(p, item)
		if held and held.attack_total() < p.attack_total() - 4:
			return false  # it runs on attributes this character lacks
		return item.weapon_value() > old.weapon_value()
	if item.armor_value() == old.armor_value() and item.family == old.family and item.def().has("gives"):
		return item.tier > old.tier
	if (item.blast_value() > 0) != (old.blast_value() > 0):
		return false  # a shield and a jack do different work
	return item.armor_value() > old.armor_value() or (item.family == old.family and item.blast_value() > old.blast_value())


static func item_text(main: GameMain, item: Item, slot: String) -> String:
	var p := main.player()
	var hue := item.stone() if item.def().has("sizes") else item.hue()
	var lines: Array[String] = [Ui.ink(item.label(), Color(hue if hue else str(item.tier_data().color)).lightened(0.3))]
	if item.def().has("text"):
		lines.append(item.def().text)
	if item.is_weapon():
		lines.append_array(weapon_lines(p, item, p if slot != "" else wearing(p, item)))
	if item.armor_value():
		lines.append("Armor value %d" % item.armor_value())
	if item.blast_value():
		lines.append("Spike +%d" % item.blast_value())
	if item.is_supply() and item.def().has("amount"):
		lines.append(item.does())
		if item.is_ghost():
			lines.append("%d of %d uses in this stack. A stronger spell on you stays, and then nothing is used up" % [item.count, Item.stack_size()])
			if p.attribute_sum() < item.amount():
				lines.append(Ui.ink("Your attributes add up to %d, so on you it only reaches strength %d" % [p.attribute_sum(), p.attribute_sum()], Ui.DIM))
	if Heist.BOXES.has(item.family):
		for s: Dictionary in Heist.parts(item.family):
			var part: Dictionary = GameData.gear.families[s.part]
			lines.append(Ui.ink(part.name, Color(str(part.hue))) if s.part in item.holds else Ui.ink("%s, from %s" % [part.name, s.name], Ui.DIM))
	lines.append_array(item.bonus_text())
	if not item.slots().is_empty() or item.is_chip():
		lines.append_array(requirement_lines(p, item))
	if item.can_wear_out():
		var state := str(item.condition().name)
		if item.stage > 0 and not item.repairable():
			state += ", can't be repaired"
		elif item.stage > 0:
			var power := int(item.tier_data().power)
			var chance := Rules.repair_chance(p.skill_total("repair"), power)
			state += ", repair %.0f%% for %.0f endurance" % [chance * 100, power * float(GameData.gear.repair_endurance_share)] if chance > 0.0 else ", needs Repair %d to fix" % power
		lines.append(state)
	elif item.def().has("unbreakable"):
		lines.append("Never wears out")
	lines.append("Yours alone: it can't be sold or dropped" if item.is_bound() else "Worth %d credits%s" % [item.price(), " each" if item.count > 1 else ""])
	if slot == "":
		var reason := p.cannot_use(item)
		if reason != "" and not reason.begins_with("Needs") and not (item.stacks() or Heist.BOXES.has(item.family)):  # those stand above, with what you have
			lines.append(reason)
		var after := wearing(p, item)
		if after:
			lines.append_array(fight(main, p, after))
	lines.append("")
	var from := lines.size()
	var service := main.hud.service_hint(item) if slot == "" else ""
	if service != "":
		lines.append(service)
	elif slot != "":
		lines.append("Click to take off, right-click to switch it %s" % ("off" if item.on else "on") if item.def().has("sizes") else "Click to take off" if item.is_bound() else "Click to take off, right-click to repair")
	elif item.def().has("part"):
		lines.append("Click to put one in your cooler, right-click to drop")
	elif Heist.BOXES.has(item.family):
		lines.append("Click to put in one of everything it still needs, right-click to drop")
	elif item.def().has("stacks"):
		lines.append("Right-click to drop")
	elif item.is_supply():
		lines.append("Click to use%s, right-click to drop%s" % [" one" if item.count > 1 else "", " all" if item.count > 1 else ""])
	elif item.is_bound():
		lines.append("Click to put on")
	elif item.is_chip():
		lines.append("Take it to Tinker Brask in the workshop. Right-click to drop")
	else:
		lines.append("Click to put on, right-click to drop, Shift+right-click to repair")
	for i in range(from, lines.size()):
		lines[i] = Ui.ink(lines[i], Color("8fc4e8"))
	return "\n".join(lines)


## All that a weapon does in a fight, with what this character makes of it once it is in hand.
static func weapon_lines(p: SimActor, item: Item, held: SimActor) -> Array[String]:
	var def := item.def()
	var out: Array[String] = []
	var extra := int(item.mods.get("value", 0))
	out.append("Weapon value %d%s, reach %.1f m" % [item.weapon_value(), " (%d of it from %s)" % [extra, "shrines" if item.is_fixed() else "honing"] if extra else "", def.range])
	if held:
		out.append("A swing does %d-%d before armor" % [held.weapon_value(), held.swing_most()])
	var usual := GameData.num("crit_multiplier") + item.crit_power()
	if held:
		out.append("Crit: %.1f%% of your swings, for %d%% damage" % [held.crit_chance(), roundi(held.crit_multiplier() * 100.0)])
	else:
		out.append("Crit: %d%% of swings, more with Nerve, for %d%% damage" % [int(def.crit), roundi(usual * 100.0)])
	if float(def.cleave) > 0.0:
		out.append("Also hits others within %d degrees, for %d%% damage" % [int(def.arc), roundi(float(def.cleave) * 100.0)])
	if item.family == "lanternbrand" and p.shrines:
		out.append(Ui.ink("From %d shrine%s:" % [Shrines.count(p), "" if Shrines.count(p) == 1 else "s"], Ui.GOLD))
		for line in Shrines.gains(p):
			out.append("  " + line)
	return out


## Everything a piece of gear asks for, next to what this character has: {name, stat, need, have, need_text, have_text, met}.
## The rank has no stat, a skill never learned counts as -1. What can't be put that way is {only: text}.
static func requirements(p: SimActor, item: Item) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if item.is_chip():
		var tier := clampi(item.chip_level() - int(GameData.gear.chips.gear_level_base), 0, GameData.gear.tiers.size() - 1)
		out.append({"only": "Fits any gear" if tier == 0 else "Fits %s gear%s" % [GameData.gear.tiers[tier].name, " or better" if tier < GameData.gear.tiers.size() - 1 else ""]})
		return out
	if item.need_rank() > 0:
		out.append({"name": "Rank", "stat": "", "need": item.need_rank(), "have": p.rank(), "need_text": GameData.rank_names[item.need_rank()], "have_text": GameData.rank_names[p.rank()], "met": p.rank() >= item.need_rank()})
	var needs := item.needs()
	for stat: String in needs:
		var knows := p.attributes.has(stat) or p.knows(stat)
		var need := int(needs[stat])
		if need > 1 or not knows:
			var have := p.stat_base(stat) if knows else -1
			out.append({"name": GameData.stat_name(stat), "stat": stat, "need": need, "have": have, "need_text": str(need), "have_text": str(have) if knows else "not learned", "met": have >= need})
	if item.family == "rigged_belt" and item.wants.is_empty():
		out.append({"only": "Attributes, up to %d. It depends on its bonuses" % int(GameData.gear.rigged.need[1])})
	return out


## The same for a hover box: green when you meet it, red when you don't, always with what you have.
static func requirement_lines(p: SimActor, item: Item) -> Array[String]:
	var needs := requirements(p, item)
	if needs.is_empty():
		return [Ui.ink("No requirements", Ui.GOOD)]
	var out: Array[String] = [Ui.ink("Requirements", Ui.GOLD)]
	for r in needs:
		if r.has("only"):
			out.append(r.only)
		else:
			out.append(Ui.ink("  %s %s, you %s %s" % [r.name, r.need_text, "are" if r.stat == "" else "have", r.have_text] if r.have >= 0 else "  %s %s, not learned" % [r.name, r.need_text], Ui.GOOD if r.met else Ui.BAD))
	return out
