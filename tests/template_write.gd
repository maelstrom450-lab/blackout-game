extends SceneTree
## Rewrites the enemies of some ranks in data/sheets.json and data/breeds.json from data/monster_roles.json, line by line.
## godot --headless --path . -s res://tests/template_write.gd -- <folder with the original two files> <folder to write to> 9 10 11


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var ranks := Array(args.slice(2)).map(func(r: String) -> int: return int(r))
	var tier := ""
	var at := 0
	var lines := FileAccess.get_file_as_string(args[0] + "/sheets.json").split("\n")
	var changed := 0
	for i in lines.size():
		var head := lines[i].strip_edges()
		if head.ends_with(": ["):
			tier = head.get_slice("\"", 1)
			at = 0
		elif head.begins_with("{\"xp\"") and tier:
			if at in ranks and tier != "keeper" and not (tier == "stray" and at < 2):  # vermin is weaker than anybody who starts out
				lines[i] = _line(lines[i], at, tier)
				changed += 1
			at += 1
	_save(args[1] + "/sheets.json", lines)
	lines = FileAccess.get_file_as_string(args[0] + "/breeds.json").split("\n")
	for i in lines.size():
		var head := lines[i].strip_edges()
		var rank := head.get_slice("\"", 1)
		if head.begins_with("\"") and rank.is_valid_int() and not "as_is" in head and int(rank) in ranks and "{\"xp\"" in head:
			lines[i] = _line(lines[i], int(rank), "regular")
			changed += 1
	_save(args[1] + "/breeds.json", lines)
	print("CHANGED %d" % changed)
	quit()


func _line(line: String, rank: int, tier: String) -> String:
	var from := line.find("{\"xp\"")
	var to := line.rfind("}") + 1
	var old: Dictionary = JSON.parse_string(line.substr(from, to - from))
	return line.left(from) + _text(MonsterTemplate.sheet(old, rank, MonsterTemplate.role_of(old, tier))) + line.substr(to)


func _text(v: Variant) -> String:
	if v is Dictionary:
		return "{%s}" % ", ".join(v.keys().map(func(k: String) -> String: return "\"%s\": %s" % [k, _text(v[k])]))
	if v is Array:
		return "[%s]" % ", ".join(v.map(_text))
	return str(int(v)) if float(v) == floorf(float(v)) else str(v)


func _save(path: String, lines: PackedStringArray) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
