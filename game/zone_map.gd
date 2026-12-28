class_name ZoneMap
extends HudWindow
## The whole zone, with what is left to find in it.

var main: GameMain
var _place_name: Label
var _facts: Label
var _ranks: TextureRect


func _init() -> void:
	setup_popup("zone", Vector2(322, 200))
	visible = false


func _ready() -> void:
	var v := VBoxContainer.new()
	add_child(v)
	var top := Ui.row(v)
	grab_by(top)
	_place_name = Ui.label(top, "", 19, Ui.GOLD)
	_place_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Ui.button(top, "Close", hide)
	var map := Minimap.new()
	map.main = main
	map.whole = true
	map.custom_minimum_size = Vector2(620, 516)
	v.add_child(map)
	_ranks = Ui.rank(v, 0)
	_facts = Ui.label(v, "", 13)


func refresh() -> void:
	if not visible:
		return
	var arena := main.sim.arena
	_place_name.text = arena.data.name
	var p := main.player()
	var found := arena.landmarks.filter(func(l: Dictionary) -> bool: return p.found.has(l.key))
	var parts: Array[String] = [(Threat.names(int(arena.data.ranks[0]), int(arena.data.ranks[1])) if arena.data.has("contract") else Threat.place_words(p.rank(), arena.map_id)) if arena.data.has("ranks") else str(arena.data.text)]
	var marks: Array = arena.data.ranks if arena.data.has("contract") else Threat.marks(arena.map_id)
	_ranks.visible = not marks.is_empty()
	if marks:
		_ranks.texture = RankMark.icon(int(marks[0]), int(marks[1]))
		_ranks.modulate = Color.WHITE if arena.data.has("contract") else Threat.COLORS[Threat.of_place(p.rank(), arena.map_id)]
	if Threat.gate(arena.map_id) and not arena.data.has("contract"):
		parts.append(Threat.gate_words(arena.map_id, p.skill_total("resistance")))
	if Explore.has_power(main.sim):
		parts.append("power is on")
	elif arena.relays:
		parts.append("%d of %d relays lit" % [Explore.lit_count(main.sim), arena.relays.size()])
	if arena.landmarks:
		parts.append("Beacons %d of %d%s" % [found.size(), arena.landmarks.size(), ": " + ", ".join(found.map(func(l: Dictionary) -> String: return l.name)) if found else ""])
	if arena.shrine and p.origin == "paragon":
		parts.append("Shrine found" if p.shrines.has(arena.map_id) else "A red door is hidden here")
	_facts.text = "    ".join(parts)
	_facts.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
