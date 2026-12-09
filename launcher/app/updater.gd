extends RefCounted
const BASE := "https://github.com/mirsh1b/streamer/releases/"
const ROOT := "user://versions"
const FILES := ["NextRound.exe", "NextRound.pck"]
const PatchData = preload("res://patch_data.gd")

static func hex(value: String, length: int) -> bool:
	if value.length() != length: return false
	for c in value:
		if not c in "0123456789abcdef": return false
	return true

static func valid(m: Variant) -> bool:
	if not m is Dictionary: return false
	if not hex(str(m.get("commit", "")),40): return false
	if not m.get("files") is Dictionary: return false
	for n in FILES:
		var f = m["files"].get(n)
		if not f is Dictionary: return false
		if not hex(str(f.get("sha256", "")),64): return false
		var size = f.get("size")
		if not (size is int or size is float) or not is_finite(float(size)) or float(size) <= 0 or float(size) > 4000000000 or float(size) != floor(float(size)): return false
	if m.has("patch_chunks") and (str(m.get("channel",""))!="windows-smoke-tested" or not PatchData.valid(m["patch_chunks"],int(m["files"]["NextRound.exe"]["size"]))): return false
	return true

static func directory(m: Dictionary) -> String:
	return ROOT.path_join(str(m["commit"]))

static func source(m: Dictionary, name: String) -> String:
	return BASE + "download/nr-game-" + str(m["commit"]) + "/" + name

static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var result = JSON.parse_string(FileAccess.get_file_as_string(path))
	return result if result is Dictionary else {}

static func write(path: String, data: Dictionary) -> bool:
	var f := FileAccess.open(path,FileAccess.WRITE)
	if f == null: return false
	f.store_string(JSON.stringify(data))
	f.flush()
	return f.get_error() == OK

static func atomic_write(path: String, data: Dictionary) -> bool:
	var temp := path + ".tmp"
	if not write(temp,data): return false
	return DirAccess.rename_absolute(temp,path)==OK

static func installed() -> Dictionary:
	for path in ["user://current.json", "user://current.bak"]:
		var m := read(path)
		if valid(m): return m
	return {}

static func present(m: Dictionary) -> bool:
	if not valid(m): return false
	for n in FILES:
		var f := FileAccess.open(directory(m).path_join(n),FileAccess.READ)
		if f == null or f.get_length() != int(m["files"][n]["size"]): return false
	return true

# Stable releases are byte-identical to the standalone Windows smoke-tested
# executable. The external PCK is a compatibility asset, not a launch dependency.
static func standalone(m: Dictionary) -> bool:
	return str(m.get("channel",""))=="windows-smoke-tested" or bool(m.get("standalone",false))

static func launch_present(m: Dictionary) -> bool:
	if not valid(m): return false
	if not standalone(m): return present(m)
	var f := FileAccess.open(directory(m).path_join("NextRound.exe"),FileAccess.READ)
	return f!=null and f.get_length()==int(m["files"]["NextRound.exe"]["size"])

static func verify_launch(m: Dictionary) -> bool:
	if not launch_present(m): return false
	if not standalone(m): return verify(m)
	return FileAccess.get_sha256(directory(m).path_join("NextRound.exe"))==str(m["files"]["NextRound.exe"]["sha256"])

static func verify(m: Dictionary, folder: String = "") -> bool:
	if not valid(m): return false
	var path := directory(m) if folder.is_empty() else folder
	for n in FILES:
		var full := path.path_join(n)
		var f := FileAccess.open(full,FileAccess.READ)
		if f == null or f.get_length() != int(m["files"][n]["size"]): return false
		f.close()
		if FileAccess.get_sha256(full) != str(m["files"][n]["sha256"]): return false
	return true

static func activate(m: Dictionary) -> bool:
	if not verify(m): return false
	var old := installed()
	if valid(old) and old["commit"] != m["commit"] and verify(old):
		if not atomic_write("user://current.bak",old): return false
	return atomic_write("user://current.json",m)

# Godot standalone footer: little-endian uint64 pack length, then GDPC.
# The separate package must match its published manifest before activation.
static func extract_pack(exe: String, target: String, size: int, digest: String) -> bool:
	var input := FileAccess.open(exe,FileAccess.READ)
	if input==null or size<4 or input.get_length()<size+13: return false
	input.seek(input.get_length()-12)
	if input.get_64()!=size or input.get_buffer(4).get_string_from_ascii()!="GDPC": return false
	var first := input.get_length()-12-size
	input.seek(first)
	if input.get_buffer(4).get_string_from_ascii()!="GDPC": return false
	input.seek(first)
	var output := FileAccess.open(target,FileAccess.WRITE)
	if output==null: return false
	var remaining := size
	while remaining>0:
		var data := input.get_buffer(mini(4194304,remaining))
		if data.is_empty():
			output.close()
			return false
		output.store_buffer(data)
		if output.get_error()!=OK:
			output.close()
			return false
		remaining -= data.size()
	output.close()
	input.close()
	return FileAccess.get_sha256(target)==digest
