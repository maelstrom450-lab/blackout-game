class_name SimActor
extends RefCounted
## One combatant. Players, allies and enemies are all this class.

enum Mind { NONE, WANDER, CHASE, RETURN, FOLLOW, ERRAND }  # ERRAND: a place's own rules steer it
enum Stance { STANDING, WALKING, FIGHTING }

var id := 0
var display_name := ""
var team := 0
var is_player := false
var group := 0  # players with the same number share XP and quests
var origin := ""
var arch := ""  # the arch class chosen at promotion
var signature := ""  # the move a Paragon borrowed before quests taught them
var owner_id := 0  # drones follow their owner
var order_id := 0  # the enemy a drone was sent at
var drone_power := 0  # the skill a drone was built with
var drone_out := false  # your drone is using the link that steadies your aim
var drone_stance := "defend"  # when your drone fights: defend, assist or passive
var drone_quiet := false  # its hits no longer make enemies turn on it
var drone_pull := 0  # percent of its health at which it comes back by itself, 0 for never
var guard_id := 0  # the friend a drone looks after
var pulled := false  # a hurt drone came back, and does so only once until it is repaired
var resting := false  # and it fights nobody until then, or until you send it
var holding := false  # a drone told to wait at its post
var post := Vector2.ZERO
var post_map := ""
var natural: Dictionary = {}  # weapon and armor that are part of the body
var tier := ""
var enemy_rank := 0
var variant := ""  # a tougher kind of enemy with a matching reward
var folk := ""  # which of a place's own people, see folk.json
var look := ""  # a body and habits of its own, see errands.json
var face: Dictionary = {}  # what a player chose to look like, see Looks. Empty means the usual look of the class
var habit := ""  # what a fighter with habits is doing: guard, limp, rest, waits or done

# Base values. Only the simulation raises these.
var skills: Dictionary = {}
var attributes: Dictionary = {}
var base_health := 50
var base_charge := 50
var health_max := 50  # base, rank and gear together
var charge_max := 50
var endurance_max := 100
var worn: Dictionary = {}  # slot to Item
var spare: Dictionary = {}  # the other set of gear, complete in itself
var tested := false  # the test console was used on them, so they only play alone
var second := false  # wearing the second set
var pack: Array[Item] = []
var storage: Array[Item] = []
var left: Dictionary = {}  # worn, spare and pack waiting at the door of the last lab
var credits := 0
var amps := 0  # earned in the Dim Blocks, spent at the vault there
var offer_seed := 1  # changes when a contract is taken
var contracts_done := 0
var luck := 0  # found by exploring; may save you from a killing blow
var depth_best := 0  # the Shaft record
var wings: Dictionary = {}  # beaten parts of the Descent
var perks: Dictionary = {}  # perk to levels bought
var keys: Dictionary = {}  # maps whose vault key you carry, and "map number" for door keys
var opened: Dictionary = {}  # shortcuts you opened
var found: Dictionary = {}  # landmarks discovered
var shrines: Dictionary = {}  # maps whose shrine a Paragon has found
var red_door := ""  # the map whose red door you have already spotted on this visit
var at_shrine := false
var explored: Dictionary = {}  # map to the squares seen
var quests: Dictionary = {}  # accepted quest to progress
var quests_done: Dictionary = {}  # quest to times finished
var tracked := ""  # the quest the arrow follows, or empty to let it pick
var known_kinds: Dictionary = {}  # enemy kinds already beaten once
var strikes: Dictionary = {}  # map to who you have beaten there since the last strike, see Strikes
var tempo := 1.0  # attack speed share
var rank_pool_share := 1.0  # bosses get more health for each rank
var sheet: Dictionary = {}  # an enemy's row in the sheets, where its weapon and armor value come from
var wards: Array = []  # what it casts on itself in a fight
var heals_below := 0.0  # the share of its health under which it uses Mend
var buffs: Array[Buff] = []
var mend_as_regen := false
var fight_back := false  # hits whoever hits you. Off, you stand, parry and heal at the full rate
var answering := false  # attacking because of that, not because you were told to
var foe_id := 0  # who swung at you last
var xp_total := 0  # tenths
var xp_free := 0  # tenths

