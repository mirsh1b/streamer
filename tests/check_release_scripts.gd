extends SceneTree

# The editor import alone can return success while a lazy dependency fails to
# parse. Load the production graph without creating gameplay objects or saves.
func _initialize() -> void:
	var paths: Array[String] = []
	_collect("res://scripts",paths)
	paths.sort()
	var failures: Array[String] = []
	for path in paths:
		var script := ResourceLoader.load(path) as GDScript
		if script==null:
			failures.append(path)
	if not failures.is_empty() or paths.is_empty():
		push_error("Release script check failed: "+str(failures))
		quit(1)
		return
	print("PASS: production script graph: ",paths.size()," scripts loaded")
	quit(0)

func _collect(directory: String,paths: Array[String]) -> void:
	var access := DirAccess.open(directory)
	if access==null:
		return
	for name in access.get_files():
		if name.ends_with(".gd"):
			paths.append(directory.path_join(name))
	for name in access.get_directories():
		if not name.begins_with("."):
			_collect(directory.path_join(name),paths)
