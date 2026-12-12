extends RefCounted
# Save Engine 2: write an ordinary NRZ2 checkpoint without constructing a
# single world-sized JSON String. The existing codec/recovery/launcher can
# read the result, including after a downgrade. Frame indexes are disposable
# process-local acceleration data, never required to load or repair a save.
const Codec = preload("res://scripts/career_save_codec.gd")
const FRAME_CHARS := 512 * 1024
const LARGE_ROWS := 128

var _file: FileAccess
var _source: FileAccess
var _hash: HashingContext
var _parts := PackedStringArray()
var _chars := 0
var _total := 0
var _ok := true
var _section: Array = []
var _previous: Array = []
var _sections: Dictionary = {}
var _frame_index := 0
var _reused_frames := 0
var _encoded_frames := 0
var _frozen_reused := false

static func eligible(career: Dictionary) -> bool:
	for key in career:
		if not key is String: return false
	var archive: Variant = career.get("world_prehistory",{})
	var played: Variant = career.get("profile_match_archive",{})
	var roster: Variant = career.get("faceit_players",[])
	var own_matches: Variant = career.get("match_archive",[])
	var cold: Variant = played.get("cold_match_archive_v1",{}) if played is Dictionary else {}
	if cold is Dictionary and cold.get("index") is Dictionary and cold["index"].size()>=LARGE_ROWS: return true
	return (archive is Dictionary and archive.get("maps") is Array and archive["maps"].size()>=LARGE_ROWS) or (played is Dictionary and played.get("maps") is Dictionary and played["maps"].size()>=LARGE_ROWS) or (roster is Array and roster.size()>=LARGE_ROWS) or (own_matches is Array and own_matches.size()>=LARGE_ROWS)

# Source must be a previously verified primary (the manager checks its exact
# file digest). Every new checkpoint still receives an independent full
# verification before atomic publication. No dependency on an older file.
func write_checkpoint(path: String, career: Dictionary, source_path: String = "", previous: Dictionary = {}, frozen_archive: Dictionary = {}) -> Dictionary:
	for key in career:
		if not key is String: return {}
	_hash = HashingContext.new()
	if _hash.start(HashingContext.HASH_SHA256)!=OK: return {}
	if not source_path.is_empty() and source_path!=path and not previous.is_empty():
		_source = FileAccess.open(source_path,FileAccess.READ)
		if _source!=null and _source.get_buffer(4).get_string_from_ascii()!=Codec.CHUNK_MAGIC:
			_source.close()
			_source=null
	_file = FileAccess.open(path,FileAccess.WRITE)
	if _file==null:
		if _source!=null: _source.close()
		return {}
	_file.store_buffer(Codec.CHUNK_MAGIC.to_ascii_buffer())
	_file.store_64(0)
	_file.store_buffer("0".repeat(64).to_ascii_buffer())
	_append("{")
	_flush()
	var keys := career.keys()
	keys.sort()
	var first := true
	var old_sections: Dictionary = previous.get("sections",{}) if _source!=null else {}
	for key in keys:
		if not _ok: break
		var prefix := ("" if first else ",")+JSON.stringify(key,"",true,true)+":"
		first=false
		var old: Dictionary = old_sections.get(key,{})
		_section=[]
		_previous=old.get("frames",[])
		_frame_index=0
		# Only a recursively frozen archive explicitly identified by the main
		# thread can skip serialization. Reference identity alone is not safe.
		var reuse_frozen: bool = key=="world_prehistory" and not frozen_archive.is_empty() and is_same(career[key],frozen_archive) and is_same(previous.get("frozen_archive"),frozen_archive) and old.get("prefix","")==prefix and not _previous.is_empty()
		if reuse_frozen:
			for frame in _previous:
				if not _reuse(frame):
					_ok=false
					break
			_frozen_reused=_ok
		else:
			_append(prefix)
			var depth := 1 if key=="faceit_players" else (3 if key=="profile_match_archive" else 2)
			_emit_value(career[key],depth)
			_flush()
		_sections[key]={"prefix":prefix,"frames":_section}
		_previous=[]
		_section=[]
		_frame_index=0
	if _ok:
		_append("}")
		_flush()
	var digest := ""
	if _ok and _total>0:
		digest=_hash.finish().hex_encode()
		_file.seek(4)
		_file.store_64(_total)
		_file.store_buffer(digest.to_ascii_buffer())
		_file.flush()
		_ok=_file.get_error()==OK
	_file.close()
	if _source!=null: _source.close()
	if not _ok or digest.length()!=64: return {}
	return {"digest":digest,"sections":_sections,"frozen_archive":frozen_archive,"reused_frames":_reused_frames,"encoded_frames":_encoded_frames,"frozen_reused":_frozen_reused,"raw_bytes":_total}