# Live state
var alive := true
var pace := 1  # careful, steady or fast
var winded := false  # too tired to go fast
var xp_owed := 0.0  # tenths, from damage dealt
var xp_dealt := 0  # tenths already paid for damage and not yet shown in the log
var dash_move := "rush"
var echoes: Array[Dictionary] = []  # Aftershock hits still to land: {ticks, damage, source}
var paid_damage := 0.0  # how much of this enemy's health has paid XP
var hp := 50.0
var charge := 50.0
var endurance := 100.0
var barrier := 0.0  # seconds a Barrier has left. The more, the more armor it gives
var parry_bonus := 0.0  # Slippery enemies
var pos := Vector2.ZERO
var prev_pos := Vector2.ZERO
var facing := Vector2.DOWN
var move_dir := Vector2.ZERO
var speed := 5.0
var target_id := 0
var attacking := false
var attack_progress := 0.0
var cast_routine := ""
var cast_target := 0
var shot_wait := 0  # ticks until the next enemy may aim at this one
var cast_left := 0
var spell := ""  # what a player is casting now
var spell_target := 0
var spell_left := 0
var spell_of := 0
var spells: Array = []  # and what waits: the routine, on whom, whether it is from renewing all buffs
var cooldowns: Dictionary = {}
var move_wait := 0  # ticks until the next move or spell, after an instant move
var next_move: Array = []  # what was asked for meanwhile: the routine and on whom
var flash_ticks := 0
var combat_ticks := 0  # above zero means in combat
var sickness := 0  # stacks that weaken repeated heals
var sickness_ticks := 0
var stun_ticks := 0
var acted_ticks := 0  # recently attacked or cast
var moving := false
var dash_target := 0
var dash_ticks := 0
var combo := 0
var combo_ticks := 0
var deaths := 0
var body: Dictionary = {}  # where you died last and the XP it holds, see Remains
var kills := 0

# Enemy mind
var mind := Mind.NONE
var home := Vector2.ZERO
var path: Array[Vector2] = []
var waits := false  # stands still until someone acts against it
var statue := ""  # "asleep" until something hits it, "waiting" until someone comes close
var dive_to := Vector2.ZERO  # where it comes down
var machine_share := 1.0  # how much of a drone's damage gets through
var said_yes := false  # said yes at the terminal behind the Gatekeeper
var past_door := false  # inside the room no magic gets into
var wait_ticks := 0
var lost_ticks := 0
var ignore_ticks := 0
var sneaking := false
var patrols := false
var holds_key := false
var gate_key := ""  # the locked door this one has the key to
var act := 0  # how many of its acts a boss has begun
var called := false  # has already shouted for help
var refill := false  # one of a supply that never ends: pays half and drops nothing
var early := false  # a boss back sooner than usual, for the next one with the quest: drops and pays like an ordinary enemy

var _cache: Dictionary = {}


## Call after changing any base value, item or buff so totals are recomputed.
func touch() -> void:
	_cache.clear()
	var per_rank: Dictionary = GameData.enemies if origin == "" else GameData.origins[origin]
	var ranks := rank() if origin == "" else mini(rank(), int(GameData.num("rank_pools_until")))  # later ranks raise attribute caps instead
	health_max = roundi((base_health + roundi(ranks * int(per_rank.rank_health) * rank_pool_share) + int(item_sum("health"))) * perk("health"))
	charge_max = roundi((base_charge + ranks * int(per_rank.rank_charge) + int(item_sum("charge"))) * perk("charge"))
	endurance_max = int(GameData.num("endurance_max")) + int(item_sum("endurance"))
	hp = minf(hp, health_max)
	charge = minf(charge, charge_max)


## 1.0, or more with levels in a perk.
func perk(id: String) -> float:
	return 1.0 + float(GameData.descent.perks[id].per) * int(perks[id]) if perks.has(id) else 1.0


