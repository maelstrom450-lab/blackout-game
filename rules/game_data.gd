class_name GameData
extends RefCounted
## Loads every data file once. Nothing here knows about scenes or nodes.

static var tuning: Dictionary
static var skills: Dictionary
static var attributes: Array
static var origins: Dictionary
static var routines: Dictionary
static var enemies: Dictionary
static var sheets: Dictionary  # what each kind of enemy has at each rank, from The Last Gate
static var folk: Dictionary  # who lives where
static var breeds: Dictionary  # which of The Last Gate's families an area is built from
static var gear: Dictionary
static var maps: Dictionary
static var plans: Dictionary = {}  # hand-made zones, drawn in design/
static var home_map: String
static var use_reach: float
static var world: Dictionary
static var errands: Dictionary  # the rules of places with a job of their own
static var shrines: Dictionary  # the red doors only a Paragon can open, in order of difficulty
static var controls: Dictionary
static var people: Dictionary  # how the townspeople look, and who they are
static var path_rules: Dictionary
static var paths: Dictionary
static var contracts: Dictionary
static var descent: Dictionary
static var entrances: Dictionary  # who introduces themselves, and with which words
static var guide: Dictionary  # the field guide
static var notes: Dictionary  # what lies around to be read, by map
static var quests: Dictionary
static var quest_rules: Dictionary
static var rank_names: Array
static var rank_xp: Array[int] = []


static func _static_init() -> void:
	tuning = read("tuning")
	var s := read("skills")
	skills = s.skills
	attributes = s.attributes
	origins = read("origins")
	routines = read("routines")
	enemies = read("enemies")
	sheets = read("sheets")
	folk = read("folk")
	breeds = read("breeds")
	gear = read("gear")
	world = read("maps")
	maps = world.maps
	home_map = world.home
	for id: String in maps:
		if maps[id].has("plan"):
			plans[id] = read("plans/" + str(maps[id].plan))
	use_reach = world.use_reach
	errands = read("errands")
	shrines = read("shrines")
	controls = read("controls")
	people = read("people")
	path_rules = read("paths")
	paths = path_rules.paths
	contracts = read("contracts")
	descent = read("descent")
	entrances = read("entrances")
	guide = read("guide")
	notes = read("notes")
	quest_rules = read("quests")
	quests = quest_rules.quests
	var r := read("ranks")
	rank_names = r.names
	for x: float in r.total_xp:
		rank_xp.append(int(x))


static func read(file: String) -> Dictionary:
	var path := "res://data/%s.json" % file
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	assert(parsed is Dictionary, "Bad data file: " + path)
	return parsed


static func num(key: String) -> float:
	return tuning[key]


static func ticks(seconds: float) -> int:
	return roundi(seconds * Simulation.TICKS_PER_SECOND)


static func stat_name(stat: String) -> String:
	return skills[stat].name if skills.has(stat) else stat.capitalize()


## What gear and effects call a stat. One bonus serves whichever weapon you hold.
static func bonus_name(stat: String) -> String:
	return "Weapon Skill" if stat == "blades" else stat_name(stat)


## What using a skill is called, when that differs from its name.
static func move_name(stat: String) -> String:
	return skills[stat].get("move", skills[stat].name) if skills.has(stat) else stat.capitalize()
