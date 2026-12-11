extends Node

const Portraits = preload("res://scripts/player_portraits.gd")

signal save_finished(path: String, success: bool)
const RETRY_DELAY_MS := 3000
const Codec = preload("res://scripts/career_save_codec.gd")
# Pure runtime guard; no gameplay dependency or disk schema migration.
const IdentityCheckpoint = preload("res://scripts/identity_checkpoint.gd")
const SlotArtifacts = preload("res://scripts/save_slot_artifacts.gd")
var _failed_saves: Dictionary = {}

# No gameplay preloads: the save browser must survive failed career compilation.
const DATA_PATH := "res://scripts/game_data.gd"
const ACCOUNTS_PATH := "res://scripts/faceit_accounts.gd"
const SCHEMA_PATH := "res://scripts/save_schema.gd"
const ROSTER_PATH := "res://scripts/russian_streamers.gd"
const SAVE_PATH := "user://next_round_career.json"
const SLOT_COUNT := 3
var save_path: String = SAVE_PATH
var slot_directory := "user://careers"
var legacy_path := SAVE_PATH
var active_slot := 0
var _slot_summary_cache: Dictionary = {}
var _autosave_thread := Thread.new()
var _autosave_path := ""
var _pending_social_snapshot: Dictionary = {}
var _pending_social_path := ""
# Accessed only by the serialized disk writer (explicit writes join first).
# Never trust size or mtime: compare the full digest with previously parsed bytes.
var _verified_primary_digests: Dictionary = {}
# Only the completed world prehistory is immutable. Never share live profiles,
# match ledgers, social state or any other mutable career branch with the writer.
var _frozen_prehistory: Dictionary = {}


func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	return _parse_save(Codec.read_text(path))


func _parse_save(serialized: String) -> Dictionary:
	if serialized.is_empty():
		return {}
	var parser := JSON.new()
	var status := parser.parse(serialized)
	if status != OK or not parser.data is Dictionary:
		return {}
	var parsed: Dictionary = parser.data
	if not _readable(parsed):
		return {}
	return parsed


# A .tmp is written before the primary is replaced. Equal timestamps are
# possible on coarse filesystems; in that case the pending write wins.
func _temp_is_newer(path: String) -> bool:
	return FileAccess.file_exists(path+".tmp") and (not FileAccess.file_exists(path) or FileAccess.get_modified_time(path+".tmp")>=FileAccess.get_modified_time(path))

func _recovery_source(path: String) -> Dictionary:
	if _temp_is_newer(path):
		var pending := _read(path+".tmp")
		if not pending.is_empty(): return {"path":path+".tmp","data":pending}
	var primary := _read(path)
	if not primary.is_empty(): return {"path":path,"data":primary}
	if not _temp_is_newer(path):
		var pending := _read(path+".tmp")
		if not pending.is_empty(): return {"path":path+".tmp","data":pending}
	var backup := _read(path+".bak")
	return {} if backup.is_empty() else {"path":path+".bak","data":backup}

func _read_recoverable(path: String) -> Dictionary:
	return _recovery_source(path).get("data",{})


func _readable(value: Dictionary) -> bool:
	return value.get("player_name") is String and not str(value["player_name"]).strip_edges().is_empty() and (value.get("elo") is int or value.get("elo") is float) and is_finite(float(value["elo"]))

func _dependency(path: String) -> Script:
	var script: Script = ResourceLoader.load(path,"Script") as Script
	if script == null or not script.can_instantiate():
		push_error("SaveManager dependency failed: "+path)
		return null
	return script

func _with_defaults(parsed: Dictionary) -> Dictionary:
	var schema: Script = _dependency(SCHEMA_PATH)
	if schema == null:
		return {}
	var restored: Variant = schema.call("normalize",parsed,true)
	return restored if restored is Dictionary and _readable(restored) else {}

func _new_career() -> Dictionary:
	var data: Script = _dependency(DATA_PATH)
	if data == null:
		return {}
	var fresh: Variant = data.call("fresh_career")
	return fresh if fresh is Dictionary and _readable(fresh) else {}

