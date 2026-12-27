class_name DescentWindow
extends ServiceWindow
## The Cold Sites, and the perks bought with what they pay.

var _shown := ""


func build() -> void:
	var p := main.player()
	_shown = _state()
	for id in Descent.wings():
		var m: Dictionary = GameData.maps[id]
		var locked := main.sim.map_locked(p, id)
		var end := "    " + locked if locked else ("    beaten" if p.wings.has(id) else "")
		var b := Ui.button(body, "%s    %s    %s%s" % [m.name, Threat.place_words(p.rank(), id), m.theme, end], func() -> void:
			main.command(SimCommand.Type.TRAVEL, id)
			queue_free())
		Ui.rank_button(b, id, p.rank())
		b.disabled = locked != ""
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var closed := main.sim.map_locked(p, "shaft")
	var shaft := Ui.button(body, "The Shaft    a boss at your rank, harder each time    %s" % (closed if closed else ("record: depth %d" % p.depth_best if p.depth_best else "no record yet")), func() -> void:
		main.command(SimCommand.Type.TRAVEL, "shaft")
		queue_free())
	shaft.disabled = closed != ""
	shaft.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var top := Ui.row(body)
	var points := Descent.points(p)
	Ui.label(top, "Perk points: %d.  Each Cold Site pays %d the first time you beat it." % [points, int(GameData.descent.points_per_wing)], 14, Color("ffd27a")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Ui.button(top, "Take all back", func() -> void: main.command(SimCommand.Type.PERK, "")).disabled = p.perks.is_empty()
	for id: String in GameData.descent.perks:
		var def: Dictionary = GameData.descent.perks[id]
		var level := int(p.perks.get(id, 0))
		var most := int(GameData.descent.most_levels)
		var line := Ui.row(body)
		Ui.label(line, "%s  %d/%d" % [def.name, level, most], 14).custom_minimum_size.x = 190
		var text := str(def.text) % roundi(float(def.per) * 100 * maxi(1, level))
		Ui.label(line, text if level else text + " a level", 13, Color("9be38d") if level else Ui.DIM).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Ui.button(line, "Learn " + str(def.name), func() -> void: main.command(SimCommand.Type.PERK, id)).disabled = points <= 0 or level >= most


func refresh() -> void:
	if _state() == _shown:
		return
	for c in body.get_children():
		body.remove_child(c)
		c.queue_free()
	build()


func _state() -> String:
	var p := main.player()
	return str(p.perks) + str(p.wings.size()) + str(p.rank())
