class_name Wardrobe
extends RefCounted
## What everybody wears: street armor, long coats, chrome limbs, visors and neon trim, put together from a few pieces.
## A body is made once for each outfit and shared by all who wear it.

const DARK := Color("20232b")
const LEATHER := Color("3a2e28")
const CHROME := Color("aeb8c4")
const STEEL := Color("5c6672")
const SKINS: Array[Color] = [Color("d9a988"), Color("b98260"), Color("8a5a3e"), Color("5e3d2c"), Color("e3bfa2"), Color("c79a78")]
const HAIR: Array[Color] = [Color("1c1a1e"), Color("4a2f20"), Color("8a8c94"), Color("b8552c"), Color("d8c088"), Color("35c8c0"), Color("e0489a")]
const MOST := 160  # outfits kept ready

static var _made: Dictionary = {}

var s := Sculpt.new()
var plan := {"kind": "person", "wide": 1.0}
var w := 1.0  # how broad
var neon := Color.WHITE
var dice := RandomNumberGenerator.new()
var skin: Color


static func of(a: SimActor, color: Color, key: String) -> Dictionary:
	key += "|" + color.to_html(false)
	if not _made.has(key):
		if _made.size() >= MOST:
			_made.clear()
		var made := Wardrobe.new()
		made._start(hash(a.folk + a.look + (a.display_name if a.is_player else str(a.id % 4))), color)
		made._dress(a, color)
		_made[key] = made._done()
	return _made[key]


static func townsperson(key: String, color: Color) -> Dictionary:
	var made := Wardrobe.new()
	made._start(hash(key), color)
	made._neighbor(key, color)
	return made._done()


func _start(number: int, color: Color) -> void:
	dice.seed = number
	plan.seed = absi(number)
	neon = Color.from_hsv(color.h, minf(1.0, color.s * 1.3 + 0.12), 1.0)
	skin = SKINS[dice.randi() % SKINS.size()]


func _done() -> Dictionary:
	plan.wide = w
	plan.pivots = s.pivots
	plan.meshes = s.meshes()
	return plan


# --- Who wears what -------------------------------------------------------------------

func _dress(a: SimActor, color: Color) -> void:
	plan.points = a.spikes()
	if a.tier == "drone":
		_drone()
		return
	if a.look == "":
		var local := Folk.def(a.folk)
		if local:
			_local(a, str(local.body), str(local.get("prop", "")), color)
			return
	match a.look:
		"hound":
			_beast(Color("7a5a48"), true)
			return
		"gardener":
			_gardener()
			return
		"burner", "hauler", "sterilizer":
			_plant_machine(a)
			return
		"thresher":
			_thresher()
			return
		"moth":
			_moth()
			return
	if a.look.begins_with("replacement"):
		_copy(a.look.trim_prefix("replacement").strip_edges())
	elif a.look:
		_named(a, color)
	elif a.origin:
		_runner(a, a.origin, color)
	else:
		_thug(a, color)


## The four classes, each with an outline of their own. What they wear goes on top.
func _runner(a: SimActor, origin: String, color: Color) -> void:
	var plate := _has(a, "body", "vest")
	var face := Looks.of(a)
	skin = Looks.SKINS[int(face.skin)]
	match origin:
		"bruiser":  # street samurai: broad, one arm of chrome, a mohawk
			w = 1.36
			_frame(Color("4a3a34"), Color("33363f"), 1.45)
			_arm(1.0, "chrome", CHROME, color, 1.7)
			_arm(-1.0, "bare", skin, color, 1.55)
			_pad(1.0, color.lerp(DARK, 0.25), 1.25, color)
			_band(a, 1.0, LEATHER, "leather", color)
			_belt(LEATHER, color, 3)
		"operator":  # fixer turned soldier: long armored coat, headset, deck on the back
			w = 1.02
			_frame(Color("2c3a4c"), Color("272c36"))
			_arm(1.0, "sleeve", Color("30455e"), color)
			_arm(-1.0, "sleeve", Color("30455e"), color)
			_skirt(Color("30455e"), 0.66, 80.0, color)
			_collar(Color("30455e"), color, _headgear(a))
			_deck(a, color)
			_belt(DARK, color, 4)
		"breaker":  # hooded, lean, lit from under the skin
			w = 0.92
			_frame(Color("3a2c50"), Color("25202f"), 0.92)
			_arm(1.0, "inked", skin, color)
			_arm(-1.0, "inked", skin, color)
			_sash(a, color.lerp(DARK, 0.35), color)
			_skirt(Color("35294a"), 0.5, 130.0, color)
			_belt(LEATHER, color, 2)
		"paragon":  # white armor, gold seams, a halo of light
			w = 1.08
			_frame(Color("d8d2c0"), Color("4a4438"))
			_arm(1.0, "suit", Color("e0dac8"), Color("ffcf5a"))
			_arm(-1.0, "suit", Color("e0dac8"), Color("ffcf5a"))
			_chest(Color("ece6d6"), Color("ffcf5a"), true)
			_pad(1.0, Color("ece6d6"), 1.0, Color("ffcf5a"))
			_pad(-1.0, Color("ece6d6"), 1.0, Color("ffcf5a"))
			_skirt(Color("d8d2c0"), 0.6, 150.0, Color("ffcf5a"))
			s.on("head").hoop(0.27, 0.014, Vector3(0, 0.22, 0.13), Color("ffe9a8"), "metal", 3.4, Vector3(78, 0, 0))
	_own_head(a, face, Color("ffe08a") if origin == "paragon" else color, {"bruiser": Color("4a3a34"), "operator": Color("30455e"), "breaker": Color("35294a")}.get(origin, Color("d8d2c0")))
	if not plate and origin == "operator" and not _has(a, "body", "coat"):  # the others have a band or plates there
		_straps(color)
	_path(a, a.arch if a.arch != str(GameData.origins[origin].get("path", "")) or a.is_player else "", color)
	_gear(a, true)


## What is worn over the hair and shows: "helmet", "hood" or nothing.
func _headgear(a: SimActor) -> String:
	if a.origin == "":
		return ""
	var face := Looks.of(a)
	if face.hat and a.worn.has("head"):
		return (a.worn.head as Item).family
	return "hood" if face.hair == "hood" else ""


## Where things on the back go: on the back itself, or outside the cloak, which carries them. Returns how far to move them.
func _behind(a: SimActor) -> Vector3:
	if not a.worn.has("back"):
		s.on("torso")
		return Vector3.ZERO
	var back := _cape_back(a)
	s.on("cape", Vector3(0, 0.5, back))
	return Vector3(0, -0.5, -0.08)


func _cape_back(a: SimActor) -> float:
	return 0.185 if _has(a, "body", "vest") or _has(a, "body", "coat") else 0.165  # hung behind the back plate


## The head a player chose. Tall hair makes room for a helmet, unless the helmet is one they would rather not show.
func _own_head(a: SimActor, face: Dictionary, light: Color, cloth: Color) -> void:
	plan.bare_head = not face.hat
	var over := _headgear(a)
	var dye := Looks.DYES[int(face.hair_color)]
	var hair: String = face.hair
	if over == "helmet":  # it closes over the face; only long hair still shows, under the rim
		_head("none", dye)
		if hair in ["long", "braids", "tail"]:
			s.tube([[-0.2, 0.09, 0.035, 0.0, 0.18], [-0.05, 0.115, 0.05, 0.0, 0.135], [0.05, 0.085, 0.04, 0.0, 0.1]], dye, "leather")
		return
	if over == "hood" and hair not in ["short", "bald", "none", "hood"]:
		hair = "short"
	_head("none" if hair == "hood" else hair, dye)
	if hair == "hood":
		_hood(cloth, light)
	elif a.origin == "breaker":  # the hood lies on the shoulders
		s.on("torso").hoop(0.15, 0.06, Vector3(0, 0.55, 0.02), cloth, "cloth").block(Vector3(0.24, 0.2, 0.08), Vector3(0, 0.44, 0.17), cloth, "cloth", 0.0, Vector3(14, 0, 0))
	match str(face.eyes):
		"visor":
			_visor(light)
		"goggles":
			_goggles(light)
		"lit":
			_eyes(light, 3.4)
		"chrome":
			_chrome_eye(light)
		"shades":
			for x: float in [-0.058, 0.058]:
				s.on("head").block(Vector3(0.095, 0.06, 0.03), Vector3(x, 0.19, -0.145), Color("10141c"), "chrome").block(Vector3(0.05, 0.012, 0.01), Vector3(x + 0.01, 0.205, -0.162), light, "chrome", 1.2)
			s.block(Vector3(0.26, 0.016, 0.17), Vector3(0, 0.205, -0.06), DARK, "chrome")
		_:
			for x: float in [-0.05, 0.05]:
				s.on("head").block(Vector3(0.046, 0.026, 0.02), Vector3(x, 0.188, -0.137), Color("e8e6e0"), "skin").block(Vector3(0.018, 0.026, 0.012), Vector3(x, 0.188, -0.146), Color("1a1c22"))
				s.block(Vector3(0.058, 0.014, 0.02), Vector3(x, 0.217, -0.138), (dye if hair != "bald" else skin).darkened(0.35), "skin")
	match str(face.face):
		"scar":
			s.on("head").block(Vector3(0.014, 0.17, 0.014), Vector3(0.066, 0.165, -0.13), skin.lerp(Color("f2b8a8"), 0.65), "skin", 0.0, Vector3(-4, -14, 16))
		"beard":
			s.on("head").tube([[-0.05, 0.05, 0.05, 0.0, -0.05], [0.02, 0.088, 0.098, 0.0, -0.035], [0.095, 0.108, 0.118, 0.0, -0.018]], dye, "leather", 0.0, Transform3D.IDENTITY, 8)
		"paint":
			s.on("head").block(Vector3(0.226, 0.034, 0.05), Vector3(0, 0.145, -0.112), light, "cloth", 0.5)
			for x: float in [-0.06, 0.06]:
				s.block(Vector3(0.018, 0.06, 0.012), Vector3(x, 0.105, -0.128), light, "cloth", 0.5)
		"lines":
			for x: float in [-1.0, 1.0]:
				s.on("head").block(Vector3(0.01, 0.12, 0.012), Vector3(x * 0.075, 0.12, -0.12), light, "metal", 3.0, Vector3(-6, x * -20, x * -8)).block(Vector3(0.012, 0.012, 0.09), Vector3(x * 0.112, 0.17, -0.06), light, "metal", 3.0)
		"jaw":
			s.on("head").tube([[-0.01, 0.068, 0.085, 0.0, -0.034], [0.05, 0.102, 0.12, 0.0, -0.02], [0.085, 0.108, 0.126, 0.0, -0.014]], STEEL.darkened(0.25), "chrome", 0.0, Transform3D.IDENTITY, 8, 2.8)
			s.block(Vector3(0.1, 0.012, 0.02), Vector3(0, 0.05, -0.138), light, "metal", 2.6)
		"mask":
			_mask(DARK, light)


func _chrome_eye(light: Color) -> void:
	s.on("head").block(Vector3(0.09, 0.09, 0.05), Vector3(0.055, 0.19, -0.125), STEEL, "metal").block(Vector3(0.045, 0.045, 0.03), Vector3(0.055, 0.19, -0.155), light, "metal", 4.5)
	s.block(Vector3(0.035, 0.025, 0.02), Vector3(-0.05, 0.19, -0.138), DARK)


## What a promotion adds.
func _path(a: SimActor, arch: String, color: Color) -> void:
	match arch:
		"vanguard":
			for side: float in [-1.0, 1.0]:
				s.on("torso").block(Vector3(0.06, 0.2, 0.3), Vector3(side * 0.2 * w, 0.6, 0.0), color.lerp(STEEL, 0.4), "metal", 0.0, Vector3(0, 0, side * -10)).block(Vector3(0.03, 0.03, 0.26), Vector3(side * 0.18 * w, 0.71, 0.0), color, "metal", 2.2)
		"headliner":  # a speaker rig: two cabinets on the back, a big cone and a small one in each
			var off := _behind(a)
			for side: float in [-1.0, 1.0]:
				var at := off + Vector3(side * 0.13, 0.5, 0.24)
				s.block(Vector3(0.22, 0.42, 0.13), at, DARK, "metal").block(Vector3(0.23, 0.02, 0.135), at + Vector3(0, 0.215, 0), color, "metal", 0.6)
				for cone: Array in [[-0.08, 0.08], [0.11, 0.05]]:
					s.hoop(cone[1], 0.013, at + Vector3(0, cone[0], 0.068), STEEL, "metal", 0.0, Vector3(90, 0, 0), 14)
					s.ball(Vector3(cone[1] * 0.55, cone[1] * 0.55, 0.02), at + Vector3(0, cone[0], 0.07), color, "metal", 1.2)
		"blademaster":
			s.on("torso").hoop(0.13, 0.05, Vector3(0, 0.56, 0), color.lerp(Color("d0202c"), 0.3), "cloth")
			s.on("skirt", Vector3(0, 0.05, 0)).block(Vector3(0.14, 0.62, 0.03), Vector3(-0.12, -0.3, 0.2), color.lerp(DARK, 0.2))
		"saboteur":
			_mask(DARK, Color("8dff6a"))
			for i in 4:
				s.on("torso").bar(Vector3(-0.15 + i * 0.09, 0.4 - i * 0.07, -0.19), Vector3(-0.15 + i * 0.09, 0.5 - i * 0.07, -0.19), 0.028, Color("8dff6a"), "metal", 1.8)
		"dronemaster":
			var off := _behind(a)
			s.bar(off + Vector3(0.14, 0.4, 0.2), off + Vector3(0.2, 0.98, 0.24), 0.018, CHROME)
			s.ball(Vector3.ONE * 0.045, off + Vector3(0.2, 1.0, 0.24), Color("7fffd0"), "metal", 5.0)
			s.block(Vector3(0.3, 0.28, 0.12), off + Vector3(0, 0.3, 0.21), STEEL, "metal").block(Vector3(0.18, 0.05, 0.03), off + Vector3(0, 0.36, 0.28), Color("7fffd0"), "metal", 3.0)
		"stormcaller":
			for side: float in [-1.0, 1.0]:
				for i in 3:
					s.on("torso").hoop(0.07 - i * 0.012, 0.014, Vector3(side * 0.24 * w, 0.6 + i * 0.07, 0.05), Color("9fd8ff"), "metal", 2.6)


## Gear drawn over the clothes, in the color of its tier.
func _gear(a: SimActor, whole: bool) -> void:
	for slot: String in ["body", "arms", "feet", "head", "back"]:
		if not a.worn.has(slot) or (slot == "head" and plan.get("bare_head", false)):
			continue
		var item: Item = a.worn[slot]
		var tint := _tint(item)
		var trim := tint.lightened(0.3)
		var bright := 1.6 + item.tier * 0.35 if item.tier >= 2 else 0.0
		match item.family:
			"vest":
				_chest(tint.lerp(DARK, 0.3), trim, item.tier >= 2)
				if whole and item.tier >= 1:
					_pad(-1.0, tint.lerp(DARK, 0.3), (1.2 if a.origin == "bruiser" else 0.85) + item.tier * 0.04, trim if bright > 0.0 else DARK)
			"coat":
				s.on("torso").tube([[0.02, 0.2 * w, 0.17], [0.3, 0.215 * w, 0.18], [0.5, 0.24 * w, 0.16]], tint.lerp(DARK, 0.45), "cloth", 0.0, Transform3D.IDENTITY, 9, 2.6, 50.0)
				_skirt(tint.lerp(DARK, 0.45), 0.7, 90.0, trim if bright > 0.0 else tint)
				_collar(tint.lerp(DARK, 0.45), trim if bright > 0.0 else tint, _headgear(a))
			"bracers", "gloves":
				for tag: String in ["l", "r"]:
					var solid := item.family == "bracers"
					s.on("fore_" + tag).tube([[-0.29, 0.05, 0.056], [-0.27, 0.058, 0.064], [-0.17, 0.076, 0.082], [-0.07, 0.09, 0.096], [-0.03, 0.08, 0.086]], tint.lerp(DARK, 0.2), "metal" if solid else "cloth", 0.0, Transform3D.IDENTITY, 14, 2.1)
					if bright > 0.0:
						s.hoop(0.088, 0.009, Vector3(0, -0.12, 0), trim, "metal", bright, Vector3.ZERO, 14)
			"boots", "shoes":
				for tag: String in ["l", "r"]:
					s.on("shin_" + tag).tube([[-0.36, 0.075, 0.085], [-0.12, 0.092, 0.1], [-0.05, 0.08, 0.09]], tint.lerp(DARK, 0.3), "metal" if item.family == "boots" else "cloth", 0.0, Transform3D.IDENTITY, 6)
					if item.family == "boots":
						s.block(Vector3(0.12, 0.12, 0.05), Vector3(0, -0.03, -0.09), tint, "metal")
			"helmet":
				_helmet(tint.lerp(DARK, 0.2), neon)
			"hood":
				_hood(tint.lerp(DARK, 0.45), trim)
			"cloak", "mantle":
				_cape(tint.lerp(DARK, 0.5), trim if bright > 0.0 else tint, 0.98 if item.family == "cloak" else 0.72, _cape_back(a))
	_arms_of(a)


## What is in both hands.
func _arms_of(a: SimActor) -> void:
	if a.worn.has("main") and (a.worn.main as Item).is_weapon():
		var main: Item = a.worn.main
		plan.two_handed = bool(main.def().get("two_handed", false))
		if main.family == "lanternbrand":
			_lanternbrand(main.kindled())
		else:
			_weapon("main", main)
	if not a.worn.has("off"):
		return
	if a.spikes():
		plan.off_kind = "jack"
		_jack(_tint(a.worn.off), (a.worn.off as Item).tier, _headgear(a) != "")
	elif a.has_gun():
		plan.off_kind = "gun"
		_pistol(_tint(a.worn.off))
	elif a.worn.has("off") and (a.worn.off as Item).is_weapon():
		plan.off_kind = "blade"
		_weapon("off", a.worn.off)
	elif a.worn.has("off"):
		plan.off_kind = "shield"
		_shield(_tint(a.worn.off), (a.worn.off as Item).tier)


## Gangers without a place of their own: odd bits of armor, one good implant each.
func _thug(a: SimActor, color: Color) -> void:
	w = {"stray": 0.95, "elite": 1.15, "boss": 1.25}.get(a.tier, 1.04)
	_frame(color.lerp(DARK, 0.35), Color("2b2d35"), w)
	_random_arms(color.lerp(DARK, 0.45), color)
	_random_head(color)
	_straps(color)
	if a.tier in ["elite", "boss"]:
		_pad(1.0, color.lerp(STEEL, 0.4), 1.2, neon)
		_pad(-1.0, color.lerp(STEEL, 0.4), 1.2, neon)
		_skirt(color.lerp(DARK, 0.5), 0.55, 110.0, color)
	if a.tier == "boss":
		_cape(color.lerp(DARK, 0.55), neon, 1.0)
		for side: float in [-1.0, 1.0]:
			s.on("torso").bar(Vector3(side * 0.24 * w, 0.6, 0.02), Vector3(side * 0.4 * w, 0.86, 0.06), 0.05, STEEL, "metal", 0.0, 0.01)
	_gear(a, a.tier != "stray")


## The people of a place: their own clothes and trade, with what they might drop showing at the edges.
func _local(a: SimActor, body: String, prop: String, color: Color) -> void:
	match body:
		"beast":
			_beast(color, false)
			return
		"crawler":
			_crawler(color)
			return
		"machine":
			_machine(a, color)
			return
		"wisp":
			_wisp(color)
			return
		"mannequin":
			_mannequin(color)
			return
		"robe":
			_robe(color, prop)
			_arms_of(a)
			return
	var big := body == "brute"
	color = color.lerp(DARK, 0.2)
	w = 1.42 if big else 1.0
	_frame(color, color.lerp(Color("24262d"), 0.7), 1.25 if big else 1.0, 1.04 if big else 1.0)
	if prop == "gloves" or prop == "belt" or prop == "towel":
		_arm(1.0, "bare", skin, neon, 1.45 if big else 1.0)
		_arm(-1.0, "chrome" if big else "bare", CHROME if big else skin, neon, 1.45 if big else 1.0)
	else:
		_random_arms(color.darkened(0.15), neon, 1.4 if big else 1.0)
	if prop in ["mask", "tank", "helmet", "hood", "hat", "cap", "badge"]:
		_head("short", HAIR[dice.randi() % 5])
		_eyes(neon, 2.6)
	else:
		_random_head(neon)
	if big:
		_pad(1.0, color.darkened(0.3), 1.35, neon)
		_pad(-1.0, color.darkened(0.3), 1.35, DARK)
	if a.worn.has("body"):
		_straps(_tint(a.worn.body))
	if a.worn.has("feet"):
		for tag: String in ["l", "r"]:
			s.on("shin_" + tag).block(Vector3(0.13, 0.12, 0.05), Vector3(0, -0.03, -0.09), _tint(a.worn.feet), "metal")
	if a.tier == "elite":
		s.on("torso").block(Vector3(0.05, 0.34, 0.02), Vector3(0.12 * w, 0.28, -0.185), neon, "metal", 2.2)
	_street(prop, color, big)
	_prop(prop, color)
	_arms_of(a)


## Nobody down here wears just a shirt: a long coat, a plated jacket or a harness, and something over the knees.
func _street(prop: String, color: Color, big: bool) -> void:
	var cloth := color.lerp(DARK, 0.45)
	if prop not in ["apron", "belt", "towel", "gloves"]:
		match dice.randi() % 4:
			0, 1:
				_skirt(cloth, dice.randf_range(0.5, 0.68), 85.0, neon)
				if prop not in ["hood", "collar"]:
					_collar(cloth, neon)
				s.on("torso").tube([[0.02, 0.18 * w, 0.14], [0.3, 0.216 * w, 0.17], [0.5, 0.235 * w, 0.15]], cloth, "leather", 0.0, Transform3D.IDENTITY, 9, 2.6, 75.0)
			2:
				_chest(color.lerp(STEEL, 0.45).darkened(0.15), neon, true)
			3:
				_belt(LEATHER, neon, 4)
	if not big and dice.randf() < 0.5:
		_pad(1.0 if dice.randf() < 0.5 else -1.0, color.lerp(STEEL, 0.5), 0.9, neon)
	for tag: String in ["l", "r"]:
		if dice.randf() < 0.6:
			s.on("shin_" + tag).block(Vector3(0.14, 0.13, 0.06), Vector3(0, -0.02, -0.085), STEEL.darkened(0.2), "metal")


## A copy of you, not quite dry from the vat.
func _copy(origin: String) -> void:
	var pale := (ActorView.COLORS.get(origin, Color("c8d4c0")) as Color).lerp(Color("c8d8c0"), 0.45)
	skin = Color("c4d0b8")
	w = {"bruiser": 1.22, "breaker": 0.92}.get(origin, 1.02)
	_frame(pale.darkened(0.2), pale.darkened(0.55), w)
	_arm(1.0, "chrome" if origin == "bruiser" else "sleeve", pale, pale, w)
	_arm(-1.0, "bare" if origin == "bruiser" else "sleeve", skin if origin == "bruiser" else pale, pale, w)
	_head("mohawk" if origin == "bruiser" else "none", pale)
	match origin:
		"bruiser":
			_visor(Color("8dff6a"))
			_pad(1.0, pale, 1.2, DARK)
			plan.two_handed = true
			plan.shaft = true
			s.on("main", Vector3.ZERO).bar(Vector3(0, 0, 0.36), Vector3(0, 0, -1.6), 0.03, Color("5a4a3c"), "leather")
			_axe_head(-1.42, 0.62, Color("c8ccc4"), 1.0, 0.3)
		"breaker":
			_hood(pale.darkened(0.35), Color("8dff6a"))
			_eyes(Color("8dff6a"), 3.0)
		_:
			_goggles(Color("8dff6a"))
			_skirt(pale.darkened(0.3), 0.62, 80.0, Color("8dff6a"))
	if origin != "bruiser":
		s.on("main", Vector3.ZERO)
		_blade(1.35, 0.2, Color("c8d8d0"), 0.4)
	for i in 5:
		s.on("torso").block(Vector3(0.04, 0.14 + i % 3 * 0.09, 0.03), Vector3((-0.2 + i * 0.1) * w, 0.24 + i % 2 * 0.12, -0.19), Color("8dff6a"), "chrome", 1.6)