func load_career() -> Dictionary:
	_finish_autosave(true)
	var parsed := _read_recoverable(save_path)
	if parsed.is_empty() and (active_slot > 0 or FileAccess.file_exists(save_path) or FileAccess.file_exists(save_path + ".bak") or FileAccess.file_exists(save_path + ".tmp")):
		push_warning("Selected career is unreadable: " + save_path)
		return {}
	# Keep a one-time pre-migration snapshot outside the rotating .bak.
	# Use the same recovery order as _read_recoverable and preserve exact bytes.
	var account_state: Variant = parsed.get("faceit_accounts", {})
	var migrated := account_state is Dictionary and bool(account_state.get("account_schema_v5", false))
	if not parsed.is_empty() and not migrated:
		if not _backup_before_faceit_v5(save_path):
			push_error("Cannot protect original career before FACEIT account migration: " + save_path)
			return {}
	# Role audit also needs a durable snapshot for careers already on account v5.
	if not parsed.is_empty() and not bool(parsed.get("reference_roles_v3",false)):
		if not _backup_before_migration(save_path,".pre_roles_v3.bak"):
			push_error("Cannot protect original career before NPC role migration: " + save_path)
			return {}
	# Preserve the original career before the controller-neutral age migration.
	var development: Variant=parsed.get("development",{})
	if not parsed.is_empty() and (not development is Dictionary or int(development.get("age_model_version",0))<3):
		if not _backup_before_migration(save_path,".pre_age_v3.bak"):
			push_error("Cannot protect original career before age model migration: "+save_path)
			return {}
	# Keep exact pre-expansion bytes for each catalog size, including future
	# additions. Do this before normalization can touch the saved NPC records.
	if not parsed.is_empty():
		var roster := _dependency(ROSTER_PATH)
		if roster==null: return {}
		var total := int(roster.get_script_constant_map().get("TOTAL",0))
		var players: Variant=parsed.get("faceit_players",[])
		if total>0 and (not players is Array or players.size()!=total or not bool(parsed.get("population_schema_v4",false))):
			if not _backup_before_migration(save_path,".pre_roster_%d.bak"%total):
				push_error("Cannot protect original career before NPC catalog migration: "+save_path)
				return {}
	# Preserve raw v5 identity evidence before normalization overwrites invalid
	# fields or drops damaged records. No UID migration is performed here.
	if not parsed.is_empty() and migrated and not _protect_identity_before_normalization(parsed):
		return {}
	var restored := _with_defaults(parsed)
	if restored.is_empty(): return {}
	var services=load("res://scripts/darknet_service.gd")
	if services!=null and services.has_legacy_loan_profiles(restored):
		if not _backup_before_migration(save_path,".pre_loan_profile_v2.bak"):
			push_error("Cannot protect original career before loan profile migration: "+save_path)
			return {}
		services.repair_legacy_loan_profiles(restored)
	if services!=null and services.has_removed_services(restored):
		if not _backup_before_migration(save_path,".pre_boost_only.bak"):
			push_error("Cannot protect original career before DARKNET migration: "+save_path)
			return {}
		services.retire_removed_services(restored,int(restored.get("day",1)))
	_prepare_prehistory(restored)
	return restored


func _protect_identity_before_normalization(parsed: Dictionary) -> bool:
	var identity_guard := _dependency("res://scripts/identity_save_guard.gd")
	if identity_guard==null: return false
	var suffix := str(identity_guard.get_script_constant_map()["BACKUP_SUFFIX"])
	if not bool(identity_guard.call("protect",parsed,Callable(self,"_backup_before_migration").bind(save_path,suffix))):
		push_error("Cannot protect original career before identity normalization: "+save_path)
		return false
	return true


func _backup_before_faceit_v5(path: String) -> bool:
	return _backup_before_migration(path,".pre_faceit_v5.bak")