## What the arch class and the implant change. Shares multiply; for the rest the larger counts.
func path_mod(key: String, neutral: float) -> float:
	var out := float(GameData.paths[arch].mods.get(key, neutral)) if arch else neutral
	if worn.has("implant"):
		var own := float((worn.implant as Item).def().get("rules", {}).get(key, neutral))
		return out * own if neutral == 1.0 else maxf(out, own)
	return out


func class_title() -> String:
	return str(GameData.paths[arch].name if arch else GameData.origins[origin].name)


## Where this character can put an item. Some may hold a second weapon.
func slots_for(item: Item) -> Array[String]:
	var out := item.slots()
	if item.is_weapon() and not item.def().has("two_handed") and path_mod("dual", 0.0) > 0.0:
		out.append("off")
	return out


func rank() -> int:
	@warning_ignore("integer_division")
	return enemy_rank if team == 1 else Rules.rank_for_xp(xp_total / 10)


func buff_sum(mod: String) -> int:
	var key := "+" + mod
	if _cache.has(key):
		return _cache[key]
	var sum := 0
	for b in buffs:
		sum += int(b.mods.get(mod, 0))
	_cache[key] = sum
	return sum


func attribute_total(attribute: String) -> int:
	return maxi(1, int(attributes[attribute]) + buff_sum("attributes") + int(item_sum(attribute)) + shrine_gift("attributes"))


## What the shrines give a Paragon. Most of it needs the Lanternbrand in hand.
func shrine_gift(what: String) -> int:
	if shrines.is_empty():
		return 0
	return Shrines.gift(Shrines.count(self), what, worn.has("main") and main_item().family == "lanternbrand")


func attribute_sum() -> int:
	var sum := 0
	for a: String in attributes:
		sum += int(attributes[a])
	return sum


## How strong a spell can be on you. Your own only has to stay within your attributes. From others and from Ghosts you can take less,
## as in the original, but by all five attributes instead of two. A drone takes whatever its owner may.
func spell_cap(own: bool) -> int:
	return attribute_sum() if own or not is_player else floori(attribute_sum() * GameData.num("spell_cap_share"))


func skill_total(skill: String) -> int:
	if _cache.has(skill):
		return _cache[skill]
	# Everyone shakes off and shrugs off a little, through the attributes behind it.
	if not skills.has(skill) and not skill in ["resistance", "immunity"]:
		return 0
	var bonus := "blades" if skill in ["two_hand", "staff"] else skill  # gear and effects call every kind Weapon Skill
	var total := int(skills.get(skill, 0)) + linked_share(skill) + int(item_sum(bonus)) + buff_sum(bonus)
	_cache[skill] = total
	return total


## What the three attributes behind a skill add to it: a fifth of their sum.
func linked_share(skill: String) -> int:
	var linked := 0
	for a: String in links(skill):
		linked += attribute_total(a)
	@warning_ignore("integer_division")
	return linked / 5


## The attributes behind a skill. A knife runs on Wits, other one-handers on Muscle.
func links(skill: String) -> Array:
	return weapon_data().get("links", GameData.skills.blades.links) if skill == "blades" else GameData.skills[skill].links


## The skill that swings and parries with what is in hand. Bare hands use the better one. Enemies have only one.
func weapon_skill() -> String:
	if worn.has("main"):
		return needed_skill(main_item())
	return "two_hand" if stat_base("two_hand") > stat_base("blades") else "blades"


func needed_skill(item: Item) -> String:
	return "blades" if origin == "" and item.is_weapon() else item.need_skill()


## Recovery and Focus help a player a little before they are learned, through the attributes behind them.
func resting_total(skill: String) -> int:
	return linked_share(skill) if is_player and not knows(skill) else skill_total(skill)


func knows(skill: String) -> bool:
	return skills.has(skill)


## How hard a stat is to raise, and how far it goes. Every class has its own table.
func aptitude(stat: String) -> Dictionary:
	if origin == "":
		return GameData.tuning.aptitudes.main
	var table: Dictionary = GameData.origins[origin].aptitudes.duplicate()
	if arch:
		table.merge(GameData.paths[arch].get("aptitudes", {}), true)
	var group: String = GameData.skills[stat].group if GameData.skills.has(stat) else ""
	return GameData.tuning.aptitudes[table.get(stat, table.get(group, "poor"))]


