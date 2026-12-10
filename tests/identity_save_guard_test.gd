extends SceneTree

# Can also exercise the exact existing disk backup helper in published PCKs.
# Full-source mode additionally checks the new SaveManager load/delete hooks.
var Guard: Script
var Save: Script
var Codec: Script
var checks := 0
var failures := 0
var calls := 0

func check(ok: bool, label: String) -> bool:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
	return ok

func fixture() -> Dictionary:
	return {"player_name":"IdentityDiskQA","elo":1550,"day":21,"faceit_players":[{"id":"npc_1200","name":"DiskNPC","elo":1800,"history":[]}],"faceit_accounts":{"account_schema_v5":true,"active":"main","own":{"main":{"name":"DiskQA","account_uid":"faceit_you_main","data":{}}},"npc":{}}}

func accepted() -> bool:
	calls+=1
	return true

func rejected() -> bool:
	calls+=1
	return false

func cleanup(path: String) -> void:
	var dir := DirAccess.open(path.get_base_dir())
	if dir==null: return
	for name in dir.get_files():
		if name.begins_with(path.get_file()): dir.remove(name)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var overlay := false
	var save_source := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--identity-overlay="):
			overlay=true
			if not check(ProjectSettings.load_resource_pack(arg.trim_prefix("--identity-overlay=")),"load identity overlay"): quit(1); return
		elif arg.begins_with("--identity-save-source="):
			save_source=arg.trim_prefix("--identity-save-source=")
	Guard=load("res://scripts/identity_save_guard.gd")
	Save=load("res://scripts/save_manager.gd")
	if not save_source.is_empty():
		var source := GDScript.new()
		source.source_code=FileAccess.get_file_as_string(save_source)
		if not check(source.reload()==OK and source.can_instantiate(),"compile exact candidate SaveManager source"): quit(1); return
		Save=source
	Codec=load("res://scripts/career_save_codec.gd")
	var c := fixture()
	check(Guard.call("protect",c,Callable(self,"rejected")) and calls==0,"ordinary fallback needs no extra backup")
	c["faceit_accounts"]["own"]["main"]["account_uid"]=123
	var before := c.duplicate(true)
	check(Guard.call("requires_backup",c),"explicit invalid UID detected before normalization")
	check(not Guard.call("protect",c,Callable(self,"rejected")) and calls==1,"failed backup prevents continuation")
	check(c==before,"failed backup leaves career untouched")
	check(Guard.call("protect",c,Callable(self,"accepted")) and calls==2,"successful backup allows existing normalization")
	check(c==before,"successful backup does not materialize or repair UID")
	check(not Guard.call("protect",c,Callable()),"missing backup callback fails closed")
	c["faceit_accounts"]["account_schema_v5"]=false
	check(Guard.call("protect",c,Callable(self,"rejected")) and calls==2,"pre-v5 uses existing backup policy")
	c=fixture()
	c["faceit_players"][0]["faceit_account_uid"]="faceit_you_main"
	check(Guard.call("requires_backup",c),"duplicate UID requires backup")
	c=fixture()
	c["faceit_accounts"]["own"]["main"].erase("account_uid")
	c["darknet_market"]={"history":{"1":{"uid":"faceit_you_main"}}}
	check(Guard.call("requires_backup",c),"ambiguous missing UID requires backup")
	c=fixture()
	c["darknet_service"]={"history":[null]}
	check(Guard.call("requires_backup",c),"damaged ledger requires backup")
	# The game backup helper uses the same primary/tmp/bak order as loading.
	var save=Save.new()
	root.add_child(save)
	var path := ProjectSettings.globalize_path("user://qa_identity_guard_%d.json"%Time.get_ticks_usec())
	var suffix: String=Guard.get_script_constant_map()["BACKUP_SUFFIX"]
	c=fixture()
	c["faceit_accounts"]["own"]["main"]["account_uid"]=123
	c["unknown_future"]="historical evidence ".repeat(90000)
	var raw := JSON.stringify(c)
	check(Codec.call("write_text",path,raw),"write original save with real codec")
	check(Codec.call("compressed",path),"compressed original")
	var sha := FileAccess.get_sha256(path)
	var parsed: Dictionary=save._read_recoverable(path)
	var backup := Callable(save,"_backup_before_migration").bind(path,suffix)
	check(Guard.call("protect",parsed,backup),"real SaveManager backup")
	check(FileAccess.get_sha256(path+suffix)==sha and FileAccess.get_sha256(path)==sha,"byte-exact backup and unchanged source")
	check(Codec.call("read_text",path+suffix)==raw,"compressed backup decodes exactly")
	check(Guard.call("protect",parsed,backup) and FileAccess.get_sha256(path+suffix)==sha,"one-time backup reused without overwrite")
	cleanup(path)
	check(Codec.call("write_text",path+".bak",raw),"create recovery source")
	var bad := FileAccess.open(path,FileAccess.WRITE)
	bad.store_string("broken primary")
	bad.close()
	parsed=save._read_recoverable(path)
	check(Guard.call("protect",parsed,backup),"protect recoverable backup source")
	check(FileAccess.get_sha256(path+suffix)==FileAccess.get_sha256(path+".bak"),"recoverable bytes preserved")
	cleanup(path)
	check(Codec.call("write_text",path,raw),"restore original fixture")
	bad=FileAccess.open(path+suffix,FileAccess.WRITE)
	bad.store_string("invalid old backup")
	bad.close()
	check(not Guard.call("protect",save._read_recoverable(path),backup),"corrupt existing migration backup blocks load")
	check(Codec.call("read_text",path)==raw,"original intact after backup failure")
	cleanup(path)
	if not overlay or not save_source.is_empty():
		# Full checkout tests load_career; mixed-PCK tests only the exact new hook.
		c=fixture()
		c["faceit_accounts"]["own"]["main"]["account_uid"]=123
		var directory := "user://qa_identity_slot_%d"%Time.get_ticks_usec()
		save.slot_directory=directory
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
		path=save.slot_path(2)
		save.save_path=path
		check(Codec.call("write_text",path,JSON.stringify(c)),"write fixture in actual slot")
		sha=FileAccess.get_sha256(path)
		if overlay:
			check(save._protect_identity_before_normalization(save._read_recoverable(path)),"exact production guard method")
		else:
			check(not save.load_career().is_empty(),"load through production guard")
		check(FileAccess.get_sha256(path+suffix)==sha,"production hook preserves raw bytes")
		check(save.delete_slot(2),"delete actual slot")
		check(not FileAccess.file_exists(path+suffix),"slot deletion removes identity backup")
		cleanup(ProjectSettings.globalize_path(path))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(directory))
	save.free()
	print("IDENTITY SAVE GUARD: ",checks," checks; ",failures," failures")
	quit(0 if failures==0 else 1)
