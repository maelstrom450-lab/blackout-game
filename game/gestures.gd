class_name Gestures
extends RefCounted
## What a body does for each skill, as a few key poses laid over how it already stands or walks.
##
## A pose may hold: lean (back is above zero), twist (to the left), sink (into the knees), head (up), split (right leg forward),
## main and off (where that hand goes, seen from the chest: right, up, back), aim and off_aim (how the thing in it is turned, in degrees),
## spin (whole turns) and hop (meters off the ground). What a pose leaves out stays as it was.
## Each move is {long: seconds, held: whether it waits for something to end it, keys: [[share of the time, pose], ...]}.

const MOVES := {
	# Shows itself, on its own card. See BossIntro.
	"show": {"long": 1.0, "held": true, "keys": [[0.35, {"main": Vector3(0.36, 0.1, -0.34), "aim": Vector3(78, 0, 14), "off": Vector3(-0.34, -0.12, -0.3), "lean": -0.1, "twist": 0.12, "head": 0.02}], [0.95, {"main": Vector3(0.36, 0.15, -0.34), "aim": Vector3(84, 0, 10), "off": Vector3(-0.34, -0.1, -0.3), "lean": -0.04, "twist": 0.16, "head": 0.05}]]},
	# With the weapon. The blow lands at once, so these strike first and recover slowly.
	"finish": {"long": 0.5, "keys": [[0.1, {"lean": -0.22, "sink": 0.1, "split": 0.55, "head": 0.1}], [0.5, {"lean": -0.26, "sink": 0.12, "split": 0.6, "head": 0.12}]]},
	"spin": {"long": 0.5, "keys": [
		[0.08, {"main": Vector3(0.42, 0.0, -0.3), "aim": Vector3(0, -75, 0), "off": Vector3(-0.4, 0.12, -0.05), "sink": 0.12, "lean": -0.14, "split": 0.4, "spin": 0.12}],
		[0.7, {"main": Vector3(0.44, 0.02, -0.22), "aim": Vector3(0, -85, 0), "off": Vector3(-0.42, 0.14, 0.05), "sink": 0.14, "lean": -0.16, "split": 0.45, "spin": 1.0}]]},
	"chop": {"long": 0.55, "keys": [
		[0.12, {"main": Vector3(0.1, 0.52, -0.16), "aim": Vector3(85, 0, 0), "lean": 0.2, "split": 0.2, "head": 0.1}],
		[0.28, {"main": Vector3(0.05, -0.2, -0.5), "aim": Vector3(-38, 0, 0), "lean": -0.42, "sink": 0.18, "split": 0.6, "head": 0.25}],
		[0.6, {"main": Vector3(0.05, -0.22, -0.48), "aim": Vector3(-40, 0, 0), "lean": -0.4, "sink": 0.18, "split": 0.6, "head": 0.25}]]},
	"rip": {"long": 0.55, "keys": [
		[0.12, {"main": Vector3(-0.2, -0.3, -0.36), "aim": Vector3(-35, 60, 0), "twist": 0.6, "lean": -0.3, "sink": 0.2, "split": 0.3}],
		[0.32, {"main": Vector3(0.3, 0.36, -0.34), "aim": Vector3(50, -50, 0), "twist": -0.7, "lean": 0.12, "split": 0.45, "head": 0.1}],
		[0.6, {"main": Vector3(0.34, 0.38, -0.3), "aim": Vector3(55, -58, 0), "twist": -0.75, "lean": 0.12, "split": 0.45, "head": 0.1}]]},
	"rush": {"long": 0.6, "held": true, "keys": [[0.12, {"main": Vector3(0.36, -0.16, 0.16), "aim": Vector3(-20, -150, 0), "off": Vector3(-0.1, 0.06, -0.5), "lean": -0.62, "head": 0.5, "sink": 0.16, "split": 0.9, "twist": -0.35}]]},
	"leap": {"long": 0.6, "held": true, "keys": [[0.3, {"main": Vector3(0.12, 0.5, 0.02), "aim": Vector3(95, 0, 0), "lean": 0.24, "head": -0.2, "hop": 1.0, "split": 0.8}]]},
	"raise": {"long": 1.0, "held": true, "keys": [
		[0.45, {"main": Vector3(0.12, 0.5, 0.0), "aim": Vector3(95, 0, 0), "off": Vector3(-0.12, 0.42, -0.2), "lean": 0.3, "head": -0.15, "split": 0.3}],
		[0.95, {"main": Vector3(0.12, 0.52, 0.06), "aim": Vector3(120, 0, 0), "off": Vector3(-0.12, 0.42, -0.16), "lean": 0.42, "head": -0.2, "sink": 0.08, "split": 0.4}]]},
	"parry": {"long": 0.32, "keys": [
		[0.15, {"main": Vector3(-0.02, 0.1, -0.44), "aim": Vector3(28, 78, 0), "lean": 0.1, "sink": 0.05}],
		[0.5, {"main": Vector3(-0.02, 0.12, -0.38), "aim": Vector3(32, 84, 0), "lean": 0.13, "sink": 0.06}]]},
	"block": {"long": 0.34, "keys": [
		[0.15, {"off": Vector3(-0.08, 0.1, -0.5), "lean": -0.08, "sink": 0.08}],
		[0.5, {"off": Vector3(-0.08, 0.1, -0.4), "lean": 0.1, "sink": 0.1}]]},
	# Spike: two fingers at the ear while it loads, then straight at the one it is meant for.
	"load": {"long": 0.5, "held": true, "keys": [[0.45, {"off": Vector3(-0.2, 0.44, -0.12), "twist": 0.15, "head": -0.12, "lean": -0.04, "sink": 0.03}]]},
	"spike": {"long": 0.5, "keys": [
		[0.05, {"off": Vector3(-0.1, 0.26, -0.68), "twist": -0.4, "lean": -0.12, "split": -0.3, "head": 0.04}],
		[0.45, {"off": Vector3(-0.1, 0.27, -0.68), "twist": -0.4, "lean": -0.1, "split": -0.3, "head": 0.04}],
		[0.62, {"off": Vector3(-0.14, 0.32, -0.54), "twist": -0.3, "lean": 0.02, "split": -0.2, "head": 0.1}]]},
	# With a pistol.
	"shot": {"long": 0.42, "keys": [
		[0.04, {"off": Vector3(-0.12, 0.16, -0.52), "off_aim": Vector3(4, 0, 0)}],
		[0.2, {"off": Vector3(-0.16, 0.32, -0.34), "off_aim": Vector3(48, 0, 0), "lean": 0.16, "twist": 0.2}],
		[0.55, {"off": Vector3(-0.14, 0.18, -0.46), "off_aim": Vector3(12, 0, 0), "lean": 0.04}]]},
	"aim": {"long": 0.7, "held": true, "keys": [[0.25, {"off": Vector3(-0.1, 0.17, -0.56), "off_aim": Vector3(0, 0, 0), "twist": -0.25, "head": -0.05, "sink": 0.04}]]},
	# With a bare hand, or whatever is in it.
	"surge": {"long": 0.6, "keys": [
		[0.25, {"main": Vector3(0.2, -0.28, -0.24), "off": Vector3(-0.14, -0.2, -0.26), "lean": -0.24, "sink": 0.12, "head": -0.2}],
		[0.5, {"main": Vector3(0.46, -0.12, -0.12), "off": Vector3(-0.46, -0.12, -0.12), "lean": 0.2, "head": 0.35}],
		[0.7, {"main": Vector3(0.46, -0.14, -0.12), "off": Vector3(-0.46, -0.14, -0.12), "lean": 0.18, "head": 0.32}]]},
	"armor": {"long": 0.6, "keys": [
		[0.25, {"main": Vector3(-0.06, 0.04, -0.34), "off": Vector3(0.08, 0.1, -0.3), "lean": -0.12, "head": -0.18}],
		[0.6, {"main": Vector3(0.3, 0.0, -0.3), "off": Vector3(-0.32, 0.0, -0.3), "lean": 0.08, "head": 0.1}]]},
	"hone": {"long": 0.65, "keys": [
		[0.2, {"main": Vector3(0.12, 0.02, -0.4), "aim": Vector3(6, 62, 0), "off": Vector3(0.02, 0.1, -0.44), "head": -0.2}],
		[0.65, {"main": Vector3(0.14, 0.04, -0.4), "aim": Vector3(6, 66, 0), "off": Vector3(-0.42, 0.14, -0.36), "head": -0.1, "twist": 0.15}]]},
	"light": {"long": 0.6, "keys": [
		[0.3, {"off": Vector3(-0.14, 0.72, -0.14), "head": 0.3, "lean": 0.08}],
		[0.7, {"off": Vector3(-0.16, 0.74, -0.12), "head": 0.3, "lean": 0.08}]]},
	"heal": {"long": 0.7, "keys": [
		[0.25, {"off": Vector3(0.04, 0.02, -0.26), "head": -0.3, "lean": -0.12, "sink": 0.05}],
		[0.7, {"off": Vector3(0.04, 0.06, -0.25), "head": 0.12, "lean": 0.06}]]},
	"give": {"long": 0.55, "keys": [
		[0.3, {"off": Vector3(-0.1, 0.12, -0.6), "lean": -0.12, "split": -0.3, "twist": -0.25}],
		[0.65, {"off": Vector3(-0.1, 0.16, -0.6), "lean": -0.12, "split": -0.3, "twist": -0.25}]]},
	"shield": {"long": 0.6, "keys": [
		[0.18, {"main": Vector3(0.1, 0.06, -0.24), "off": Vector3(-0.1, 0.06, -0.24), "sink": 0.1}],
		[0.4, {"main": Vector3(0.34, 0.16, -0.44), "off": Vector3(-0.34, 0.16, -0.44), "sink": 0.12, "lean": -0.14, "split": 0.3}],
		[0.7, {"main": Vector3(0.36, 0.16, -0.42), "off": Vector3(-0.36, 0.16, -0.42), "sink": 0.12, "lean": -0.12, "split": 0.3}]]},
	"hex": {"long": 0.55, "keys": [
		[0.15, {"off": Vector3(-0.28, 0.3, 0.0), "twist": 0.45, "lean": 0.1}],
		[0.35, {"off": Vector3(-0.06, 0.18, -0.6), "twist": -0.4, "lean": -0.2, "split": -0.35}],
		[0.65, {"off": Vector3(-0.04, 0.12, -0.6), "twist": -0.4, "lean": -0.2, "split": -0.35}]]},
	"weave": {"long": 0.8, "held": true, "keys": [
		[0.3, {"off": Vector3(-0.12, 0.34, -0.42), "lean": 0.08, "head": 0.1}],
		[0.9, {"off": Vector3(-0.02, 0.4, -0.44), "lean": 0.12, "head": 0.15}]]},
	"throw": {"long": 0.55, "keys": [
		[0.18, {"off": Vector3(-0.28, 0.44, 0.16), "twist": 0.6, "lean": 0.18}],
		[0.34, {"off": Vector3(-0.08, 0.26, -0.56), "twist": -0.5, "lean": -0.28, "split": -0.5}],
		[0.6, {"off": Vector3(0.08, -0.12, -0.5), "twist": -0.55, "lean": -0.3, "split": -0.5}]]},
	"wipe": {"long": 0.55, "keys": [
		[0.18, {"off": Vector3(0.26, 0.24, -0.36), "twist": -0.4}],
		[0.55, {"off": Vector3(-0.52, 0.2, -0.24), "twist": 0.45, "lean": 0.08, "head": 0.08}]]},
	"build": {"long": 0.8, "keys": [
		[0.25, {"off": Vector3(-0.16, -0.36, -0.42), "sink": 0.36, "lean": -0.5, "head": 0.1, "split": 0.5}],
		[0.65, {"off": Vector3(-0.18, -0.32, -0.44), "sink": 0.36, "lean": -0.46, "head": 0.3, "split": 0.5}]]},
	"scan": {"long": 0.6, "keys": [
		[0.25, {"off": Vector3(-0.13, 0.46, -0.2), "head": -0.06, "lean": -0.08}],
		[0.7, {"off": Vector3(-0.13, 0.46, -0.2), "head": -0.06, "lean": -0.08}]]},
	"call_home": {"long": 3.0, "held": true, "keys": [[0.12, {"off": Vector3(0.0, 0.16, -0.36), "head": -0.32, "lean": -0.06}]]},
	# Loud ones.
	"roar": {"long": 0.8, "keys": [
		[0.18, {"main": Vector3(0.24, -0.1, -0.3), "off": Vector3(-0.24, -0.1, -0.3), "lean": -0.2, "sink": 0.14, "head": -0.2}],
		[0.4, {"main": Vector3(0.52, 0.06, 0.06), "off": Vector3(-0.52, 0.06, 0.06), "lean": 0.34, "sink": 0.1, "head": 0.4, "split": 0.35}],
		[0.75, {"main": Vector3(0.52, 0.04, 0.08), "off": Vector3(-0.52, 0.04, 0.08), "lean": 0.36, "sink": 0.1, "head": 0.44, "split": 0.35}]]},
	"taunt": {"long": 0.9, "keys": [
		[0.15, {"main": Vector3(0.0, 0.08, -0.4), "off": Vector3(-0.16, 0.04, -0.34), "aim": Vector3(60, 30, 0), "sink": 0.06}],
		[0.3, {"main": Vector3(0.22, 0.12, -0.36), "off": Vector3(-0.2, 0.02, -0.34), "aim": Vector3(60, -10, 0)}],
		[0.45, {"main": Vector3(0.0, 0.08, -0.4), "off": Vector3(-0.16, 0.04, -0.34), "aim": Vector3(60, 30, 0), "sink": 0.06}],
		[0.8, {"main": Vector3(0.52, -0.06, -0.06), "off": Vector3(-0.5, 0.0, -0.1), "aim": Vector3(10, -40, 0), "lean": 0.22, "head": 0.22, "split": 0.3}]]},
	"rally": {"long": 0.95, "keys": [
		[0.25, {"main": Vector3(0.2, 0.72, -0.08), "aim": Vector3(88, 0, 0), "lean": 0.14, "head": 0.34, "split": 0.3}],
		[0.8, {"main": Vector3(0.2, 0.76, -0.06), "aim": Vector3(92, 0, 0), "lean": 0.16, "head": 0.38, "split": 0.3}]]},
	"blind": {"long": 0.6, "keys": [
		[0.25, {"off": Vector3(-0.12, 0.72, -0.24), "head": -0.42, "lean": -0.06, "twist": 0.25}],
		[0.7, {"off": Vector3(-0.12, 0.74, -0.24), "head": -0.42, "lean": -0.06, "twist": 0.25}]]},
}