## The named ones.
func _named(a: SimActor, color: Color) -> void:
	match a.look:
		"thief":
			w = 0.86
			_frame(Color("3c4356"), Color("262a36"), 0.85)
			_arm(1.0, "sleeve", Color("3c4356"), color, 0.9)
			_arm(-1.0, "sleeve", Color("3c4356"), color, 0.9)
			_head("none", DARK)
			_hood(Color("2e3444"), Color("c8352f"))
			_eyes(Color("f4f0d8"), 2.4)
			s.on("torso").hoop(0.14, 0.055, Vector3(0, 0.55, 0), Color("c8352f"), "cloth", 0.25)
			s.block(Vector3(0.1, 0.42, 0.04), Vector3(0.1, 0.36, 0.17), Color("c8352f"), "cloth", 0.2, Vector3(12, 0, -10))
			s.block(Vector3(0.5, 0.44, 0.26), Vector3(-0.04, 0.14, 0.3), Color("d8a24a"), "cloth", 0.15).block(Vector3(0.3, 0.2, 0.03), Vector3(-0.04, 0.18, 0.44), Color("f6efdc"), "cloth", 0.3)
			s.on("main", Vector3.ZERO)
			_blade(0.42, 0.08, Color("c8d2dc"), 0.3)
		"leading man":  # every hero he ever played, in black and white
			w = 1.2
			skin = Color("c8c8cc")
			_frame(Color("e4e4e8"), Color("2c2c32"), 1.05, 1.05)
			_arm(1.0, "sleeve", Color("e4e4e8"), Color("ffffff"), 1.1)
			_arm(-1.0, "sleeve", Color("e4e4e8"), Color("ffffff"), 1.1)
			_head("short", Color("1c1c20"))
			_eyes(Color("ffffff"), 3.0)
			s.on("head").block(Vector3(0.1, 0.016, 0.02), Vector3(0, 0.1, -0.142), Color("1c1c20"))
			_cape(Color("26262c"), Color("f0f0f4"), 1.2)
			_belt(Color("1c1c20"), Color("f0f0f4"), 1)
			_collar(Color("26262c"), Color("f0f0f4"))
			for i in 4:  # scratches on the film
				s.on("torso").block(Vector3(0.012, 0.5, 0.01), Vector3(-0.15 + i * 0.1, 0.35, -0.165), Color("ffffff"), "metal", 1.4)
			s.on("main", Vector3.ZERO)
			_blade(1.15, 0.05, Color("f0f0f8"), 1.2)
		"night clerk":  # waistcoat, bow tie, forty keys and no pulse
			w = 0.95
			skin = Color("b8b4a8")
			_frame(Color("e8e0d0"), Color("2a2430"), 0.9, 1.15)
			_arm(1.0, "sleeve", Color("e8e0d0"), color, 0.95)
			_arm(-1.0, "sleeve", Color("e8e0d0"), color, 0.95)
			_head("short", Color("3a3440"))
			_eyes(Color("ff5a6a"), 3.4)
			s.on("torso").tube([[0.02, 0.21, 0.17], [0.3, 0.23, 0.18], [0.5, 0.21, 0.165]], Color("7a2438"), "cloth", 0.0, Transform3D.IDENTITY, 10)
			for i in 3:
				s.block(Vector3(0.03, 0.03, 0.02), Vector3(0, 0.14 + i * 0.12, -0.185), Color("ffd060"), "metal", 1.0)
			for side: float in [-1.0, 1.0]:
				s.block(Vector3(0.09, 0.07, 0.03), Vector3(side * 0.055, 0.52, -0.17), Color("1c1c20"), "cloth", 0.0, Vector3(0, 0, side * 14))
			s.on("head").tube([[0.24, 0.15, 0.15], [0.33, 0.15, 0.15]], Color("7a2438"), "cloth").hoop(0.15, 0.014, Vector3(0, 0.26, 0), Color("ffd060"), "metal", 0.6)
			for i in 9:  # keys all round the belt
				var turn := i * TAU / 9.0
				s.on("torso").block(Vector3(0.03, 0.14, 0.02), Vector3(cos(turn) * 0.23, -0.02, sin(turn) * 0.19), Color("ffd060"), "metal", 0.7)
			s.on("main", Vector3.ZERO).hoop(0.22, 0.025, Vector3(0, 0, -0.25), STEEL, "metal", 0.0, Vector3(90, 0, 0), 14)
			for i in 7:
				var turn := i * TAU / 7.0
				s.bar(Vector3(cos(turn) * 0.22, 0, -0.25 + sin(turn) * 0.22), Vector3(cos(turn) * 0.46, 0, -0.25 + sin(turn) * 0.46), 0.03, Color("ffd060"), "metal", 0.8)
		"old perch":  # two hundred years on the same roof: cracked stone, moss, and wings as wide as a door
			w = 1.5
			skin = Color("8a9296")
			_frame(Color("868e92"), Color("6a7276"), 1.5, 1.1)
			_arm(1.0, "bare", Color("868e92"), Color("ffb45a"), 1.6)
			_arm(-1.0, "bare", Color("868e92"), Color("ffb45a"), 1.6)
			_head("none", DARK)
			_eyes(Color("ffb45a"), 4.0)
			_wings(1.45, 1.0)
			s.on("head").tube([[0.02, 0.09, 0.1, 0.0, -0.09], [0.1, 0.11, 0.09, 0.0, -0.1], [0.15, 0.07, 0.05, 0.0, -0.09]], Color("7a8286"), "leather")
			for x: float in [-0.05, 0.05]:
				s.bar(Vector3(x, 0.05, -0.18), Vector3(x, 0.13, -0.19), 0.014, Color("e8e4d8"), "chrome", 0.0, 0.004)
			for i in 6:  # moss, and cracks with light in them
				s.on("torso").ball(Vector3(0.09, 0.03, 0.08), Vector3((i % 3 - 1) * 0.19, 0.58 - i / 3 * 0.05, 0.03 + i / 3 * 0.1), Color("6a8a4a"), "cloth")
				s.bar(Vector3((i % 3 - 1) * 0.1, 0.42 - i * 0.05, -0.2), Vector3((i % 3 - 1) * 0.14 + 0.03, 0.34 - i * 0.05, -0.2), 0.009, Color("ffb45a"), "metal", 1.8, 0.004)
			_skirt(Color("5f676b"), 0.42, 0.0, Color("8a9296"))
			for tag: String in ["l", "r"]:
				for i in 3:
					s.on("fore_" + tag).bar(Vector3((i - 1) * 0.055, -0.36, -0.05), Vector3((i - 1) * 0.075, -0.56, -0.13), 0.026, Color("d8dcd8"), "chrome", 0.0, 0.005)
		"mrs bleach":  # white from hair to boots, a laundry apron, and a press on a pole
			w = 1.4
			skin = Color("e8c8b4")
			_frame(Color("e8f0f2"), Color("b8c8ce"), 1.35, 1.06)
			_arm(1.0, "bare", skin, Color("7df0ff"), 1.6)
			_arm(-1.0, "bare", skin, Color("7df0ff"), 1.6)
			_head("bun", Color("f8fbff"))
			_eyes(Color("7df0ff"), 3.0)
			_prop("apron", Color("e8f0f2"))
			_belt(Color("3a7a90"), Color("7df0ff"), 2)
			for tag: String in ["l", "r"]:  # rubber gloves
				s.on("fore_" + tag).tube([[-0.38, 0.075, 0.08], [-0.12, 0.085, 0.09]], Color("e87aa0"), "leather")
			for i in 4:  # clothes pegs along the collar
				s.on("torso").block(Vector3(0.03, 0.09, 0.04), Vector3(-0.12 + i * 0.08, 0.5, -0.15), Color("e0c070"), "leather")
			s.on("main", Vector3.ZERO).bar(Vector3(0, 0, 0.35), Vector3(0, 0, -1.0), 0.035, Color("8a949a")).block(Vector3(0.44, 0.1, 0.62), Vector3(0, -0.02, -1.2), CHROME, "chrome").block(Vector3(0.4, 0.03, 0.56), Vector3(0, -0.08, -1.2), Color("ff9a5a"), "metal", 2.2)
		"underbidder":  # evening dress, a gold mask, and the case with somebody else's money as a shield
			w = 1.12
			skin = Color("c79a78")
			_frame(Color("2a1c2e"), Color("1c1622"), 1.1, 1.05)
			_arm(1.0, "suit", Color("2a1c2e"), Color("ffd070"), 1.1)
			_arm(-1.0, "suit", Color("2a1c2e"), Color("ffd070"), 1.1)
			_head("short", Color("1c1a1e"))
			_prop("mask", Color("ffd070"))
			_prop("hat", Color("2a1c2e"))
			_collar(Color("7c2338"), Color("ffd070"))
			_tie(Color("c83a4a"))
			_skirt(Color("2a1c2e"), 0.74, 90.0, Color("ffd070"))
			_belt(Color("7c2338"), Color("ffd070"), 0)
			plan.off_kind = "shield"
			s.on("off", Vector3.ZERO).block(Vector3(0.78, 0.62, 0.16), Vector3(0, -0.02, -0.12), Color("5a3422"), "leather").block(Vector3(0.82, 0.06, 0.18), Vector3(0, 0.27, -0.12), Color("ffd070"), "chrome", 0.3).block(Vector3(0.82, 0.06, 0.18), Vector3(0, -0.31, -0.12), Color("ffd070"), "chrome", 0.3).block(Vector3(0.14, 0.1, 0.04), Vector3(0, 0.02, -0.22), Color("ffd070"), "chrome", 0.8)
			s.on("main", Vector3.ZERO).bar(Vector3(0, 0, 0.2), Vector3(0, 0, -0.8), 0.03, Color("5a3422"), "leather").tube([[-0.24, 0.12, 0.12], [-0.16, 0.14, 0.14], [0.16, 0.14, 0.14], [0.24, 0.12, 0.12]], Color("7a4a2c"), "leather", 0.0, Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.85)), 10, 2.0)
		"developer":  # a cream suit, a hard hat, plans on the back, and the golden shovel of every opening day
			w = 1.25
			skin = Color("d9a988")
			_frame(Color("e4d6b4"), Color("cbbb94"), 1.25, 1.06)
			_arm(1.0, "suit", Color("e4d6b4"), Color("6affb0"), 1.25)
			_arm(-1.0, "suit", Color("e4d6b4"), Color("6affb0"), 1.25)
			_head("short", Color("8a8c94"))
			_eyes(Color("6affb0"), 2.6)
			_prop("helmet", Color("e4d6b4"))
			_tie(Color("2f7a5a"))
			_belt(Color("4a3a28"), Color("6affb0"), 3)
			for i in 3:
				s.on("torso").bar(Vector3(-0.12 + i * 0.12, 0.08, 0.2), Vector3(-0.2 + i * 0.16, 0.78, 0.24), 0.045, Color("7ab8d8") if i % 2 else Color("e8f0f4"), "cloth")
			plan.two_handed = true
			plan.shaft = true
			s.on("main", Vector3.ZERO).bar(Vector3(0, 0, 0.6), Vector3(0, 0, -1.3), 0.032, Color("8a5a34"), "leather").block(Vector3(0.36, 0.05, 0.5), Vector3(0, 0, -1.5), Color("ffd040"), "chrome", 0.6).block(Vector3(0.22, 0.045, 0.16), Vector3(0, 0, -1.8), Color("ffd040"), "chrome", 0.6)
		"head grower":  # thirty years under the lamps: bark for skin, leaves for a cape, shears as long as a leg
			w = 1.35
			skin = Color("6a7a44")
			_frame(Color("4a3a26"), Color("38301f"), 1.35, 1.1)
			_arm(1.0, "bare", Color("7a6a42"), Color("ff4f7a"), 1.45)
			_arm(-1.0, "bare", Color("5f7a3c"), Color("ff4f7a"), 1.45)
			_head("none", DARK)
			_eyes(Color("ff6a90"), 3.4)
			s.on("head").tube([[0.24, 0.31, 0.33], [0.265, 0.32, 0.34]], Color("b89a58"), "cloth", 0.0, Transform3D.IDENTITY, 12, 2.0).tube([[0.26, 0.15, 0.165], [0.4, 0.1, 0.11]], Color("a88a4c"), "cloth", 0.0, Transform3D.IDENTITY, 10, 2.0)
			for i in 6:  # what grows on the hat
				var turn := i * TAU / 6.0
				s.bar(Vector3(cos(turn) * 0.22, 0.27, sin(turn) * 0.23), Vector3(cos(turn) * 0.27, 0.4 + 0.05 * (i % 2), sin(turn) * 0.28), 0.014, Color("6a9a3c"), "leather")
				s.ball(Vector3.ONE * 0.034, Vector3(cos(turn) * 0.27, 0.42 + 0.05 * (i % 2), sin(turn) * 0.28), Color("ffe45a") if i % 2 else Color("ff8ab0"), "metal", 1.6)
			for i in 5:  # a beard of roots
				var x := (i - 2) * 0.04
				s.bar(Vector3(x, 0.05, -0.14), Vector3(x * 1.6, -0.2 + absf(x), -0.17), 0.018, Color("8a6a42"), "leather", 0.0, 0.006)
			_cape(Color("2f5a30"), Color("7ab04a"), 1.25)
			for i in 9:
				s.on("torso").block(Vector3(0.17, 0.02, 0.11), Vector3((i % 3 - 1) * 0.16, 0.46 - i / 3 * 0.17, 0.25 + i / 3 * 0.035), Color("4f8a3a").lightened(i % 2 * 0.12), "leather", 0.0, Vector3(68, i * 23, 0))
			s.ball(Vector3(0.1, 0.12, 0.05), Vector3(0.02, 0.32, -0.19), Color("ff4f7a"), "metal", 2.6)
			for i in 4:
				s.bar(Vector3(0.02, 0.32, -0.19), Vector3(0.02 + cos(i * TAU / 4 + 0.6) * 0.17, 0.32 + sin(i * TAU / 4 + 0.6) * 0.17, -0.17), 0.016, Color("7a2a3a"), "leather", 0.4, 0.006)
			_skirt(Color("3f4a28"), 0.6, 0.0, Color("7ab04a"))
			_belt(LEATHER, Color("c8a040"), 4)
			for side: float in [-1.0, 1.0]:
				s.on("torso").ball(Vector3(0.17, 0.12, 0.17), Vector3(side * 0.31, 0.53, 0), Color("5f8a3a"), "cloth")
			s.on("main", Vector3.ZERO).bar(Vector3(-0.03, 0, 0.34), Vector3(0.02, 0, -0.3), 0.032, Color("7a5636"), "leather").bar(Vector3(0.09, 0, 0.34), Vector3(-0.02, 0, -0.3), 0.032, Color("7a5636"), "leather").ball(Vector3.ONE * 0.06, Vector3(0, 0, -0.32), Color("c8a040"), "metal", 0.3)
			for side: float in [-1.0, 1.0]:
				s.block(Vector3(0.09, 0.025, 0.8), Vector3(side * 0.085, 0, -0.74), Color("c8d2d0"), "chrome", 0.0, Vector3(0, -side * 7, 0))
		"harbormaster":  # a peaked cap, a coat to the ground, a beard like old rope, and the anchor of the first ship he sank
			w = 1.4
			_frame(Color("1f3444"), Color("20262e"), 1.4, 1.1)
			_arm(1.0, "sleeve", Color("1f3444"), Color("5fe0e8"), 1.5)
			_arm(-1.0, "chrome", Color("8a6a3a"), Color("5fe0e8"), 1.5)
			_head("short", Color("c8c8bc"))
			_eyes(Color("7ff0f0"), 2.4)
			s.on("head").tube([[-0.13, 0.04, 0.035, 0.0, -0.1], [-0.03, 0.085, 0.07, 0.0, -0.075], [0.06, 0.11, 0.1, 0.0, -0.05]], Color("8c9088"), "leather")
			for i in 7:  # strands like old rope
				var x := (i - 3) * 0.03
				s.bar(Vector3(x * 1.1, 0.05 - absf(x) * 0.3, -0.155 + absf(x) * 0.5), Vector3(x * 1.3, -0.2 + absf(x) * 0.9, -0.15), 0.022, Color("a4a89e") if i % 2 else Color("7a7e76"), "leather", 0.0, 0.01)
			s.bar(Vector3(-0.06, 0.065, -0.155), Vector3(0.06, 0.065, -0.155), 0.02, Color("a4a89e"), "leather")
			s.tube([[0.26, 0.135, 0.15], [0.31, 0.14, 0.155]], Color("c8a040"), "metal", 0.3).tube([[0.31, 0.14, 0.155], [0.4, 0.21, 0.215, 0.0, 0.01], [0.43, 0.17, 0.18, 0.0, 0.01]], Color("e8e4d8"), "cloth")
			s.block(Vector3(0.22, 0.03, 0.12), Vector3(0, 0.27, -0.19), Color("14181e"), "chrome", 0.0, Vector3(14, 0, 0))
			s.block(Vector3(0.07, 0.07, 0.02), Vector3(0, 0.36, -0.2), Color("5fe0e8"), "metal", 2.0)
			_skirt(Color("1f3444"), 0.62, 0.0, Color("c8a040"))
			_collar(Color("182a38"), Color("c8a040"))
			_belt(LEATHER, Color("c8a040"), 3)
			for side: float in [-1.0, 1.0]:
				_pad(side, Color("c8a040"), 1.05, Color("5fe0e8"))
				for i in 3:
					s.on("torso").ball(Vector3.ONE * 0.026, Vector3(side * 0.09, 0.14 + i * 0.13, -0.225), Color("e8c050"), "metal", 0.3)
			s.on("main", Vector3.ZERO).bar(Vector3(0, 0, 0.3), Vector3(0, 0, -1.05), 0.045, STEEL, "metal").hoop(0.1, 0.025, Vector3(0, 0, 0.4), STEEL, "metal", 0.0, Vector3(90, 0, 0), 10).bar(Vector3(-0.24, 0, 0.14), Vector3(0.24, 0, 0.14), 0.035, STEEL, "metal")
			for side: float in [-1.0, 1.0]:
				s.bar(Vector3(0, 0, -1.05), Vector3(side * 0.28, 0, -0.93), 0.05, STEEL, "metal").bar(Vector3(side * 0.28, 0, -0.93), Vector3(side * 0.4, 0, -0.68), 0.05, STEEL, "metal", 0.0, 0.015)
		"hattie":  # two truck headlights on the shoulders, and she knows where to point them
			w = 1.3
			_frame(Color("6a3424"), Color("2a2c34"), 1.3, 1.05)
			_arm(1.0, "bare", skin, color, 1.4)
			_arm(-1.0, "chrome", CHROME, Color("ffd488"), 1.4)
			_head("mohawk", Color("f0c040"))
			_goggles(Color("ffd488"))
			_chest(Color("50545c"), Color("ffd488"), true)
			_belt(LEATHER, Color("ffd488"), 5)
			for side: float in [-1.0, 1.0]:
				s.on("torso").tube([[-0.1, 0.12, 0.12], [0.1, 0.2, 0.2]], CHROME, "chrome", 0.0, Transform3D(Sculpt.FORWARD, Vector3(side * 0.36, 0.66, -0.04)), 14, 2.0)
				s.ball(Vector3(0.17, 0.17, 0.06), Vector3(side * 0.36, 0.66, -0.15), Color("fff4d0"), "metal", 5.0)
				s.bar(Vector3(side * 0.2, 0.3, 0.16), Vector3(side * 0.26, 0.95, 0.22), 0.05, CHROME, "chrome")
			s.on("main", Vector3.ZERO).bar(Vector3(0, 0, 0.12), Vector3(0, 0, -0.9), 0.04, STEEL, "chrome").bar(Vector3(-0.16, 0, -0.9), Vector3(0.16, 0, -0.9), 0.05, STEEL, "chrome")
		"dial tone":  # a lineman with a telephone where his face was
			w = 1.35
			_frame(Color("8a5a34"), Color("2a2622"), 1.3, 1.05)
			_arm(1.0, "chrome", Color("c87a48"), Color("ffb03a"), 1.45)
			_arm(-1.0, "sleeve", Color("8a5a34"), color, 1.4)
			s.on("head").block(Vector3(0.4, 0.42, 0.3), Vector3(0, 0.12, 0), Color("16181c"), "chrome")
			s.block(Vector3(0.56, 0.1, 0.16), Vector3(0, 0.4, 0), Color("20242a"), "chrome").block(Vector3(0.13, 0.15, 0.18), Vector3(-0.27, 0.33, 0), Color("20242a"), "chrome").block(Vector3(0.13, 0.15, 0.18), Vector3(0.27, 0.33, 0), Color("20242a"), "chrome")
			for i in 10:  # the dial
				var turn := i * TAU / 10.0
				s.block(Vector3(0.045, 0.045, 0.02), Vector3(cos(turn) * 0.12, 0.12 + sin(turn) * 0.12, -0.16), Color("ffb03a"), "metal", 2.6)
			s.block(Vector3(0.09, 0.09, 0.03), Vector3(0, 0.12, -0.165), Color("e8dcb8"), "metal", 0.4)
			_belt(LEATHER, Color("ffb03a"), 6)
			_pad(1.0, Color("c87a48"), 1.3, Color("ffb03a"))
			for i in 5:
				s.on("torso").bar(Vector3(-0.2 + i * 0.1, 0.5, 0.12), Vector3(-0.36 + i * 0.18, 0.02, 0.3), 0.022, [Color("a8322c"), Color("2f4a6a"), Color("20242a")][i % 3], "leather")
			s.on("main", Vector3.ZERO).bar(Vector3(0, 0, 0.12), Vector3(0, 0, -0.8), 0.05, Color("20242a"), "chrome").block(Vector3(0.17, 0.26, 0.2), Vector3(0, -0.08, -0.86), Color("16181c"), "chrome").block(Vector3(0.17, 0.2, 0.18), Vector3(0, -0.06, 0.1), Color("16181c"), "chrome")
		"cold storage":  # an archivist who never left the freezer
			w = 1.5
			skin = Color("9fc4d8")
			_frame(Color("4a6a80"), Color("24323e"), 1.45, 1.06)
			_arm(1.0, "bare", skin, color, 1.6)
			_arm(-1.0, "bare", skin, color, 1.6)
			_head("bald", DARK)
			_mask(Color("7894a8"), Color("58e0ff"))
			_eyes(Color("a8f4ff"), 5.0)
			_chest(Color("7894a8"), Color("58e0ff"), true)
			for i in 9:  # ice, grown where he leaned on something
				var side := (i % 5 - 2) * 0.13
				s.on("torso").bar(Vector3(side, 0.4, 0.1), Vector3(side * 1.9, 0.78 + (i % 3) * 0.12, 0.26), 0.055, Color("d8f4ff"), "chrome", 0.5, 0.004)
			for tag: String in ["l", "r"]:
				s.on("fore_" + tag).block(Vector3(0.26, 0.26, 0.26), Vector3(0, -0.4, 0), Color("c8ecff"), "chrome", 0.35, Vector3(20, 30, 10))
				for k in 4:
					s.bar(Vector3(-0.09 + k * 0.06, -0.44, -0.04), Vector3(-0.14 + k * 0.09, -0.66, -0.12), 0.045, Color("e8faff"), "chrome", 0.7, 0.004)
			s.on("main", Vector3.ZERO)
		"the backup":  # everyone who ever called, in one body of glass
			w = 1.2
			_mannequin(Color("5a3fa8"))
			_eyes(Color("ffffff"), 6.0)
			_cape(Color("2a1c50"), Color("b48cff"), 1.1)
			for i in 9:
				var turn := (i - 4) * 0.34
				s.on("head").bar(Vector3(sin(turn) * 0.08, 0.2, 0.05), Vector3(sin(turn) * 0.42, 0.26 + cos(turn) * 0.4, 0.14), 0.035, Color("c8a8ff"), "chrome", 1.6, 0.003)
			for side: float in [-1.0, 1.0]:
				for k in 3:
					s.on("torso").bar(Vector3(side * 0.2, 0.46, 0.02), Vector3(side * (0.4 + k * 0.08), 0.5 + k * 0.16, 0.1), 0.05, Color("9a6cff"), "chrome", 1.0, 0.004)
				for k in 3:
					s.on("fore_r" if side > 0.0 else "fore_l").bar(Vector3(-0.04 + k * 0.04, -0.3, 0), Vector3(-0.06 + k * 0.06, -0.68, -0.08), 0.03, Color("d8c8ff"), "chrome", 1.8, 0.003)
			s.on("main", Vector3.ZERO)
		"listener":  # headphones big enough for a whole city, and dishes that turn to you
			w = 1.2
			skin = Color("c8c0d8")
			_frame(Color("4a4478"), Color("26243a"), 1.15, 1.1)
			_arm(1.0, "sleeve", Color("4a4478"), Color("8a7cff"), 1.1)
			_arm(-1.0, "chrome", CHROME, Color("8a7cff"), 1.15)
			_head("bald", DARK)
			_mask(Color("2c2a44"), Color("8a7cff"))
			s.on("head").block(Vector3(0.24, 0.06, 0.05), Vector3(0, 0.19, -0.125), Color("1a1828"), "cloth")
			s.hoop(0.19, 0.03, Vector3(0, 0.2, 0.01), Color("2c2a44"), "metal", 0.0, Vector3(90, 0, 0), 16)
			for side: float in [-1.0, 1.0]:
				s.on("head").bar(Vector3(side * 0.1, 0.16, 0), Vector3(side * 0.2, 0.16, 0), 0.115, Color("2c2a44"), "metal").bar(Vector3(side * 0.2, 0.16, 0), Vector3(side * 0.215, 0.16, 0), 0.075, Color("8a7cff"), "metal", 3.0)
				s.on("torso").bar(Vector3(side * 0.2, 0.36, 0.16), Vector3(side * 0.42, 0.86, 0.24), 0.025, STEEL, "chrome")
				s.tube([[0.0, 0.03, 0.03], [0.05, 0.13, 0.13], [0.09, 0.21, 0.21]], Color("8c88b8"), "metal", 0.0, Transform3D(Sculpt.FORWARD, Vector3(side * 0.44, 0.92, 0.2)), 14, 2.0)
				s.ball(Vector3(0.05, 0.05, 0.05), Vector3(side * 0.44, 0.92, 0.06), Color("8a7cff"), "metal", 3.6)
			_skirt(Color("3a3560"), 0.75, 60.0, Color("8a7cff"))
			_collar(Color("3a3560"), Color("8a7cff"))
			for i in 5:  # reels of tape across the chest
				s.on("torso").bar(Vector3(-0.2 + i * 0.1, 0.42 - i * 0.05, -0.17), Vector3(-0.2 + i * 0.1, 0.42 - i * 0.05, -0.2), 0.045, Color("b8a078"), "metal", 0.2)
			s.on("main", Vector3.ZERO).bar(Vector3(0, 0, 0.14), Vector3(0, 0, -0.95), 0.035, STEEL, "chrome").ball(Vector3(0.12, 0.12, 0.16), Vector3(0, 0, -1.02), Color("2c2a44"), "metal").hoop(0.12, 0.018, Vector3(0, 0, -0.96), Color("8a7cff"), "metal", 2.6, Vector3(90, 0, 0), 14)
		"archivist":  # a coat full of tape
			w = 0.95
			_frame(Color("6a5a48"), Color("2e2a30"), 0.92, 1.04)
			_arm(1.0, "sleeve", Color("6a5a48"), Color("4fd0ff"), 0.9)
			_arm(-1.0, "sleeve", Color("6a5a48"), Color("4fd0ff"), 0.9)
			_head("bun", Color("b8b0a8"))
			_goggles(Color("4fd0ff"))
			_skirt(Color("5a4c3e"), 0.7, 50.0, Color("4fd0ff"))
			for side: float in [-1.0, 1.0]:
				s.on("torso").bar(Vector3(side * 0.13, 0.3, 0.14), Vector3(side * 0.13, 0.3, 0.22), 0.16, Color("2c2824"), "metal").bar(Vector3(side * 0.13, 0.3, 0.22), Vector3(side * 0.13, 0.3, 0.235), 0.05, Color("4fd0ff"), "metal", 2.6)
			s.on("main", Vector3.ZERO)
			_blade(0.6, 0.12, Color("a8d8e8"), 0.7)
		"choirmaster":
			w = 1.25
			_frame(Color("5a2340"), Color("241a26"), 1.2, 1.08)
			_arm(1.0, "sleeve", Color("5a2340"), Color("ff5a9c"), 1.15)
			_arm(-1.0, "sleeve", Color("5a2340"), Color("ff5a9c"), 1.15)
			_head("short", Color("e8e4ec"))
			_visor(Color("ff5a9c"))
			_skirt(Color("6a2a4c"), 0.84, 1.0, Color("ff5a9c"))
			_collar(Color("f0e8ec"), Color("ff5a9c"))
			_cape(Color("401a30"), Color("ff5a9c"), 1.0)
			for i in 6:  # the pipes of an organ on his back
				var x := (i - 2.5) * 0.085
				s.on("torso").bar(Vector3(x, 0.3, 0.2), Vector3(x, 0.86 + (2.5 - absf(i - 2.5)) * 0.13, 0.22), 0.034, Color("d8b060"), "chrome", 0.2)
			s.on("main", Vector3.ZERO).bar(Vector3(0, 0, 0.1), Vector3(0, 0, -1.2), 0.028, Color("f0e8ec"), "chrome", 0.3, 0.012)
		"commandant":  # more medals than men
			w = 1.42
			_frame(Color("4a5038"), Color("23261e"), 1.4, 1.1)
			_arm(1.0, "chrome", Color("8a8a60"), Color("ffd23f"), 1.5)
			_arm(-1.0, "sleeve", Color("4a5038"), Color("ffd23f"), 1.45)
			_head("bald", DARK)
			_mask(Color("34382a"), Color("ffd23f"))
			_eyes(Color("ffd23f"), 4.0)
			_prop("cap", Color("5a6044"))
			_chest(Color("6a7050"), Color("ffd23f"), true)
			_pad(1.0, Color("c8a040"), 1.45, Color("ffd23f"))
			_pad(-1.0, Color("c8a040"), 1.45, Color("ffd23f"))
			_skirt(Color("4a5038"), 0.8, 70.0, Color("c8a040"))
			_cape(Color("2e3224"), Color("c8a040"), 1.1)
			_belt(LEATHER, Color("ffd23f"), 3)
			for i in 9:
				s.on("torso").block(Vector3(0.05, 0.06, 0.03), Vector3(-0.2 + i % 3 * 0.068, 0.45 - i / 3 * 0.085, -0.265), [Color("ffd860"), Color("d8483c"), Color("6ab0ff")][i % 3], "metal", 0.7)
			s.on("head").ball(Vector3(0.05, 0.07, 0.05), Vector3(0, 0.45, 0), Color("ffd23f"), "metal", 5.0)
			s.on("main", Vector3.ZERO)
			_blade(1.15, 0.1, Color("e8e0b8"), 0.8)
		"lamp sergeant":
			w = 1.3
			_frame(Color("565c46"), Color("26291f"), 1.3, 1.04)
			_arm(1.0, "suit", Color("6a7050"), Color("ffd23f"), 1.35)
			_arm(-1.0, "suit", Color("6a7050"), Color("ffd23f"), 1.35)
			_head("none", DARK)
			_helmet(Color("565c46"), Color("ffd23f"))
			_chest(Color("6a7050"), Color("ffd23f"), true)
			_pad(1.0, Color("565c46"), 1.25, Color("ffd23f"))
			_pad(-1.0, Color("565c46"), 1.25, Color("ffd23f"))
			s.on("torso").bar(Vector3(0, 0.4, 0.2), Vector3(0, 1.02, 0.24), 0.03, STEEL, "metal")  # the lamp his squad stands by
			s.tube([[0.0, 0.11, 0.11], [0.03, 0.12, 0.12], [0.2, 0.1, 0.1], [0.24, 0.03, 0.03]], Color("ffd23f"), "metal", 5.0, Transform3D(Basis.IDENTITY, Vector3(0, 1.02, 0.24)), 12, 2.0)
			s.on("main", Vector3.ZERO).bar(Vector3(0, 0, 0.12), Vector3(0, 0, -0.72), 0.04, DARK, "leather").bar(Vector3(0, 0, -0.45), Vector3(0, 0, -0.7), 0.05, Color("ffd23f"), "metal", 2.4)
		"drill master":
			w = 1.36
			_frame(Color("7a3a34"), Color("2a2220"), 1.35, 1.06)
			_arm(1.0, "bare", skin, color, 1.5)
			_arm(-1.0, "chrome", CHROME, Color("ff5a9c"), 1.5)
			_head("short", Color("c8c0b8"))
			_eyes(Color("ff5a9c"), 3.0)
			s.on("head").tube([[0.27, 0.27, 0.29], [0.295, 0.28, 0.3]], Color("5a4a30"), "leather", 0.0, Transform3D.IDENTITY, 14, 2.0).tube([[0.28, 0.13, 0.15], [0.44, 0.09, 0.11]], Color("5a4a30"), "leather", 0.0, Transform3D.IDENTITY, 10, 2.0)
			_chest(Color("5c4440"), Color("ff5a9c"), false)
			_belt(LEATHER, Color("ffd860"), 4)
			_pad(1.0, Color("8a4a40"), 1.3, Color("ff5a9c"))
			s.on("torso").block(Vector3(0.05, 0.1, 0.05), Vector3(0.02, 0.36, -0.25), Color("e8e8f0"), "chrome", 0.6)  # the whistle
			s.on("main", Vector3.ZERO).bar(Vector3(0, 0, 0.1), Vector3(0, 0, -0.85), 0.035, Color("5a3a22"), "leather").ball(Vector3(0.07, 0.07, 0.07), Vector3(0, 0, -0.87), Color("ffd860"), "chrome", 0.6)
		"foreman noon":  # the sun is on his back and has been for years
			w = 1.35
			skin = Color("a8603a")
			_frame(Color("c8743a"), Color("4a3426"), 1.32, 1.08)
			_arm(1.0, "bare", skin, color, 1.45)
			_arm(-1.0, "chrome", Color("d8a860"), Color("ffb03a"), 1.45)
			_head("bald", DARK)
			_goggles(Color("fff0b0"))
			_prop("helmet", color)
			_chest(Color("8a5a34"), Color("ffc45a"), true)
			_belt(LEATHER, Color("ffc45a"), 5)
			_pad(1.0, Color("d8a040"), 1.35, Color("ffc45a"))
			s.on("torso").bar(Vector3(0, 0.62, 0.24), Vector3(0, 0.62, 0.29), 0.3, Color("ffe8a0"), "metal", 3.2)
			s.hoop(0.33, 0.035, Vector3(0, 0.62, 0.26), Color("d8a040"), "metal", 0.4, Vector3(90, 0, 0), 20)
			for i in 12:
				var turn := i * TAU / 12.0
				s.bar(Vector3(cos(turn) * 0.36, 0.62 + sin(turn) * 0.36, 0.26), Vector3(cos(turn) * (0.58 if i % 2 else 0.5), 0.62 + sin(turn) * (0.58 if i % 2 else 0.5), 0.26), 0.04, Color("ffb03a"), "metal", 2.4, 0.006)
			s.on("main", Vector3.ZERO).bar(Vector3(0, 0, 0.14), Vector3(0, 0, -0.5), 0.045, DARK, "leather").bar(Vector3(0, 0, -0.5), Vector3(0, 0, -1.15), 0.055, Color("ff9a3a"), "metal", 3.6, 0.03)
		"pump keeper":
			w = 1.4
			_frame(Color("3f6a78"), Color("25323a"), 1.38, 1.03)
			_arm(1.0, "bare", skin, color, 1.5)
			_arm(-1.0, "bare", skin, color, 1.5)
			_head("bald", DARK)
			_mask(Color("2c4048"), Color("4fd0ff"))
			_goggles(Color("4fd0ff"))
			_prop("tank", color)
			_belt(LEATHER, Color("4fd0ff"), 5)
			s.on("skirt", Vector3(0, 0.04, 0)).block(Vector3(0.4, 0.56, 0.04), Vector3(0, -0.26, -0.19), Color("2a2a2e"), "leather", 0.0, Vector3(5, 0, 0))
			s.on("main", Vector3.ZERO).bar(Vector3(0, 0, 0.14), Vector3(0, 0, -0.95), 0.045, Color("c0392b"), "metal").block(Vector3(0.24, 0.09, 0.12), Vector3(0.04, 0, -1.0), STEEL, "chrome").block(Vector3(0.09, 0.09, 0.16), Vector3(0.13, 0, -1.1), STEEL, "chrome")
		"surveyor":
			w = 1.0
			skin = Color("9a5636")
			_frame(Color("d8b05a"), Color("5a4630"), 0.98, 1.03)
			_arm(1.0, "sleeve", Color("d8b05a"), Color("ffd23f"), 0.95)
			_arm(-1.0, "bare", skin, color, 0.95)
			_head("wild", Color("2a1a14"))
			_goggles(Color("ff7a3c"))
			_skirt(Color("b88a40"), 0.6, 70.0, Color("ffd23f"))
			_belt(LEATHER, Color("ffd23f"), 3)
			s.on("torso").bar(Vector3(-0.2, 0.05, 0.16), Vector3(0.2, 0.55, 0.2), 0.055, Color("6b5038"), "leather").bar(Vector3(0, 0.36, -0.17), Vector3(0, 0.36, -0.24), 0.075, Color("ffe8a0"), "chrome", 1.8)
			s.on("main", Vector3.ZERO)
			for i in 3:
				s.bar(Vector3(0, 0, 0.05), Vector3((i - 1) * 0.1, (i % 2) * 0.1 - 0.03, -1.0), 0.022, Color("d8b05a"), "metal")
			s.block(Vector3(0.14, 0.14, 0.14), Vector3(0, 0, 0.06), Color("2b3440"), "metal")
		"shift lit", "shift dark":  # one coat, two sides, and he turns it when the lights do
			var day := a.look == "shift lit"
			var bright := Color("ffb84a") if day else Color("9a7cff")
			var cloth := Color("d8c8a0") if day else Color("2a2448")
			w = 1.25
			skin = Color("d8b090") if day else Color("8a88b0")
			_frame(cloth, cloth.darkened(0.5), 1.18, 1.12)
			_arm(1.0, "sleeve", cloth, bright, 1.15)
			_arm(-1.0, "sleeve", Color("2a2448") if day else Color("d8c8a0"), bright, 1.15)
			_head("short", Color("2a2420"))
			_eyes(bright, 3.4 if day else 6.0)
			_prop("hat", bright)
			_tie(bright)
			_skirt(cloth, 0.75, 60.0, bright)
			_collar(cloth.darkened(0.2), bright)
			for side: float in [-1.0, 1.0]:  # a clock on each shoulder, and they do not agree
				s.on("torso").bar(Vector3(side * 0.3, 0.6, -0.08), Vector3(side * 0.3, 0.6, -0.14), 0.14, Color("6b5038"), "leather").bar(Vector3(side * 0.3, 0.6, -0.14), Vector3(side * 0.3, 0.6, -0.15), 0.115, Color("fff4d8"), "metal", 1.2 if day else 0.5)
				s.bar(Vector3(side * 0.3, 0.6, -0.16), Vector3(side * 0.3 + (0.07 if side > 0.0 else -0.02), 0.6 + (0.02 if side > 0.0 else 0.08), -0.16), 0.01, Color("1c1c20"))
			s.on("main", Vector3.ZERO).block(Vector3(0.12, 0.02, 1.15), Vector3(0, 0, -0.55), STEEL, "chrome", 0.2)
			for i in 9:
				s.block(Vector3(0.06 if i % 2 else 0.1, 0.03, 0.012), Vector3(0, 0, -0.1 - i * 0.11), bright, "metal", 1.4)
		"day foreman", "night foreman":
			var day := a.look == "day foreman"
			var bright := Color("ff9a2c") if day else Color("9a6cff")
			w = 1.25
			_frame(Color("c89a50") if day else Color("3a3460"), Color("3a3228") if day else Color("1e1c30"), 1.22, 1.02)
			_arm(1.0, "bare" if day else "sleeve", skin if day else Color("3a3460"), bright, 1.3)
			_arm(-1.0, "chrome", CHROME, bright, 1.3)
			_head("short", HAIR[dice.randi() % HAIR.size()])
			if day:
				_goggles(bright)
				_prop("helmet", color)
			else:
				_mask(Color("26243a"), bright)
				_eyes(bright, 4.0)
				_hood(Color("2c2848"), bright)
			_straps(bright)
			_belt(LEATHER, bright, 4)
			for y: float in [0.14, 0.4]:  # a stripe that shows up in headlights
				s.on("torso").hoop(0.21, 0.02, Vector3(0, y, 0), bright, "cloth", 1.2)
			s.on("main", Vector3.ZERO)
			if day:
				s.block(Vector3(0.18, 0.26, 0.42), Vector3(0, -0.16, -0.12), Color("a83a2c"), "metal").bar(Vector3(0, 0.02, 0.08), Vector3(0, 0.02, -0.3), 0.025, STEEL)
			else:
				s.bar(Vector3(0, 0, 0.12), Vector3(0, 0, -0.55), 0.055, DARK, "metal").bar(Vector3(0, 0, -0.55), Vector3(0, 0, -0.68), 0.09, Color("c8b8ff"), "metal", 3.6)
		"old pressure", "chief diver":  # a brass suit from before anyone had a better idea
			var old := a.look == "old pressure"
			var brass := Color("b8863a") if old else Color("7a8a90")
			var bright := Color("7ff0ff") if old else Color("ff5a9c")
			w = 1.5 if old else 1.28
			_frame(Color("4a5a50") if old else Color("2c4450"), Color("2c3630"), 1.5 if old else 1.28, 1.08 if old else 1.02)
			for side: float in [-1.0, 1.0]:
				_arm(side, "suit", Color("5a6a5c") if old else Color("34505e"), bright, 1.6 if old else 1.35)
				_pad(side, brass, 1.5 if old else 1.2, bright)
				s.on("shin_r" if side > 0.0 else "shin_l").block(Vector3(0.2, 0.12, 0.36), Vector3(0, -0.47, -0.04), brass.darkened(0.3), "metal")
			_head("none", DARK)
			_chest(brass.darkened(0.2), bright, false)
			s.on("torso").hoop(0.2, 0.045, Vector3(0, 0.56, 0), brass, "metal", 0.1, Vector3.ZERO, 18)
			s.on("head").ball(Vector3(0.24, 0.25, 0.24), Vector3(0, 0.17, 0), brass, "chrome", 0.05, 18)
			for spot: Array in [[Vector3(0, 0.18, -0.2), Vector3(0, 0, -1), 0.12], [Vector3(0.19, 0.2, -0.06), Vector3(1, 0, -0.3), 0.075], [Vector3(-0.19, 0.2, -0.06), Vector3(-1, 0, -0.3), 0.075], [Vector3(0, 0.35, -0.13), Vector3(0, 0.8, -0.6), 0.065]]:
				var out: Vector3 = (spot[1] as Vector3).normalized()
				s.bar(spot[0], spot[0] + out * 0.05, float(spot[2]) * 1.25, brass.darkened(0.25), "metal").bar(spot[0] + out * 0.05, spot[0] + out * 0.06, spot[2], bright, "metal", 2.6)
			for x: float in [-0.12, 0.12]:
				s.on("torso").tube([[0.0, 0.06, 0.06], [0.05, 0.1, 0.1], [0.5, 0.1, 0.1], [0.56, 0.04, 0.04]], brass.darkened(0.35), "metal", 0.0, Transform3D(Basis.IDENTITY, Vector3(x, 0, 0.27)), 12, 2.0)
				s.bar(Vector3(x, 0.54, 0.27), Vector3(x * 1.4, 0.74, 0.12), 0.03, Color("20262a"), "leather")
			_belt(LEATHER, bright, 6)
			s.on("main", Vector3.ZERO)
			if old:  # an anchor
				s.bar(Vector3(0, 0, 0.2), Vector3(0, 0, -1.1), 0.05, STEEL.darkened(0.3), "metal").bar(Vector3(-0.2, 0, -0.1), Vector3(0.2, 0, -0.1), 0.04, STEEL.darkened(0.3), "metal")
				for side: float in [-1.0, 1.0]:
					s.bar(Vector3(0, 0, -1.12), Vector3(side * 0.3, 0, -0.9), 0.055, STEEL.darkened(0.3), "metal").bar(Vector3(side * 0.3, 0, -0.9), Vector3(side * 0.36, 0, -0.68), 0.06, STEEL.darkened(0.2), "metal", 0.0, 0.01)
			else:
				_blade(0.95, 0.09, Color("9fe8ff"), 1.0)
		"unclaimed red", "unclaimed yellow", "unclaimed blue":  # everything anyone ever left behind, worn at once
			var bright := Color({"unclaimed red": "ff5a4a", "unclaimed yellow": "ffd23f", "unclaimed blue": "4fa8ff"}[a.look])
			w = 1.4
			_frame(Color("6a5844"), Color("3a3028"), 1.35, 1.12)
			_arm(1.0, "sleeve", Color("7a4438"), bright, 1.45)
			_arm(-1.0, "sleeve", Color("3f5a78"), bright, 1.45)
			_head("none", DARK)
			_hood(Color("5a4a3a"), bright)
			_eyes(bright, 5.0)
			_skirt(Color("5a4634"), 0.85, 50.0, bright)
			_collar(Color("8a6a48"), bright)
			_cape(Color("4a3c30"), Color("9a7c54"), 1.0)
			_belt(LEATHER, bright, 5)
			for i in 9:  # tags on strings, all of them his color today
				var x := (i - 4) * 0.075
				var low := 0.12 + (i * 7 % 5) * 0.07
				s.on("torso").bar(Vector3(x, 0.5, -0.2), Vector3(x, low + 0.1, -0.25), 0.006, Color("e8e0c8"), "cloth").block(Vector3(0.065, 0.1, 0.015), Vector3(x, low + 0.04, -0.26), bright, "cloth", 1.6)
			for i in 4:  # hats, one on the other
				s.on("head").tube([[0.0, 0.19 - i * 0.02, 0.2 - i * 0.02], [0.02, 0.19 - i * 0.02, 0.2 - i * 0.02], [0.03, 0.11, 0.12], [0.11, 0.1, 0.11]], [Color("2a2420"), Color("7a3a30"), Color("38507a"), Color("8a7a50")][i], "cloth", 0.0, Transform3D(Basis(Vector3(0, 0, 1), sin(i * 2.0) * 0.1), Vector3(0, 0.33 + i * 0.095, 0)))
			s.on("main", Vector3.ZERO).bar(Vector3(0, 0, 0.2), Vector3(0, 0, -1.2), 0.02, STEEL, "chrome").bar(Vector3(0, 0, -0.35), Vector3(0, 0, -1.05), 0.1, Color("20242c"), "cloth", 0.0, 0.025).hoop(0.06, 0.018, Vector3(0, -0.05, 0.22), Color("6a4028"), "leather")
		"claims clerk", "head of claims":
			var head := a.look == "head of claims"
			w = 1.3 if head else 1.12
			_uniform(Color("6a4a30") if head else Color("8a7a5a"), Color("ff5a9c") if head else Color("ff8a3c"), w)
			_head("bald" if head else "short", Color("6a6058"))
			_goggles(Color("ff5a9c") if head else Color("ff8a3c"))
			_tie(Color("8a2838"))
			_prop("cap", Color("4a3828"))
			_belt(LEATHER, Color("c8a040"), 4)
			for i in 6:  # a book of claims under the arm, or a fan of them
				s.on("fore_l").block(Vector3(0.02, 0.26, 0.2), Vector3(-0.07 - i * 0.022, -0.2, 0.0), Color("f0e6c8") if i % 2 else Color("d8b070"), "cloth")
			if head:
				_pad(1.0, Color("c8a040"), 1.2, Color("ff5a9c"))
				_pad(-1.0, Color("c8a040"), 1.2, Color("ff5a9c"))
			s.on("main", Vector3.ZERO).bar(Vector3(0, 0, 0.1), Vector3(0, 0, -0.5), 0.035, Color("6a4028"), "leather").block(Vector3(0.22, 0.14, 0.12), Vector3(0, 0, -0.56), Color("c8a040"), "chrome", 0.2)
		"conductor":  # nobody ever saw his face, only the lantern
			var bright := Color("ffe08a")
			w = 1.28
			_frame(Color("202a4a"), Color("161c30"), 1.22, 1.2)
			_arm(1.0, "sleeve", Color("202a4a"), bright, 1.25)
			_arm(-1.0, "sleeve", Color("202a4a"), bright, 1.25)
			_head("none", DARK)
			_mask(Color("14161e"), bright)
			_eyes(bright, 6.0)
			_prop("cap", Color("2a3866"))
			_collar(Color("2a3866"), Color("d8b050"))
			_skirt(Color("202a4a"), 0.95, 44.0, Color("d8b050"))
			_cape(Color("161c30"), Color("d8b050"), 1.15)
			_pad(1.0, Color("d8b050"), 1.05, bright)
			_pad(-1.0, Color("d8b050"), 1.05, bright)
			for i in 8:
				s.on("torso").block(Vector3(0.035, 0.035, 0.02), Vector3(-0.08 if i % 2 else 0.08, 0.14 + i / 2 * 0.1, -0.205), Color("e8c060"), "chrome", 0.4)
			s.on("torso").bar(Vector3(0.1, 0.3, -0.21), Vector3(0.2, 0.14, -0.21), 0.01, Color("e8c060"), "chrome", 0.3)
			s.on("fore_l").tube([[-0.62, 0.05, 0.05], [-0.58, 0.1, 0.1], [-0.36, 0.1, 0.1], [-0.3, 0.04, 0.04]], bright, "metal", 5.0).hoop(0.08, 0.012, Vector3(0, -0.28, 0), Color("d8b050"), "chrome", 0.0, Vector3(90, 0, 0))
			s.on("main", Vector3.ZERO).bar(Vector3(0, 0, 0.2), Vector3(0, 0, -1.15), 0.03, Color("2a2420"), "leather").bar(Vector3(0, 0, -1.0), Vector3(0, 0, -1.22), 0.06, Color("d8b050"), "chrome", 0.3)
			s.block(Vector3(0.02, 0.3, 0.34), Vector3(0, -0.16, -0.78), Color("d84838"), "cloth", 1.2)
		"fare dodger", "head waiter":
			var waiter := a.look == "head waiter"
			var bright := Color("ff5a9c") if waiter else Color("ff8a3c")
			w = 1.25 if waiter else 1.12
			_frame(Color("f0ece0") if waiter else Color("7a5a3a"), Color("1c1c24"), w, 1.06)
			_arm(1.0, "sleeve", Color("1c1c24") if waiter else Color("7a5a3a"), bright, w)
			_arm(-1.0, "sleeve" if waiter else "chrome", Color("1c1c24") if waiter else CHROME, bright, w)
			_head("short" if waiter else "mohawk", Color("1a1a1e") if waiter else Color("ff8a3c"))
			if waiter:
				_eyes(bright, 4.0)
				_collar(Color("1c1c24"), bright)
				_tie(Color("1c1c24"))
				_prop("apron", bright)
				s.on("hand_l", Vector3.ZERO).tube([[0.0, 0.3, 0.3], [0.02, 0.32, 0.32], [0.03, 0.2, 0.2], [0.16, 0.12, 0.12], [0.2, 0.03, 0.03]], Color("d8dce4"), "chrome", 0.15, Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0)))
				s.on("main", Vector3.ZERO)
				_blade(0.7, 0.07, Color("e8ecf0"), 0.5)
			else:
				_goggles(bright)
				_belt(LEATHER, bright, 3)
				s.on("main", Vector3.ZERO).bar(Vector3(0, 0, 0.15), Vector3(0, 0, -0.95), 0.02, STEEL, "chrome").bar(Vector3(0, 0, -0.25), Vector3(0, 0, -0.85), 0.08, Color("3a2a4a"), "cloth", 0.0, 0.02)
		"zero defects":  # every plate that ever passed
			var bright := Color("ff8a3c")
			w = 1.75
			_frame(Color("6a7078"), Color("3a3e46"), 1.7, 1.14)
			for side: float in [-1.0, 1.0]:
				_arm(side, "suit", Color("80868e"), bright, 1.9)
				_pad(side, Color("a0a6ae"), 1.9, bright)
				s.on("shin_r" if side > 0.0 else "shin_l").block(Vector3(0.28, 0.42, 0.26), Vector3(0, -0.24, -0.03), Color("8a9098"), "metal").block(Vector3(0.3, 0.12, 0.42), Vector3(0, -0.47, -0.05), Color("565c66"), "metal")
				s.on("fore_r" if side > 0.0 else "fore_l").block(Vector3(0.28, 0.34, 0.28), Vector3(0, -0.18, 0), Color("9aa0a8"), "metal").block(Vector3(0.3, 0.05, 0.3), Vector3(0, -0.05, 0), bright, "metal", 1.2)
			_head("none", DARK)
			_helmet(Color("a0a6ae"), bright)
			_chest(Color("9aa0a8"), bright, false)
			for i in 3:
				s.on("torso").block(Vector3(0.72 - i * 0.1, 0.17, 0.1), Vector3(0, 0.5 - i * 0.17, -0.26 + i * 0.02), Color("b0b6be").darkened(i * 0.08), "metal")
			for i in 3:  # stamped: passed, passed, passed
				s.block(Vector3(0.09, 0.09, 0.02), Vector3(-0.2 + i * 0.2, 0.5, -0.32), Color("5dff9a"), "metal", 2.0)
			s.block(Vector3(0.62, 0.6, 0.1), Vector3(0, 0.34, 0.27), Color("6a7078"), "metal")
			for crack: Array in [[Vector3(-0.2, 0.6, 0.33), Vector3(0.02, 0.42, 0.33)], [Vector3(0.02, 0.42, 0.33), Vector3(-0.1, 0.12, 0.33)], [Vector3(0.02, 0.42, 0.33), Vector3(0.24, 0.3, 0.33)]]:
				s.bar(crack[0], crack[1], 0.03, bright, "metal", 6.0)
			_belt(LEATHER, bright, 4)
			s.on("main", Vector3.ZERO).bar(Vector3(0, 0, 0.25), Vector3(0, 0, -0.9), 0.05, STEEL, "metal").block(Vector3(0.36, 0.36, 0.5), Vector3(0, 0, -1.0), Color("80868e"), "metal").block(Vector3(0.38, 0.38, 0.06), Vector3(0, 0, -1.26), bright, "metal", 1.8)
		"line inspector":
			var bright := Color("ff5a9c")
			w = 1.3
			_frame(Color("d8dce0"), Color("3a4048"), 1.25, 1.06)
			_arm(1.0, "suit", Color("8a9098"), bright, 1.4)
			_arm(-1.0, "sleeve", Color("d8dce0"), bright, 1.3)
			_head("bald", DARK)
			_visor(bright)
			_prop("helmet", bright)
			_chest(Color("8a9098"), bright, true)
			_skirt(Color("d8dce0"), 0.6, 70.0, bright)
			_belt(LEATHER, bright, 4)
			s.on("fore_l").block(Vector3(0.03, 0.34, 0.26), Vector3(-0.1, -0.24, 0), Color("6b5038"), "leather").block(Vector3(0.02, 0.28, 0.2), Vector3(-0.125, -0.24, 0), Color("f4f0e0"), "cloth", 0.3)
			s.on("main", Vector3.ZERO).bar(Vector3(0, 0, 0.15), Vector3(0, 0, -0.85), 0.035, Color("6a4028"), "leather").bar(Vector3(0, 0.2, -0.85), Vector3(0, -0.2, -0.85), 0.085, STEEL, "chrome")
		"board chair", "board treasurer", "board founder":
			var seat := ["board chair", "board treasurer", "board founder"].find(a.look)
			var bright: Color = [Color("ffd23f"), Color("5dff9a"), Color("ff5a4a")][seat]
			var cloth: Color = [Color("2a2e3a"), Color("28403a"), Color("4a2028")][seat]
			w = [1.3, 1.1, 1.4][seat]
			skin = [Color("c89a7a"), Color("8a5a40"), Color("b8b0a8")][seat]
			_frame(cloth, cloth.darkened(0.4), w, [1.08, 1.14, 1.1][seat])
			_arm(1.0, "sleeve", cloth, bright, w)
			_arm(-1.0, "chrome" if seat == 2 else "sleeve", CHROME if seat == 2 else cloth, bright, w)
			_head(["bald", "bun", "long"][seat], [DARK, Color("e8e4e0"), Color("d8d4cc")][seat])
			_eyes(bright, 4.5)
			_collar(cloth.darkened(0.25), bright)
			_tie(bright.darkened(0.3))
			_chest(cloth.lightened(0.15), bright, true)
			_skirt(cloth, [0.5, 0.95, 0.8][seat], [70.0, 40.0, 50.0][seat], bright)
			for side: float in [-1.0, 1.0]:
				_pad(side, Color("c8a040"), [1.15, 0.9, 1.4][seat], bright)
			if seat == 2:
				_cape(Color("2a1418"), Color("c8a040"), 1.15)
			for i in 9:  # a chain of office
				var t := (i - 4) / 4.0
				s.on("torso").ball(Vector3(0.035, 0.035, 0.025), Vector3(t * 0.24, 0.32 + t * t * 0.26, -0.25), Color("e8c050"), "chrome", 0.5)
			if seat == 1:  # her pen
				s.on("main", Vector3.ZERO).bar(Vector3(0, 0, 0.2), Vector3(0, 0, -0.75), 0.05, Color("1c2a28"), "chrome").bar(Vector3(0, 0, -0.75), Vector3(0, 0, -1.0), 0.05, Color("e8c050"), "chrome", 0.8, 0.005)
			else:  # a gavel that closes any meeting
				s.on("main", Vector3.ZERO).bar(Vector3(0, 0, 0.2), Vector3(0, 0, -1.0), 0.035, Color("6a3a24"), "leather").bar(Vector3(0, 0.26, -1.0), Vector3(0, -0.26, -1.0), 0.13, Color("7a4428"), "leather")
				for y: float in [-0.2, 0.2]:
					s.hoop(0.135, 0.02, Vector3(0, y, -1.0), Color("e8c050"), "chrome", 0.5)
		"night auditor":
			var bright := Color("ffd23f")
			w = 1.15
			_uniform(Color("3a3448"), bright, w)
			_head("short", Color("8a8a90"))
			_goggles(bright)
			_tie(Color("a02838"))
			_belt(LEATHER, bright, 3)
			s.on("head").block(Vector3(0.3, 0.02, 0.2), Vector3(0, 0.27, -0.13), Color("3a8a5a"), "chrome", 0.5)
			s.on("main", Vector3.ZERO).bar(Vector3(0, 0, 0.1), Vector3(0, 0, -0.8), 0.04, Color("c83838"), "leather").bar(Vector3(0, 0, -0.8), Vector3(0, 0, -0.95), 0.04, Color("f0d8a8"), "leather", 0.0, 0.004)
		"target dummy":  # plywood and padding, with a target on the chest
			_mannequin(Color("c8a070"))
			for ring: Array in [[0.2, Color("e8e4dc")], [0.13, Color("c8322c")], [0.06, Color("e8e4dc")]]:
				s.on("torso").block(Vector3(ring[0], ring[0], 0.02), Vector3(0, 0.34, -0.15 - (0.2 - ring[0]) * 0.12), ring[1], "cloth", 0.0, Vector3(0, 0, 45))
			s.on("main", Vector3.ZERO).bar(Vector3(0, 0, 0.1), Vector3(0, 0, -0.7), 0.035, Color("8a6038"), "leather")
		"nightmare":  # your own shape, with nothing in it but eyes
			w = 1.15
			_mannequin(Color("171022"))
			w = 1.15
			_eyes(Color("ff2f4a"), 6.0)
			_cape(Color("0d0a16"), Color("ff2f4a"), 1.1)
			for i in 5:
				s.on("torso").bar(Vector3(-0.2 + i * 0.1, 0.5, 0.12), Vector3(-0.42 + i * 0.21, 0.95 - absf(i - 2.0) * 0.12, 0.3), 0.022, Color("3a1430"), "chrome", 0.6, 0.004)
			for tag: String in ["l", "r"]:
				for k in 3:
					s.on("fore_" + tag).bar(Vector3(-0.04 + k * 0.04, -0.3, 0), Vector3(-0.05 + k * 0.05, -0.56, -0.06), 0.016, Color("ff2f4a"), "metal", 1.6, 0.003)
		"reverie":  # a long coat, cables for hair, and a whip made of the same
			w = 0.94
			skin = Color("d8c0d8")
			_frame(Color("5a2a68"), Color("241a30"), 0.92, 1.06)
			_arm(1.0, "sleeve", Color("5a2a68"), color, 0.9)
			_arm(-1.0, "chrome", CHROME, Color("ff4fc0"), 0.95)
			_head("tail", Color("e8e0f4"))
			_visor(Color("ff4fc0"))
			_skirt(Color("4a2058"), 0.8, 70.0, Color("ff4fc0"))
			_collar(Color("4a2058"), Color("ff4fc0"))
			_cape(Color("341640"), Color("ff4fc0"), 0.95)
			for i in 7:
				var side := (i - 3.0) * 0.045
				s.on("head").bar(Vector3(side, 0.3, 0.08), Vector3(side * 3.2, -0.12 - (i % 2) * 0.1, 0.24), 0.02, Color("2a2236") if i % 2 else Color("ff4fc0"), "chrome", 0.0 if i % 2 else 1.4)
			s.on("main", Vector3.ZERO).bar(Vector3(0, 0, 0.12), Vector3(0, 0, -0.3), 0.035, DARK, "leather")
			for i in 6:
				s.bar(Vector3(sin(i * 1.3) * 0.08, 0, -0.3 - i * 0.24), Vector3(sin((i + 1) * 1.3) * 0.08, 0, -0.54 - i * 0.24), 0.028 - i * 0.003, Color("ff4fc0") if i % 2 else Color("2a2236"), "metal", 2.0 if i % 2 else 0.0)
		"lieutenant":
			_uniform(Color("2c4a40"), Color("ffcf5a"), 1.08)
			_prop("cap", Color("2c4a40"))
			_skirt(Color("2c4a40"), 0.55, 60.0, Color("ffcf5a"))
			for i in 3:
				s.on("torso").block(Vector3(0.05, 0.03, 0.02), Vector3(-0.12 + i * 0.06, 0.42, -0.17), [Color("d8483c"), Color("4fa3ff"), Color("ffd860")][i], "cloth", 0.4)
			s.on("main", Vector3.ZERO).bar(Vector3(0, 0, 0.12), Vector3(0, 0, -0.75), 0.035, DARK, "leather")
		"runner":
			w = 0.86
			_frame(Color("e87a2c"), Color("2a2f3a"), 0.82, 1.05)
			_arm(1.0, "bare", skin, color, 0.82)
			_arm(-1.0, "bare", skin, color, 0.82)
			_head("wild", HAIR[2])
			_goggles(Color("ffe060"))
			s.on("torso").block(Vector3(0.26, 0.2, 0.02), Vector3(0, 0.34, -0.17), Color("f4f0e4"), "cloth").block(Vector3(0.05, 0.12, 0.02), Vector3(0, 0.34, -0.185), Color("20242a"), "cloth")
			for tag: String in ["l", "r"]:
				s.on("shin_" + tag).block(Vector3(0.13, 0.05, 0.22), Vector3(0, -0.42, -0.02), Color("ffe060"), "metal", 1.4)
		"top":  # head to toe in riot armor, with every medal the place ever gave out
			w = 1.42
			_frame(Color("26364e"), Color("1c222c"), 1.4, 1.05)
			_arm(1.0, "chrome", STEEL, Color("5dff9a"), 1.55)
			_arm(-1.0, "sleeve", Color("26364e"), color, 1.5)
			_head("none", DARK)
			_helmet(Color("30445e"), Color("5dff9a"))
			_chest(Color("3a5272"), Color("5dff9a"), true)
			_pad(1.0, Color("c8a040"), 1.4, Color("5dff9a"))
			_pad(-1.0, Color("c8a040"), 1.4, Color("5dff9a"))
			_skirt(Color("26364e"), 0.6, 80.0, Color("c8a040"))
			_belt(LEATHER, Color("5dff9a"), 4)
			for i in 6:
				s.on("torso").block(Vector3(0.05, 0.08, 0.03), Vector3(-0.17 + i % 3 * 0.075, 0.42 - i / 3 * 0.11, -0.26), Color("ffd860"), "metal", 0.8)
			for side: float in [-1.0, 1.0]:  # tubes from the chargers
				s.on("torso").bar(Vector3(side * 0.12, 0.3, 0.2), Vector3(side * 0.24, 0.72, 0.2), 0.035, Color("5dff9a"), "metal", 1.6)
			plan.off_kind = "shield"
			s.on("off", Vector3.ZERO).block(Vector3(0.7, 1.15, 0.05), Vector3(0, -0.05, -0.12), Color("3a6496"), "chrome", 0.15).block(Vector3(0.5, 0.12, 0.02), Vector3(0, 0.18, -0.155), Color("e8f2ff"), "metal", 0.8)
			s.on("main", Vector3.ZERO).bar(Vector3(0, 0, 0.16), Vector3(0, 0, -1.05), 0.045, DARK, "leather").bar(Vector3(0, 0, -0.5), Vector3(0, 0, -1.02), 0.055, Color("8fd0ff"), "metal", 1.8)
		"inspector":
			_uniform(Color("2f4468"), Color("ffcf5a"), 1.05)
			_prop("cap", Color("3a5484"))
			_skirt(Color("2f4468"), 0.6, 60.0, Color("ffcf5a"))
			s.on("main", Vector3.ZERO).block(Vector3(0.1, 0.16, 0.42), Vector3(0, 0, -0.22), CHROME, "chrome").block(Vector3(0.12, 0.05, 0.16), Vector3(0, -0.1, -0.36), Color("ffcf5a"), "metal", 1.0)
		"dunn":
			w = 1.12
			skin = Color("d0a888")
			_frame(skin, Color("2c4a68"), 1.1)
			_arm(1.0, "bare", skin, color, 1.15)
			_arm(-1.0, "bare", skin, color, 1.15)
			_head("bald", DARK)
			_eyes(Color("ffe9c4"), 1.0)
			s.on("torso").tube([[-0.06, 0.19 * w, 0.15], [0.06, 0.2 * w, 0.16]], Color("d8483c"), "cloth", 0.2)
			plan.two_handed = true
			plan.shaft = true
			s.on("main", Vector3.ZERO).bar(Vector3(0, 0, 0.7), Vector3(0, 0, -2.7), 0.035, Color("c89a58"), "leather").hoop(0.04, 0.02, Vector3(0, 0, -2.55), Color("ffcf5a"), "metal", 1.0, Vector3(90, 0, 0), 8)
		"nell":
			w = 1.05
			skin = Color("e0c0a0")
			_frame(Color("3f78c8"), Color("22283a"), 1.0)
			_arm(1.0, "bare", skin, color, 1.1)
			_arm(-1.0, "bare", skin, color, 1.1)
			_head("tail", Color("c86a2c"))
			_eyes(Color("8fd0ff"), 1.6)
			for tag: String in ["l", "r"]:
				s.on("fore_" + tag).ball(Vector3(0.12, 0.13, 0.13), Vector3(0, -0.36, 0), Color("3f78c8"), "leather", 0.25)
			_belt(Color("e8e8f0"), Color("ffd860"), 0)
		"marrow":
			w = 1.2
			skin = Color("b07a62")
			_frame(Color("8a5a4a"), Color("33302e"), 1.2)
			_arm(1.0, "bare", skin, color, 1.35)
			_arm(-1.0, "chrome", STEEL, color, 1.3)
			_head("bald", DARK)
			_eyes(Color("ffb86a"), 1.6)
			s.on("head").tube([[-0.06, 0.05, 0.03], [0.07, 0.12, 0.07]], Color("d8d8d0"), "cloth", 0.0, Transform3D(Basis.IDENTITY, Vector3(0, 0.05, -0.1)))
			s.on("torso").hoop(0.16, 0.06, Vector3(0, 0.55, 0), Color("e8ecec"), "cloth")
			_belt(LEATHER, Color("ffd860"), 2)
		"dolores", "dolores original":
			w = 0.9
			_frame(Color("b89ac0"), Color("3a3444"), 0.88)
			_arm(1.0, "sleeve", Color("b89ac0"), color, 0.88)
			_arm(-1.0, "sleeve", Color("b89ac0"), color, 0.88)
			_head("bun", Color("6a4a38"))
			s.on("head").block(Vector3(0.25, 0.05, 0.05), Vector3(0, 0.19, -0.14), Color("20242a"), "chrome").block(Vector3(0.2, 0.025, 0.03), Vector3(0, 0.19, -0.165), Color("d8b0ff"), "metal", 1.5)
			_skirt(Color("4a3c58"), 0.5, 0.0, DARK)
			if a.look.ends_with("original"):  # the scarf hides what the copies show
				s.on("torso").hoop(0.14, 0.065, Vector3(0, 0.57, 0), Color("e8743a"), "cloth", 0.4)
			else:
				for x: float in [-0.09, -0.04, 0.025, 0.08]:
					s.on("torso").block(Vector3(0.022 + absf(x) * 0.15, 0.14, 0.03), Vector3(x, 0.6, 0.1), Color("101418"))
			s.on("main", Vector3.ZERO).block(Vector3(0.07, 0.09, 0.36), Vector3(0, 0, -0.18), Color("c8352f"), "metal", 0.2)
		"pike", "pike original":
			_uniform(Color("41627f"), Color("ffd860"), 1.12)
			_prop("cap", Color("30485e"))
			_chest(Color("20303f"), Color("8fd0ff"), true)
			s.on("torso").block(Vector3(0.09, 0.1, 0.03), Vector3(0.12, 0.42, -0.22), Color("ffd860"), "metal", 1.6)
			s.on("main", Vector3.ZERO).bar(Vector3(0, 0, 0.12), Vector3(0, 0, -0.95), 0.035, DARK, "leather").bar(Vector3(0, 0, -0.55), Vector3(0, 0, -0.93), 0.042, Color("8fd0ff"), "metal", 1.8)
		"aldous", "aldous original":
			_uniform(Color("6a6e78"), Color("c8ccd0"), 1.02)
			_tie(Color("a8322c"))
			s.on("off", Vector3.ZERO)
			plan.off_kind = "shield"
			s.block(Vector3(0.52, 0.4, 0.12), Vector3(0, 0, -0.1), Color("5a3a22"), "leather").block(Vector3(0.1, 0.05, 0.03), Vector3(0, 0.1, -0.17), Color("ffd860"), "metal", 0.8)
		"closer":
			_uniform(Color("f0e8f0"), Color("ff5fb8"), 1.1)
			_tie(Color("ff5fb8"))
			_visor(Color("ff5fb8"))
			_skirt(Color("f0e8f0"), 0.68, 60.0, Color("e8b850"))
			_collar(Color("f0e8f0"), Color("e8b850"))
			_pad(1.0, Color("e8b850"), 1.1, Color("ff5fb8"))
			_pad(-1.0, Color("e8b850"), 1.1, Color("ff5fb8"))
			s.on("main", Vector3.ZERO).bar(Vector3(0, 0, 0.25), Vector3(0, 0, -1.25), 0.045, Color("1c1420"), "chrome").bar(Vector3(0, 0, -1.2), Vector3(0, 0, -1.6), 0.06, Color("e8b850"), "metal", 1.4, 0.005)
		"butcher":
			w = 1.4
			_frame(Color("7c3a3a"), Color("2c2a2c"), 1.3, 1.04)
			_arm(1.0, "bare", skin, color, 1.5)
			_arm(-1.0, "chrome", STEEL, Color("ff5a3c"), 1.45)
			_head("bald", DARK)
			_mask(Color("8c8f90"), Color("ff5a3c"))
			_eyes(Color("ff5a3c"), 3.5)
			_prop("apron", Color("7c3a3a"))
			s.on("torso").block(Vector3(0.24, 0.24, 0.02), Vector3(0.05, 0.1, -0.262), Color("9a2328"))
			s.on("main", Vector3.ZERO).bar(Vector3(0, 0, 0.14), Vector3(0, 0, -0.4), 0.035, LEATHER, "leather").block(Vector3(0.04, 0.4, 0.66), Vector3(0, -0.06, -0.7), Color("dfe8ec"), "chrome", 0.25)
		"manager":
			w = 1.3
			_uniform(Color("5a2430"), Color("ffcf5a"), 1.22)
			_tie(Color("ff3b4a"))
			_head("bald", DARK)
			_eyes(Color("ff3b4a"), 3.0)
			_skirt(Color("4a1c28"), 0.5, 80.0, Color("ffcf5a"))
			_prop("badge", Color("ffcf5a"))
			plan.two_handed = true
			plan.shaft = true
			s.on("main", Vector3.ZERO).bar(Vector3(0, 0, 0.5), Vector3(0, 0, -1.5), 0.04, Color("c8a468"), "leather").block(Vector3(0.05, 0.5, 0.3), Vector3(0, -0.14, -1.32), Color("d8303a"), "metal", 0.2).block(Vector3(0.03, 0.56, 0.08), Vector3(0, -0.16, -1.48), Color("e8eef2"), "chrome", 0.3)
		_:
			_thug(a, color)


