extends "res://tests/run_tests.gd"
## Plays the opening the way docs/walkthrough.md says: staged spending and shopping. Changes nothing in the game.
## godot --headless --path . -s res://tests/guide_study.gd -- bruiser guide 5      (class, guide or even, dice)

const PLANS := {
	"bruiser": [{"two_hand": 10}, {"muscle": 12, "reflex": 12}, {"two_hand": 15, "muscle": 17}, {"health": 80, "mend": 8, "mastery": 12, "plating": 8, "recovery": 8, "sweep": 10, "repair": 12},
		{"two_hand": 24, "muscle": 20}, {"health": 110, "mend": 12, "mastery": 18, "resistance": 8}, {"two_hand": 30, "muscle": 24, "reflex": 17}, {"muscle": 24, "reflex": 24}],
	"bruiser:lean": [{"two_hand": 10}, {"muscle": 12, "reflex": 12}, {"two_hand": 15, "muscle": 17}, {"health": 60, "mend": 8, "mastery": 12, "plating": 8, "recovery": 8, "sweep": 10, "repair": 12},
		{"two_hand": 24, "muscle": 20}, {"health": 75, "mend": 12, "mastery": 18, "resistance": 8, "bracing": 10, "plating": 10, "sharpen": 8, "overclock": 8}, {"two_hand": 30, "muscle": 24, "reflex": 17}, {"muscle": 24, "reflex": 24}],
	"operator:lean": [{"blades": 12}, {"muscle": 12, "reflex": 12}, {"blades": 13, "muscle": 16}, {"health": 55, "mend": 8, "sharpen": 8, "plating": 8, "mastery": 10, "recovery": 8, "repair": 13},
		{"blades": 20, "nerve": 14}, {"health": 65, "mend": 12, "sharpen": 14, "plating": 14, "mastery": 14, "resistance": 8, "overclock": 12, "shielding": 12, "bracing": 8}, {"blades": 25, "muscle": 23, "reflex": 16}],
	"operator": [{"blades": 12}, {"muscle": 12, "reflex": 12}, {"blades": 13, "muscle": 16}, {"health": 80, "mend": 8, "sharpen": 8, "plating": 8, "mastery": 10, "recovery": 8, "repair": 13},
		{"blades": 20, "nerve": 14}, {"health": 100, "mend": 12, "sharpen": 14, "plating": 14, "mastery": 14, "resistance": 8}, {"blades": 25, "muscle": 23, "reflex": 16}],
	"breaker": [{"blades": 12, "blast": 10, "barrier": 10, "plating": 8, "mend": 7}, {"blades": 15, "reflex": 12}, {"wits": 15}, {"blades": 16, "blast": 15, "barrier": 14, "plating": 12, "mend": 9, "focus": 9, "repair": 14}, {"signal": 16},
		{"blades": 21, "blast": 19, "barrier": 18, "plating": 15, "mend": 12, "focus": 12, "resistance": 9, "recovery": 9, "overclock": 15, "tactics": 12, "health": 70}],
	"breaker:drone": [{"blades": 12, "drone": 11, "barrier": 10, "plating": 8, "mend": 7}, {"blades": 15, "reflex": 12}, {"wits": 15}, {"blades": 17, "drone": 15, "barrier": 14, "plating": 12, "mend": 9, "focus": 9, "repair": 14}, {"signal": 15},
		{"blades": 22, "drone": 19, "barrier": 18, "plating": 15, "mend": 12, "focus": 12, "resistance": 9, "recovery": 9, "overclock": 15, "tactics": 12, "health": 70}],
}

var stages: Array = []
var build: Dictionary = {}
var hones := false
var last_base := {}
var visit := {"done": [], "buy": [], "take": []}
var trip := 0