func _backup_before_migration(path: String, backup_suffix: String) -> bool:
	var absolute := ProjectSettings.globalize_path(path)
	var backup := absolute + backup_suffix
	if FileAccess.file_exists(backup):
		return not _read(backup).is_empty()
	var selected := _recovery_source(absolute)
	if selected.is_empty(): return false
	var source: String = selected["path"]
	selected.clear()
	var temp := backup+".tmp"
	if DirAccess.copy_absolute(source,temp)!=OK: return false
	var digest := FileAccess.get_sha256(source)
	if digest.is_empty() or digest!=FileAccess.get_sha256(temp):
		DirAccess.remove_absolute(temp)
		return false
	return DirAccess.rename_absolute(temp,backup)==OK


func _write(path: String, career: Dictionary) -> bool:
	if IdentityCheckpoint.blocked(career): return false
	_finish_autosave(true)
	_slot_summary_cache.erase(path)
	var saved := _write_disk(ProjectSettings.globalize_path(path),career)
	_record_save_result(path,saved)
	return saved


# Worker receives an owned snapshot and absolute path. No scene-tree access,
# cache mutations or access to the live career from this function.
func _write_disk(absolute: String, career: Dictionary) -> bool:
	if IdentityCheckpoint.blocked(career) or not _readable(career): return false
	if DirAccess.make_dir_recursive_absolute(absolute.get_base_dir()) != OK:
		return false
	var temp := absolute + ".tmp"
	var backup := absolute + ".bak"
	# If the primary is invalid, recovery prefers a complete temporary snapshot.
	# Promote it even when an older backup exists before reusing the temp path.
	var primary_exists := FileAccess.file_exists(absolute)
	var primary_valid := false
	if primary_exists:
		var known := str(_verified_primary_digests.get(absolute,""))
		primary_valid = not known.is_empty() and FileAccess.get_sha256(absolute)==known
		if not primary_valid:
			primary_valid = not _read(absolute).is_empty()
	# Do not overwrite a newer verified interrupted write with a fresh temp.
	# Keep it as a fallback even if the next checkpoint fails before commit.
	if (not primary_valid or _temp_is_newer(absolute)) and not _read(temp).is_empty():
		if primary_valid:
			var pending_stage := backup+".tmp"
			var pending_digest := FileAccess.get_sha256(temp)
			if pending_digest.is_empty() or DirAccess.copy_absolute(temp,pending_stage)!=OK or FileAccess.get_sha256(pending_stage)!=pending_digest or DirAccess.rename_absolute(pending_stage,backup)!=OK:
				DirAccess.remove_absolute(pending_stage)
				return false
			# Atomic replacement: if the OS refuses, leave both originals intact.
			if DirAccess.rename_absolute(temp,absolute)!=OK: return false
			_verified_primary_digests[absolute]=pending_digest
		elif DirAccess.rename_absolute(temp,backup)!=OK:
			return false
	var serialized := JSON.stringify(career)
	var expected_digest := serialized.sha256_text()
	var written := Codec.write_text(temp,serialized)
	serialized = ""
	if not written:
		DirAccess.remove_absolute(temp)
		return false
	# The writer owns a readable dictionary and Godot generated the JSON.
	# Verify exact bytes from disk, including the compressed header and digest,
	# without allocating a second parsed world or a second UTF-32 String.
	if not Codec.verify_digest(temp,expected_digest):
		DirAccess.remove_absolute(temp)
		return false
	# Preserve the last uncompressed career once so an older build or recovery
	# utility can still access it. Rotation only touches the normal .bak.
	if primary_valid and Codec.compressed(temp) and not Codec.compressed(absolute):
		var legacy := absolute + ".pre_compression.bak"
		if not FileAccess.file_exists(legacy):
			var copy := legacy + ".tmp"
			if DirAccess.copy_absolute(absolute,copy)!=OK or FileAccess.get_sha256(absolute)!=FileAccess.get_sha256(copy) or DirAccess.rename_absolute(copy,legacy)!=OK:
				DirAccess.remove_absolute(copy)
				DirAccess.remove_absolute(temp)
				return false
	# Keep the last valid save even if the primary was corrupted.
	if primary_exists:
		if primary_valid:
			# Copy into a separate file first. A full disk/interrupted copy
			# must never truncate the last valid backup in place.
			var backup_stage := backup+".tmp"
			var primary_digest := FileAccess.get_sha256(absolute)
			if primary_digest.is_empty() or DirAccess.copy_absolute(absolute,backup_stage)!=OK or FileAccess.get_sha256(backup_stage)!=primary_digest or DirAccess.rename_absolute(backup_stage,backup)!=OK:
				DirAccess.remove_absolute(backup_stage)
				DirAccess.remove_absolute(temp)
				return false
		if not primary_valid:
			var quarantine: String = absolute + ".corrupt." + str(Time.get_ticks_usec())
			if DirAccess.copy_absolute(absolute,quarantine) != OK:
				return false
		if DirAccess.remove_absolute(absolute) != OK:
			DirAccess.remove_absolute(temp)
			return false
	if DirAccess.rename_absolute(temp, absolute) != OK:
		# Keep the verified temp for recovery. In particular do not copy
		# over an intact primary after a failed Windows replacement.
		return false
	_verified_primary_digests[absolute] = FileAccess.get_sha256(absolute)
	return true