## Which of them each skill uses.
const SKILLS := {"overclock": "surge", "scab": "surge", "taste": "surge", "founders_taste": "surge", "quicken": "surge", "plating": "armor", "sharpen": "hone", "aftershock": "hone", "lamp": "light", "mend": "heal", "barrier": "shield", "arc_field": "shield",
	"slow": "hex", "curse": "hex", "toxin": "throw", "purge": "wipe", "drone": "build", "identify": "scan", "recall": "call_home", "blast": "shot",
	"rush": "rush", "breach": "leap", "sweep": "spin", "sunder": "chop", "rend": "rip", "warcry": "roar", "taunt": "taunt", "rally": "rally", "flash": "blind"}
## On a friend, these become an outstretched hand.
const GIFTS: Array[String] = ["overclock", "plating", "sharpen", "mend", "lamp"]
## The light in the caster's hand.
const LIGHTS := {"overclock": Color("ffd24a"), "scab": Color("ff3a2c"), "taste": Color("ffb04a"), "founders_taste": Color("ff5a6a"), "plating": Color("7fb8ff"), "sharpen": Color("ff8a4a"), "mend": Color("6dff9a"), "barrier": Color("a58bff"), "lamp": Color("fff0b8"), "slow": Color("7fd8ff"), "curse": Color("c86bff"),
	"toxin": Color("8dff6a"), "purge": Color("e8f8ff"), "drone": Color("7fffd0"), "identify": Color("9fd8ff"), "recall": Color("9fb8ff"), "flash": Color("fff8d8"), "quicken": Color("ffe86a"), "aftershock": Color("ffb06a"), "arc_field": Color("8fb4ff")}


static func uses_weapon(move: String) -> bool:
	return MOVES[move].keys.any(func(k: Array) -> bool: return k[1].has("main")) or move == "finish"


## The pose at `share` of the way through. "weight" is how far it has taken over.
static func pose(move: String, share: float) -> Dictionary:
	var keys: Array = MOVES[move].keys
	var last := float(keys[-1][0])
	var out: Dictionary = {"weight": smoothstep(0.0, float(keys[0][0]), share)}
	if share > last and not MOVES[move].get("held", false):
		out.weight = 1.0 - smoothstep(last, 1.0, share)
	var next := 0
	while next < keys.size() - 1 and float(keys[next][0]) < share:
		next += 1
	var before: Dictionary = keys[maxi(0, next - 1)][1]
	var after: Dictionary = keys[next][1]
	var t := smoothstep(float(keys[next - 1][0]), float(keys[next][0]), share) if next > 0 else 1.0
	for what: String in after:
		out[what] = lerp(before[what], after[what], t) if before.has(what) else after[what]
	return out