## One trip as steps: what was handed in, raised, bought and taken in town, and where it goes next.
func _step_out(p: SimActor, to: String, hunting: bool) -> void:
	trip += 1
	print("STEP %d | rank %d, %d XP earned" % [trip, p.rank(), p.xp_total / 10])
	for line: String in visit.done:
		print("STEP   hand in %s" % line)
	var raised: Array[String] = []
	for stat: String in ["health", "charge"] + p.attributes.keys() + p.skills.keys():
		var from: int = last_base.get(stat, p.stat_base(stat) if not p.skills.has(stat) else 4)
		var d := int(p.aptitude(stat).d)
		var cost := 0
		for n in range(from, p.stat_base(stat)):
			cost += Rules.pool_cost(n, d) if stat in ["health", "charge"] else Rules.attribute_cost(n, d) if p.attributes.has(stat) else Rules.skill_cost(n, d)
		if p.stat_base(stat) > from:
			raised.append("%s %d to %d (%d)" % [stat, from, p.stat_base(stat), cost])
		last_base[stat] = p.stat_base(stat)
	print("STEP   raise %s; %d XP kept" % [", ".join(raised), p.xp_free / 10])
	print("STEP   buy %s; %d credits kept" % [", ".join(visit.buy), p.credits])
	print("STEP   take %s" % ", ".join(visit.take))
	print("STEP   go %s%s for %s" % [GameData.maps[to].name, " HUNT" if hunting else "", ", ".join(p.quests.keys().filter(func(id: String) -> bool: return Quests.quest(id).goal.map == to))])
	visit = {"done": [], "buy": [], "take": []}


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var who: String = args[0]
	var origin := who.get_slice(":", 0)
	build = GameData.origins[origin].styles.drone if ":drone" in who else GameData.origins[origin].build
	stages = PLANS[who] if args[1] == "guide" else [{"repair": 14}] if args[1] == "even_repair" else []
	hones = args[1] == "guide"
	var sim := Simulation.new(int(args[2]), true, false, GameData.home_map)
	var p := sim.add(ActorFactory.newcomer(origin), Vector2.ZERO)
	sim.travel(GameData.home_map)
	var state := {"resting": false, "spent": {}, "goal": "", "since": 0, "hunting": -1}
	print("== %s" % " ".join(args))
	for stat: String in ["health", "charge"] + p.attributes.keys() + p.skills.keys():
		last_base[stat] = p.stat_base(stat)
	var last_place := ""
	var hunting := {}
	var stuck := false
	while not p.wings.has("wing_1") and not stuck:
		var here := sim.arena.map_id
		if here != last_place:
			if last_place == GameData.home_map:
				_step_out(p, here, state.hunting >= 0)
			last_place = here
			state.since = sim.tick
			state.resting = false
		if sim.tick % 5 == 0:
			_live(sim, p, state)
		if state.hunting >= 0 and here != GameData.home_map:
			hunting[here] = int(hunting.get(here, 0)) + 1
		sim.step()
		for e in sim.events:
			if e.type == "quest" and str(e.text).begins_with("New quest"):
				visit.take.append(str(e.text).trim_prefix("New quest: "))
			if e.type == "info" and (str(e.text).begins_with("Bought") or str(e.text).begins_with("Honed")):
				visit.buy.append(str(e.text))
			if e.type == "quest" and str(e.text).begins_with("Finished"):
				visit.done.append("%s -> %s" % [e.text, e.detail])
				print("%3.0f min  rank %d (%d xp, %d cr)  %s -> %s" % [sim.tick / 1200.0, p.rank(), p.xp_total / 10, p.credits, e.text, e.detail])
			if e.type == "promotion":
				_show(sim, p)
			if e.type == "death" and e.is_player:
				print("%3.0f min  DIED in %s to %s at rank %d" % [sim.tick / 1200.0, here, e.killer, p.rank()])
			if e.type == "info" and str(e.text).begins_with("Bought") and not "Gel" in str(e.text):
				print("%3.0f min  rank %d  %s, %d left" % [sim.tick / 1200.0, p.rank(), e.text, p.credits])
		sim.events.clear()
		stuck = sim.tick - int(state.since) > 45 * 1200 or sim.tick > 4 * 72000
	_show(sim, p)
	for place: String in hunting:
		print("hunting in %s: %.0f min" % [place, hunting[place] / 1200.0])
	if stuck and Errands.kind(sim) == "cleanroom":
		print("  site: jobs %s goal %s place %s" % [str(range(3).map(func(n: int) -> bool: return Site.has(sim, p, n))), str(_cleanroom_goal(sim, p)), str(sim.place)])
		for a in sim.actors:
			print("    %s %s hp %.0f/%d mind %d habit %s at %s path %s" % [a.display_name, a.look, a.hp, a.health_max, a.mind, a.habit, a.pos, str(a.path.slice(0, 3))])
	if stuck:
		for a in sim.actors:
			if a != p and (a.owner_id == p.id or a.mind == SimActor.Mind.CHASE):
				print("  %s at %s hp %.0f/%d mind %d target %d order %d attacking %s reach %.1f dist %.2f sees %s blocked '%s' mine '%s' path %d walk %s" % [a.display_name, a.pos, a.hp, a.health_max, a.mind, a.target_id, a.order_id, a.attacking, a.reach(), a.pos.distance_to(p.pos), sim.arena.sees(a.pos, p.pos), sim.blocked_reason(a, p, a.reach()), sim.blocked_reason(p, a, p.reach()), a.path.size(), sim.arena.walkable(a.pos, p.pos, true)])
		print("  me: attacking %s target %d fight_back %s charge %.0f sickness %d drone cooldown %s" % [p.attacking, p.target_id, p.fight_back, p.charge, p.sickness, str(p.cooldowns)])
		for t in 60:
			_live(sim, p, state)
			sim.step()
			for e in sim.events:
				if t < 40 and e.type != "swing":
					print("    tick %d %s" % [t, str(e).left(330)])
			sim.events.clear()
		var helper := Drone.of(sim, p)
		if helper and sim.by_id.has(helper.target_id):
			var mark := sim.find(helper.target_id)
			print("  drone after %s at %s hp %.0f/%d alive %s mind %d safe %s armor %d; drone at %s path %s dir %s progress %.1f weapon %d-%d; me armor %d barrier %.0f" % [mark.display_name, mark.pos, mark.hp, mark.health_max, mark.alive, mark.mind, sim.arena.is_safe(mark.pos), mark.armor_value(), helper.pos, str(helper.path), helper.move_dir, helper.attack_progress, helper.weapon_value(), helper.swing_most(), p.armor_value(), p.barrier])
		print("  walls near: low %s tall %s pits %s" % [str(sim.arena.low.filter(func(r: Rect2) -> bool: return r.grow(2.0).has_point(p.pos))), str(sim.arena.tall.filter(func(r: Rect2) -> bool: return r.grow(2.0).has_point(p.pos))), str(sim.arena.pits.filter(func(r: Rect2) -> bool: return r.grow(2.0).has_point(p.pos)))])
		print("stuck in %s at %s, hp %.0f, buffs %s, chased by %s, quests %s" % [last_place, p.pos, p.hp, str(p.buffs.map(func(b: Buff) -> String: return b.routine)), str(sim.actors.filter(func(a: SimActor) -> bool: return a.team == 1 and a.mind == SimActor.Mind.CHASE).map(func(a: SimActor) -> String: return "%s %s" % [a.display_name, a.pos])), str(p.quests)])
	print("END %s: %s, %.1f h, %d deaths" % [" ".join(args), "STUCK" if stuck else "Cleanroom Nine beaten", sim.tick / 72000.0, p.deaths])
	quit()


