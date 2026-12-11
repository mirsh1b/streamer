extends SceneTree

# Explicit local-only historical save gate; never touches a real save slot.
# User args: one or more paths to historical saves (plain JSON, NRZ1, NRZ2).
# Tests the shipping codec and raw JSON persistence, not career normalization.
const Codec = preload("res://scripts/career_save_codec.gd")
const Checkpoint = preload("res://tests/identity_profile_checkpoint.gd")
var checks:=0
var failures:=0

func check(ok: bool,label: String) -> bool:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
	return ok

func _check_file(path: String,index: int) -> void:
	var before:=FileAccess.get_sha256(path)
	if not check(not before.is_empty(),"source readable"): return
	var temp: String="user://identity_historical_probe_%d_%d.json"%[Time.get_ticks_usec(),index]
	if FileAccess.file_exists(temp):
		check(false,"temporary path collision")
		return
	var start:=Time.get_ticks_usec()
	var serialized:=Codec.read_text(path)
	var read_us:=Time.get_ticks_usec()-start
	if not check(not serialized.is_empty(),"decode source"): return
	var raw_bytes:=serialized.to_utf8_buffer().size()
	var digest:=serialized.sha256_text()
	if not check(Codec.verify_digest(path,digest),"source digest"): return
	var original: Variant=JSON.parse_string(serialized)
	if not check(original is Dictionary and original.get("faceit_players") is Array,"source career shape"): return
	start=Time.get_ticks_usec()
	var written:=Codec.write_text_digest(temp,serialized)
	var write_us:=Time.get_ticks_usec()-start
	serialized=""
	if check(written==digest,"write same raw digest"):
		start=Time.get_ticks_usec()
		var verified:=Codec.verify_digest(temp,digest)
		var verify_us:=Time.get_ticks_usec()-start
		check(verified,"readback digest")
		start=Time.get_ticks_usec()
		var restored_text:=Codec.read_text(temp)
		var reload_us:=Time.get_ticks_usec()-start
		check(restored_text.sha256_text()==digest,"identical raw JSON bytes")
		var restored: Variant=JSON.parse_string(restored_text)
		restored_text=""
		if check(restored is Dictionary,"reload career shape"):
			check(restored.get("day")==original.get("day") and restored.get("faceit_players",[]).size()==original["faceit_players"].size(),"day and population")
			var report:=Checkpoint.inspect(original,restored)
			check(report["verified"],"private identity persistence")
			var file:=FileAccess.open(temp,FileAccess.READ)
			if check(file!=null,"output header readable"):
				var magic:=file.get_buffer(4).get_string_from_ascii()
				var bytes:=file.get_length()
				file.close()
				check(raw_bytes<Codec.CHUNKED_FROM_BYTES or magic==Codec.CHUNK_MAGIC,"large career selects chunked format")
				print("HISTORICAL_CODEC fixture=%d day=%d population=%d raw_bytes=%d stored_bytes=%d format=%s uids=%d stamps=%d read_us=%d write_us=%d verify_us=%d reload_us=%d"%[index,int(original.get("day",0)),original["faceit_players"].size(),raw_bytes,bytes,magic,report["uids"],report["stamps"],read_us,write_us,verify_us,reload_us])
	if FileAccess.file_exists(temp):
		check(DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))==OK,"remove temporary copy")
	check(FileAccess.get_sha256(path)==before,"original bytes unchanged")

func _initialize() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("Provide one or more historical save paths. No default slot is read.")
		quit(2)
		return
	for i in range(args.size()): _check_file(args[i],i+1)
	print("IDENTITY HISTORICAL CODEC: ",checks," checks; ",failures," failures")
	quit(0 if failures==0 else 1)
