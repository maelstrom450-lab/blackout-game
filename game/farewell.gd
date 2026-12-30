class_name Farewell
extends ColorRect
## Asked on the way out: anything to tell us? The character is saved before this shows, so closing the window once more loses nothing.

const WAIT := 6.0  # seconds for the note to go out; after that it waits until the next start

var main: GameMain
var words: TextEdit
var _go: Button
var _state: Label
var _buttons: Array[Button] = []
var _was_paused := false


func _ready() -> void:
	color = Color(0, 0, 0, 0.6)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 110  # over the pause menu
	visible = false
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := Ui.plate(center)
	box.add_theme_constant_override("separation", 8)
	Ui.label(box, "Before you go: how was it?", 22, Ui.GOLD)
	_wrapped(box, "Anything broken, confusing, or fun? One line is plenty.", Color.WHITE)
	words = TextEdit.new()
	words.placeholder_text = "Write here, or just quit"
	words.custom_minimum_size = Vector2(520, 120)
	words.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	words.add_theme_font_size_override("font_size", 15)
	words.text_changed.connect(_look)
	words.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
			words.accept_event()
			stay())
	box.add_child(words)
	_state = _wrapped(box, "", Ui.DIM)
	var row := Ui.row(box, 8)
	for entry: Array in [["Keep playing", stay], ["Quit without feedback", main.close_game], ["Send and quit", _send]]:
		var b := Ui.button(row, entry[0], entry[1])
		b.custom_minimum_size = Vector2(150, 38)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 15)
		_buttons.append(b)
	_go = _buttons[2]


func _wrapped(parent: Node, text: String, shade: Color) -> Label:
	var l := Ui.label(parent, text, 14, shade)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 520
	return l


## Playing alone, the world waits.
func ask() -> void:
	_was_paused = main.paused
	main.paused = true
	move_to_front()  # clicks go by order, not by what is drawn on top
	visible = true
	_look()
	words.grab_focus()


func stay() -> void:
	visible = false
	main.paused = _was_paused
	words.release_focus()


func _look() -> void:
	var over := words.text.length() - Feedback.LONGEST
	_go.disabled = over > 0 or words.text.strip_edges() == ""
	_state.text = "%d letters too many" % over if over > 0 else "Your character is saved. A note goes to us over the internet, with your stats, where you are and the last lines of the log. No picture."


func _send() -> void:
	var note := {"id": Feedback.new_id(), "name": main.player().display_name.left(24), "words": words.text.strip_edges(), "facts": "Sent on the way out\n" + FeedbackWindow.facts(main).left(39000), "picture": PackedByteArray()}
	if not Feedback.write(note):
		_state.text = "It couldn't be saved. Is the disk full?"
		return
	for b: Button in [_buttons[0], _go]:
		b.disabled = true
	words.editable = false
	_state.text = "Sending..."
	main.mailbox.look_again()
	var end := Time.get_ticks_msec() + WAIT * 1000.0
	while Mailbox.address() != "" and note.id in Feedback.waiting() and Time.get_ticks_msec() < end:
		await get_tree().process_frame
	main.close_game()