# Split large containers only at safe JSON boundaries. Unknown dictionary
# key types and packed arrays use Godot's own serializer without conversion.
func _emit_value(value: Variant, depth: int) -> void:
	if not _ok: return
	if depth>0 and value is Array:
		_append("[")
		for i in range(value.size()):
			if not _ok: return
			if i>0: _append(",")
			_emit_value(value[i],depth-1)
		_append("]")
	elif depth>0 and value is Dictionary:
		var keys: Array = value.keys()
		for key in keys:
			if not key is String:
				_append(JSON.stringify(value,"",true,true))
				return
		keys.sort()
		_append("{")
		for i in range(keys.size()):
			if not _ok: return
			if i>0: _append(",")
			var key: String=keys[i]
			_append(JSON.stringify(key,"",true,true)+":")
			_emit_value(value[key],depth-1)
		_append("}")
	else:
		_append(JSON.stringify(value,"",true,true))

func _append(value: String) -> void:
	var cursor := 0
	while _ok and cursor<value.length():
		var count := mini(FRAME_CHARS-_chars,value.length()-cursor)
		_parts.append(value.substr(cursor,count))
		_chars+=count
		cursor+=count
		if _chars==FRAME_CHARS: _flush()

func _flush() -> void:
	if not _ok or _chars==0: return
	var raw := "".join(_parts).to_utf8_buffer()
	_parts.clear()
	_chars=0
	if raw.is_empty() or raw.size()>Codec.CHUNK_BYTES:
		_ok=false
		return
	var digest := Codec._raw_digest(raw)
	if digest.length()!=64:
		_ok=false
		return
	# Mutable branches are always serialized. Only identical UTF-8 frames
	# may reuse compressed bytes, so same-size edits are never missed.
	if _frame_index<_previous.size() and _previous[_frame_index].get("digest","")==digest and _reuse(_previous[_frame_index],raw):
		_frame_index+=1
		return
	if not _ok: return
	var packed := raw.compress(FileAccess.COMPRESSION_ZSTD)
	var stored := packed.size() if not packed.is_empty() and packed.size()<raw.size() else 0
	_write_frame(raw,packed if stored>0 else raw,stored,digest)
	_encoded_frames+=1
	_frame_index+=1

func _reuse(frame: Dictionary, known_raw: PackedByteArray = PackedByteArray()) -> bool:
	if _source==null: return false
	var offset := int(frame.get("offset",-1))
	if offset<Codec.HEADER_BYTES or offset>_source.get_length()-8: return false
	_source.seek(offset)
	var count := _source.get_32()
	var stored := _source.get_32()
	if count<=0 or count>Codec.CHUNK_BYTES or stored<0 or stored>=count: return false
	var size := count if stored==0 else stored
	if size>_source.get_length()-_source.get_position(): return false
	var payload := _source.get_buffer(size)
	if payload.size()!=size: return false
	var raw := known_raw
	if raw.is_empty():
		raw=payload if stored==0 else payload.decompress(count,FileAccess.COMPRESSION_ZSTD)
	if raw.size()!=count or Codec._raw_digest(raw)!=str(frame.get("digest","")): return false
	# The manager verified the prior physical file digest before reuse;
	# verification of the new file will independently decompress these bytes.
	_write_frame(raw,payload,stored,str(frame["digest"]))
	_reused_frames+=1
	return _ok

func _write_frame(raw: PackedByteArray,payload: PackedByteArray,stored: int,digest: String) -> void:
	if not _ok: return
	if _hash.update(raw)!=OK:
		_ok=false
		return
	var offset := _file.get_position()
	_file.store_32(raw.size())
	_file.store_32(stored)
	_file.store_buffer(payload)
	if _file.get_error()!=OK:
		_ok=false
		return
	_total+=raw.size()
	_section.append({"offset":offset,"digest":digest})
