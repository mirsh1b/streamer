extends Node

const GameData = preload("res://scripts/game_data.gd")
const SAVE_PATH := "user://next_round_career.json"
var save_path: String = SAVE_PATH


func load_career() -> Dictionary:
	var defaults: Dictionary = GameData.fresh_career()
	if not FileAccess.file_exists(save_path):
		return defaults

	var file := FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		push_warning("Career save could not be opened. Starting a fresh career.")
		return defaults

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("Career save is invalid. Starting a fresh career.")
		return defaults

	for key in defaults.keys():
		if parsed.has(key):
			defaults[key] = parsed[key]
	return defaults


func save_career(career: Dictionary) -> bool:
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		push_error("Could not write career save: %s" % error_string(FileAccess.get_open_error()))
		return false

	file.store_string(JSON.stringify(career, "\t"))
	file.close()
	return true


func reset_career() -> Dictionary:
	var fresh: Dictionary = GameData.fresh_career()
	save_career(fresh)
	return fresh
