class_name People
extends RefCounted
## The townspeople, seen up close: what anyone can see, and what Identify tells about them.

static var _made: Dictionary = {}


## What is written about someone, or empty.
static func about(npc: Dictionary) -> Dictionary:
	return GameData.people.get(npc.get("key", ""), {})


## What they say when you walk up: the news, once you have done something they care about. The last one done counts.
static func greetings(npc: Dictionary, done: Dictionary) -> Array:
	var out: Array = about(npc).get("hello", [])
	var later: Dictionary = about(npc).get("later", {})
	for quest: String in later:
		if done.has(quest):
			out = later[quest]
	return out


## Someone's sheet, built like any player of their class and rank. Null for a thing, such as the Transit board.
static func sheet(npc: Dictionary) -> SimActor:
	var def := about(npc)
	if not def.has("origin"):
		return null
	if not _made.has(npc.key):
		var a := ActorFactory.typical(def.origin, int(def.rank), "", def.get("style", ""))
		a.display_name = npc.name
		_made[npc.key] = a
	return _made[npc.key]


## What someone has in their hands and on their body.
static func gear_text(a: SimActor) -> String:
	var out: Array[String] = []
	for slot: String in a.worn:
		out.append((a.worn[slot] as Item).title())
	return ", ".join(out) if out else "nothing"