# Freeze the completed historical archive once on the main thread. All nested
# containers become read-only; scalar and packed values retain value semantics.
# Collect first, so an unexpected mutable Variant in a legacy archive falls
# back to the ordinary deep copy without partially freezing the source.
func _collect_prehistory_containers(value: Variant, containers: Array, depth: int) -> bool:
	if depth>32: return false
	containers.append(value)
	if value is Dictionary:
		for key in value:
			if not key is String and not key is int: return false
			var child: Variant = value[key]
			if child is Dictionary or child is Array:
				if not _collect_prehistory_containers(child,containers,depth+1): return false
			elif typeof(child)>TYPE_STRING: return false
	else:
		for child in value:
			if child is Dictionary or child is Array:
				if not _collect_prehistory_containers(child,containers,depth+1): return false
			elif typeof(child)>TYPE_STRING: return false
	return true

func _prepare_prehistory(career: Dictionary) -> void:
	var archive: Variant = career.get("world_prehistory",{})
	if not archive is Dictionary or archive.is_empty():
		_frozen_prehistory = {}
		return
	if is_same(archive,_frozen_prehistory): return
	_frozen_prehistory = {}
	# Only the complete archive is write-once. Unknown/partial formats remain
	# on the existing deep-snapshot path.
	var count: Variant = archive.get("match_count",-1)
	if not (count is int or count is float) or not is_finite(float(count)): return
	if not archive.get("maps") is Array or float(count)!=float(archive["maps"].size()): return
	var containers: Array = []
	if not _collect_prehistory_containers(archive,containers,0): return
	for container in containers:
		container.make_read_only()
	_frozen_prehistory = archive

func _career_snapshot(career: Dictionary) -> Dictionary:
	_prepare_prehistory(career)
	if _frozen_prehistory.is_empty(): return career.duplicate(true)
	# A shallow root copy retains key order. Detach just the frozen archive
	# before deep-copying the rest, then restore the exact original bytes.
	var snapshot := career.duplicate()
	snapshot["world_prehistory"] = {}
	snapshot = snapshot.duplicate(true)
	snapshot["world_prehistory"] = _frozen_prehistory
	return snapshot

# Nonblocking periodic save; explicit saves and slot changes still join first.
# There is at most one writer and a busy writer never queues stale snapshots.
func queue_autosave(career: Dictionary) -> bool:
	if IdentityCheckpoint.blocked(career): return false
	if not _readable(career):
		return false
	_finish_autosave(false)
	if _autosave_thread.is_started() or (has_save_failure() and not retry_due()):
		return false
	return _start_autosave(save_path,_career_snapshot(career))

# Social clicks must not wait for disk I/O. Keep only the newest owned
# snapshot while a write is in flight; slot switches and explicit saves drain it.
func queue_social_save(career: Dictionary) -> bool:
	if IdentityCheckpoint.blocked(career): return false
	if not _readable(career):
		return false
	_finish_autosave(false)
	var snapshot: Dictionary = _career_snapshot(career)
	if _autosave_thread.is_started():
		_pending_social_snapshot = snapshot
		_pending_social_path = save_path
		return true
	return _start_autosave(save_path,snapshot)