func _show(sim: Simulation, p: SimActor) -> void:
	var raised := {}
	for stat: String in p.attributes.keys() + p.skills.keys():
		raised[stat] = p.stat_base(stat)
	print("%3.0f min  ** RANK %d, %d free, hp %d charge %d, weapon %d-%d armor %d attack %d parry %d, %d cr, bases %s, worn %s" % [sim.tick / 1200.0, p.rank(), p.xp_free / 10, p.health_max, p.charge_max,
		p.weapon_value(), p.swing_most(), p.armor_value(), p.attack_total(), p.parry_total(), p.credits, str(raised), str(p.worn.values().map(func(i: Item) -> String: return i.title()))])


func _next(p: SimActor, spent: Dictionary) -> String:
	for stage: Dictionary in stages:
		var next := ""
		for stat: String in stage:
			if (GameData.skills.has(stat) and not p.knows(stat)) or p.stat_base(stat) >= int(stage[stat]):
				continue
			if next == "" or p.raise_cost(stat) < p.raise_cost(next):
				next = stat
		if next:
			return next
	return ActorFactory.next_raise(p, build, spent)


func _keep_up(sim: Simulation, p: SimActor, state: Dictionary) -> void:
	if sim.loot.any(func(pile: Dictionary) -> bool: return pile.pos.distance_to(p.pos) <= GameData.use_reach):
		order_only(sim, p, SimCommand.Type.TAKE_LOOT)
	for item in p.pack:
		if Compare.is_better(p, item):
			order_only(sim, p, SimCommand.Type.EQUIP, "", 0, item.id)
			break
	for item in p.pack:
		if item.def().has("bonus") and not p.worn.has(item.slots()[0]):
			order_only(sim, p, SimCommand.Type.EQUIP, "", 0, item.id)
	var pick := _next(p, state.spent) if sim.arena.map_id == GameData.home_map else ""
	if pick and p.xp_free >= p.raise_cost(pick) * 10:
		state.spent[pick] = int(state.spent.get(pick, 0)) + p.raise_cost(pick)
		order_only(sim, p, SimCommand.Type.RAISE, pick, 0, 1)
	if p.knows("repair") and sim.tick % 100 == 0 and p.worn.values().any(func(item: Item) -> bool: return item.stage > 0 and item.repairable() and p.skill_total("repair") >= int(item.tier_data().power)):
		order_only(sim, p, SimCommand.Type.REPAIR)