func _neighbor(key: String, color: Color) -> void:
	var coat := color.lerp(DARK, 0.3)
	plan.cannot_fight = true
	match key:
		"q", "p":  # the commander, and the one at the gate
			_uniform(coat, neon, 1.0)
			_skirt(coat, 0.7, 60.0, neon)
			_collar(Color("c8d0d8") if key == "p" else coat, neon)
			if key == "q":
				_cape(coat.darkened(0.3), neon, 0.8)
		"m", "k", "wren", "ada":  # those with an apron
			_frame(coat, DARK)
			_arm(1.0, "bare", skin, neon)
			_arm(-1.0, "chrome" if key != "m" else "bare", CHROME if key != "m" else skin, neon)
			_head("bun" if key == "wren" else "short", HAIR[dice.randi() % 5])
			_goggles(neon)
			_prop("apron", coat)
		"orrin", "dov":
			w = 1.35
			_frame(coat if key == "orrin" else skin, DARK, 1.25)
			_arm(1.0, "bare", skin, neon, 1.4)
			_arm(-1.0, "bare", skin, neon, 1.4)
			_head("bald", DARK)
			_prop("belt" if key == "orrin" else "towel", coat)
			if key == "dov":
				s.on("torso").block(Vector3(0.18, 0.5, 0.36), Vector3(-0.2, 0.42, 0), Color("f4f8f8"))
		"maren", "teodor", "trader", "medium":
			_robe(coat, "")
			if key == "teodor":
				_goggles(neon)
		"pim":
			w = 0.85
			_frame(coat, DARK, 0.82)
			_arm(1.0, "sleeve", coat, neon, 0.85)
			_arm(-1.0, "sleeve", coat, neon, 0.85)
			_head("short", HAIR[3])
			_prop("cap", color)
			_prop("sack", color)
		"hob", "fenn":
			_frame(coat, DARK, 0.95)
			_arm(1.0, "sleeve", coat, neon)
			_arm(-1.0, "chrome" if key == "fenn" else "sleeve", CHROME if key == "fenn" else coat, neon)
			_head("none", DARK)
			_hood(coat.darkened(0.25), neon)
			_eyes(neon, 1.6)
			_cape(coat.darkened(0.35), color, 0.9)
		"ines":  # somebody who has not slept much since spring
			w = 0.92
			_frame(coat, DARK, 0.88)
			_arm(1.0, "sleeve", coat, neon, 0.88)
			_arm(-1.0, "sleeve", coat, neon, 0.88)
			_head("bun", HAIR[1])
			_skirt(coat, 0.62, 50.0, neon)
			_collar(coat, neon)
			s.on("torso").hoop(0.14, 0.06, Vector3(0, 0.56, 0), Color("f0c890"), "cloth", 0.2)
		"vesper":
			_uniform(coat, Color("ffcf5a"), 0.95)
			_prop("hat", coat)
			_cape(Color("7a1f38"), Color("ffcf5a"), 1.0)
		"c":
			_uniform(color, neon, 1.0)
			_tie(neon)
			s.on("fore_l").block(Vector3(0.12, 0.34, 0.5), Vector3(0, -0.52, 0), DARK, "leather").block(Vector3(0.13, 0.03, 0.4), Vector3(0, -0.44, 0), neon, "metal", 1.0)
		"s":
			w = 1.15
			_frame(coat, DARK, 1.15)
			_random_arms(coat, neon, 1.15)
			_head("short", HAIR[2])
			_visor(neon)
			_chest(Color("7fa37a").lerp(DARK, 0.2), Color("5f9ed1"), true)
			_pad(1.0, Color("d0a14a"), 1.1, neon)
			_pad(-1.0, Color("5f9ed1"), 0.9, neon)
			_belt(LEATHER, color, 5)
		"crumb":  # a professor, by his own account
			w = 0.9
			skin = Color("e0b898")
			_frame(Color("e0dccc"), Color("5a4a3a"), 0.85)
			_arm(1.0, "sleeve", Color("e0dccc"), neon, 0.88)
			_arm(-1.0, "sleeve", Color("e0dccc"), neon, 0.88)
			_head("wild", Color("f4f4f0"))
			for i in 9:  # hair that has been near a socket
				var a := (i - 4) * 0.42
				s.on("head").bar(Vector3(sin(a) * 0.1, 0.1, 0.05), Vector3(sin(a) * 0.3, 0.14 + cos(a) * 0.12, 0.14), 0.03, Color("f4f4f0"), "cloth", 0.15, 0.004)
			s.tube([[0.2, 0.15, 0.16], [0.28, 0.13, 0.14], [0.34, 0.06, 0.07]], Color("b8c0c8"), "chrome")
			for i in 8:
				var a := i * TAU / 8.0
				s.block(Vector3(0.022, 0.022, 0.022), Vector3(cos(a) * 0.142, 0.25, sin(a) * 0.152), DARK)
			s.bar(Vector3(0.05, 0.32, 0), Vector3(0.12, 0.6, 0.05), 0.01, Color("b8c0c8"), "chrome").block(Vector3(0.05, 0.05, 0.05), Vector3(0.12, 0.61, 0.05), Color("ff4a3a"), "metal", 3.0)
			_goggles(Color("8dff6a"))
			_skirt(Color("e0dccc"), 0.72, 60.0, Color("c8c0a8"))
			for p: Array in [[0.08, 0.2, "8dff6a"], [-0.1, 0.32, "7a5a3a"], [0.02, 0.06, "ff8a5a"]]:  # lunch, and other experiments
				s.on("torso").block(Vector3(0.08, 0.07, 0.012), Vector3(p[0], p[1], -0.155), Color(str(p[2])), "cloth", 0.2)
			s.on("fore_l").tube([[-0.36, 0.045, 0.05], [-0.2, 0.06, 0.065]], Color("ff7ab0"), "leather")
			_belt(LEATHER, neon, 4)
		"bea":  # a yellow oilskin and a ladder
			w = 0.92
			_frame(Color("d8a030"), DARK, 0.9)
			_arm(1.0, "sleeve", Color("d8a030"), neon, 0.9)
			_arm(-1.0, "sleeve", Color("d8a030"), neon, 0.9)
			_head("braids", HAIR[1])
			_skirt(Color("d8a030"), 0.6, 60.0, Color("f0c860"))
			_collar(Color("d8a030"), Color("f0c860"))
			for x: float in [0.16, 0.42]:
				s.on("torso").bar(Vector3(x, -0.35, 0.24), Vector3(x, 1.25, 0.34), 0.028, Color("8a6038"), "leather")
			for i in 5:
				s.bar(Vector3(0.16, -0.2 + i * 0.32, 0.25 + i * 0.02), Vector3(0.42, -0.2 + i * 0.32, 0.25 + i * 0.02), 0.02, Color("8a6038"), "leather")
		"june":
			_uniform(Color("4a6a98"), Color("d8c060"), 0.95)
			_prop("cap", Color("4a6a98"))
			_prop("sack", Color("8a6038"))
		"doss":  # a very good suit, and no shoes
			w = 0.88
			_frame(Color("3a3444"), Color("3a3444"), 0.82, 1.06)
			_arm(1.0, "sleeve", Color("3a3444"), neon, 0.85)
			_arm(-1.0, "sleeve", Color("3a3444"), neon, 0.85)
			_head("bald", DARK)
			_tie(Color("a02c40"))
			_collar(Color("f0ece0"), Color("a02c40"))
		"odile":
			w = 1.25
			_frame(Color("5a7a3a"), Color("3a4458"), 1.2)
			_arm(1.0, "bare", skin, neon, 1.25)
			_arm(-1.0, "bare", skin, neon, 1.25)
			_head("tail", Color("c8c4bc"))
			s.on("head").tube([[0.2, 0.28, 0.28], [0.23, 0.27, 0.27], [0.24, 0.14, 0.14], [0.36, 0.12, 0.12]], Color("d8b868"), "cloth", 0.0, Transform3D.IDENTITY, 12)
			_prop("apron", Color("3a4458"))
			_belt(LEATHER, neon, 5)
		"ott":  # ten years old, in a coat for a man of forty
			w = 0.72
			_frame(Color("8a5a38"), DARK, 0.62, 0.72)
			_arm(1.0, "sleeve", Color("8a5a38"), neon, 0.75)
			_arm(-1.0, "sleeve", Color("8a5a38"), neon, 0.75)
			_head("wild", HAIR[2])
			_skirt(Color("8a5a38"), 0.5, 40.0, Color("a87848"))
			_prop("cap", Color("a02c30"))
		"dot":
			_frame(Color("e07a88"), Color("e8dcd0"), 0.98)
			_arm(1.0, "bare", skin, neon)
			_arm(-1.0, "bare", skin, neon)
			_head("bun", Color("c8602c"))
			_skirt(Color("e07a88"), 0.5, 20.0, Color("f8f0e8"))
			_prop("apron", Color("f8f0e8"))
			s.on("fore_r").tube([[-0.62, 0.1, 0.1], [-0.42, 0.08, 0.08]], Color("3a2418"), "chrome", 0.3).hoop(0.08, 0.014, Vector3(0, -0.42, 0), CHROME)
		"tam":  # nobody has more bulbs on him, and none of them is lit
			w = 0.98
			_frame(Color("6a5640"), Color("3a3430"), 0.92)
			_arm(1.0, "sleeve", Color("6a5640"), neon, 0.95)
			_arm(-1.0, "sleeve", Color("6a5640"), neon, 0.95)
			_head("bald", DARK)
			s.on("head").tube([[-0.08, 0.05, 0.05, 0.0, -0.06], [0.0, 0.095, 0.105, 0.0, -0.04], [0.1, 0.112, 0.122, 0.0, -0.018]], Color("e8e4dc"), "cloth", 0.0, Transform3D.IDENTITY, 8)
			_skirt(Color("6a5640"), 0.85, 50.0, Color("8a7458"))
			_prop("hat", Color("4a3c30"))
			_belt(LEATHER, neon, 2)
			for i in 9:
				var turn := i * TAU / 9.0
				s.on("torso").ball(Vector3(0.035, 0.05, 0.035), Vector3(cos(turn) * 0.23, 0.02, sin(turn) * 0.2), Color("d8d4c0"), "chrome", 0.1)
		"fizz":  # rubber apron, pink hair, nine stained fingers
			w = 0.86
			_frame(coat, DARK, 0.8)
			_arm(1.0, "bare", skin, neon, 0.8)
			_arm(-1.0, "bare", skin, neon, 0.8)
			_head("bun", HAIR[6])
			_goggles(Color("7bff7a"))
			_prop("apron", Color("7a2a44"))
			_belt(LEATHER, color, 6)
		"maud":
			_frame(coat, DARK)
			_arm(1.0, "chrome", Color("c87a48"), neon, 1.1)
			_arm(-1.0, "sleeve", coat, neon)
			_head("wild", HAIR[2])
			_goggles(neon)
			_belt(LEATHER, color, 6)
		_:
			_frame(coat, DARK)
			_random_arms(coat, neon)
			_random_head(neon)
			_skirt(coat, 0.45, 90.0, neon)
			_belt(LEATHER, neon, 3)