func has_save_failure() -> bool:
	return _failed_saves.has(save_path)

func retry_due() -> bool:
	return has_save_failure() and not _autosave_thread.is_started() and Time.get_ticks_msec() >= int(_failed_saves[save_path])

func _record_save_result(path: String, success: bool) -> void:
	if success:
		_failed_saves.erase(path)
	else:
		_failed_saves[path] = Time.get_ticks_msec() + RETRY_DELAY_MS
	save_finished.emit(path,success)

func _start_autosave(path: String, snapshot: Dictionary) -> bool:
	_autosave_path = path
	_slot_summary_cache.erase(path)
	var absolute := ProjectSettings.globalize_path(path)
	var error := _autosave_thread.start(Callable(self,"_write_disk").bind(absolute,snapshot),Thread.PRIORITY_LOW)
	if error!=OK:
		_record_save_result(path,false)
		_autosave_path = ""
		return false
	return true

func _finish_autosave(wait: bool) -> bool:
	if _autosave_thread.is_started() and not wait and _autosave_thread.is_alive():
		return false
	var saved := true
	if _autosave_thread.is_started():
		saved = bool(_autosave_thread.wait_to_finish())
		_slot_summary_cache.erase(_autosave_path)
		if not saved:
			push_warning("Background career save failed: "+_autosave_path)
		var completed_path := _autosave_path
		_autosave_path = ""
		_record_save_result(completed_path,saved)
	if not _pending_social_snapshot.is_empty():
		var pending := _pending_social_snapshot
		var path := _pending_social_path
		_pending_social_snapshot = {}
		_pending_social_path = ""
		if not _start_autosave(path,pending):
			# Thread startup failure is exceptional; preserve the latest snapshot.
			var pending_saved := _write_disk(ProjectSettings.globalize_path(path),pending)
			_record_save_result(path,pending_saved)
			saved = pending_saved and saved
		elif wait:
			saved = _finish_autosave(true) and saved
	return saved

# Await the latest queued checkpoint without freezing input. Explicit slot
# switches and transactional operations retain their synchronous semantics.
func flush_queued_saves() -> bool:
	while _autosave_thread.is_started() or not _pending_social_snapshot.is_empty():
		_finish_autosave(false)
		if _autosave_thread.is_started() or not _pending_social_snapshot.is_empty():
			await get_tree().process_frame
	return not has_save_failure()


func _process(_delta: float) -> void:
	_finish_autosave(false)

func _exit_tree() -> void:
	_finish_autosave(true)

# Ordinary actions mutate the live career; only the periodic checkpoint and
# explicit session exit write it to disk. Transaction callbacks validate the
# in-memory state without creating another snapshot or touching the filesystem.
func stage_career(career: Dictionary) -> bool:
	return _readable(career)


func save_career(career: Dictionary) -> bool:
	if IdentityCheckpoint.blocked(career): return false
	if not _readable(career):
		return false
	var saved := _write(save_path, career)
	if not saved:
		push_warning("Career save failed: " + save_path)
	return saved


func reset_career() -> Dictionary:
	var fresh: Dictionary = _new_career()
	if fresh.is_empty():
		return {}
	return fresh if save_career(fresh) else {}


func slot_path(slot: int) -> String:
	return slot_directory.path_join("career_%d.json" % slot) if slot >= 1 and slot <= SLOT_COUNT else ""


func valid_name(nickname: String) -> bool:
	var value := nickname.strip_edges()
	if value.length() < 2 or value.length() > 20:
		return false
	for i in range(value.length()):
		var code := value.unicode_at(i)
		if code < 32 or code == 127 or code in [0x2028, 0x2029, 0x202e, 0x202d]:
			return false
	return true


func migrate_legacy() -> void:
	_finish_autosave(true)
	var marker := slot_directory.path_join(".legacy_imported")
	if FileAccess.file_exists(marker):
		return
	var legacy := _read_recoverable(legacy_path)
	if legacy.is_empty():
		return
	if slot_info(1).get("occupied", false):
		return
	if not _write(slot_path(1), legacy):
		return
	var file := FileAccess.open(marker, FileAccess.WRITE)
	if file != null:
		file.store_string("1")
		file.close()