func stat_base(stat: String) -> int:
	if stat == "health":
		return base_health
	if stat == "charge":
		return base_charge
	if attributes.has(stat):
		return attributes[stat]
	return skills.get(stat, 0)


func stat_total(stat: String) -> int:
	if stat == "health":
		return health_max
	if stat == "charge":
		return charge_max
	return attribute_total(stat) if attributes.has(stat) else skill_total(stat)


func stat_cap(stat: String) -> int:
	if tier != "":
		return int(MonsterTemplate.def().caps["pool" if stat in ["health", "charge"] else "attribute" if attributes.has(stat) else "skill"])
	var pool := "pool_" if stat == "health" or stat == "charge" else ""
	var late := clampi(rank() - int(GameData.num("rank_pools_until")) + 1, 0, 5) if origin != "" and attributes.has(stat) else 0
	if arch == "":
		return int(aptitude(stat)[pool + "cap"]) + late
	var group: String = GameData.skills[stat].group if GameData.skills.has(stat) else ""
	var caps: Dictionary = GameData.paths[arch].caps
	return int(caps.get(stat, caps.get(group, aptitude(stat)["arch_" + pool + "cap"]))) + late


func raise_cost(stat: String) -> int:
	var n := stat_base(stat)
	var d := int(aptitude(stat).d)
	if stat == "health" or stat == "charge":
		return Rules.pool_cost(n, d)
	return Rules.attribute_cost(n, d) if attributes.has(stat) else Rules.skill_cost(n, d)


func add_base(stat: String, amount: int) -> void:
	if stat == "health":
		base_health += amount
		touch()
		hp += amount
	elif stat == "charge":
		base_charge += amount
		touch()
		charge += amount
	elif attributes.has(stat):
		attributes[stat] = int(attributes[stat]) + amount
	else:
		skills[stat] = int(skills[stat]) + amount
	touch()


func item_sum(mod: String) -> float:
	var sum := 0.0
	for slot: String in worn:
		sum += float((worn[slot] as Item).mods.get(mod, 0.0)) + (0 if sheet else (worn[slot] as Item).given(mod))
	return sum


func main_item() -> Item:
	return worn.get("main")


func weapon_data() -> Dictionary:
	return natural if natural else main_item().def() if worn.has("main") else GameData.gear.families.fists


func weapon_name() -> String:
	if GameData.errands.looks.has(look) and GameData.errands.looks[look].has("weapon"):
		return GameData.errands.looks[look].weapon
	if folk and Folk.body(folk).has("weapon"):
		return Folk.body(folk).weapon
	return main_item().title() if worn.has("main") else str(weapon_data().name)


func reach() -> float:
	return weapon_data().range


## Reflex, Muscle and pace, in points. Every weapon is as fast as the next; whoever holds it makes the difference.
func base_speed() -> float:
	return GameData.num("speed_base") + (attribute_total("reflex") + attribute_total("muscle")) / GameData.num("attributes_per_speed") + (GameData.num("enemy_speed") if origin == "" else float(pace_now().speed))


func attack_rate() -> float:
	var speed := base_speed() + attribute_total("reflex") / GameData.num("reflex_per_attack_speed") + buff_sum("haste") - buff_sum("slowed")
	return maxf(20.0, speed) / GameData.num("speed_per_swing") * tempo


## Walking speed as a share of the usual: Reflex, Muscle, pace, Quicken and Slow.
func move_share() -> float:
	var usual := GameData.num("speed_base") + 2.0 * GameData.num("attribute_start") / GameData.num("attributes_per_speed") + GameData.num("move_speed_extra")
	var quick := base_speed() + GameData.num("move_speed_extra") - (GameData.num("enemy_speed") if origin == "" else 0.0)
	return maxf(0.3, (quick + (buff_sum("haste") - buff_sum("slowed")) * 2.0 / 3.0) / usual)


