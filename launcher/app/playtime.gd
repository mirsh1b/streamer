extends RefCounted

# Read all known game data directories, not the current install or career.
# Identical session filenames are the same process, including migrated copies.
# Keep the greatest committed duration rather than adding duplicated records.
static func total_ms(directory: String) -> int:
	return total_across([directory])

static func total_across(directories: Array[String]) -> int:
	var sessions := {}
	var pattern := RegEx.new()
	pattern.compile("^session-[0-9]+-[0-9]+-[0-9]+\\.time$")
	for directory in directories:
		var parent := DirAccess.open(directory.get_base_dir())
		if parent==null or parent.is_link(directory.get_file()): continue
		var dir := DirAccess.open(directory)
		if dir==null: continue
		for name in dir.get_files():
			if pattern.search(name)==null or dir.is_link(name): continue
			var file := FileAccess.open(directory.path_join(name),FileAccess.READ)
			if file==null: continue
			if file.get_length()<=16:
				var raw := file.get_as_text().strip_edges()
				if raw.is_valid_int():
					var value := int(raw)
					# Bound obviously corrupted data to 10 years per session.
					if value>=0 and value<=315576000000:
						sessions[name]=maxi(int(sessions.get(name,0)),value)
			file.close()
	var total := 0
	for value in sessions.values(): total+=int(value)
	return total

static func directories(game_root: String) -> Array[String]:
	var paths: Array[String]=[game_root.path_join("playtime")]
	var parent := game_root.get_base_dir()
	var roots: Array[String]=[parent]
	# Same historical custom user directories as the game's save migration.
	if parent.get_file().to_lower()=="app_userdata":
		roots.append(parent.get_base_dir().get_base_dir())
	for root in roots:
		for name in ["NEXT ROUND","NextRound","From faceit to legend","From FACEIT to Legend"]:
			var path := root.path_join(name).path_join("playtime")
			if not paths.has(path): paths.append(path)
	return paths

static func caption(milliseconds: int) -> String:
	var minutes := maxi(0,milliseconds)/60000
	return "%d ч %02d мин"%[minutes/60,minutes%60]