func _slot_signature(path: String) -> String:
	var parts := PackedStringArray()
	for suffix in ["", ".bak", ".tmp"]:
		var file_path: String = path + str(suffix)
		if not FileAccess.file_exists(file_path):
			parts.append("-")
			continue
		var file := FileAccess.open(file_path,FileAccess.READ)
		if file == null:
			parts.append("?")
			continue
		parts.append("%d:%d" % [FileAccess.get_modified_time(file_path),file.get_length()])
		file.close()
	return "|".join(parts)

func slot_info(slot: int) -> Dictionary:
	_finish_autosave(true)
	var path := slot_path(slot)
	if path.is_empty():
		return {}
	var signature := _slot_signature(path)
	var cached: Dictionary = _slot_summary_cache.get(path,{})
	if cached.get("signature","") == signature and cached.get("info") is Dictionary:
		var cached_info: Dictionary = cached["info"]
		return cached_info.duplicate()
	var parsed := _read_recoverable(path)
	var exists := FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak") or FileAccess.file_exists(path + ".tmp")
	var info := {"slot":slot,"occupied":exists,"damaged":exists}
	if not parsed.is_empty():
		var modified := 0
		for suffix in ["",".bak",".tmp"]:
			if FileAccess.file_exists(path+suffix):
				modified = maxi(modified,FileAccess.get_modified_time(path+suffix))
		info = {"slot": slot, "occupied": true, "damaged": false, "name": str(parsed.get("player_name", "ROOKIE")), "elo": int(parsed.get("elo", 650)), "day": int(parsed["day"]) if parsed.get("day") is int or parsed.get("day") is float else 1, "matches": int(parsed["matches"]) if parsed.get("matches") is int or parsed.get("matches") is float else 0, "modified": modified}
	if not parsed.is_empty():
		info["player_portrait"] = Portraits.choice(parsed)
	_slot_summary_cache[path] = {"signature":signature,"info":info.duplicate()}
	return info


func set_slot_portrait(slot: int, index: int) -> bool:
	if not Portraits.valid(index) or Portraits.texture(index) == null: return false
	_finish_autosave(true)
	var path := slot_path(slot)
	if path.is_empty(): return false
	var parsed := _read_recoverable(path)
	if parsed.is_empty(): return false
	parsed["player_portrait"] = index
	return _write(path, parsed)


func latest_slot() -> int:
	var latest := 0
	var modified := -1
	for slot in range(1, SLOT_COUNT + 1):
		var info := slot_info(slot)
		if bool(info.get("occupied", false)) and not bool(info.get("damaged", false)) and int(info.get("modified", 0)) > modified:
			latest = slot
			modified = int(info["modified"])
	return latest


func open_slot(slot: int) -> bool:
	var info := slot_info(slot)
	if not bool(info.get("occupied", false)) or bool(info.get("damaged", false)):
		return false
	var path := slot_path(slot)
	if (_temp_is_newer(path) or _read(path).is_empty()) and not repair_slot(slot):
		push_warning("Save recovery could not write primary; using recovery source.")
	_frozen_prehistory = {}
	active_slot = slot
	save_path = slot_path(slot)
	return true


# These methods are main-thread only. The worker receives only the
# newly allocated dictionary, and hands it back before any slot write.
func prepare_new_slot(slot: int, nickname: String, role: String = "ENTRY") -> Dictionary:
	var path := slot_path(slot)
	if path.is_empty() or not valid_name(nickname) or bool(slot_info(slot).get("occupied", false)):
		return {}
	var fresh: Dictionary = _new_career()
	if fresh.is_empty():
		return {}
	fresh["player_name"] = nickname.strip_edges()
	var choice: Script = _dependency("res://scripts/role_choice.gd")
	if choice == null or not bool(choice.call("choose",fresh,role)):
		return {}
	var accounts: Script = _dependency(ACCOUNTS_PATH)
	if accounts == null:
		return {}
	var state: Variant = accounts.call("state",fresh)
	return fresh if state is Dictionary and not state.is_empty() else {}