## Ticks until a move is ready again. Signal shortens the wait a little.
func recharge(seconds: float) -> int:
	return maxi(1, GameData.ticks(seconds / (1.0 + attribute_total("signal") / GameData.num("signal_per_cooldown") / 100.0)))


func pace_now() -> Dictionary:
	return GameData.tuning.paces[mini(pace, 1) if winded else pace]


## The share of damage that is left after Taunt and Bracing. Drones take half.
func taken_share() -> float:
	var braced := maxf(0.0, 1.0 - skill_total("bracing") / GameData.num("bracing_per") / 100.0)
	return (1.0 - minf(GameData.num("guard_most"), buff_sum("guard")) / 100.0) * braced * float(natural.get("taken", 1.0))


## What Finesse multiplies everything you do to an enemy by, before armor.
func dealt_share() -> float:
	return 1.0 + skill_total("finesse") / GameData.num("finesse_per") / 100.0


## Percent of plain swings that hit critically. Drones never do. As in the original, what Nerve, Precision and
## the shrines give is added up first, and then raises the chance of the weapon itself.
func crit_chance(with_shrines := true) -> float:
	if origin == "" and sheet.is_empty():
		return 0.0
	return float(weapon_data().crit) * (1.0 + attribute_total("nerve") * GameData.num("crit_per_nerve") + skill_total("precision") / GameData.num("crit_precision_divisor") + (shrine_gift("crit") if with_shrines else 0) / 100.0)


## How far a shout carries. It grows a little with the skill.
func shout_reach(routine: String) -> float:
	return float(GameData.routines[routine].radius) * (1.0 + skill_total(routine) / 800.0) * path_mod("shout_reach", 1.0)


## Endurance a move takes. A class pays less for what is its own.
func endurance_cost(routine: String) -> float:
	var def: Dictionary = GameData.routines[routine]
	return float(def.get("endurance_" + origin, def.get("endurance", 0.0)))


## Seconds before a move is ready again, before Signal shortens it.
func cooldown_of(routine: String) -> float:
	var def: Dictionary = GameData.routines[routine]
	return float(def.get("cooldown", 0.0)) + skill_total(routine) * float(def.get("cooldown_per", 0.0))


## What a critical hit multiplies a swing by.
func crit_multiplier() -> float:
	return GameData.num("crit_multiplier") + (main_item().crit_power() if worn.has("main") else 0.0) + shrine_gift("crit_power") / 100.0


## The power a routine is cast with. Some classes get more out of their skill than others, and so do high-ranking enemies.
func cast_power(skill: String) -> int:
	return floori(skill_total(skill) * cast_share() + 0.0001) if skill in GameData.tuning.cast_skills else skill_total(skill)


func cast_share() -> float:
	if origin == "":
		return 1.0 + maxf(0.0, rank() - GameData.num("enemy_cast_from")) * GameData.num("enemy_cast_per_rank")
	return path_mod("cast_share", float(GameData.origins[origin].get("cast_share", 1.0))) + shrine_gift("cast") / 100.0


## How good you are with what is in your hand. Your weapon skill is no use without a weapon: bare hands have a small
## skill of their own, like Hand to Hand in the original, which starts at 4 and leans on the same attributes.
func fighting_skill() -> int:
	if is_player and not worn.has("main"):
		return int(GameData.num("bare_hands")) + linked_share("blades")
	return skill_total(weapon_skill())


## Your chance to hit: the weapon in hand, a second blade, and Tactics.
func attack_total() -> int:
	var second := floori(skill_total("dual_wield") * GameData.num("dual_hit_share")) if worn.has("off") and (worn.off as Item).is_weapon() else 0
	return maxi(0, fighting_skill() + second + tactics_bonus() + buff_sum("to_hit") + shrine_gift("to_hit"))


## A sixth of Tactics helps you hit and parry. A drone fights with its owner's.
func tactics_bonus() -> int:
	return floori(int(natural.get("tactics", skill_total("tactics"))) * GameData.num("tactics_share"))