# --- The body --------------------------------------------------------------------------

## Chest, hips and legs. `build` thickens the limbs, `tall` the legs.
func _frame(shirt: Color, trousers: Color, build := 1.0, tall := 1.0) -> void:
	var hip := 0.93 * tall
	s.on("torso", Vector3(0, hip, 0))
	s.tube([[-0.1, 0.12 * w, 0.11], [-0.03, 0.165 * w, 0.125], [0.06, 0.155 * w, 0.12]], trousers)
	s.tube([[0.03, 0.15 * w, 0.115], [0.16, 0.15 * w, 0.115], [0.36, 0.205 * w, 0.15, 0.0, -0.01], [0.47, 0.215 * w, 0.13], [0.54, 0.11 * w, 0.085]], shirt)
	s.tube([[0.5, 0.062, 0.065], [0.62, 0.058, 0.06]], skin, "skin", 0.0, Transform3D.IDENTITY, 6)
	s.on("head", Vector3(0, 0.58, 0))
	for side: float in [-1.0, 1.0]:
		var tag := "r" if side > 0.0 else "l"
		var thick := sqrt(build) * 1.16
		s.on("arm_" + tag, Vector3.ZERO)
		s.on("fore_" + tag, Vector3.ZERO)
		s.on("leg_" + tag, Vector3(side * 0.095 * w, hip - 0.01, 0))
		s.tube([[-0.46, 0.062 * thick, 0.068 * thick], [-0.2, 0.082 * thick, 0.09 * thick], [0.02, 0.09 * thick, 0.1 * thick]], trousers, "cloth", 0.0, Transform3D.IDENTITY, 7)
		s.on("shin_" + tag, Vector3(0, -0.44, 0))
		var foot := -0.49 * tall - (tall - 1.0) * 0.44
		s.tube([[foot + 0.08, 0.052 * thick, 0.058 * thick], [-0.16, 0.07 * thick, 0.082 * thick], [0.02, 0.063 * thick, 0.07 * thick]], trousers, "cloth", 0.0, Transform3D.IDENTITY, 7)
		s.tube([[foot + 0.05, 0.062 * thick, 0.075 * thick], [foot + 0.2, 0.068 * thick, 0.078 * thick]], DARK, "leather", 0.0, Transform3D.IDENTITY, 7)
		s.block(Vector3(0.125 * thick, 0.1, 0.28 * thick), Vector3(0, foot + 0.05, -0.055), DARK, "leather")
	s.on("torso")