func create_slot(slot: int, nickname: String, role: String = "ENTRY") -> bool:
	var fresh := prepare_new_slot(slot, nickname, role)
	if fresh.is_empty():
		return false
	var world_script: Script = _dependency("res://scripts/faceit_world.gd")
	if world_script == null:
		return false
	var task_script:=_dependency("res://scripts/world_generation_task.gd")
	if task_script==null: return false
	var generated: Variant=task_script.call("generate_new",world_script,fresh)
	return generated is Dictionary and not generated.is_empty() and commit_new_slot(slot,generated)

func _prepare_slot_commit(slot: int, fresh: Dictionary) -> bool:
	var path := slot_path(slot)
	if path.is_empty() or fresh.is_empty() or not valid_name(str(fresh.get("player_name", ""))) or bool(slot_info(slot).get("occupied", false)):
		return false
	if bool(fresh.get("_world_generation_active",false)) or fresh.get("world_prehistory", {}).is_empty():
		push_error("Initial match history could not be generated; no slot was written.")
		return false
	for suffix in [".browser.json.tmp", ".browser.json"]:
		var stale := ProjectSettings.globalize_path(path + suffix)
		if FileAccess.file_exists(stale) and DirAccess.remove_absolute(stale) != OK:
			return false
	return true

func commit_new_slot(slot: int, fresh: Dictionary) -> bool:
	if not _prepare_slot_commit(slot,fresh): return false
	if not _write(slot_path(slot),fresh): return false
	return open_slot(slot)

# The generation task has joined, and this dictionary is privately owned by
# the loading screen. The normal verified disk writer is safe to use without
# copying the entire history. Keep the menu locked until the write completes.
func commit_new_slot_cooperative(slot: int, fresh: Dictionary) -> bool:
	if not _prepare_slot_commit(slot,fresh): return false
	var path := slot_path(slot)
	_finish_autosave(true)
	if not _start_autosave(path,fresh): return false
	while _autosave_thread.is_started():
		await get_tree().process_frame
		_finish_autosave(false)
	if _failed_saves.has(path): return false
	# _write_disk already verified the full serialized save before its atomic
	# replacement. No need to parse the same large archive twice on the UI.
	_frozen_prehistory = {}
	active_slot = slot
	save_path = path
	return true


func delete_slot(slot: int) -> bool:
	_finish_autosave(true)
	var path := slot_path(slot)
	if path.is_empty() or active_slot == slot:
		return false
	_failed_saves.erase(path)
	_slot_summary_cache.erase(path)
	# Mark migration before deleting slot 1 so the untouched legacy file cannot resurrect it.
	if slot == 1 and not _read_recoverable(legacy_path).is_empty():
		var marker := slot_directory.path_join(".legacy_imported")
		if not FileAccess.file_exists(marker):
			var file := FileAccess.open(marker, FileAccess.WRITE)
			if file == null:
				return false
			file.store_string("1")
			file.close()
	# Explicit deletion must never leave a previous occupant's migration backup.
	var absolute := ProjectSettings.globalize_path(path)
	_verified_primary_digests.erase(absolute)
	return SlotArtifacts.remove(absolute)


func leave_slot() -> void:
	_frozen_prehistory = {}
	_finish_autosave(true)
	active_slot = 0
	save_path = SAVE_PATH


# Restore only a verified backup. Keep the damaged original and the source.
func repair_slot(slot: int) -> bool:
	_finish_autosave(true)
	var path: String = slot_path(slot)
	if path.is_empty():
		return false
	var original: String = ProjectSettings.globalize_path(path)
	var selected := _recovery_source(original)
	if selected.is_empty(): return false
	var source: String = selected["path"]
	if source==original: return true
	var recovered: Dictionary = selected["data"]
	var recovery: String = original+".recovered."+str(Time.get_ticks_usec())
	var digest := FileAccess.get_sha256(source)
	if digest.is_empty() or DirAccess.copy_absolute(source,recovery)!=OK or FileAccess.get_sha256(recovery)!=digest:
		return false
	if not _write(path,recovered):
		return false
	print("SAVE RECOVERY: slot ",slot," restored; source retained at ",recovery)
	return true
