extends SceneTree
const Artifacts = preload("res://scripts/save_slot_artifacts.gd")

func _initialize() -> void:
	call_deferred("_run")

func _write(path: String, value: String) -> void:
	var file := FileAccess.open(path,FileAccess.WRITE)
	assert(file!=null)
	file.store_string(value)
	file.close()

func _run() -> void:
	var folder := ProjectSettings.globalize_path("user://slot_cleanup_%d"%Time.get_ticks_usec())
	assert(DirAccess.make_dir_recursive_absolute(folder)==OK)
	var path := folder.path_join("career_2.json")
	var neighbor := folder.path_join("career_3.json")
	var suffixes := [".pre_faceit_v5.bak",".pre_roles_v3.bak",".pre_age_v3.bak",".pre_identity_uid_v1.bak",".pre_loan_profile_v2.bak",".pre_darknet_indexes_v1.bak",".pre_boost_only.bak",".pre_compression.bak",".pre_combat_history_v1.bak",".pre_roster_1300.bak",".pre_roster_1155.bak",".pre_roster_latest.bak",".pre_roster_previous.bak",".pre_roster_latest.bak.tmp"]
	var removed := [".launcher-profile.json.tmp",".launcher-profile.json",".browser.json.tmp",".browser.json",".repair.tmp",".bak.tmp",".bak",".tmp",""]
	for suffix in suffixes:
		removed.append(suffix)
		removed.append(suffix+".tmp")
	for suffix in removed:
		_write(path+suffix,"old occupant")
		_write(neighbor+suffix,"untouched neighbor")
	for suffix in [".corrupt.1",".recovered.2",".previous.3",".pre_roster_note.txt"]:
		_write(path+suffix,"recovery evidence")
	var roster_files:=Artifacts.roster_backups(path,true)
	assert(roster_files.size()==8)
	assert(Artifacts.roster_backups(path).size()==4)
	for candidate in roster_files:
		assert(candidate.begins_with(path+".pre_roster_") and not candidate.ends_with(".txt"))
	assert(Artifacts.remove(path))
	for suffix in removed:
		assert(not FileAccess.file_exists(path+suffix),"Deleted slot retained "+suffix)
		assert(FileAccess.get_file_as_string(neighbor+suffix)=="untouched neighbor","Another career was changed")
	for suffix in [".corrupt.1",".recovered.2",".previous.3",".pre_roster_note.txt"]:
		assert(FileAccess.get_file_as_string(path+suffix)=="recovery evidence")
	assert(Artifacts.remove(path),"Repeated deletion must be harmless")
	_write(path,"new occupant")
	_write(path+".pre_age_v3.bak","new migration")
	assert(FileAccess.get_file_as_string(path+".pre_age_v3.bak")=="new migration")
	var dir := DirAccess.open(folder)
	for name in dir.get_files(): assert(dir.remove(name)==OK)
	assert(DirAccess.remove_absolute(folder)==OK)
	print("PASS: explicit slot cleanup, all migration backups, neighbor and recovery evidence")
	quit()