## One arm: "bare", "sleeve", "suit", "inked", "chrome" or a "doll" without muscles.
func _arm(side: float, kind: String, color: Color, light: Color, build := 1.0) -> void:
	var tag := "r" if side > 0.0 else "l"
	var k := sqrt(build) * (1.05 if kind == "chrome" else 1.0)
	var m := k * clampf(0.84 + (build - 0.9) * 0.4, 0.82, 1.0)
	var soft := kind in ["sleeve", "suit"]  # cloth hides most of it
	var finish: String = {"chrome": "chrome", "suit": "leather", "bare": "skin", "doll": "skin", "inked": "skin"}.get(kind, "cloth")
	var core := color.darkened(0.42) if kind == "chrome" else color
	var under := "metal" if kind == "chrome" else finish
	var full := 1.14 if soft else 1.0
	s.on("arm_" + tag)
	s.tube([[-0.345, 0.044 * k, 0.046 * k], [-0.27, 0.05 * k * full, 0.053 * k * full], [-0.16, 0.057 * k * full, 0.062 * k * full], [-0.05, 0.06 * k * full, 0.066 * k * full], [0.03, 0.05 * k, 0.057 * k], [0.07, 0.02 * k, 0.025 * k]], core, under, 0.0, Transform3D.IDENTITY, 12, 2.0)
	if kind != "doll":
		_muscle(Vector3(-side * 0.008, 0.07, 0) * k, Vector3(side * 0.03 * k, -0.21, 0), 0.068 * m, 0.082 * m, color, finish, 0.42)
		_muscle(Vector3(-side * 0.008 * k, -0.06, -0.026 * k), Vector3(-side * 0.002 * k, -0.335, -0.02 * k), 0.05 * m, 0.05 * m, color, finish, 0.52)
		_muscle(Vector3(side * 0.006 * k, -0.03, 0.03 * k), Vector3(side * 0.004 * k, -0.32, 0.02 * k), 0.053 * m, 0.047 * m, color, finish, 0.42)
	if kind == "chrome":  # the machine fills out evenly, so no plate ends ragged
		s.tube([[-0.3, 0.05 * k, 0.054 * k], [-0.28, 0.056 * k, 0.062 * k], [-0.19, 0.068 * k, 0.074 * k], [-0.11, 0.066 * k, 0.07 * k], [-0.09, 0.058 * k, 0.062 * k]], color, finish, 0.0, Transform3D.IDENTITY, 14, 2.1)
	s.on("fore_" + tag)
	s.tube([[0.035, 0.03 * k, 0.034 * k], [0.0, 0.047 * k, 0.05 * k], [-0.08, 0.05 * k * full, 0.053 * k * full], [-0.18, 0.043 * k * full, 0.046 * k * full], [-0.27, 0.032 * k * full, 0.037 * k * full], [-0.33, 0.028 * k, 0.036 * k]], core, under, 0.0, Transform3D.IDENTITY, 12, 2.0)
	if kind == "chrome":
		s.tube([[-0.27, 0.036 * k, 0.041 * k], [-0.25, 0.043 * k, 0.049 * k], [-0.13, 0.063 * k, 0.069 * k], [-0.07, 0.066 * k, 0.071 * k], [-0.045, 0.058 * k, 0.062 * k]], color, finish, 0.0, Transform3D.IDENTITY, 14, 2.1)
	elif kind != "doll":
		_muscle(Vector3(side * 0.022 * k, 0.05, -0.014 * k), Vector3(side * 0.008 * k, -0.27, -0.01 * k), 0.036 * m, 0.047 * m, color, finish, 0.36)
		_muscle(Vector3(-side * 0.02 * k, 0.02, 0.004 * k), Vector3(-side * 0.006 * k, -0.27, 0.002 * k), 0.036 * m, 0.048 * m, color, finish, 0.35)
	_hand(side, color if kind in ["chrome", "bare", "doll", "inked"] else DARK, "leather" if soft else finish, k)
	match kind:
		"chrome":
			s.ball(Vector3(0.05, 0.05, 0.056) * k, Vector3.ZERO, Color("30343d"), "metal", 0.0, 12)
			s.hoop(0.05 * k, 0.008, Vector3(0, -0.004, 0), light, "metal", 3.0, Vector3.ZERO, 14)
			s.hoop(0.036 * k, 0.008, Vector3(0, -0.295, 0), light, "metal", 3.0, Vector3.ZERO, 14)
			s.on("arm_" + tag).bar(Vector3(side * 0.095 * k, -0.02, 0), Vector3(side * 0.083 * k, -0.15, 0), 0.007, light, "metal", 3.0)
		"inked":
			for i in 3:
				s.hoop((0.056 - i * 0.007) * k, 0.006, Vector3(0, -0.09 - i * 0.075, 0), light, "metal", 2.8, Vector3(0, 0, 14 - i * 14), 14)
			s.on("arm_" + tag).bar(Vector3(side * 0.074 * k, -0.06, -0.03 * k), Vector3(side * 0.05 * k, -0.26, -0.03 * k), 0.008, light, "metal", 2.4)
		"suit":
			s.tube([[-0.29, 0.046 * k, 0.05 * k], [-0.27, 0.052 * k, 0.057 * k], [-0.07, 0.07 * k, 0.074 * k], [-0.03, 0.062 * k, 0.066 * k]], color.lightened(0.1), "metal", 0.0, Transform3D.IDENTITY, 12, 2.0)
			s.hoop(0.063 * k, 0.008, Vector3(0, -0.16, 0), light, "metal", 1.8, Vector3.ZERO, 14)
		"sleeve":
			s.tube([[-0.315, 0.042 * k, 0.047 * k], [-0.25, 0.047 * k, 0.052 * k]], color.darkened(0.35), "leather", 0.0, Transform3D.IDENTITY, 12, 2.0)


## A fist: a palm, four curled fingers and a thumb across them. Whatever it holds runs through from back to front.
func _hand(side: float, color: Color, finish: String, k: float) -> void:
	s.tube([[-0.318, 0.026 * k, 0.034 * k], [-0.345, 0.029 * k, 0.045 * k], [-0.385, 0.028 * k, 0.048 * k], [-0.41, 0.018 * k, 0.042 * k]], color, finish, 0.0, Transform3D(Basis.IDENTITY, Vector3(side * 0.014 * k, 0, 0)), 12, 2.4)
	for i in 4:
		var z := (-0.033 + i * 0.022) * k
		var long := [0.0, 0.004, 0.002, -0.004][i] as float
		var knuckle := Vector3(side * 0.024 * k, -0.4 - long, z)
		var middle := Vector3(-side * 0.02 * k, -0.415 - long, z)
		var tip := Vector3(-side * 0.032 * k, -0.375, z)
		if side < 0.0 and plan.get("points", false) and i in [0, 1]:  # two straight fingers, for Spike
			middle = Vector3(side * 0.018 * k, -0.442, z)
			tip = Vector3(side * 0.006 * k, -0.482, z)
		s.bar(knuckle, middle, 0.0125 * k, color, finish, 0.0, 0.012 * k).bar(middle, tip, 0.0122 * k, color, finish, 0.0, 0.009 * k)
		s.ball(Vector3.ONE * 0.0135 * k, middle, color, finish, 0.0, 6)
	s.bar(Vector3(side * 0.004 * k, -0.34, -0.04 * k), Vector3(-side * 0.022 * k, -0.375, -0.055 * k), 0.015 * k, color, finish, 0.0, 0.013 * k)
	s.bar(Vector3(-side * 0.022 * k, -0.375, -0.055 * k), Vector3(-side * 0.036 * k, -0.4, -0.034 * k), 0.013 * k, color, finish, 0.0, 0.009 * k)


## A muscle: thick in the middle, thin where it ends.
func _muscle(from: Vector3, to: Vector3, wide: float, deep: float, color: Color, finish: String, belly := 0.45) -> void:
	var y := (to - from).normalized()
	var x := (Vector3.RIGHT - y * y.x).normalized()
	var rings: Array = []
	for i in 9:
		var t := i / 8.0
		var bend := pow(t, log(0.5) / log(belly))
		var r := maxf(0.12, pow(sin(PI * bend), 0.75))
		rings.append([t * from.distance_to(to), wide * r, deep * r])
	s.tube(rings, color, finish, 0.0, Transform3D(Basis(x, y, x.cross(y)), from), 12, 2.0)


## Every ganger has saved up for something different.
func _random_arms(sleeve: Color, light: Color, build := 1.0) -> void:
	var chrome := dice.randi() % 5  # none, left, right, right, both
	for side: float in [-1.0, 1.0]:
		var metal := chrome == 4 or (chrome == 1 and side < 0.0) or (chrome in [2, 3] and side > 0.0)
		_arm(side, "chrome" if metal else "bare" if dice.randf() < 0.3 else "sleeve", CHROME.lerp(STEEL, dice.randf()) if metal else sleeve if dice.randf() < 0.7 else sleeve.darkened(0.2), light, build)


func _head(hair: String, color: Color) -> void:
	s.on("head").tube([[0.0, 0.055, 0.075, 0.0, -0.03], [0.06, 0.095, 0.112, 0.0, -0.015], [0.17, 0.118, 0.138], [0.26, 0.105, 0.125, 0.0, 0.01], [0.32, 0.05, 0.065, 0.0, 0.015]], skin, "skin")
	s.block(Vector3(0.035, 0.05, 0.04), Vector3(0, 0.12, -0.137), skin.darkened(0.12), "skin")
	match hair:
		"short", "bun", "tail", "wild":
			s.tube([[0.1, 0.105, 0.09, 0.0, 0.055], [0.2, 0.128, 0.13, 0.0, 0.03], [0.29, 0.118, 0.135, 0.0, 0.01], [0.35, 0.05, 0.07, 0.0, 0.01]], color, "leather")
			if hair == "bun":
				s.ball(Vector3.ONE * 0.075, Vector3(0, 0.33, 0.1), color, "leather")
			elif hair == "tail":
				s.bar(Vector3(0, 0.26, 0.12), Vector3(0, -0.02, 0.24), 0.05, color, "leather", 0.0, 0.015)
			elif hair == "wild":
				for i in 9:
					s.bar(Vector3(0, 0.22, 0.03), Vector3(sin(i * 0.8) * 0.24, 0.3 + i % 3 * 0.07, 0.06 + cos(i * 0.8) * 0.18), 0.05, color, "leather", 0.0, 0.008)
		"long":
			s.tube([[0.1, 0.105, 0.09, 0.0, 0.055], [0.2, 0.13, 0.13, 0.0, 0.03], [0.29, 0.12, 0.138, 0.0, 0.01], [0.35, 0.05, 0.07, 0.0, 0.01]], color, "leather")
			s.tube([[-0.2, 0.1, 0.04, 0.0, 0.17], [-0.05, 0.15, 0.06, 0.0, 0.125], [0.14, 0.14, 0.08, 0.0, 0.085], [0.24, 0.118, 0.08, 0.0, 0.05]], color, "leather")
			for x: float in [-1.0, 1.0]:
				s.bar(Vector3(x * 0.122, 0.25, -0.02), Vector3(x * 0.145, -0.03, 0.03), 0.032, color, "leather", 0.0, 0.016)
		"braids":
			s.tube([[0.12, 0.108, 0.09, 0.0, 0.05], [0.2, 0.125, 0.13, 0.0, 0.025], [0.29, 0.112, 0.13, 0.0, 0.01], [0.34, 0.05, 0.07, 0.0, 0.01]], color, "leather")
			for i in 5:
				var x := (i - 2) * 0.058
				var root := Vector3(x, 0.24, 0.13 - absf(x) * 0.5)
				var tip := Vector3(x * 1.5, -0.1 + absf(x) * 0.5, 0.2 - absf(x) * 0.4)
				s.bar(root, tip, 0.026, color, "leather", 0.0, 0.02).hoop(0.022, 0.009, tip, CHROME, "chrome", 0.0, Vector3.ZERO, 6)
		"undercut":
			s.tube([[0.13, 0.112, 0.1, 0.0, 0.04], [0.24, 0.121, 0.132, 0.0, 0.012]], skin.lerp(color, 0.45), "skin")
			s.tube([[0.24, 0.1, 0.135, -0.015, 0.0], [0.31, 0.108, 0.142, -0.025, -0.012], [0.365, 0.07, 0.1, -0.03, -0.01]], color, "leather")
			s.block(Vector3(0.09, 0.1, 0.05), Vector3(-0.085, 0.255, -0.115), color, "leather", 0.0, Vector3(10, 24, 18))
		"mohawk":
			for i in 5:
				s.block(Vector3(0.04, 0.16 - absf(i - 1.5) * 0.02, 0.075), Vector3(0, 0.33 - maxf(0, i - 2) * 0.06, -0.09 + i * 0.062), color, "cloth", 0.5, Vector3(-16 + i * 17, 0, 0))
			s.block(Vector3(0.238, 0.05, 0.12), Vector3(0, 0.2, 0.05), skin.darkened(0.2), "skin")


