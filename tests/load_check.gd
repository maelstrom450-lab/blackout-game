extends SceneTree
## Loads every script once, so a typo is reported in seconds instead of by every test group.


func _init() -> void:
	var broken := 0
	for folder in ["rules", "sim", "game", "tests"]:
		for file in DirAccess.get_files_at("res://" + folder):
			if file.ends_with(".gd") and file != "load_check.gd":
				var script := load("res://%s/%s" % [folder, file]) as GDScript
				if script == null or not script.can_instantiate():
					broken += 1
					print("Does not load: %s/%s" % [folder, file])
	print("ALL SCRIPTS LOAD" if broken == 0 else "%d scripts are broken" % broken)
	quit(1 if broken else 0)
