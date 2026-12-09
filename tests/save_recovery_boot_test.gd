extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func require(ok: bool, message: String) -> bool:
	if not ok:
		push_error(message)
		quit(1)
	return ok

func _run() -> void:
	var saves: Node = root.get_node_or_null("SaveManager")
	if not require(saves!=null and saves.has_method("slot_info"),"SaveManager autoload unavailable"):
		return
	var health: Node = root.get_node_or_null("StartupHealth")
	if not require(health!=null and health.has_method("details"),"Independent startup logger unavailable"):
		return
	var folder: String = "user://isolated_recovery_%d" % Time.get_ticks_usec()
	saves.set("slot_directory",folder)
	saves.set("legacy_path",folder.path_join("legacy.json"))
	if not require(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))==OK,"Fixture directory"):
		return
	for slot in range(1,4):
		var path: String = str(saves.call("slot_path",slot))
		var file: FileAccess = FileAccess.open(path,FileAccess.WRITE)
		if not require(file!=null,"Fixture write"):
			return
		file.store_string(JSON.stringify({"player_name":"Probe%d"%slot,"elo":1000+slot,"day":12,"future_field":"keep"}))
		file.close()
		if not require(bool(saves.call("open_slot",slot)),"Slot open"):
			return
		if not require(int(saves.call("slot_info",slot)["elo"])==1000+slot,"Slot isolation"):
			return
		if not require(bool(saves.call("save_career",{"player_name":"Probe%d"%slot,"elo":2000+slot,"day":13})),"Fixture backup"):
			return
		var broken: FileAccess = FileAccess.open(path,FileAccess.WRITE)
		if not require(broken!=null,"Fixture corruption"):
			return
		broken.store_string("invalid json")
		broken.close()
		if not require(bool(saves.call("open_slot",slot)),"Backup recovery failed"):
			return
		if not require(int(saves.call("slot_info",slot)["elo"])==1000+slot,"Backup Elo lost"):
			return
		var directory: DirAccess = DirAccess.open(folder)
		var retained: bool = false
		for filename in directory.get_files():
			if filename.begins_with("career_%d.json.corrupt."%slot):
				retained=true
		if not require(retained and FileAccess.file_exists(path+".bak"),"Original damaged file or backup was removed"):
			return
	saves.call("leave_slot")
	var cleanup: DirAccess = DirAccess.open(folder)
	for filename in cleanup.get_files():
		cleanup.remove(filename)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(folder))
	print("PASS: independent save autoload, diagnostic logger and recovery for three slots")
	quit(0)