func _random_head(light: Color) -> void:
	var hair := HAIR[dice.randi() % HAIR.size()]
	_head(["short", "mohawk", "bald", "tail", "short"][dice.randi() % 5], hair)
	match dice.randi() % 4:
		0:
			_visor(light)
		1:
			_goggles(light)
		2:
			_mask(DARK, light)
			_eyes(light, 2.6)
		3:  # one good eye, the other bought
			_chrome_eye(light)


func _eyes(light: Color, bright: float) -> void:
	for x: float in [-0.05, 0.05]:
		s.on("head").block(Vector3(0.045, 0.03, 0.03), Vector3(x, 0.185, -0.137), light, "metal", bright)


func _visor(light: Color) -> void:
	s.on("head").block(Vector3(0.275, 0.085, 0.16), Vector3(0, 0.19, -0.075), DARK, "chrome").block(Vector3(0.23, 0.045, 0.03), Vector3(0, 0.19, -0.155), light, "metal", 3.4)


func _goggles(light: Color) -> void:
	s.on("head").block(Vector3(0.27, 0.05, 0.27), Vector3(0, 0.2, 0.0), DARK, "leather")
	for x: float in [-0.06, 0.06]:
		s.bar(Vector3(x, 0.19, -0.1), Vector3(x, 0.19, -0.165), 0.048, STEEL).bar(Vector3(x, 0.19, -0.16), Vector3(x, 0.19, -0.175), 0.034, light, "metal", 3.4)


func _mask(shell: Color, light: Color) -> void:
	s.on("head").block(Vector3(0.17, 0.12, 0.12), Vector3(0, 0.07, -0.11), shell, "leather")
	for x: float in [-0.085, 0.085]:
		s.bar(Vector3(x * 0.7, 0.05, -0.12), Vector3(x * 1.2, 0.03, -0.2), 0.036, STEEL)
	s.block(Vector3(0.05, 0.02, 0.02), Vector3(0, 0.08, -0.175), light, "metal", 2.4)


# --- Clothes and armor -------------------------------------------------------------------

func _uniform(cloth: Color, light: Color, build: float) -> void:
	w = build
	_frame(cloth, cloth.lerp(DARK, 0.55), build)
	_arm(1.0, "sleeve", cloth, light, build)
	_arm(-1.0, "sleeve", cloth, light, build)
	_head("short", HAIR[dice.randi() % 5])
	_eyes(light, 1.8)
	_belt(DARK, light, 1)
	for side: float in [-1.0, 1.0]:
		s.on("torso").block(Vector3(0.14, 0.035, 0.15), Vector3(side * 0.18 * w, 0.52, 0), light, "metal", 0.5, Vector3(0, 0, side * -14))


func _tie(color: Color) -> void:
	s.on("torso").block(Vector3(0.2, 0.2, 0.03), Vector3(0, 0.42, -0.145), Color("e8ecf0"), "cloth", 0.0, Vector3(-6, 0, 45))
	s.block(Vector3(0.06, 0.3, 0.03), Vector3(0, 0.34, -0.17), color, "cloth", 0.5, Vector3(-4, 0, 0))


## Straps, a buckle and one small lamp.
func _straps(color: Color) -> void:
	s.on("torso").block(Vector3(0.05, 0.46, 0.33), Vector3(0.11 * w, 0.31, -0.005), LEATHER, "leather")
	s.block(Vector3(0.1, 0.12, 0.05), Vector3(0.11 * w, 0.36, -0.175), color.lerp(STEEL, 0.3), "metal")
	s.block(Vector3(0.12, 0.1, 0.07), Vector3(-0.09 * w, 0.24, -0.15), color.lerp(DARK, 0.4), "leather")


## Front and back plates over the ribs.
func _chest(plate: Color, light: Color, lit: bool) -> void:
	s.on("torso").tube([[0.18, 0.18 * w, 0.15], [0.24, 0.215 * w, 0.18, 0.0, -0.01], [0.42, 0.235 * w, 0.185, 0.0, -0.01], [0.51, 0.16 * w, 0.13]], plate, "metal", 0.0, Transform3D.IDENTITY, 8, 3.4)
	s.block(Vector3(0.17 * w, 0.17, 0.05), Vector3(0.095 * w, 0.38, -0.19), plate.lightened(0.12), "metal", 0.0, Vector3(-6, -8, 0))
	s.block(Vector3(0.17 * w, 0.17, 0.05), Vector3(-0.095 * w, 0.38, -0.19), plate.lightened(0.12), "metal", 0.0, Vector3(-6, 8, 0))
	for i in 2:
		s.block(Vector3((0.26 - i * 0.03) * w, 0.07, 0.05), Vector3(0, 0.19 - i * 0.08, -0.14), plate.darkened(0.2 + i * 0.1), "metal")
	s.block(Vector3(0.24, 0.24, 0.06), Vector3(0, 0.36, 0.17), plate.darkened(0.2), "metal")
	if lit:
		s.block(Vector3(0.022, 0.15, 0.03), Vector3(0, 0.38, -0.205), light, "metal", 2.4).block(Vector3(0.14, 0.03, 0.03), Vector3(0, 0.42, 0.205), light, "metal", 2.0)


## A shoulder guard of three curved plates, one under the other.
func _pad(side: float, plate: Color, size: float, light: Color) -> void:
	s.on("torso")
	for n in 3:
		var tilt := Vector3(0, 0, side * (-0.35 - n * 0.3))
		var at := Vector3(side * (0.235 * w + n * 0.026 * size), 0.5 - n * 0.045 * size, 0)
		var grow := size * (0.86 + n * 0.07)
		s.tube([[-0.03 * size, 0.108 * grow, 0.138 * grow], [0.012 * size, 0.104 * grow, 0.134 * grow], [0.042 * size, 0.082 * grow, 0.108 * grow], [0.058 * size, 0.045 * grow, 0.06 * grow], [0.062 * size, 0.01, 0.012]], plate.darkened(n * 0.14), "metal", 0.0, Transform3D(Basis.from_euler(tilt), at), 14, 2.3)
		if n == 2 and light != DARK:
			s.tube([[-0.036 * size, 0.11 * grow, 0.14 * grow], [-0.026 * size, 0.11 * grow, 0.14 * grow]], light, "metal", 2.4, Transform3D(Basis.from_euler(tilt), at), 14, 2.3)


func _belt(strap: Color, light: Color, pouches: int) -> void:
	s.on("torso").tube([[-0.015, 0.172 * w, 0.135], [0.055, 0.17 * w, 0.133]], strap, "leather").block(Vector3(0.075, 0.07, 0.03), Vector3(0, 0.02, -0.14), light, "metal", 0.8)
	for i in pouches:
		var turn := 0.75 + i * (4.8 / maxf(1.0, pouches - 1.0))
		s.block(Vector3(0.085, 0.1, 0.07), Vector3(sin(turn) * 0.19 * w, -0.02, -cos(turn) * 0.155), strap.lightened(0.12), "leather", 0.0, Vector3(0, -rad_to_deg(turn), 0))


## The lower half of a coat or a robe. `gap` is how far it stands open in front.
func _skirt(cloth: Color, long: float, gap: float, trim: Color) -> void:
	var rings: Array = [[-long, 0.31 * w, 0.29, 0.0, 0.03], [-long * 0.5, 0.245 * w, 0.215, 0.0, 0.015], [0.02, 0.18 * w, 0.145]]
	s.on("skirt", Vector3(0, 0.04, 0)).tube(rings, cloth, "cloth", 0.0, Transform3D.IDENTITY, 11, 2.2, maxf(gap, 1.0))
	s.tube([[-long - 0.004, 0.316 * w, 0.296, 0.0, 0.03], [-long + 0.035, 0.31 * w, 0.29, 0.0, 0.029]], trim, "cloth", 0.9, Transform3D.IDENTITY, 11, 2.2, maxf(gap, 1.0))


func _collar(cloth: Color, trim: Color, over := "") -> void:
	if over == "hood":  # it hangs where the collar would stand
		return
	if over == "helmet":  # turned down, so that the head can turn
		s.on("torso").tube([[0.5, 0.13, 0.12, 0.0, 0.01], [0.55, 0.18, 0.165, 0.0, 0.02]], cloth, "cloth", 0.0, Transform3D.IDENTITY, 9, 2.2, 110.0)
		s.tube([[0.545, 0.181, 0.166, 0.0, 0.02], [0.565, 0.186, 0.17, 0.0, 0.021]], trim, "cloth", 1.4, Transform3D.IDENTITY, 9, 2.2, 110.0)
		return
	s.on("torso").tube([[0.5, 0.13, 0.12, 0.0, 0.01], [0.68, 0.18, 0.16, 0.0, 0.03]], cloth, "cloth", 0.0, Transform3D.IDENTITY, 9, 2.2, 110.0)
	s.tube([[0.675, 0.181, 0.161, 0.0, 0.03], [0.695, 0.186, 0.165, 0.0, 0.031]], trim, "cloth", 1.4, Transform3D.IDENTITY, 9, 2.2, 110.0)


func _cape(cloth: Color, trim: Color, long: float, back := 0.165) -> void:
	s.on("cape", Vector3(0, 0.5, back))
	var rings: Array = [[-long, 0.34 * w, 0.17, 0.0, 0.02], [-long * 0.5, 0.29 * w, 0.12, 0.0, 0.01], [0.03, 0.22 * w, 0.08, 0.0, -0.05]]
	s.tube(rings, cloth, "cloth", 0.0, Transform3D.IDENTITY, 8, 2.2, 190.0)
	s.tube([[-long - 0.004, 0.345 * w, 0.175, 0.0, 0.02], [-long + 0.045, 0.34 * w, 0.17, 0.0, 0.02]], trim, "cloth", 0.8, Transform3D.IDENTITY, 8, 2.2, 190.0)


## A band from one shoulder to the other hip, pulled tight over whatever is worn on the chest.
func _band(a: SimActor, side: float, cloth: Color, finish: String, light: Color) -> void:
	# What it has to clear: rings of [height, half width, half depth], and boxes of [half width, bottom, top, front, back].
	var skins: Array = [[[-0.03, 0.165 * w, 0.125], [0.06, 0.172 * w, 0.137], [0.16, 0.15 * w, 0.115], [0.36, 0.205 * w, 0.16], [0.47, 0.215 * w, 0.13], [0.54, 0.11 * w, 0.085]]]
	var boxes: Array = []
	if _has(a, "body", "vest"):
		skins.append([[0.18, 0.18 * w, 0.15], [0.24, 0.215 * w, 0.19], [0.42, 0.235 * w, 0.195], [0.51, 0.16 * w, 0.13]])
		boxes = [[0.185 * w, 0.29, 0.47, 0.225, 0.0], [0.13 * w, 0.07, 0.23, 0.168, 0.0], [0.12, 0.24, 0.48, 0.0, 0.222]]
	elif _has(a, "body", "coat"):
		skins.append([[0.02, 0.2 * w, 0.17], [0.3, 0.215 * w, 0.18], [0.5, 0.24 * w, 0.16]])
	var up := Vector3(side * 0.64, 0.77, 0)
	var across := up.cross(Vector3.BACK)
	var hub := Vector3(0, 0.3, 0)
	var wide := 0.085
	var flat := PackedVector2Array()
	for i in 48:
		var way := Vector2.from_angle(TAU * i / 48.0)
		var reach := 0.0
		for edge: float in [-0.5, 0.0, 0.5]:
			for n in range(5, 60):
				var spot := hub + (up * way.x + Vector3.BACK * way.y) * n * 0.01 + across * edge * wide
				if n * 0.01 > reach and _covers(skins, boxes, spot):
					reach = n * 0.01
		flat.append(way * (reach + 0.008))
	flat = Geometry2D.convex_hull(flat)  # it bridges the hollows, as a tight strap does; the last corner is the first again
	flat.remove_at(flat.size() - 1)
	var cut := a.worn.has("back")  # a cloak hides the back of it
	var path := PackedVector3Array()
	var ways := PackedVector3Array()
	var first := 0
	if cut:
		for i in flat.size():
			if flat[i].y <= 0.06 and flat[(i + flat.size() - 1) % flat.size()].y > 0.06:
				first = i
	for k in flat.size():
		var i := (first + k) % flat.size()
		if cut and flat[i].y > 0.06:
			continue
		var before := (flat[i] - flat[(i + flat.size() - 1) % flat.size()]).normalized()
		var after := (flat[(i + 1) % flat.size()] - flat[i]).normalized()
		var out := (before + after).normalized().orthogonal()
		if out.dot(flat[i]) < 0.0:
			out = -out
		path.append(hub + up * flat[i].x + Vector3.BACK * flat[i].y)
		ways.append(up * out.x + Vector3.BACK * out.y)
	s.on("torso").strap(path, ways, across, wide, 0.02, cloth, finish, cut)
	# The buckle sits where the band crosses the middle of the chest.
	var front := 0.0
	for i in flat.size():
		var here := flat[i]
		var next := flat[(i + 1) % flat.size()]
		if here.x * next.x <= 0.0 and minf(here.y, next.y) < 0.0 and here.x != next.x:
			front = lerpf(here.y, next.y, here.x / (here.x - next.x))
	s.block(Vector3(0.115, 0.075, 0.02), hub + Vector3(0, 0, front - 0.026), light.lerp(STEEL, 0.3), "metal", 0.0, Vector3(0, 0, side * 50.0))


static func _covers(skins: Array, boxes: Array, at: Vector3) -> bool:
	for b: Array in boxes:
		if absf(at.x) < b[0] and at.y > b[1] and at.y < b[2] and at.z > -float(b[3]) and at.z < float(b[4]):
			return true
	for rings: Array in skins:
		for i in rings.size() - 1:
			var low: Array = rings[i]
			var high: Array = rings[i + 1]
			if at.y >= low[0] and at.y <= high[0]:
				var t := (at.y - float(low[0])) / (float(high[0]) - float(low[0]))
				if pow(absf(at.x) / lerpf(low[1], high[1], t), 2.8) + pow(absf(at.z) / lerpf(low[2], high[2], t), 2.8) <= 1.0:
					return true
	return false


func _sash(a: SimActor, cloth: Color, light: Color) -> void:
	_band(a, -1.0, cloth, "cloth", light)
	s.on("skirt", Vector3(0, 0.04, 0)).block(Vector3(0.13, 0.62, 0.03), Vector3(0.06, -0.3, -0.19), cloth, "cloth", 0.0, Vector3(6, 0, 0)).block(Vector3(0.05, 0.36, 0.02), Vector3(0.06, -0.3, -0.21), light, "cloth", 1.6, Vector3(6, 0, 0))


## A cyberdeck, with a lit screen and an aerial.
func _deck(a: SimActor, light: Color) -> void:
	var off := _behind(a)
	s.block(Vector3(0.3, 0.26, 0.1), off + Vector3(0, 0.34, 0.2), STEEL, "metal").block(Vector3(0.2, 0.12, 0.03), off + Vector3(0, 0.38, 0.255), light, "metal", 1.8)
	s.bar(off + Vector3(-0.12, 0.44, 0.2), off + Vector3(-0.2, 0.86, 0.28), 0.012, CHROME).ball(Vector3.ONE * 0.028, off + Vector3(-0.2, 0.87, 0.28), light, "metal", 4.0)


func _helmet(shell: Color, light: Color) -> void:
	s.on("head").tube([[-0.01, 0.095, 0.125, 0.0, -0.012], [0.05, 0.125, 0.162, 0.0, -0.012], [0.14, 0.144, 0.176, 0.0, -0.002], [0.26, 0.145, 0.168], [0.35, 0.09, 0.11, 0.0, 0.01], [0.38, 0.03, 0.05, 0.0, 0.01]], shell, "metal", 0.0, Transform3D.IDENTITY, 8, 2.8)
	s.block(Vector3(0.25, 0.075, 0.06), Vector3(0, 0.19, -0.162), DARK, "chrome").block(Vector3(0.2, 0.035, 0.03), Vector3(0, 0.19, -0.186), light, "metal", 3.6)
	for y: float in [0.055, 0.085]:  # where the breath goes out
		s.block(Vector3(0.09, 0.012, 0.02), Vector3(0, y, -0.171), DARK, "metal")
	s.block(Vector3(0.05, 0.05, 0.3), Vector3(0, 0.36, 0.0), shell.lightened(0.15), "metal")
	for x: float in [-0.145, 0.145]:
		s.block(Vector3(0.04, 0.12, 0.12), Vector3(x, 0.17, 0.02), shell.darkened(0.3), "metal")


func _hood(cloth: Color, trim: Color) -> void:
	s.on("head").tube([[-0.07, 0.2, 0.17, 0.0, 0.02], [0.03, 0.155, 0.16, 0.0, 0.03], [0.19, 0.162, 0.175, 0.0, 0.015], [0.31, 0.12, 0.15, 0.0, 0.015], [0.39, 0.025, 0.05, 0.0, 0.03]], cloth, "cloth", 0.0, Transform3D.IDENTITY, 9, 2.2, 78.0)
	s.tube([[0.25, 0.15, 0.178, 0.0, -0.005], [0.33, 0.125, 0.158, 0.0, 0.0], [0.4, 0.03, 0.06, 0.0, 0.03]], cloth, "cloth", 0.0, Transform3D.IDENTITY, 9, 2.2)
	s.tube([[0.238, 0.158, 0.19, 0.0, 0.001], [0.262, 0.155, 0.187, 0.0, 0.001]], trim, "cloth", 1.0, Transform3D.IDENTITY, 9, 2.2)


## The one thing that says what somebody does for a living.
## Stone wings on the back, `k` their size, `open` how far they are spread.
func _wings(k: float, open: float) -> void:
	var stone := Color("9aa2a6")
	for side: float in [-1.0, 1.0]:
		var top := Vector3(side * (0.26 + open * 0.34) * k, 0.8 * k, 0.24)
		s.on("torso").bar(Vector3(side * 0.09, 0.42, 0.17), top, 0.05 * k, stone, "leather", 0.0, 0.035)
		for i in 4:  # fingers with skin between them
			var tip := Vector3(side * (0.14 + i * 0.11 + open * (0.35 + i * 0.12)) * k, (-0.34 + i * 0.17) * k, 0.3 + i * 0.02)
			s.bar(top, tip, 0.026 * k, stone.lightened(0.08), "leather", 0.0, 0.01)
			var next := Vector3(side * (0.14 + (i + 1) * 0.11 + open * (0.35 + (i + 1) * 0.12)) * k, (-0.34 + (i + 1) * 0.17) * k, 0.3 + (i + 1) * 0.02)
			for n in (range(1, 7) if i < 3 else []):
				s.bar(top, tip.lerp(next, n / 7.0).lerp(top, 0.1 * sin(PI * n / 7.0)), 0.014 * k, stone.darkened(0.3), "leather", 0.0, 0.03 * k)
		s.on("head").bar(Vector3(side * 0.08, 0.27, -0.04), Vector3(side * 0.15, 0.43 * k, 0.03), 0.035, stone.darkened(0.15), "leather", 0.0, 0.008)


func _prop(what: String, color: Color) -> void:
	match what:
		"cap":
			s.on("head").tube([[0.24, 0.128, 0.145], [0.3, 0.135, 0.15], [0.35, 0.185, 0.195, 0.0, -0.01], [0.4, 0.15, 0.16]], color.darkened(0.35), "cloth", 0.0, Transform3D.IDENTITY, 10, 2.0)
			s.block(Vector3(0.22, 0.025, 0.13), Vector3(0, 0.265, -0.185), Color("10141c"), "chrome", 0.0, Vector3(-12, 0, 0)).block(Vector3(0.07, 0.06, 0.03), Vector3(0, 0.335, -0.185), Color("ffcf5a"), "metal", 1.6)
		"hat":
			s.on("head").tube([[0.25, 0.24, 0.26], [0.275, 0.25, 0.27]], Color("17161c"), "leather", 0.0, Transform3D.IDENTITY, 12, 2.0)
			s.tube([[0.27, 0.13, 0.145], [0.52, 0.14, 0.155]], Color("17161c"), "leather", 0.0, Transform3D.IDENTITY, 10, 2.0).tube([[0.28, 0.135, 0.15], [0.325, 0.136, 0.151]], neon, "cloth", 0.7, Transform3D.IDENTITY, 10, 2.0)
		"helmet":
			s.on("head").tube([[0.2, 0.19, 0.21], [0.225, 0.165, 0.185], [0.33, 0.14, 0.16], [0.4, 0.06, 0.08]], Color("f0c030"), "metal", 0.0, Transform3D.IDENTITY, 10, 2.0)
			s.block(Vector3(0.1, 0.08, 0.06), Vector3(0, 0.3, -0.17), Color("fff4c0"), "metal", 4.5)
		"hood":
			_hood(color.darkened(0.45), neon)
		"mask":
			s.on("head").tube([[0.02, 0.07, 0.035], [0.12, 0.125, 0.05], [0.27, 0.125, 0.045], [0.33, 0.07, 0.03]], Color("f6f0e0"), "chrome", 0.25, Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.13)), 8)
			for x: float in [-0.052, 0.052]:
				s.block(Vector3(0.05, 0.035, 0.03), Vector3(x, 0.19, -0.175), Color("101014"))
			s.block(Vector3(0.022, 0.09, 0.02), Vector3(0.052, 0.12, -0.18), neon, "metal", 1.8)
		"apron":
			s.on("torso").block(Vector3(0.3 * w, 0.34, 0.04), Vector3(0, 0.28, -0.185), Color("e4dcc8"))
			s.on("skirt", Vector3(0, 0.04, 0)).block(Vector3(0.36 * w, 0.52, 0.04), Vector3(0, -0.24, -0.19), Color("d8cfb8"), "cloth", 0.0, Vector3(5, 0, 0)).block(Vector3(0.2, 0.12, 0.03), Vector3(0, -0.14, -0.22), Color("b8ae96"))
		"case":
			s.on("fore_l").block(Vector3(0.12, 0.32, 0.46), Vector3(0, -0.52, 0), Color("5a3a22"), "leather").block(Vector3(0.13, 0.04, 0.1), Vector3(0, -0.44, -0.1), Color("d8b860"), "metal", 0.4)
		"sack":
			s.on("torso").tube([[-0.02, 0.17, 0.12], [0.12, 0.24, 0.17], [0.36, 0.2, 0.15], [0.5, 0.07, 0.07]], Color("b89a68"), "cloth", 0.0, Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.27)), 7).hoop(0.08, 0.02, Vector3(0, 0.44, 0.27), LEATHER, "leather", 0.0, Vector3.ZERO, 8)
		"tank":
			for x: float in [-0.095, 0.095]:
				s.on("torso").tube([[0.02, 0.05, 0.05], [0.07, 0.085, 0.085], [0.42, 0.085, 0.085], [0.48, 0.04, 0.04]], Color("b8c8c4"), "metal", 0.0, Transform3D(Basis.IDENTITY, Vector3(x, 0, 0.23)), 8, 2.0)
				s.hoop(0.088, 0.01, Vector3(x, 0.32, 0.23), neon, "metal", 1.6, Vector3.ZERO, 8)
			_mask(Color("2a3436"), neon)
		"gloves":
			for tag: String in ["l", "r"]:
				s.on("fore_" + tag).ball(Vector3(0.12, 0.13, 0.13), Vector3(0, -0.36, 0), Color("c83a30"), "leather", 0.2).tube([[-0.26, 0.07, 0.074], [-0.2, 0.066, 0.07]], Color("e8e0d0"), "cloth", 0.0, Transform3D.IDENTITY, 7)
		"belt":
			s.on("torso").tube([[-0.05, 0.185 * w, 0.155], [0.12, 0.18 * w, 0.15]], Color("4a3018"), "leather").tube([[-0.07, 0.09, 0.03], [0.035, 0.13, 0.035], [0.14, 0.09, 0.03]], Color("ffd860"), "chrome", 0.5, Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.16)), 8)
		"towel":
			s.on("skirt", Vector3(0, 0.04, 0)).tube([[-0.5, 0.24 * w, 0.21], [0.04, 0.185 * w, 0.15]], Color("f0f4f4"), "cloth", 0.05, Transform3D.IDENTITY, 10)
		"badge":
			s.on("torso").block(Vector3(0.11, 0.13, 0.04), Vector3(0.1 * w, 0.4, -0.175), Color("ffd860"), "chrome", 1.4)
			s.on("head").tube([[0.24, 0.13, 0.148], [0.36, 0.12, 0.135], [0.39, 0.08, 0.1]], color.darkened(0.5), "cloth", 0.0, Transform3D.IDENTITY, 8, 2.0)
		"wings":  # folded stone, and two short horns
			_wings(1.0, 0.0)
		"collar":
			_collar(Color("c8ccd8"), neon)
			_tie(neon)


