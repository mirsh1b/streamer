extends SceneTree

# No game-script preloads: a broken dependency must not hide the report.
func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var directory := DirAccess.open("res://scripts")
	if directory == null:
		push_error("Cannot access res://scripts")
		quit(1)
		return
	var failed := PackedStringArray()
	var checked := 0
	var decorative_preload := RegEx.new()
	decorative_preload.compile("preload\\s*\\(\\s*[\"\']res://[^\"\']+\\.(webp|png|jpg|jpeg|svg|wav|ogg|mp3)[\"\']")
	var names := directory.get_files()
	names.sort()
	for filename in names:
		if not filename.ends_with(".gd"):
			continue
		var path := "res://scripts/" + filename
		var source := FileAccess.get_file_as_string(path)
		var unsafe := decorative_preload.search(source)
		if unsafe != null:
			failed.append(path)
			print("COMPILE FAIL: optional asset preload in ",path,": ",unsafe.get_string())
			continue
		var script := ResourceLoader.load(path,"Script") as Script
		checked += 1
		if script == null or not script.can_instantiate():
			failed.append(path)
			print("COMPILE FAIL: ",path)
		else:
			print("COMPILE OK: ",path)
	print("COMPILE REPORT: ",checked," scripts; ",failed.size()," failed")
	if not failed.is_empty():
		print("\n".join(failed))
		quit(1)
	elif checked==0:
		push_error("No production scripts found")
		quit(1)
	elif not _check_mockup_gallery():
		quit(1)
	elif "--scripts-only" in OS.get_cmdline_user_args():
		# Build-only gate: load scripts, never instantiate the game or run fixtures/tests.
		print("PASS: all production scripts loaded")
		quit(0)
	elif not _check_optional_art():
		quit(1)
	else:
		print("PASS: all production scripts loaded")
		if "--include-tests" in OS.get_cmdline_user_args() and not _check_tests():
			quit(1)
			return
		quit(0)

# Opt-in CI/developer gate: compile tests without executing their SceneTree.
func _check_tests() -> bool:
	var directory := DirAccess.open("res://tests")
	if directory==null:
		return false
	var failed := PackedStringArray()
	var checked := 0
	for filename in directory.get_files():
		if not filename.ends_with(".gd") or filename=="compile_all.gd":
			continue
		var path := "res://tests/"+filename
		var script := ResourceLoader.load(path,"Script") as Script
		checked += 1
		if script==null or not script.can_instantiate():
			failed.append(path)
			print("TEST COMPILE FAIL: ",path)
	print("TEST COMPILE REPORT: ",checked," scripts; ",failed.size()," failed")
	return failed.is_empty()

func _check_mockup_gallery() -> bool:
	const path := "res://mockups/player_development/mockup_gallery.gd"
	var script := ResourceLoader.load(path, "Script") as Script
	if script == null or not script.can_instantiate():
		push_error("Mockup gallery script failed to load: " + path)
		return false
	print("PASS: mockup gallery script loaded")
	return true

# Run this on every startup/compile CI check, before long world simulation.
# A user:// copy has no imported texture and exercises the raw WebP path.
func _check_optional_art() -> bool:
	var art: Script = ResourceLoader.load("res://scripts/visual_assets.gd", "Script") as Script
	if art == null or not art.can_instantiate():
		return false
	for mode in ["RIFLE", "PISTOL", "AWP"]:
		var texture: Texture2D = art.call("aim_art", mode) as Texture2D
		if texture == null or texture.get_width() <= 0 or texture.get_height() <= 0:
			push_error("AIM artwork unavailable: " + mode)
			return false
	var fixture := "user://aim_art_regression_%d.webp" % Time.get_ticks_usec()
	var missing: Texture2D = art.call("optional_webp", fixture + ".missing.webp", "NUKE") as Texture2D
	if missing == null or missing.get_width() <= 0:
		push_error("Missing optional artwork has no fallback")
		return false
	var file := FileAccess.open(fixture, FileAccess.WRITE)
	if file == null:
		push_error("Cannot write optional artwork fixture")
		return false
	file.store_string("not a WebP image")
	file.close()
	var invalid: Texture2D = art.call("optional_webp", fixture, "INFERNO") as Texture2D
	DirAccess.remove_absolute(ProjectSettings.globalize_path(fixture))
	if invalid == null or invalid.get_width() <= 0:
		push_error("Invalid optional artwork has no fallback")
		return false
	var source := "res://assets/aim/rifle.webp"
	if FileAccess.file_exists(source):
		var raw_path := fixture + ".raw.webp"
		var raw := FileAccess.open(raw_path, FileAccess.WRITE)
		if raw == null:
			push_error("Cannot write raw WebP fixture")
			return false
		raw.store_buffer(FileAccess.get_file_as_bytes(source))
		raw.close()
		var decoded: Texture2D = art.call("optional_webp", raw_path, "MIRAGE") as Texture2D
		DirAccess.remove_absolute(ProjectSettings.globalize_path(raw_path))
		if decoded == null or decoded.get_width() <= 0:
			push_error("Unimported WebP has no usable texture")
			return false
	print("PASS: optional AIM artwork with missing, corrupt and unimported resources")
	return true
