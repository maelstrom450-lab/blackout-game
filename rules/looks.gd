class_name Looks
extends RefCounted
## What a player may choose about their own face. It never changes how anyone fights.
## A look is {skin, hair, hair_color, eyes, face, hat}. Someone who never chose has the usual one of their class.

const HAIR := {"hood": "Hood up", "short": "Short", "long": "Long", "tail": "Ponytail", "bun": "Bun", "braids": "Braids", "undercut": "Undercut", "mohawk": "Mohawk", "wild": "Wild", "bald": "Shaved"}
const EYES := {"plain": "Your own", "shades": "Mirror shades", "visor": "Visor", "goggles": "Goggles", "chrome": "One chrome eye", "lit": "Glowing eyes"}
const FACE := {"none": "Nothing", "scar": "Scar", "beard": "Beard", "paint": "War paint", "lines": "Neon lines", "jaw": "Chrome jaw", "mask": "Breather"}
const SKINS: Array[Color] = [Color("d9a988"), Color("b98260"), Color("8a5a3e"), Color("5e3d2c"), Color("e3bfa2"), Color("c79a78"), Color("43291f"), Color("f0d4c0")]
const DYES: Array[Color] = [Color("1c1a1e"), Color("4a2f20"), Color("8a8c94"), Color("b8552c"), Color("d8c088"), Color("35c8c0"), Color("e0489a"), Color("ffb03a"), Color("8f5cff"), Color("7fe04a"), Color("e8ecf0"), Color("c8252c")]
const USUAL := {
	"bruiser": {"hair": "mohawk", "hair_color": 7, "eyes": "visor"},
	"operator": {"hair": "short", "hair_color": 0, "eyes": "goggles"},
	"breaker": {"hair": "hood", "hair_color": 0, "eyes": "lit"},
	"paragon": {"hair": "short", "hair_color": 4, "eyes": "visor"},
}


## The skin comes from the name, as long as nobody picks one.
static func usual(origin: String, name: String) -> Dictionary:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(name)
	var out := {"skin": dice.randi() % 6, "hair": "short", "hair_color": 0, "eyes": "plain", "face": "none", "hat": true}
	out.merge(USUAL.get(origin, {}), true)
	return out


static func of(a: SimActor) -> Dictionary:
	return a.face if a.face else usual(a.origin, a.display_name)


static func random(origin: String) -> Dictionary:
	var out := usual(origin, "")
	out.skin = randi() % SKINS.size()
	out.hair_color = randi() % DYES.size()
	out.hair = HAIR.keys().pick_random()
	out.eyes = EYES.keys().pick_random()
	out.face = FACE.keys().pick_random()
	return out


## Only what we know, whatever a save or another player's game sends.
static func tidy(from: Variant, origin: String) -> Dictionary:
	if not from is Dictionary or (from as Dictionary).is_empty():
		return {}
	var out := usual(origin, "")
	for part: Array in [["skin", SKINS.size()], ["hair_color", DYES.size()]]:
		var n: Variant = from.get(part[0])
		if (n is float or n is int) and int(n) >= 0 and int(n) < int(part[1]):
			out[part[0]] = int(n)
	for part: Array in [["hair", HAIR], ["eyes", EYES], ["face", FACE]]:
		if from.get(part[0]) is String and part[1].has(from[part[0]]):
			out[part[0]] = from[part[0]]
	if from.get("hat") is bool:
		out.hat = from.hat
	return out