# --- Weapons ------------------------------------------------------------------------------

static func _tint(item: Item) -> Color:
	return Color(str(item.tier_data().color))


static func _has(a: SimActor, slot: String, family: String) -> bool:
	return a.worn.has(slot) and (a.worn[slot] as Item).family == family


## The hand is at zero and the weapon points ahead.
func _weapon(bone: String, item: Item) -> void:
	var look := item.look() if item.look() else {"shape": "blade", "long": 1.4, "wide": 0.24}
	if look.shape == "staff":
		_staff(bone, item)
		return
	var long := float(look.long) * 0.92
	var wide := float(look.wide)
	var tint := _tint(item)
	var lit := 0.5 + item.tier * 0.35
	s.on(bone, Vector3.ZERO)
	if look.shape == "blade":
		_blade(long, wide, tint, lit)
		return
	plan.shaft = true
	s.bar(Vector3(0, 0, 0.38 if plan.get("two_handed", false) else 0.12), Vector3(0, 0, -long), 0.026, tint.lerp(DARK, 0.6), "leather")
	s.bar(Vector3(0, 0, 0.05), Vector3(0, 0, -0.08), 0.034, LEATHER, "leather")
	if look.shape == "hammer":
		var at := Vector3(0, 0, -long + wide * 0.2)
		s.block(Vector3(wide * 0.55, wide * 0.8, wide * 0.55), at, tint.lerp(STEEL, 0.35), "metal")
		for y: float in [-1.0, 1.0]:
			s.block(Vector3(wide * 0.64, wide * 0.16, wide * 0.64), at + Vector3(0, y * wide * 0.44, 0), tint, "metal")
		s.block(Vector3(wide * 0.6, wide * 0.1, wide * 0.3), at, tint.lightened(0.35), "metal", lit * 1.6)
		return
	_axe_head(-long + wide * 0.4, wide, tint, 1.0, lit)
	if look.shape == "twin":
		_axe_head(-long + wide * 0.4, wide, tint, -1.0, lit)
	else:
		s.bar(Vector3(0, 0, -long + wide * 0.4), Vector3(0, wide * 0.35, -long + wide * 0.4), 0.04, tint.darkened(0.3), "metal", 0.0, 0.005)


## A caster's staff, held in one hand a third of the way up. Each tier has a head of its own: a mast, a coil, a fork around a spark.
func _staff(bone: String, item: Item) -> void:
	var tint := _tint(item)
	var iron := tint.lerp(DARK, 0.65)
	var lit := 0.9 + item.tier * 0.35
	var top := -0.8
	plan.shaft = true
	s.on(bone, Vector3.ZERO)
	s.bar(Vector3(0, 0, 0.55), Vector3(0, 0, top), 0.024, iron, "metal")
	s.bar(Vector3(0, 0, 0.1), Vector3(0, 0, -0.12), 0.033, LEATHER, "leather")
	s.ball(Vector3.ONE * 0.04, Vector3(0, 0, 0.55), tint, "metal")
	match item.tier:
		4:
			for i in 5:
				s.hoop(0.1 - absf(i - 2) * 0.018, 0.012, Vector3(0, 0, top + 0.1 - i * 0.075), tint, "metal", lit if i % 2 == 0 else 0.0, Vector3(90, 0, 0), 12)
			s.bar(Vector3(0, 0, top), Vector3(0, 0, top - 0.34), 0.016, tint.lightened(0.5), "metal", lit, 0.004)
		5:
			for side: float in [-1.0, 1.0]:
				s.bar(Vector3(0, 0, top), Vector3(0, side * 0.15, top - 0.12), 0.024, iron.lightened(0.12), "metal")
				s.bar(Vector3(0, side * 0.15, top - 0.1), Vector3(0, side * 0.09, top - 0.44), 0.024, tint, "metal", lit * 0.5, 0.006)
			s.ball(Vector3.ONE * 0.07, Vector3(0, 0, top - 0.21), tint.lightened(0.4), "metal", lit + 0.6)
			s.hoop(0.11, 0.009, Vector3(0, 0, top + 0.06), tint, "metal", lit, Vector3(90, 0, 0), 12)
		_:
			s.bar(Vector3(0, 0, top), Vector3(0, 0, top - 0.36), 0.014, tint, "metal", 0.0, 0.005)
			for i in 3:
				var half := 0.15 - i * 0.04
				s.bar(Vector3(0, -half, top - 0.05 - i * 0.1), Vector3(0, half, top - 0.05 - i * 0.1), 0.012, tint.lightened(0.2), "metal")
			s.ball(Vector3.ONE * 0.026, Vector3(0, 0, top - 0.37), tint.lightened(0.4), "metal", lit)


## A tapering blade with a groove of light, a guard and a wrapped grip.
func _blade(long: float, wide: float, tint: Color, lit: float) -> void:
	var steel := tint.lerp(CHROME, 0.35)
	var ahead := Transform3D(Sculpt.FORWARD, Vector3.ZERO)
	s.tube([[0.1, 0.022, wide * 0.42], [long * 0.72, 0.019, wide * 0.5], [long * 0.92, 0.014, wide * 0.34], [long + 0.08, 0.004, 0.012]], steel, "chrome", 0.12, ahead, 6, 1.6)
	s.block(Vector3(0.05, 0.022, long * 0.72), Vector3(0, 0, -0.12 - long * 0.36), tint.lightened(0.35), "metal", lit * 1.7)
	s.block(Vector3(0.075, wide + 0.12, 0.05), Vector3(0, 0, -0.09), tint.lerp(DARK, 0.4), "metal")
	s.bar(Vector3(0, 0, -0.08), Vector3(0, 0, 0.34 if plan.get("two_handed", false) else 0.12), 0.027, LEATHER, "leather")
	s.ball(Vector3.ONE * 0.04, Vector3(0, 0, 0.36 if plan.get("two_handed", false) else 0.14), tint, "metal")


const FIRES: Array[Color] = [Color("c8602a"), Color("ff9030"), Color("ffb23c"), Color("ffc84a"), Color("ffd86a")]


## The Paragon's own sword: dark steel, with a fire caged in the guard. The shrines wake it, from 0 to 4:
## light all along the edge to the tip, then a lit pommel and guard, then the blade splits around the fire, then a halo and a second line of light around the blade.
func _lanternbrand(stage: int) -> void:
	var fire := FIRES[stage]
	var iron := Color("262a33").lerp(Color("6a5636"), stage * 0.2)
	var steel := Color("59616e").lerp(Color("e8d8b4"), stage * 0.2)
	var lit := 1.2 + stage * 0.4
	var long := 1.42 + stage * 0.07
	var wide := 0.2 + stage * 0.02
	var ahead := Transform3D(Sculpt.FORWARD, Vector3.ZERO)
	s.on("main", Vector3.ZERO)
	s.bar(Vector3(0, 0, -0.06), Vector3(0, 0, 0.36), 0.027, Color("3a2418"), "leather")
	for i in 4:
		s.hoop(0.029, 0.006, Vector3(0, 0, 0.02 + i * 0.085), iron.lightened(0.25), "metal", 0.0, Vector3(90, 0, 0), 8)
	s.ball(Vector3.ONE * (0.045 + stage * 0.004), Vector3(0, 0, 0.4), fire if stage >= 2 else iron, "metal", lit * 0.6 if stage >= 2 else 0.0)
	# The cage and what burns in it.
	var cage := 0.075 + stage * 0.008
	s.ball(Vector3(cage * 0.6, cage * 0.6, cage * 0.85), Vector3(0, 0, -0.17), fire, "metal", lit + 1.0)
	for i in 6:
		var way := Vector3(cos(TAU * i / 6.0), sin(TAU * i / 6.0), 0) * cage
		s.bar(way + Vector3(0, 0, -0.08), way + Vector3(0, 0, -0.26), 0.011, iron, "metal")
	for z: float in [-0.08, -0.26]:
		s.hoop(cage, 0.016, Vector3(0, 0, z), iron.lightened(0.12), "metal", 0.0, Vector3(90, 0, 0), 10)
	# A short straight guard, as wide as the blade, with lit ends once it is awake.
	var half := wide * (0.72 if stage >= 3 else 0.62)
	s.block(Vector3(0.062, half * 2.0, 0.055), Vector3(0, 0, -0.29), iron.lightened(0.1), "metal")
	if stage >= 1:
		for side: float in [-1.0, 1.0]:
			s.block(Vector3(0.066, 0.02, 0.059), Vector3(0, side * half, -0.29), fire, "metal", lit)
	if stage < 3:
		s.tube([[0.26, 0.026, wide * 0.36], [0.4, 0.024, wide * 0.5], [long * 0.8, 0.02, wide * 0.44], [long * 0.93, 0.014, wide * 0.32], [long + 0.1, 0.004, 0.01]], steel, "chrome", 0.06, ahead, 6, 1.6)
		s.block(Vector3(0.056, 0.016 + stage * 0.004, long * (0.3 + stage * 0.16)), Vector3(0, 0, -0.38 - long * (0.15 + stage * 0.08))
			, fire, "metal", lit)  # one line down the middle, longer every time
	else:
		for side: float in [-1.0, 1.0]:  # two halves with the fire between them, closed again at the point
			s.tube([[0.26, 0.024, wide * 0.13], [0.42, 0.024, wide * 0.25], [long * 0.8, 0.02, wide * 0.21], [long * 0.86, 0.018, wide * 0.19]], steel, "chrome", 0.08, Transform3D(Sculpt.FORWARD, Vector3(0, side * wide * 0.37, 0)), 6, 1.6)
		s.tube([[long * 0.82, 0.018, wide * 0.55], [long * 0.93, 0.014, wide * 0.38], [long + 0.1, 0.004, 0.01]], steel, "chrome", 0.08, ahead, 6, 1.6)
		s.bar(Vector3(0, 0, -0.26), Vector3(0, 0, -long * 0.9), 0.022 + (stage - 3) * 0.004, fire, "metal", lit * 0.7, 0.012)
	if stage >= 1:  # light along the whole edge, and both sides meet at the point
		var split := stage >= 3
		_edge_light([[0.36, wide * (0.6 if split else 0.48)], [0.44, wide * (0.63 if split else 0.51)], [long * 0.8, wide * (0.58 if split else 0.45)], [long * 0.93, wide * (0.4 if split else 0.33)], [long + 0.12, 0.0]], 0.013 + stage * 0.002, fire, lit)
	if stage >= 4:
		s.hoop(0.27, 0.011, Vector3(0, 0, -0.17), fire, "metal", lit, Vector3(90, 0, 0), 20)
		_edge_light([[0.52, wide * 0.92], [long * 0.8, wide * 0.86], [long * 0.95, wide * 0.6], [long + 0.26, 0.0]], 0.007, fire, lit * 0.8)


## A line of light down both sides of a blade, through these [distance from the hand, distance from the middle].
func _edge_light(points: Array, thick: float, fire: Color, lit: float) -> void:
	for side: float in [-1.0, 1.0]:
		for i in points.size() - 1:
			var from := Vector3(0, side * points[i][1], -points[i][0])
			var to := Vector3(0, side * points[i + 1][1], -points[i + 1][0])
			s.bar(from, to, thick, fire, "metal", lit)
			s.ball(Vector3.ONE * thick, to, fire, "metal", lit)  # no gap at the bend


## Wider toward the edge, which glows a little.
func _axe_head(z: float, wide: float, tint: Color, side: float, lit: float) -> void:
	var place := Transform3D(Basis.IDENTITY, Vector3(0, 0, z))
	var down := -side
	s.tube([[down * 0.02, 0.05, wide * 0.18], [down * wide * 0.3, 0.032, wide * 0.3], [down * wide * 0.62, 0.012, wide * 0.55]], tint.lerp(CHROME, 0.25), "chrome", 0.08, place, 6, 3.0)
	s.tube([[down * wide * 0.6, 0.016, wide * 0.55], [down * wide * 0.67, 0.004, wide * 0.58]], tint.lightened(0.4), "metal", lit * 1.6, place, 6, 3.0)


func _pistol(tint: Color) -> void:
	s.on("off", Vector3.ZERO).block(Vector3(0.06, 0.15, 0.07), Vector3(0, -0.03, 0.02), DARK, "leather", 0.0, Vector3(14, 0, 0))
	s.block(Vector3(0.075, 0.1, 0.4), Vector3(0, 0.07, -0.16), tint.lerp(DARK, 0.35), "metal").bar(Vector3(0, 0.08, -0.34), Vector3(0, 0.08, -0.48), 0.036, STEEL)
	s.block(Vector3(0.085, 0.025, 0.24), Vector3(0, 0.08, -0.16), tint.lightened(0.3), "metal", 2.4).hoop(0.034, 0.012, Vector3(0, 0.08, -0.48), Color("ffb454"), "metal", 2.0, Vector3(90, 0, 0), 8)


## A socket behind the left ear, a cable over the shoulder and down the arm, and a cuff that sends. Better ones have more cables and shine brighter.
func _jack(tint: Color, tier: int, covered: bool) -> void:
	var light := Color.from_hsv(tint.h, minf(1.0, tint.s * 1.25), 1.0)
	var bright := 0.9 + tier * 0.3
	var ear := 0.17 if covered else 0.125
	s.on("head").block(Vector3(0.05, 0.085, 0.075), Vector3(-ear, 0.15, 0.05), DARK, "metal").ball(Vector3(0.022, 0.03, 0.03), Vector3(-ear - 0.025, 0.15, 0.05), light, "metal", bright + 1.0)
	var top := -0.235 * w
	for i in 1 + tier / 2:
		var z := (i - tier / 4.0) * 0.032
		var out := 0.012 * i
		var color := light if i % 2 == 0 else DARK.lerp(tint, 0.4)
		var glow := bright if i % 2 == 0 else 0.0
		_cable("torso", [Vector3(-ear, 0.71, 0.05), Vector3(-ear - 0.01 - out, 0.62, 0.09 + z), Vector3(top + 0.03 - out, 0.555 + out, 0.055 + z), Vector3(top - 0.03 - out, 0.51, 0.02 + z)], color, glow)
		_cable("arm_l", [Vector3(-0.035, 0.055, 0.02 + z), Vector3(-0.074 - out, -0.03, 0.012 + z), Vector3(-0.076 - out, -0.15, 0.006 + z), Vector3(-0.054, -0.3, z), Vector3(-0.056, -0.345, z)], color, glow)
		_cable("fore_l", [Vector3(-0.056, 0.01, z), Vector3(-0.098 - out, -0.06, z), Vector3(-0.088 - out, -0.18, z), Vector3(-0.06, -0.27, z)], color, glow)
	s.on("fore_l").tube([[-0.325, 0.046, 0.054], [-0.315, 0.056, 0.064], [-0.25, 0.062, 0.07], [-0.24, 0.05, 0.058]], DARK, "metal", 0.0, Transform3D.IDENTITY, 12, 2.4)
	s.hoop(0.063, 0.008, Vector3(0, -0.285, 0), light, "metal", bright)
	s.block(Vector3(0.03, 0.05, 0.05), Vector3(-0.066, -0.282, 0), tint, "metal").block(Vector3(0.012, 0.028, 0.028), Vector3(-0.084, -0.282, 0), light, "metal", bright + 1.0)
	for z: float in [-0.022, 0.0]:  # the two fingers that point
		s.ball(Vector3.ONE * 0.012, Vector3(0.006, -0.482, z), light, "metal", bright)


func _cable(bone: String, path: Array[Vector3], color: Color, glow: float) -> void:
	s.on(bone).cord(path, 0.011, color, "leather", glow)


## A curved street shield with a lit edge.
func _shield(tint: Color, tier: int) -> void:
	s.on("off", Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		s.block(Vector3(0.27, 0.78, 0.045), Vector3(side * 0.12, 0, -0.1), tint.lerp(DARK, 0.25), "metal", 0.0, Vector3(0, side * -20, 0))
	s.block(Vector3(0.1, 0.84, 0.06), Vector3(0, 0, -0.14), tint, "metal").block(Vector3(0.17, 0.17, 0.05), Vector3(0, 0.06, -0.17), tint.lightened(0.15), "metal", 0.0, Vector3(0, 0, 45))
	s.block(Vector3(0.08, 0.08, 0.04), Vector3(0, 0.06, -0.2), tint.lightened(0.4), "metal", 1.4 + tier * 0.4, Vector3(0, 0, 45))
	for y: float in [-0.3, 0.32]:
		s.block(Vector3(0.44, 0.04, 0.05), Vector3(0, y, -0.12), tint.lightened(0.2), "metal", 0.3 + tier * 0.25)


# --- Those who aren't people -----------------------------------------------------------------

func _robe(cloth: Color, prop: String) -> void:
	w = 0.96
	_frame(cloth, cloth.darkened(0.5), 0.9)
	for bone: String in ["leg_l", "shin_l", "leg_r", "shin_r"]:
		s.pivots.erase(bone)
	_arm(1.0, "sleeve", cloth.darkened(0.1), neon, 1.25)
	_arm(-1.0, "sleeve", cloth.darkened(0.1), neon, 1.25)
	_head("none", DARK)
	_hood(cloth.darkened(0.3), neon)
	_eyes(neon, 4.0)
	s.on("skirt", Vector3(0, 0.04, 0)).tube([[-0.93, 0.4, 0.37, 0.0, 0.04], [-0.5, 0.3, 0.26, 0.0, 0.02], [0.03, 0.18, 0.145]], cloth, "cloth", 0.0, Transform3D.IDENTITY, 12, 2.0)
	s.tube([[-0.935, 0.405, 0.375, 0.0, 0.04], [-0.87, 0.392, 0.36, 0.0, 0.039]], neon, "cloth", 0.7, Transform3D.IDENTITY, 12, 2.0)
	for x: float in [-0.08, 0.08]:  # a stole with lit marks
		s.block(Vector3(0.09, 0.68, 0.03), Vector3(x, -0.34, -0.25), cloth.lightened(0.18), "cloth", 0.0, Vector3(13, 0, 0)).block(Vector3(0.045, 0.045, 0.03), Vector3(x, -0.5, -0.305), neon, "cloth", 2.0, Vector3(13, 0, 45))
	s.on("torso").hoop(0.15, 0.03, Vector3(0, 0.53, 0), CHROME, "chrome")
	if prop:
		_prop(prop, cloth)


func _mannequin(shell: Color) -> void:
	w = 0.9
	skin = shell
	var seam := shell.darkened(0.6)
	_frame(shell, shell.darkened(0.06), 0.8)
	for side: float in [-1.0, 1.0]:
		var tag := "r" if side > 0.0 else "l"
		_arm(side, "doll", shell, neon, 0.85)
		s.on("arm_" + tag).ball(Vector3.ONE * 0.075, Vector3.ZERO, seam, "chrome")
		s.on("fore_" + tag).ball(Vector3.ONE * 0.056, Vector3.ZERO, seam, "chrome")
		s.on("shin_" + tag).ball(Vector3.ONE * 0.068, Vector3.ZERO, seam, "chrome")
	_head("bald", shell)
	s.on("head").block(Vector3(0.02, 0.2, 0.02), Vector3(0, 0.18, -0.142), seam)
	s.on("torso").tube([[0.02, 0.157 * w, 0.122], [0.05, 0.157 * w, 0.122]], seam, "chrome").block(Vector3(0.13, 0.09, 0.02), Vector3(0.1, 0.36, -0.165), Color("ff5fb8"), "metal", 1.8, Vector3(0, 0, -12))


func _legs_of_beast(fur: Color, metal: bool) -> void:
	var i := 0
	for at: Vector3 in [Vector3(-0.2, 0.52, -0.34), Vector3(0.2, 0.52, -0.34), Vector3(-0.2, 0.52, 0.46), Vector3(0.2, 0.52, 0.46)]:
		s.on("leg_" + "abcd"[i], at)
		var back := i > 1
		var steel := metal and i == 1
		s.bar(Vector3(0, 0.04, 0), Vector3(0, -0.24, 0.08 if back else -0.02), 0.095 if back else 0.08, CHROME if steel else fur.darkened(0.12), "chrome" if steel else "cloth", 0.0, 0.055)
		s.bar(Vector3(0, -0.22, 0.08 if back else -0.02), Vector3(0, -0.48, 0.0), 0.05, STEEL if steel else fur.darkened(0.35), "chrome" if steel else "cloth", 0.0, 0.036)
		s.block(Vector3(0.1, 0.06, 0.17), Vector3(0, -0.49, -0.04), fur.darkened(0.5), "leather")
		i += 1


func _beast(fur: Color, dog: bool) -> void:
	plan.kind = "beast"
	neon = Color("ff5a3c") if dog else Color("ffd05a")
	s.on("torso", Vector3(0, 0.62, 0))
	var lying := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)), Vector3.ZERO)
	s.tube([[-0.52, 0.12, 0.15, 0, -0.06], [-0.34, 0.215, 0.25, 0, -0.03], [0.0, 0.22, 0.225], [0.36, 0.18, 0.19, 0, -0.02], [0.6, 0.1, 0.12, 0, -0.02]], fur, "cloth", 0.0, lying)
	for i in 6:  # plates or spines down the back
		var high := 0.15 - absf(i - 1.5) * 0.02
		s.bar(Vector3(0, 0.17, -0.38 + i * 0.16), Vector3(0, 0.22 + high, -0.3 + i * 0.16), 0.055, STEEL if dog else fur.darkened(0.45), "metal" if dog else "leather", 0.0, 0.008)
	s.hoop(0.19, 0.03, Vector3(0, 0.07, -0.44), LEATHER, "leather", 0.0, Vector3(80, 0, 0)).block(Vector3(0.07, 0.07, 0.04), Vector3(0, -0.13, -0.5), neon, "metal", 2.4)
	for side: float in [-1.0, 1.0]:
		s.block(Vector3(0.03, 0.05, 0.34), Vector3(side * 0.225, 0.04, 0.0), neon, "metal", 1.4)
	_legs_of_beast(fur, true)
	s.on("tail", Vector3(0, 0.68, 0.58)).bar(Vector3.ZERO, Vector3(0, 0.12, 0.3), 0.055, fur.darkened(0.2), "cloth", 0.0, 0.035).bar(Vector3(0, 0.12, 0.3), Vector3(0, 0.3 if dog else 0.06, 0.56), 0.035, fur.darkened(0.3), "cloth", 0.0, 0.008)
	# The head hangs on the arm, so it snaps when it bites.
	s.on("arm", Vector3(0, 0.8, -0.46))
	s.tube([[-0.14, 0.13, 0.14], [0.08, 0.165, 0.155], [0.24, 0.12, 0.11], [0.3, 0.085, 0.08, 0, -0.03], [0.5, 0.06, 0.05, 0, -0.045]], fur.lightened(0.08), "cloth", 0.0, Transform3D(Sculpt.FORWARD, Vector3(0, 0.02, 0)))
	s.block(Vector3(0.13, 0.05, 0.26), Vector3(0, -0.105, -0.34), STEEL if dog else fur.darkened(0.3), "metal", 0.0, Vector3(-10, 0, 0))
	for x: float in [-1.0, 1.0]:
		for i in 3:
			s.bar(Vector3(x * 0.045, -0.055, -0.3 - i * 0.07), Vector3(x * 0.045, -0.1, -0.3 - i * 0.07), 0.016, Color("f0ead8"), "chrome", 0.0, 0.003)
		s.block(Vector3(0.055, 0.04, 0.05), Vector3(x * 0.085, 0.085, -0.22), neon, "metal", 4.5)
		s.bar(Vector3(x * 0.1, 0.12, -0.02), Vector3(x * 0.16, 0.32 if dog else 0.24, 0.06), 0.055, fur.darkened(0.3), "cloth", 0.0, 0.008)


