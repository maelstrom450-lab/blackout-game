class_name BeamWindow
extends ServiceWindow
## The dematerializer: the Dims it can send you to, and the ones where you still have to switch yours on.

var _shown := ""


func build() -> void:
	var p := main.player()
	var here := main.sim.arena.map_id
	_shown = _state()
	for old in body.get_children():
		old.queue_free()
	if not Beam.is_on(p, here):
		Ui.label(body, "It is cold. Once it runs, you can come straight here from any other one.", 13, Ui.DIM)
		Ui.button(body, "Switch it on", func() -> void: main.command(SimCommand.Type.BEAM)).custom_minimum_size = Vector2(430, 40)
		return
	Ui.label(body, "Step in, come apart, and arrive in one piece. So far everyone has.", 13, Ui.DIM)
	for id in Beam.maps():
		if id == here:
			continue
		var why := Beam.blocked(p, here, id)
		var locked := why if why else main.sim.map_locked(p, id)
		var b := Ui.button(body, "%s    %s%s" % [GameData.maps[id].name, Threat.place_words(p.rank(), id), "    " + locked if locked else ""], func() -> void:
			main.command(SimCommand.Type.TRAVEL, id)
			queue_free())
		Ui.rank_button(b, id, p.rank())
		b.disabled = locked != ""
		b.custom_minimum_size = Vector2(430, 36)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT


func _state() -> String:
	var p := main.player()
	return "%d/%s" % [p.rank(), Beam.maps().filter(func(id: String) -> bool: return Beam.is_on(p, id))]


func refresh() -> void:
	if _state() != _shown:
		build()
