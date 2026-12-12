extends RefCounted

# Only explicit deletion of an inactive career may call this routine.
# Known one-time migration backups belong to that occupant, not the slot.
const MIGRATION_BACKUPS := [".pre_faceit_v5.bak", ".pre_roles_v3.bak", ".pre_age_v3.bak", ".pre_identity_uid_v1.bak", ".pre_loan_profile_v2.bak", ".pre_darknet_indexes_v1.bak", ".pre_boost_only.bak", ".pre_compression.bak", ".pre_combat_history_v1.bak"]

static func remove(absolute: String) -> bool:
	if absolute.is_empty(): return false
	var directory := DirAccess.open(absolute.get_base_dir())
	if directory!=null:
		var prefix := absolute.get_file()+".pre_roster_"
		for name in directory.get_files():
			if name.begins_with(prefix) and (name.ends_with(".bak") or name.ends_with(".bak.tmp")):
				if directory.remove(name)!=OK: return false
	for suffix in MIGRATION_BACKUPS:
		for ending in [".tmp",""]:
			var target: String = absolute+suffix+ending
			if FileAccess.file_exists(target) and DirAccess.remove_absolute(target)!=OK: return false
	# Keep corrupt/recovered evidence and all other slots. Remove primary last.
	for suffix in [".launcher-profile.json.tmp",".launcher-profile.json",".browser.json.tmp",".browser.json",".archive-index.json.tmp",".archive-index.json",".repair.tmp",".bak.tmp",".bak",".migration-older-tmp",".tmp",""]:
		var target := absolute+str(suffix)
		if FileAccess.file_exists(target) and DirAccess.remove_absolute(target)!=OK: return false
	return true
