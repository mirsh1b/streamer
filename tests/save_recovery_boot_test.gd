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
	# A crash may leave a newer complete temporary file beside an older backup.
	# Repair must keep that newer snapshot as the fallback for a second failure.
	var interrupted_path: String = str(saves.call("slot_path",1))
	for fixture in [["", "invalid json"], [".bak", JSON.stringify({"player_name":"Probe1","elo":1100,"day":12})], [".tmp", JSON.stringify({"player_name":"Probe1","elo":1500,"day":13})]]:
		var handle := FileAccess.open(interrupted_path+str(fixture[0]),FileAccess.WRITE)
		if not require(handle!=null,"Interrupted save fixture write"):
			return
		handle.store_string(str(fixture[1]))
		handle.close()
	if not require(bool(saves.call("open_slot",1)),"Interrupted save recovery failed"):
		return
	if not require(int(saves.call("slot_info",1)["elo"])==1500,"Newer temporary snapshot was not recovered"):
		return
	var second_failure := FileAccess.open(interrupted_path,FileAccess.WRITE)
	if not require(second_failure!=null,"Second corruption fixture write"):
		return
	second_failure.store_string("second failure")
	second_failure.close()
	if not require(bool(saves.call("open_slot",1)),"Second recovery failed"):
		return
	var recovered_elo := int(saves.call("slot_info",1)["elo"])
	print("Interrupted save after second recovery: Elo ",recovered_elo," (expected 1500)")
	if not require(recovered_elo==1500,"Newer temporary snapshot lost from recovery backup"):
		return
	saves.call("leave_slot")
	var cleanup: DirAccess = DirAccess.open(folder)
	for filename in cleanup.get_files():
		cleanup.remove(filename)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(folder))
	print("PASS: independent save autoload, diagnostic logger and recovery for three slots")
	quit(0)