## What the Shield skill adds to your parry while you hold one.
func shield_bonus() -> int:
	if not worn.has("off") or (worn.off as Item).family != "shield":
		return 0
	return floori(skill_total("shielding") * path_mod("shield_share", 1.0) * GameData.num("shield_parry_share"))


## Seconds a parry takes off the wait for the next Spike.
func parry_loads() -> float:
	return float(GameData.routines.blast.parry_loads)


## A player who chose not to hit back and is standing still keeps a full guard.
func stands_ground() -> bool:
	return is_player and not fight_back and not attacking and not moving


## Weapon skill turns blows aside as well as landing them. The Shield skill and Tactics add to that.
func parry_total() -> int:
	var braced := int(GameData.origins[origin].get("standing_parry", 0)) if stands_ground() else 0
	return maxi(0, braced + floori(fighting_skill() * (1.0 + parry_bonus + (float(GameData.errands.coldsite.army.drilled) if cooldowns.has("drilled") else 0.0))) + tactics_bonus() + shield_bonus() + int(item_sum("parry")) + buff_sum("to_parry") + shrine_gift("to_parry"))


## The most Muscle can add to a swing. Each swing adds anything from nothing to this.
func muscle_most() -> int:
	return floori(attribute_total("muscle") * GameData.num("muscle_damage_share"))


## The most a swing can do before armor: the weapon, 0 to 7 of luck, and Muscle.
func swing_most() -> int:
	return weapon_value() + int(GameData.num("weapon_roll")) + maxi(0, muscle_most() - 1)


## What a blow that needs no roll hits with, such as a slam.
func heavy_value() -> int:
	return floori((weapon_value() + swing_most()) / 2.0)


## What Gear Mastery makes of a weapon ("weapon") or of everything worn ("armor") that gives `own` by itself.
func mastery(own: int, part: String) -> int:
	if not knows("mastery") or origin == "":
		return 0
	var from: Dictionary = GameData.origins[origin]
	var share := path_mod("mastery_" + part, 0.0)
	if share == 0.0:
		share = float(from.get("mastery_share", GameData.num("mastery_share")))
	return floori(minf(skill_total("mastery") * share, own * float(from.get("mastery_most", GameData.num("mastery_most")))))


## Damage before armor and Muscle: the weapon, Gear Mastery and Sharpen. Skill decides whether you hit, not how hard.
func weapon_value() -> int:
	var own := maxi(int(sheet.weapon), _held_worth()) if sheet else main_item().weapon_value() if worn.has("main") else int(weapon_data().weapon[0])
	if worn.has("off") and (worn.off as Item).is_weapon():
		own += floori((worn.off as Item).weapon_value() * GameData.num("off_hand_share"))
	if weapon_data().has("two_handed"):
		own = roundi(own * path_mod("two_handed_value", 1.0))
	return maxi(1, roundi((own + mastery(own, "weapon") + buff_sum("weapon_value")) * perk("weapon")))


## Damage stopped per hit: worn armor, Gear Mastery, Plating, and a Barrier that is still up.
func armor_value() -> int:
	if not _cache.has("*armor"):
		var own := maxi(int(sheet.get("armor", natural.get("armor", 0))), _worn_worth())
		if sheet and team == 1:  # a bit softer than in the original (2026-12-26)
			own = roundi(own * GameData.num("boss_armor" if tier == "boss" else "enemy_armor"))
		if sheet.is_empty():
			for slot: String in worn:
				own += (worn[slot] as Item).armor_value()
		var sum := own + buff_sum("armor_value") + mastery(own, "armor")
		_cache["*armor"] = roundi(maxi(0, sum) * path_mod("armor_value", 1.0) * perk("armor"))
	return int(_cache["*armor"]) + barrier_armor()


## What the Barrier adds now. It starts at a quarter of its power and fades as it wears out.
func barrier_armor() -> int:
	if barrier <= 0.0:
		return 0
	var thin := float(GameData.origins[origin].get("barrier_thin", 1.0)) if origin else 1.0
	return floori(barrier / (float(GameData.routines.barrier.seconds_per_armor) * thin)) + 1


