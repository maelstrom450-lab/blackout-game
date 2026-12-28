class_name LastDoorWindow
extends ServiceWindow
## Asks before it opens the Gatekeeper's door, because there is no way back out.


func _process(_delta: float) -> void:
	if not Locker.here(main.sim) or main.player().pos.distance_to(npc.pos) > 3.4:
		queue_free()


func build() -> void:
	for line: Array in [
		["Once you go in, you can't leave. No walking out, no Recall: you win, or you die.", Color("ffb27a")],
		["Your buffs, your Barrier and your drone end at this door. You can cast and build everything again inside.", Color("cbd6df")],
		["If you die, you wake up at the Station with your own gear. What you bought in here is gone.", Color("cbd6df")],
		["He won't touch you until you make the first move, so take your time in there. Aim nothing at him before you are ready.", Color("8fe0b0")]]:
		var l := Ui.label(body, line[0], 14, line[1])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 556
	var row := Ui.row(body, 8)
	Ui.button(row, "Open the door", func() -> void:
		main.command(SimCommand.Type.OPEN_GATE)
		queue_free())
	Ui.button(row, "Not yet", queue_free)