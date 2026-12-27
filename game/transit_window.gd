class_name TransitWindow
extends ServiceWindow
## The one line that still runs. Everywhere else you walk.


func build() -> void:
	var p := main.player()
	Ui.label(body, "Only one line still runs from here. Everywhere else, you walk.", 13, Ui.DIM)
	for id: String in GameData.maps:
		var m: Dictionary = GameData.maps[id]
		if int(m.get("lift", 0)) != 1:
			continue
		var locked := main.sim.map_locked(p, id)
		var b := Ui.button(body, "%s    %s%s" % [m.name, Threat.place_words(p.rank(), id), "    " + locked if locked else ""], func() -> void:
			main.command(SimCommand.Type.TRAVEL, id)
			queue_free())
		Ui.rank_button(b, id, p.rank())
		b.disabled = locked != ""
		b.custom_minimum_size = Vector2(430, 36)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		Ui.label(body, "    " + str(m.text), 12, Ui.DIM)