## Seconds a fresh Barrier lasts when nothing hits it.
func barrier_full() -> float:
	return cast_power("barrier") * float(GameData.routines.barrier.seconds_per_power)


## A jack for Spike. Gangers have it wired to a pistol, and shoot. In the data it is still "gun", and the skill "blast".
func has_gun() -> bool:
	return worn.has("off") and (worn.off as Item).def().has("blast") or sends_by_blade()


## In the original nobody needs anything to cast. A Paragon with both hands on a weapon sends Spike through it.
func sends_by_blade() -> bool:
	return origin == "paragon" and worn.has("main") and main_item().def().has("two_handed")


## Players, and copies of them, go straight into the head. Everyone else needs the pistol.
func spikes() -> bool:
	return origin != "" and has_gun()


## A Breaker is Spike or Drone, never both at once: a drone that is out takes most of Spike's punch.
func blast_share() -> float:
	return perk("blast") * (float(GameData.routines.drone.pistol_share) if drone_out else 1.0)


func blast_total() -> int:
	return floori((skill_total("blast") + ((worn.off as Item).blast_value() if has_gun() and worn.has("off") and sheet.is_empty() else 0)) * cast_share() + 0.0001)


## Why this item cannot be used, or "" if it can.
func cannot_use(item: Item) -> String:
	if origin == "":
		return "" if _suits(item) else "Too good for it"
	if item.need_skill() != "" and not knows(item.need_skill()):
		return "%s can't use this" % display_name
	if rank() < item.need_rank():
		return "Needs rank %s" % GameData.rank_names[item.need_rank()]
	var missing: Array[String] = []
	var needs := item.needs()
	for stat: String in needs:
		if stat_base(stat) < int(needs[stat]):
			missing.append("%s %d" % [GameData.stat_name(stat), needs[stat]])
	return "Needs " + " and ".join(missing) if missing else ""


## An enemy wears the best its attributes and its skill allow, by the same rules as a player.
func _suits(item: Item) -> bool:
	if sheet.is_empty():
		return true
	var needs := item.needs()
	for stat: String in needs:
		if stat_base(stat) < int(needs[stat]) if attributes.has(stat) else int(sheet.get("shot" if stat == "blast" else "hit", 0)) < int(needs[stat]):
			return false
	return true


## An enemy counts as the better of its sheet and its gear. A weapon counts as a one-hander of its tier, so that the kind of
## weapon it happens to carry makes no difference, and a shield is left out: the sheet has its parry already.
## Salvage is no upgrade: the first enemies stay as they are in the original.
func _held_worth() -> int:
	return int(GameData.gear.families.blade.weapon[main_item().tier]) if team == 1 and worn.has("main") and main_item().tier > 0 and not main_item().def().has("single") else 0


func _worn_worth() -> int:
	var sum := 0
	if sheet and team == 1:
		for slot: String in worn:
			sum += (worn[slot] as Item).armor_value() if slot != "off" and (worn[slot] as Item).tier > 0 else 0
	return sum


## Whether this class could ever use it, with everything it needs raised as far as it goes.
func could_use(item: Item) -> bool:
	if item.need_skill() != "" and not knows(item.need_skill()):
		return false
	var needs := item.needs()
	return needs.keys().all(func(stat: String) -> bool: return int(needs[stat]) <= stat_cap(stat))


func find_item(item_id: int, list := pack) -> Item:
	for i in list:
		if i.id == item_id:
			return i
	return null


func can_use(routine: String) -> bool:
	var def: Dictionary = GameData.routines[routine]
	if def.has("quest"):  # taught once, never raised
		return quests_done.has(def.quest)
	if def.has("origins"):  # one class has it from the start, and a Paragon may pick it up
		return origin in def.origins or origin == "paragon" and quests_done.has(def.get("pick_quest", ""))
	return knows(routine)

func stance() -> Stance:
	if attacking or cast_routine != "" or spell != "" or dash_target != 0:
		return Stance.FIGHTING
	return Stance.WALKING if moving else Stance.STANDING


