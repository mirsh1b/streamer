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
	if not require(_legacy_schema_regression(),"Legacy schema ownership, weekly samples and unknown fields"):
		return
	if not require(_weekend_rooms_regression(),"All 48 valid active weekend rooms survive reload"):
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
	# A valid older primary must not mask a complete interrupted checkpoint.
	var old_primary := FileAccess.open(interrupted_path,FileAccess.WRITE)
	old_primary.store_string(JSON.stringify({"player_name":"Probe1","elo":1500,"day":13}))
	old_primary.close()
	var newest := FileAccess.open(interrupted_path+".tmp",FileAccess.WRITE)
	var exact := JSON.stringify({"player_name":"Probe1","elo":1600,"day":14,"unknown":{"nested":[1,2,3]}},"  ")+"\n"
	newest.store_string(exact)
	newest.close()
	if not require(int(saves.call("slot_info",1)["elo"])==1600,"Valid older primary masked pending checkpoint"): return
	if not require(bool(saves.call("open_slot",1)),"Valid-primary recovery failed"): return
	if not require(int(saves.call("_read",interrupted_path)["elo"])==1600,"Pending checkpoint was not promoted"): return
	if not require(FileAccess.get_file_as_string(interrupted_path)==exact,"Recovery must preserve the exact source bytes"): return
	if not require(FileAccess.get_file_as_string(interrupted_path+".bak")==exact,"Recovery fallback must preserve the newest bytes"): return
	saves.call("leave_slot")
	var cleanup: DirAccess = DirAccess.open(folder)
	for filename in cleanup.get_files():
		cleanup.remove(filename)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(folder))
	print("PASS: independent save autoload, diagnostic logger and recovery for three slots")
	quit(0)

func _legacy_schema_regression() -> bool:
	var schema := load("res://scripts/save_schema.gd") as Script
	var history := load("res://scripts/npc_career_history.gd") as Script
	var legacy := {"player_name":"Старый сейв","elo":1550,"day":730,"matches":42,"future_field":{"keep":[1,2,3]},"player_mail":{"messages":[]},"faceit_players":[{"id":"npc_0001","name":"Probe","elo":2000,"skill":80.0,"career_chronicle":{"version":1,"since":1,"samples":[[1,1900,780],[8,2000,800]],"wages":140,"prizes":50}}]}
	var original := legacy.duplicate(true)
	var copied: Dictionary = schema.call("normalize",legacy)
	var owned_input := legacy.duplicate(true)
	var owned: Dictionary = schema.call("normalize",owned_input,true)
	if legacy!=original or not is_same(owned_input,owned) or JSON.stringify(copied)!=JSON.stringify(owned):
		return false
	if owned["future_field"]!=original["future_field"] or owned["elo"]!=1550 or owned["day"]!=730 or owned["matches"]!=42:
		return false
	var npc: Dictionary = owned["faceit_players"][0]
	if not npc["career_chronicle"]["samples"] is PackedInt32Array or npc["career_chronicle"]["samples"].size()!=6:
		return false
	var roundtrip: Dictionary = schema.call("normalize",JSON.parse_string(JSON.stringify(owned)),true)
	var report: Dictionary = history.call("report",roundtrip,roundtrip["faceit_players"][0])
	return report["samples"].size()==3 and report["wages"]==140 and report["prizes"]==50 and roundtrip["future_field"]==JSON.parse_string(JSON.stringify(original["future_field"]))

func _weekend_rooms_regression() -> bool:
	var schema := load("res://scripts/save_schema.gd") as Script
	var rooms: Array=[]
	for i in range(48):
		var lobby := {"ours":[],"theirs":[],"map":"MIRAGE","our_avg":1200.0,"enemy_avg":1200.0}
		for j in range(10):
			var id := "npc_%04d"%(i*10+j)
			lobby["ours" if j<5 else "theirs"].append({"id":id,"name":id,"elo":1200,"skill":45.0})
		rooms.append({"id":str(i+1),"seed":i+1,"rounds":i%13,"lobby":lobby,"finished":false})
	var expected: Array=rooms.duplicate(true)
	var restored: Dictionary=schema.call("normalize_live",JSON.parse_string(JSON.stringify({"active":rooms,"recent":[],"serial":0,"carry":0,"last_spawn":0})))
	return restored["active"]==JSON.parse_string(JSON.stringify(expected)) and int(restored["serial"])==48