## Shops first, weapon before armor, then does what the other bot does.
func _at_home(sim: Simulation, p: SimActor, state: Dictionary) -> void:
	p.pace = 1
	if p.quests.keys().any(func(id: String) -> bool: return Quests.is_ready(p, id)):
		super(sim, p, state)
		return
	var pick := _next(p, state.spent)
	if pick and p.xp_free >= p.raise_cost(pick) * 10:
		return  # _keep_up is still spending
	if not Trade.worse(p).is_empty():
		_talk(sim, p, "s", SimCommand.Type.SELL_WORSE, "")
		return
	for family: String in ActorFactory.outfit_for(p):
		var stock := Trade.stock(p, sim.arena)
		stock.reverse()  # the best first
		for item in stock:
			var slot: String = GameData.gear.families[family].slot
			if item.family == family and p.cannot_use(item) == "" and (not p.worn.has(slot) or item.tier > (p.worn[slot] as Item).tier) and p.credits >= Trade.buy_price(item, p, sim.arena) \
					and not p.pack.any(func(i: Item) -> bool: return i.family == family and i.tier >= item.tier):
				_talk(sim, p, "s", SimCommand.Type.BUY, "%s %d" % [family, item.tier])
				return
	if p.credits >= 60 and Item.total(p.pack, func(i: Item) -> bool: return i.family == "med_gel") < 3:
		_talk(sim, p, "s", SimCommand.Type.BUY, "med_gel 0")
		return
	if hones and p.rank() >= 4:
		for item: Item in p.worn.values():
			if Trade.can_hone(item) and item.tier >= (2 if p.origin == "bruiser" else 1) and p.credits >= Trade.hone_price(item) + 100:
				for n in sim.arena.npcs:
					if n.key == "k":
						_walk_to(sim, p, n.pos)
						if p.pos.distance_to(n.pos) < GameData.use_reach * 0.8:
							order_only(sim, p, SimCommand.Type.HONE, "blades", 0, item.id)
				return
	super(sim, p, state)