## Natural health per second: full while standing, a quarter walking, an eighth fighting.
## What you do counts, not what is done to you: standing still under attack heals in full.
func natural_regen(as_stance: Stance) -> float:
	var t := GameData.tuning
	var full: float = t.regen_scale * (t.regen_base + resting_total("recovery") + skill_total("recovery") * health_max / float(t.regen_health_divisor)) * perk("regen")
	return full * (stance_share(as_stance) + worn_regen("always"))


## Endurance per second. The same rule again, with Rest.
func endurance_regen() -> float:
	var t := GameData.tuning
	return t.endurance_scale * (t.endurance_base + resting_total("rest") + skill_total("rest") * endurance_max / float(t.endurance_divisor))


## Some things around your neck keep a share of your full recovery going, whatever you do. The key says when.
func worn_regen(key: String) -> float:
	return float((worn.neck as Item).def().get("regen", {}).get(key, 0.0)) if worn.has("neck") else 0.0


func stance_share(as_stance: Stance) -> float:
	return [1.0, GameData.num("regen_walking"), GameData.num("regen_fighting")][as_stance]


## Charge per second. The same rule as health, with Focus in place of Recovery. Only standing in a fight is ours: there you
## get half back, not all of it: the full rate pays for every Spike at every rank (2026-12-26).
func charge_regen(as_stance: Stance) -> float:
	var t := GameData.tuning
	var share := stance_share(as_stance)
	if as_stance == Stance.FIGHTING:
		share += worn_regen("charge_fighting")
	elif as_stance == Stance.STANDING and is_player and combat_ticks > 0:
		share = GameData.num("charge_braced") + worn_regen("charge_braced")
	return t.regen_scale * (t.charge_regen_base + resting_total("focus") + skill_total("focus") * charge_max / float(t.regen_health_divisor)) * (share + worn_regen("always"))


## What a routine costs now. Below 100 skill a player pays that percent of the price, but at least 5.
## Spike instead costs more the harder it hits, and much less for those who live by it.
func charge_cost(routine: String) -> float:
	var def: Dictionary = GameData.routines[routine]
	var full := float(def.get("charge", 0.0))
	if routine == "blast":
		var share := float(GameData.origins.get(origin, {}).get("blast_cost_share", 1.0))
		return (full + floorf(blast_total() / float(def.charge_per_power))) * path_mod("blast_cost_share", share)
	if not is_player or full <= GameData.num("charge_cost_least") or not GameData.skills.has(routine):
		return full
	return clampf(full * skill_total(routine) / GameData.num("charge_cost_full_at"), GameData.num("charge_cost_least"), full)


func find_buff(routine: String) -> Buff:
	for b in buffs:
		if b.routine == routine:
			return b
	return null


## A separate copy for previews and repeated test fights.
func copy() -> SimActor:
	var c := SimActor.new()
	for key: String in ["id", "display_name", "team", "is_player", "origin", "arch", "tier", "owner_id", "drone_power", "variant", "look", "folk", "enemy_rank", "base_health", "base_charge", "health_max", "charge_max", "endurance", "endurance_max", "tempo", "parry_bonus", "rank_pool_share", "pace", "winded", "luck", "credits", "xp_total", "xp_free", "alive", "hp", "charge", "barrier", "pos", "prev_pos", "speed", "mind", "home", "mend_as_regen", "fight_back", "combat_ticks"]:
		c.set(key, get(key))
	c.skills = skills.duplicate()
	c.attributes = attributes.duplicate()
	c.perks = perks.duplicate()
	c.shrines = shrines.duplicate()
	c.face = face.duplicate()
	c.natural = natural.duplicate()
	c.sheet = sheet
	c.wards = wards.duplicate()
	c.heals_below = heals_below
	for slot: String in worn:
		c.worn[slot] = (worn[slot] as Item).copy()
	for b in buffs:
		var n := Buff.new()
		n.heal_per_second = b.heal_per_second
		n.routine = b.routine
		n.source_id = b.source_id
		n.power = b.power
		n.stacks = b.stacks
		n.ticks_left = b.ticks_left
		n.mods = b.mods.duplicate()
		c.buffs.append(n)
	return c
