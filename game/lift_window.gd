class_name LiftWindow
extends ServiceWindow
## The lift in the Dead Exchange: its floors, the ranks they suit, and what the glass there is good for.


func build() -> void:
	var p := main.player()
	for id: String in GameData.maps:
		var m: Dictionary = GameData.maps[id]
		if not m.has("lift"):
			continue
		var here := id == main.sim.arena.map_id
		var locked := main.sim.map_locked(p, id)
		var note := "You are here" if here else locked
		var b := Ui.button(body, "Floor %d, %s    %s%s" % [int(m.lift), str(m.name).get_slice(": ", 1), Threat.place_words(p.rank(), id), "    " + note if note else ""], func() -> void:
			main.command(SimCommand.Type.TRAVEL, id)
			queue_free())
		Ui.rank_button(b, id, p.rank())
		b.disabled = here or locked != ""
		b.custom_minimum_size.y = 32
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var floor_n := int(m.lift) - 1
		var sizes: Array = GameData.gear.exchange.recipes.filter(func(r: Dictionary) -> bool: return int(r.glass) == floor_n).map(func(r: Dictionary) -> String: return Item.gem_size(int(r.size)))
		Ui.label(body, "    %s for %s gems. %s guards a %s" % [GameData.gear.families.ghostglass.names[floor_n], " and ".join(sizes), m.boss, GameData.gear.families[GameData.gear.exchange.bands[floor_n]].name], 12, Ui.DIM)
	if int(main.sim.arena.data.lift) > 1:
		Ui.label(body, "The train home and Professor Crumb are on floor 1", 13, Ui.DIM)