func _crawler(shell: Color) -> void:
	plan.kind = "crawler"
	neon = Color("ff7a5a")
	s.on("torso", Vector3(0, 0.46, 0))
	s.tube([[-0.16, 0.3, 0.38, 0, 0.08], [0.0, 0.46, 0.55, 0, 0.1], [0.16, 0.38, 0.46, 0, 0.12], [0.28, 0.14, 0.2, 0, 0.14]], shell, "leather", 0.0, Transform3D.IDENTITY, 10)
	for i in 3:
		s.tube([[0.02, 0.475 - i * 0.05, 0.07, 0, 0.36 - i * 0.24], [0.2 + i * 0.02, 0.33 - i * 0.02, 0.06, 0, 0.34 - i * 0.22]], shell.darkened(0.35), "metal", 0.0, Transform3D.IDENTITY, 8)
	s.block(Vector3(0.05, 0.05, 0.5), Vector3(0, 0.29, 0.14), neon, "metal", 1.8)
	s.tube([[-0.12, 0.16, 0.13], [0.0, 0.21, 0.17], [0.13, 0.13, 0.1]], shell.lightened(0.1), "leather", 0.0, Transform3D(Basis.IDENTITY, Vector3(0, 0.03, -0.5)))
	for x: float in [-0.12, -0.045, 0.045, 0.12]:
		s.block(Vector3(0.045, 0.045, 0.04), Vector3(x, 0.09 - absf(x) * 0.3, -0.655), neon, "metal", 4.0)
	for i in 6:
		var side := -1.0 if i < 3 else 1.0
		var reach := (i % 3 - 1) * 0.32
		s.on("leg_%d" % i, Vector3(side * 0.34, 0.46, 0.08 + reach * 0.9))
		s.bar(Vector3.ZERO, Vector3(side * 0.34, 0.24, reach * 0.5), 0.05, shell.darkened(0.25), "metal", 0.0, 0.04)
		s.ball(Vector3.ONE * 0.055, Vector3(side * 0.34, 0.24, reach * 0.5), STEEL, "metal")
		s.bar(Vector3(side * 0.34, 0.24, reach * 0.5), Vector3(side * 0.6, -0.46, reach), 0.042, shell.darkened(0.45), "metal", 0.0, 0.01)
	s.on("arm", Vector3(0, 0.44, -0.56))
	for x: float in [-1.0, 1.0]:
		s.bar(Vector3(x * 0.12, 0, 0), Vector3(x * 0.26, 0.02, -0.28), 0.045, shell.lightened(0.15), "metal").bar(Vector3(x * 0.26, 0.02, -0.28), Vector3(x * 0.07, -0.02, -0.58), 0.05, shell.lightened(0.3), "chrome", 0.0, 0.006)


func _treads(z: float, x: float, high: float, wide: float) -> void:
	for side: float in [-1.0, 1.0]:
		s.block(Vector3(wide, high, z), Vector3(side * x, high / 2.0, 0), Color("17191d"), "leather")
		for i in int(z / 0.15):
			s.block(Vector3(wide + 0.03, 0.035, 0.05), Vector3(side * x, high, -z / 2.0 + 0.09 + i * 0.15), STEEL.darkened(0.3), "metal")
		for i in 3:
			var at := Vector3(side * (x + wide / 2.0 - 0.02), high * 0.45, (i - 1) * z * 0.3)
			s.bar(at, at + Vector3(side * 0.05, 0, 0), high * 0.3, STEEL, "metal")


func _machine(a: SimActor, plate: Color) -> void:
	plan.kind = "machine"
	neon = Color("ff8a4a")
	s.on("torso", Vector3.ZERO)
	_treads(1.0, 0.4, 0.42, 0.24)
	s.tube([[0.34, 0.26, 0.28], [0.5, 0.3, 0.3], [0.62, 0.44, 0.36], [1.1, 0.46, 0.38], [1.28, 0.32, 0.3]], plate, "metal", 0.0, Transform3D.IDENTITY, 8, 4.0)
	s.block(Vector3(0.6, 0.12, 0.06), Vector3(0, 0.72, -0.38), Color("e0b020"), "metal")  # warning stripes
	for i in 4:
		s.block(Vector3(0.06, 0.14, 0.03), Vector3(-0.24 + i * 0.16, 0.72, -0.41), DARK, "metal", 0.0, Vector3(0, 0, 30))
	for x: float in [-0.12, 0.0, 0.12]:
		s.block(Vector3(0.07, 0.24, 0.05), Vector3(x, 0.98, -0.385), DARK, "metal")
	for side: float in [-1.0, 1.0]:
		s.block(Vector3(0.2, 0.26, 0.42), Vector3(side * 0.5, 1.1, 0), plate.darkened(0.3), "metal").block(Vector3(0.21, 0.035, 0.3), Vector3(side * 0.51, 1.16, 0), neon, "metal", 1.4)
		s.bar(Vector3(side * 0.2, 1.0, 0.36), Vector3(side * 0.2, 1.55, 0.42), 0.06, STEEL.darkened(0.3))
	s.block(Vector3(0.5, 0.4, 0.14), Vector3(0, 0.9, 0.42), plate.darkened(0.45), "metal")
	s.on("turret", Vector3(0, 1.26, 0)).block(Vector3(0.4, 0.26, 0.38), Vector3(0, 0.17, 0), plate.darkened(0.15), "metal").block(Vector3(0.34, 0.1, 0.05), Vector3(0, 0.19, -0.19), DARK, "chrome").block(Vector3(0.1, 0.07, 0.04), Vector3(0.07, 0.19, -0.215), neon, "metal", 5.0)
	s.bar(Vector3(-0.14, 0.28, 0.1), Vector3(-0.17, 0.62, 0.14), 0.014, CHROME).ball(Vector3.ONE * 0.03, Vector3(-0.17, 0.62, 0.14), Color("ff3b30"), "metal", 4.0)
	s.on("arm", Vector3(0, 1.0, 0)).ball(Vector3.ONE * 0.13, Vector3(0.38, 0, -0.28), STEEL, "metal")
	s.bar(Vector3(0.38, 0, -0.28), Vector3(0.3, 0.08, -0.75), 0.075, plate.darkened(0.4)).bar(Vector3(0.36, -0.09, -0.3), Vector3(0.26, -0.02, -0.8), 0.03, CHROME, "chrome").ball(Vector3.ONE * 0.1, Vector3(0.3, 0.08, -0.75), STEEL, "metal")
	s.bar(Vector3(0.3, 0.08, -0.75), Vector3(0.1, 0, -1.1), 0.07, plate.darkened(0.3))
	for turn: float in [0.0, 120.0, 240.0]:  # a gripping claw
		var way := Basis(Vector3.FORWARD, deg_to_rad(turn)) * Vector3(0, 0.15, 0)
		s.bar(Vector3(0.1, 0, -1.08), Vector3(0.1, 0, -1.24) + way, 0.055, plate.lightened(0.2)).bar(Vector3(0.1, 0, -1.24) + way, Vector3(0.1, 0, -1.48) + way * 0.35, 0.05, CHROME, "chrome", 0.0, 0.012)
	if a.has_gun():
		var tint := _tint(a.worn.off)
		s.on("torso").block(Vector3(0.14, 0.18, 0.42), Vector3(-0.66, 1.12, -0.14), tint.lerp(DARK, 0.3), "metal").bar(Vector3(-0.66, 1.12, -0.34), Vector3(-0.66, 1.12, -0.7), 0.045, STEEL).block(Vector3(0.15, 0.03, 0.3), Vector3(-0.66, 1.16, -0.14), tint.lightened(0.3), "metal", 2.4)
		plan.muzzle = Vector3(-0.66, 1.12, -0.72)


func _plant_machine(a: SimActor) -> void:
	match a.look:
		"burner":
			_machine(a, Color("d08a4a"))
			for x: float in [-0.17, 0.17]:
				s.on("torso").tube([[0.62, 0.08, 0.08], [0.7, 0.15, 0.15], [1.4, 0.15, 0.15], [1.5, 0.06, 0.06]], Color("a83a2c"), "metal", 0.0, Transform3D(Basis.IDENTITY, Vector3(x, 0, 0.58)), 9, 2.0)
				s.hoop(0.153, 0.014, Vector3(x, 1.2, 0.58), Color("ffcf5a"), "metal", 0.8, Vector3.ZERO, 9)
			s.on("arm").bar(Vector3(0.1, 0, -1.2), Vector3(0.1, 0, -1.6), 0.06, STEEL).ball(Vector3.ONE * 0.075, Vector3(0.1, 0, -1.62), Color("ffa040"), "metal", 5.5)
		"hauler":
			plan.kind = "machine"
			var yellow := Color("e0a020")
			s.on("torso", Vector3.ZERO)
			_treads(1.6, 0.62, 0.5, 0.3)
			s.tube([[0.4, 0.5, 0.7, 0, 0.15], [0.55, 0.64, 0.78, 0, 0.18], [1.15, 0.66, 0.78, 0, 0.2], [1.38, 0.52, 0.6, 0, 0.26]], yellow, "metal", 0.0, Transform3D.IDENTITY, 8, 5.0)
			s.block(Vector3(1.2, 0.14, 0.06), Vector3(0, 0.66, -0.61), DARK, "metal")
			for i in 6:
				s.block(Vector3(0.08, 0.15, 0.03), Vector3(-0.48 + i * 0.19, 0.66, -0.64), yellow, "metal", 0.0, Vector3(0, 0, 32))
			s.block(Vector3(0.86, 0.5, 0.62), Vector3(0, 1.6, 0.36), Color("39424c"), "metal").block(Vector3(0.7, 0.24, 0.05), Vector3(0, 1.64, 0.03), Color("ff8a3c"), "chrome", 0.9)
			for x: float in [-1.0, 1.0]:
				s.block(Vector3(0.22, 0.14, 0.08), Vector3(x * 0.38, 1.02, -0.6), Color("fff4c0"), "metal", 5.0)
				s.bar(Vector3(x * 0.3, 0.3, -0.66), Vector3(x * 0.3, 2.0, -0.66), 0.055, STEEL.darkened(0.2))
				s.bar(Vector3(x * 0.5, 1.2, 0.8), Vector3(x * 0.5, 2.0, 0.9), 0.08, STEEL.darkened(0.4))
			s.ball(Vector3(0.09, 0.09, 0.09), Vector3(0, 1.92, 0.36), Color("ff8a3c"), "metal", 5.0)
			s.on("arm", Vector3(0, 1.0, 0)).block(Vector3(0.9, 0.34, 0.08), Vector3(0, -0.6, -0.76), STEEL, "metal")
			for x: float in [-0.33, 0.33]:
				s.tube([[0.0, 0.08, 0.05], [0.7, 0.075, 0.035], [1.0, 0.03, 0.012]], CHROME, "chrome", 0.0, Transform3D(Sculpt.FORWARD, Vector3(x, -0.75, -0.72)), 6, 4.0)
		_:  # the Sterilizer
			plan.kind = "machine"
			var white := Color("eef4f6")
			s.on("torso", Vector3.ZERO).tube([[0.12, 0.62, 0.62], [0.3, 0.74, 0.74], [0.55, 0.66, 0.66], [1.25, 0.48, 0.48], [1.42, 0.3, 0.3]], white, "metal", 0.0, Transform3D.IDENTITY, 12, 2.0)
			s.hoop(0.665, 0.03, Vector3(0, 0.56, 0), Color("4fb8d8"), "metal", 2.4, Vector3.ZERO, 16)
			for i in 6:
				var way := Vector3(sin(i * TAU / 6.0 + 0.5), 0, cos(i * TAU / 6.0 + 0.5))
				s.bar(way * 0.62 + Vector3.UP * 0.62, way * 0.53 + Vector3.UP * 1.18, 0.05, Color("8fa2ac"))
			s.on("spin", Vector3(0, 0.12, 0)).hoop(0.76, 0.1, Vector3.ZERO, Color("4fb8d8"), "cloth", 0.2, Vector3.ZERO, 16)
			for i in 10:
				var way := Vector3(sin(i * TAU / 10.0), 0, cos(i * TAU / 10.0))
				s.bar(way * 0.78, way * 0.98 + Vector3.DOWN * 0.08, 0.05, Color("bfe8f4"), "cloth")
			s.on("turret", Vector3(0, 1.4, 0)).block(Vector3(0.5, 0.32, 0.46), Vector3(0, 0.18, 0), Color("c8d4d8"), "metal").block(Vector3(0.42, 0.14, 0.05), Vector3(0, 0.2, -0.23), DARK, "chrome").block(Vector3(0.3, 0.06, 0.04), Vector3(0, 0.2, -0.26), Color("c060ff"), "metal", 5.5)
			s.on("arm", Vector3(0, 1.05, 0))
			for x: float in [-1.0, 1.0]:
				s.ball(Vector3.ONE * 0.13, Vector3(x * 0.56, 0.05, 0), STEEL, "metal").bar(Vector3(x * 0.56, 0.05, 0), Vector3(x * 0.72, 0.16, -0.55), 0.065, Color("8fa2ac")).ball(Vector3.ONE * 0.09, Vector3(x * 0.72, 0.16, -0.55), STEEL, "metal")
				s.bar(Vector3(x * 0.72, 0.16, -0.55), Vector3(x * 0.55, 0, -1.1), 0.055, Color("8fa2ac")).tube([[-0.08, 0.2, 0.2], [0.04, 0.24, 0.24]], Color("4fb8d8"), "cloth", 0.8, Transform3D(Sculpt.FORWARD, Vector3(x * 0.55, 0, -1.14)), 10, 2.0)


## A harvester that got up and walked off the field: a reel of blades in front, a cab nobody sits in.
func _thresher() -> void:
	plan.kind = "machine"
	var red := Color("a83a2a")
	var straw := Color("d8b860")
	s.on("torso", Vector3.ZERO)
	_treads(1.7, 0.7, 0.55, 0.32)
	s.tube([[0.45, 0.55, 0.75, 0, 0.2], [0.65, 0.68, 0.85, 0, 0.22], [1.25, 0.68, 0.85, 0, 0.24], [1.5, 0.5, 0.6, 0, 0.3]], red, "metal", 0.0, Transform3D.IDENTITY, 8, 5.0)
	s.block(Vector3(1.3, 0.1, 0.05), Vector3(0, 0.95, -0.64), Color("e8dcc0"), "metal")
	s.block(Vector3(0.7, 0.6, 0.6), Vector3(-0.24, 1.75, 0.1), Color("39424c"), "metal").block(Vector3(0.6, 0.34, 0.05), Vector3(-0.24, 1.8, -0.22), Color("ff5a30"), "chrome", 1.4)
	s.bar(Vector3(0.4, 1.4, 0.5), Vector3(0.5, 2.4, 0.6), 0.09, STEEL.darkened(0.4)).bar(Vector3(0.5, 2.4, 0.6), Vector3(1.0, 2.5, 0.75), 0.08, STEEL.darkened(0.4))
	for x: float in [-0.5, 0.0, 0.5]:
		s.block(Vector3(0.2, 0.14, 0.08), Vector3(x, 1.2, -0.68), Color("ffe9a0"), "metal", 5.0)
	for i in 8:
		s.bar(Vector3(-0.5 + i * 0.14, 1.4, 0.4), Vector3(-0.6 + i * 0.17, 1.7 + i % 3 * 0.1, 0.8), 0.02, straw, "cloth", 0.0, 0.004)
	s.on("arm", Vector3(0, 0.6, -1.1))
	for x: float in [-0.95, 0.95]:
		s.bar(Vector3(x * 0.7, 0.1, 0.5), Vector3(x, 0, 0), 0.07, STEEL.darkened(0.3))
	s.bar(Vector3(-1.0, 0, 0), Vector3(1.0, 0, 0), 0.08, STEEL)
	for i in 6:
		var way := Vector3(0, sin(i * TAU / 6.0), cos(i * TAU / 6.0)) * 0.46
		s.block(Vector3(1.96, 0.09, 0.05), way, straw.darkened(0.25), "metal")
		for x: float in [-0.9, -0.3, 0.3, 0.9]:
			s.bar(Vector3(x, 0, 0), way + Vector3(x, 0, 0), 0.03, STEEL)
			s.bar(way + Vector3(x, 0, 0), way * 1.4 + Vector3(x, 0, 0), 0.03, CHROME, "chrome", 0.0, 0.005)


## Paper wings over a dynamo. Somebody built it to put out lights.
func _moth() -> void:
	plan.kind = "floating"
	var paper := Color("cfc4a8")
	var dust := Color("6a5c48")
	var glow := Color("ffe08a")
	s.on("torso", Vector3(0, 1.35, 0))
	s.tube([[-0.7, 0.05, 0.05, 0, 0.42], [-0.45, 0.2, 0.2, 0, 0.3], [-0.1, 0.27, 0.27, 0, 0.12], [0.2, 0.33, 0.3, 0, 0], [0.42, 0.2, 0.2, 0, -0.06]], dust, "cloth", 0.0, Transform3D.IDENTITY, 12)
	for i in 4:
		s.hoop(0.26 - i * 0.035, 0.03, Vector3(0, -0.02 - i * 0.15, 0.14 + i * 0.07), glow, "metal", 2.2, Vector3(24, 0, 0), 14)
	for i in 14:  # a collar of fur made of cable ends
		var turn := i * TAU / 14.0
		s.bar(Vector3(cos(turn) * 0.24, 0.3, sin(turn) * 0.22), Vector3(cos(turn) * 0.42, 0.4 + i % 2 * 0.08, sin(turn) * 0.38), 0.05, paper.darkened(i % 3 * 0.12), "cloth", 0.0, 0.008)
	s.ball(Vector3(0.19, 0.17, 0.18), Vector3(0, 0.55, -0.1), dust.darkened(0.3), "cloth")
	for side: float in [-1.0, 1.0]:
		s.ball(Vector3.ONE * 0.115, Vector3(side * 0.13, 0.57, -0.2), Color("fff4c0"), "chrome", 4.5)
		for k in 7:  # feelers
			s.bar(Vector3(side * (0.08 + k * 0.05), 0.7 + k * 0.06, -0.2 - k * 0.03), Vector3(side * (0.2 + k * 0.06), 0.68 + k * 0.05, -0.32 - k * 0.03), 0.014, paper, "cloth")
		s.bar(Vector3(side * 0.06, 0.66, -0.18), Vector3(side * 0.42, 1.12, -0.4), 0.022, dust, "metal", 0.0, 0.008)
		for part: Array in [[0.95, 0.28, 1.25, 1.0, 14.0], [0.72, -0.4, 0.85, 0.85, -22.0]]:  # wings, as thin as paper
			s.block(Vector3(part[2], part[3], 0.03), Vector3(side * part[0], part[1], 0.16), paper, "cloth", 0.12, Vector3(8, side * 16, side * part[4]))
			s.block(Vector3(part[2] * 0.82, part[3] * 0.8, 0.034), Vector3(side * part[0], part[1], 0.16), dust, "cloth", 0.0, Vector3(8, side * 16, side * part[4]))
			s.ball(Vector3(0.19, 0.19, 0.03), Vector3(side * part[0] * 1.12, part[1], 0.135), glow, "metal", 2.6)
			s.ball(Vector3(0.09, 0.09, 0.04), Vector3(side * part[0] * 1.12, part[1], 0.12), DARK, "metal")
	for i in 4:  # legs with a shoulder on the chest and a knee: front pair, then back pair, left and right
		var side := -1.0 if i % 2 == 0 else 1.0
		var low := float(i / 2)
		var knee := Vector3(side * (0.2 + low * 0.05), -0.05, -0.28)
		s.on("claw_%d" % i, Vector3(side * 0.23, 0.08 - low * 0.22, -0.18 + low * 0.04))
		s.ball(Vector3.ONE * 0.06, Vector3.ZERO, STEEL, "metal").bar(Vector3.ZERO, knee, 0.038, STEEL).ball(Vector3.ONE * 0.046, knee, STEEL.lightened(0.15), "metal")
		s.on("talon_%d" % i, knee).bar(Vector3.ZERO, Vector3(-side * (0.22 + low * 0.05), -0.12, -0.56 + low * 0.1), 0.036, CHROME, "chrome", 0.0, 0.006)


func _drone() -> void:
	plan.kind = "floating"
	var shell := Color("4f7f78")
	var light := Color("7fffd0")
	s.on("torso", Vector3(0, 0.95, 0))
	s.tube([[-0.24, 0.16, 0.2], [-0.12, 0.3, 0.36], [0.08, 0.34, 0.42], [0.22, 0.2, 0.28], [0.29, 0.08, 0.12]], shell, "metal", 0.0, Transform3D.IDENTITY, 8, 3.0)
	s.block(Vector3(0.36, 0.12, 0.06), Vector3(0, 0.05, -0.4), DARK, "chrome").block(Vector3(0.22, 0.06, 0.04), Vector3(0, 0.05, -0.435), light, "metal", 5.0)
	for side: float in [-1.0, 1.0]:
		s.tube([[-0.14, 0.05, 0.16], [0.06, 0.09, 0.28], [0.2, 0.05, 0.14]], shell.darkened(0.4), "metal", 0.0, Transform3D(Basis.IDENTITY, Vector3(side * 0.42, 0, 0.02)), 6, 3.0)
		s.block(Vector3(0.03, 0.03, 0.36), Vector3(side * 0.505, 0.06, 0.02), light, "metal", 2.4)
		s.bar(Vector3(side * 0.12, 0.2, 0.2), Vector3(side * 0.2, 0.5, 0.34), 0.016, CHROME, "chrome", 0.0, 0.006)
	s.on("spin", Vector3(0, 0.62, 0)).hoop(0.3, 0.045, Vector3.ZERO, light, "metal", 2.6)
	for i in 4:
		var way := Vector3(sin(i * TAU / 4.0), 0, cos(i * TAU / 4.0))
		s.block(Vector3(0.08, 0.05, 0.08), way * 0.3, STEEL, "metal")
	s.on("arm", Vector3(0, 0.85, -0.25)).bar(Vector3.ZERO, Vector3(0, 0, -0.62), 0.05, Color("2b3436")).bar(Vector3(0.09, 0.02, 0), Vector3(0.05, 0.02, -0.55), 0.022, CHROME, "chrome")
	s.tube([[-0.02, 0.24, 0.24], [0.02, 0.24, 0.24]], CHROME, "chrome", 0.15, Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.75)), 14, 2.0).hoop(0.25, 0.018, Vector3(0, 0, -0.75), light, "metal", 1.4, Vector3.ZERO, 14).ball(Vector3.ONE * 0.06, Vector3(0, 0, -0.75), DARK, "metal")


func _wisp(glow: Color) -> void:
	plan.kind = "floating"
	s.on("torso", Vector3(0, 1.05, 0)).ball(Vector3(0.24, 0.3, 0.24), Vector3.ZERO, glow, "chrome", 2.2)
	for i in 7:  # loose shards around the core
		var way := Vector3(sin(i * 2.4), sin(i * 1.7) * 0.7, cos(i * 2.4)).normalized()
		s.bar(way * 0.24, way * (0.42 + i % 3 * 0.1), 0.06, glow.lightened(0.3), "chrome", 1.6, 0.004)
	s.on("spin", Vector3(0, 1.05, 0)).hoop(0.52, 0.022, Vector3.ZERO, glow, "metal", 3.0, Vector3(20, 0, 10), 18)
	s.on("spin_2", Vector3(0, 1.05, 0)).hoop(0.42, 0.018, Vector3.ZERO, glow.lightened(0.3), "metal", 3.0, Vector3(70, 0, 0), 18)
	s.on("arm", Vector3(0, 1.05, 0)).bar(Vector3(0, 0, -0.3), Vector3(0.08, 0.05, -0.65), 0.03, glow.lightened(0.4), "metal", 3.5).bar(Vector3(0.08, 0.05, -0.65), Vector3(-0.05, -0.04, -0.9), 0.03, glow.lightened(0.4), "metal", 3.5).bar(Vector3(-0.05, -0.04, -0.9), Vector3(0, 0, -1.3), 0.03, glow.lightened(0.4), "metal", 3.5, 0.004)


## Tall, in a long coat and a wide hat, with one cold light for a face.
func _gardener() -> void:
	w = 1.05
	neon = Color("ff3b30")
	skin = Color("20261f")
	_robe(Color("3d5244"), "")
	w = 1.05
	s.on("head").tube([[0.27, 0.5, 0.5], [0.31, 0.46, 0.46], [0.36, 0.18, 0.18], [0.52, 0.12, 0.12]], Color("6b5a34"), "cloth", 0.0, Transform3D.IDENTITY, 14, 2.0)
	s.block(Vector3(0.09, 0.09, 0.05), Vector3(0, 0.18, -0.16), Color("ff3b30"), "metal", 5.5)
	for i in 6:
		s.on("torso").bar(Vector3(-0.2 + i * 0.08, 0.5, 0.05), Vector3(-0.32 + i * 0.13, 0.66 + i % 2 * 0.1, 0.1), 0.02, Color("5f7a3c"), "cloth", 0.0, 0.004)
	plan.two_handed = true
	s.on("main", Vector3.ZERO)
	for x: float in [-1.0, 1.0]:
		s.bar(Vector3(x * 0.1, 0, 0.36), Vector3(0, 0, -0.25), 0.03, LEATHER, "leather")
		s.tube([[0.2, 0.02, 0.07, x * 0.02], [1.2, 0.014, 0.075, x * 0.1], [1.62, 0.004, 0.01, x * 0.05]], Color("b9c6cc"), "chrome", 0.12, Transform3D(Sculpt.FORWARD, Vector3.ZERO), 6)