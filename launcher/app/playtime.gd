extends RefCounted

# Ignore temporary writes and unknown files. Only the game records time;
# launch failure, updater processes and launcher idle time cannot add hours.
static func total_ms(directory: String) -> int:
	var dir := DirAccess.open(directory)
	if dir==null: return 0
	var total := 0
	var pattern := RegEx.new()
	pattern.compile("^session-[0-9]+-[0-9]+-[0-9]+\\.time$")
	for name in dir.get_files():
		if pattern.search(name)==null or dir.is_link(name): continue
		var file := FileAccess.open(directory.path_join(name),FileAccess.READ)
		if file==null: continue
		if file.get_length()<=16:
			var raw := file.get_as_text().strip_edges()
			if raw.is_valid_int():
				var value := int(raw)
				# Bound obviously corrupted data to 10 years per session.
				if value>=0 and value<=315576000000: total+=value
		file.close()
	return total

static func caption(milliseconds: int) -> String:
	var minutes := maxi(0,milliseconds)/60000
	return "%d ч %02d мин"%[minutes/60,minutes%60]
