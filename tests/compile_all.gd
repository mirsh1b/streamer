extends SceneTree

# No game-script preloads: a broken dependency must not hide the report.
func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var directory := DirAccess.open("res://scripts")
	if directory == null:
		push_error("Cannot access res://scripts")
		quit(1)
		return
	var failed := PackedStringArray()
	var checked := 0
	var names := directory.get_files()
	names.sort()
	for filename in names:
		if not filename.ends_with(".gd"):
			continue
		var path := "res://scripts/" + filename
		var script := ResourceLoader.load(path,"Script") as Script
		checked += 1
		if script == null or not script.can_instantiate():
			failed.append(path)
			print("COMPILE FAIL: ",path)
		else:
			print("COMPILE OK: ",path)
	print("COMPILE REPORT: ",checked," scripts; ",failed.size()," failed")
	if not failed.is_empty():
		print("\n".join(failed))
		quit(1)
	else:
		print("PASS: all production scripts loaded")
		quit(0)
