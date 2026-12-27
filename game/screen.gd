class_name Screen
## Window or full screen, remembered on this computer next to the sound settings.


static func is_full() -> bool:
	return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN


static func toggle(tree: SceneTree) -> void:
	var full := not is_full()
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if full else DisplayServer.WINDOW_MODE_MAXIMIZED)
	var file := ConfigFile.new()
	file.load(Sounds.settings)
	file.set_value("view", "full", full)
	file.save(Sounds.settings)
	tree.call_group("screen_buttons", "set_text", _title(full))


## Only the packaged game remembers. Tests stay in the window they were given.
static func restore() -> void:
	DisplayServer.window_set_title("Blackout")
	if not FileAccess.file_exists("res://data/build.json"):
		return
	var file := ConfigFile.new()
	file.load(Sounds.settings)
	if file.get_value("view", "full", false) == true and not is_full():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


static func _title(full: bool) -> String:
	return "Full screen: on (F11)" if full else "Full screen: off (F11)"


static func button(parent: Node) -> Button:
	var b := Ui.button(parent, _title(is_full()), func() -> void: toggle(parent.get_tree()))
	b.add_to_group("screen_buttons")
	return b