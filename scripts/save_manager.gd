extends Node

const GameData = preload("res://scripts/game_data.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Schema = preload("res://scripts/save_schema.gd")
const SAVE_PATH := "user://next_round_career.json"
const SLOT_COUNT := 3
var save_path: String = SAVE_PATH
var slot_directory := "user://careers"
var legacy_path := SAVE_PATH
var active_slot := 0
var _slot_summary_cache: Dictionary = {}


func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parser := JSON.new()
	var status := parser.parse(file.get_as_text())
	file.close()
	if status != OK or not parser.data is Dictionary:
		return {}
	var parsed: Dictionary = parser.data
	if not Schema.readable(parsed):
		return {}
	return parsed


func _read_recoverable(path: String) -> Dictionary:
	var parsed := _read(path)
	if not parsed.is_empty():
		return parsed
	# A fully written temporary file can survive an interrupted commit.
	parsed = _read(path + ".tmp")
	return _read(path + ".bak") if parsed.is_empty() else parsed


func _with_defaults(parsed: Dictionary) -> Dictionary:
	return Schema.normalize(parsed)

func load_career() -> Dictionary:
	var parsed := _read_recoverable(save_path)
	if parsed.is_empty() and (active_slot > 0 or FileAccess.file_exists(save_path) or FileAccess.file_exists(save_path + ".bak") or FileAccess.file_exists(save_path + ".tmp")):
		push_warning("Selected career is unreadable: " + save_path)
		return {}
	return _with_defaults(parsed)


func _write(path: String, career: Dictionary) -> bool:
	_slot_summary_cache.erase(path)
	var absolute := ProjectSettings.globalize_path(path)
	if DirAccess.make_dir_recursive_absolute(absolute.get_base_dir()) != OK:
		return false
	var temp := absolute + ".tmp"
	var backup := absolute + ".bak"
	# Preserve an interrupted write if it is the only recoverable copy.
	if _read(absolute).is_empty() and _read(backup).is_empty() and not _read(temp).is_empty():
		if DirAccess.rename_absolute(temp, backup) != OK:
			return false
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(career))
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK or _read(temp).is_empty():
		DirAccess.remove_absolute(temp)
		return false
	# Keep the last valid save even if the primary was corrupted.
	if FileAccess.file_exists(absolute):
		if not _read(absolute).is_empty():
			if DirAccess.copy_absolute(absolute, backup) != OK:
				DirAccess.remove_absolute(temp)
				return false
		if DirAccess.remove_absolute(absolute) != OK:
			DirAccess.remove_absolute(temp)
			return false
	if DirAccess.rename_absolute(temp, absolute) != OK:
		if FileAccess.file_exists(backup):
			DirAccess.copy_absolute(backup, absolute)
		return false
	return true


func save_career(career: Dictionary) -> bool:
	if not Schema.readable(career):
		return false
	var saved := _write(save_path, career)
	if not saved:
		push_warning("Career save failed: " + save_path)
	return saved


func reset_career() -> Dictionary:
	var fresh: Dictionary = GameData.fresh_career()
	save_career(fresh)
	return fresh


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
	var marker := slot_directory.path_join(".legacy_imported")
	if FileAccess.file_exists(marker):
		return
	var legacy := _read_recoverable(legacy_path)
	if legacy.is_empty():
		return
	if slot_info(1).get("occupied", false):
		return
	if not _write(slot_path(1), _with_defaults(legacy)):
		return
	var file := FileAccess.open(marker, FileAccess.WRITE)
	if file != null:
		file.store_string("1")
		file.close()


func _slot_signature(path: String) -> String:
	var parts := PackedStringArray()
	for suffix in ["", ".bak", ".tmp"]:
		var file_path := path + suffix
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
	var path := slot_path(slot)
	if path.is_empty():
		return {}
	var signature := _slot_signature(path)
	var cached: Dictionary = _slot_summary_cache.get(path,{})
	if cached.get("signature","") == signature and cached.get("info") is Dictionary:
		var info: Dictionary = cached["info"]
		return info.duplicate()
	var parsed := _read_recoverable(path)
	var exists := FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak") or FileAccess.file_exists(path + ".tmp")
	var info := {"slot":slot,"occupied":exists,"damaged":exists}
	if not parsed.is_empty():
		var modified := 0
		for suffix in ["",".bak",".tmp"]:
			if FileAccess.file_exists(path+suffix):
				modified = maxi(modified,FileAccess.get_modified_time(path+suffix))
		info = {"slot": slot, "occupied": true, "damaged": false, "name": str(parsed.get("player_name", "ROOKIE")), "elo": int(parsed.get("elo", 650)), "day": int(parsed["day"]) if parsed.get("day") is int or parsed.get("day") is float else 1, "matches": int(parsed["matches"]) if parsed.get("matches") is int or parsed.get("matches") is float else 0, "modified": modified}
	_slot_summary_cache[path] = {"signature":signature,"info":info.duplicate()}
	return info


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
	active_slot = slot
	save_path = slot_path(slot)
	return true


# These methods are main-thread only. The worker receives only the
# newly allocated dictionary, and hands it back before any slot write.
func prepare_new_slot(slot: int, nickname: String) -> Dictionary:
	var path := slot_path(slot)
	if path.is_empty() or not valid_name(nickname) or bool(slot_info(slot).get("occupied", false)):
		return {}
	var fresh: Dictionary = GameData.fresh_career()
	fresh["player_name"] = nickname.strip_edges()
	Accounts.state(fresh)
	return fresh

func create_slot(slot: int, nickname: String) -> bool:
	var fresh := prepare_new_slot(slot, nickname)
	if fresh.is_empty():
		return false
	var world_script = load("res://scripts/faceit_world.gd")
	world_script.ensure_world(fresh)
	return commit_new_slot(slot, fresh)

func commit_new_slot(slot: int, fresh: Dictionary) -> bool:
	var path := slot_path(slot)
	if path.is_empty() or fresh.is_empty() or not valid_name(str(fresh.get("player_name", ""))) or bool(slot_info(slot).get("occupied", false)):
		return false
	if fresh.get("world_prehistory", {}).is_empty():
		push_error("Initial match history could not be generated; no slot was written.")
		return false
	if not _write(path, fresh):
		return false
	return open_slot(slot)


func delete_slot(slot: int) -> bool:
	var path := slot_path(slot)
	if path.is_empty() or active_slot == slot:
		return false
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
	for suffix in [".bak", ".tmp", ""]:
		var target := ProjectSettings.globalize_path(path + suffix)
		if FileAccess.file_exists(target) and DirAccess.remove_absolute(target) != OK:
			return false
	return true


func leave_slot() -> void:
	active_slot = 0
	save_path = SAVE_PATH
