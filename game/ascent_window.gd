class_name AscentWindow
extends ServiceWindow
## The terminal behind the Gatekeeper. It says what the light does and what it costs, before anyone steps in.

var _shown := ""


func build() -> void:
	refresh()


func refresh() -> void:
	var p := main.player()
	var fresh := str([Locker.won(main.sim), p.said_yes, Paths.would_lose(p)])
	if fresh == _shown:
		return
	_shown = fresh
	for c in body.get_children():
		c.queue_free()
	if not Locker.won(main.sim):
		_say("NO SIGNAL. Something about the man in the middle of the room.", Ui.DIM)
		return
	_say("WELL. YOU DID THE THING.", Ui.GOLD, 17)
	_say("Nobody does the thing. See that light over there? Step in, and find out what the powers upstairs think you are good for.", Color("cbd6df"))
	_say("WHAT IT DOES", Color("9fe8ff"))
	_say(GameData.path_rules.paragon_text, Color("cbd6df"))
	_say("You would lose the %d things you wear and carry now. What you banked is safe. To keep any of the rest, walk out first and take it to the Locker clerk in the Station." % Paths.would_lose(p), Color("ff8a78"), 15)
	_say("This is for good. You wake up in the Station as a Private. If you only came for the fight, the door is open. Captain Varn can still make you a Paragon later, as long as you haven't chosen an arch class.", Color("ffb27a"))
	if p.said_yes:
		_say("The light is waiting for you.", Ui.GOOD)
	else:
		Ui.button(body, "I understand. Turn on the light", func() -> void: main.command(SimCommand.Type.PROMOTE, "light"))


func _say(text: String, color: Color, size := 13) -> void:
	var l := Ui.label(body, text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 556