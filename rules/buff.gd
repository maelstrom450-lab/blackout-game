class_name Buff
extends RefCounted
## A buff is only data. Totals are recomputed from it and never edited in place.

var routine: String
var source_id: int
var power: int
var ticks_left: int
var mods: Dictionary = {}
var heal_per_second := 0.0
var stacks := 1
var blocks: Array[String] = []  # what Dispel took off, and keeps off


func is_bad() -> bool:
	return GameData.routines[routine].kind in ["debuff", "shout", "rend", "strike", "toxin"]


## A Paragon does a little of everything: their Plating and Sharpen are weaker, as in the original.
## `who` is the class of whoever casts it, or "enemy". Flash is an Operator's own skill, so theirs is stronger.
static func make(routine_id: String, source: int, buff_power: int, by_paragon := false, who := "") -> Buff:
	var b := Buff.new()
	var def: Dictionary = GameData.routines[routine_id]
	b.routine = routine_id
	b.source_id = source
	b.power = buff_power
	b.ticks_left = GameData.ticks(float(def.duration) + buff_power * float(def.get("duration_per", 0.0)))
	var mods: Dictionary = def.get("mods_" + who, def.mods)
	for key: String in mods:
		var amount: Variant = Rules.buff_amount(buff_power, def.paragon[key] if by_paragon and def.has("paragon") else mods[key])
		if amount or buff_power:  # some only do more when they are stronger
			b.mods[key] = amount
	return b
