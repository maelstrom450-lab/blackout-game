class_name SimCommand
extends RefCounted
## A request to the simulation. Later, clients will send these to the host.

enum Type { MOVE, ATTACK, STOP_ATTACK, CAST, REFRESH_BUFFS, RAISE, TOGGLE_MEND, FIGHT_BACK, PACE,
	EQUIP, UNEQUIP, SWAP_SET, USE_ITEM, DROP, SORT, TAKE_LOOT, REPAIR, TRAVEL, PROMOTE, PERK, LOOM, CONTRACT_START, USE_RELAY, OPEN_CACHE, OPEN_VAULT, OPEN_GATE, USE_SWITCH, ERRAND, QUEST_ACCEPT, QUEST_FINISH, QUEST_DROP, QUEST_TRACK, BUY, SELL, SELL_WORSE, STORE, UNSTORE, IMPLANT, CHIP_SET, CHIP_MERGE, CHIP_TUNE, CHIP_MERGE_ALL, BUY_AMPS, PICK_CAP, MAKE_GEM, SET_GEM, FLIP_RING, SKIP, DRONE, BEAM,
	DEBUG_SPAWN, DEBUG_CLEAR, DEBUG_GRANT_XP, DEBUG_SET_ORIGIN, DEBUG_BUFFS, DEBUG_TEACH, DEBUG_ITEM, DEBUG_BUILD, DEBUG_GEAR, DEBUG_CREDITS }

var type: Type
var actor_id := 0
var target_id := 0
var direction := Vector2.ZERO
var key := ""  # routine, stat, slot, tier or origin
var amount := 0  # a count, or an item id
var rank := 0
var style := "mixed"  # mixed, melee or guns


static func make(command_type: Type, actor: int, key_name := "", target := 0, value := 0) -> SimCommand:
	var c := SimCommand.new()
	c.type = command_type
	c.actor_id = actor
	c.key = key_name
	c.target_id = target
	c.amount = value
	return c


## Everything another computer needs to give the same order.
func pack() -> Array:
	return [type, actor_id, target_id, direction, key, amount, rank, style]


## Null if it makes no sense.
static func unpack(d: Array) -> SimCommand:
	if d.size() != 8 or not (d[0] is int and d[1] is int and d[2] is int and d[3] is Vector2 and d[4] is String and d[5] is int and d[6] is int and d[7] is String):
		return null
	if d[0] < 0 or d[0] >= Type.size() or d[4].length() > 60 or d[7].length() > 10:
		return null
	var c := make(d[0], d[1], d[4], d[2], d[5])
	c.direction = d[3]
	c.rank = d[6]
	c.style = d[7]
	return c


static func move(actor: int, dir: Vector2) -> SimCommand:
	var c := make(Type.MOVE, actor)
	c.direction = dir
	return c


static func spawn(actor: int, tier: String, enemy_rank: int, count: int, enemy_style := "mixed") -> SimCommand:
	var c := make(Type.DEBUG_SPAWN, actor, tier, 0, count)
	c.rank = enemy_rank
	c.style = enemy_style
	return c
