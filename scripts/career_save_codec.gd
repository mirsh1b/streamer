extends RefCounted
# Versioned lossless JSON container. Small and legacy saves remain plain JSON.
const MAGIC := "NRZ1"
const MIN_COMPRESS_BYTES := 1024 * 1024
const MAX_RAW_BYTES := 512 * 1024 * 1024
const HEADER_BYTES := 76 # 4 magic, 8 uncompressed length, 64 ASCII SHA-256

# Hash the UTF-8 bytes we already have, without another full String encoding.
# The digest is byte-for-byte identical to String.sha256_text() for valid JSON.
static func _raw_digest(raw: PackedByteArray) -> String:
	var ctx := HashingContext.new()
	if ctx.start(HashingContext.HASH_SHA256) != OK: return ""
	if ctx.update(raw) != OK: return ""
	return ctx.finish().hex_encode()

static func compressed(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null: return false
	var result := file.get_buffer(4).get_string_from_ascii() == MAGIC
	file.close()
	return result

static func read_text(path: String) -> String:
	return _read_bytes(path).get_string_from_utf8()

# Verify disk contents without decoding a second giant JSON string or parsing
# a second career dictionary. Plain JSON and NRZ1 use identical UTF-8 digests.
static func verify_digest(path: String, expected: String) -> bool:
	if expected.length()!=64: return false
	return not _read_bytes(path,expected).is_empty()

static func _read_bytes(path: String, expected: String = "") -> PackedByteArray:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null: return PackedByteArray()
	if file.get_buffer(4).get_string_from_ascii() != MAGIC:
		file.seek(0)
		var plain := file.get_buffer(file.get_length())
		file.close()
		if not expected.is_empty() and _raw_digest(plain)!=expected: return PackedByteArray()
		return plain
	if file.get_length() <= HEADER_BYTES:
		file.close()
		return PackedByteArray()
	var expected_size := file.get_64()
	var digest := file.get_buffer(64).get_string_from_ascii()
	if digest.length() != 64 or (not expected.is_empty() and digest!=expected) or expected_size <= 0 or expected_size > MAX_RAW_BYTES or file.get_length() - HEADER_BYTES > MAX_RAW_BYTES:
		file.close()
		return PackedByteArray()
	var packed := file.get_buffer(file.get_length() - HEADER_BYTES)
	file.close()
	var raw := packed.decompress(expected_size, FileAccess.COMPRESSION_ZSTD)
	if raw.size() != expected_size or _raw_digest(raw) != digest: return PackedByteArray()
	return raw

static func write_text(path: String, serialized: String) -> bool:
	var raw := serialized.to_utf8_buffer()
	var packed := PackedByteArray()
	if raw.size() >= MIN_COMPRESS_BYTES and raw.size() <= MAX_RAW_BYTES:
		packed = raw.compress(FileAccess.COMPRESSION_ZSTD)
	var use_compression := not packed.is_empty() and packed.size() + HEADER_BYTES < raw.size()
	var digest := _raw_digest(raw) if use_compression else ""
	if use_compression and digest.length() != 64: return false
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null: return false
	if use_compression:
		file.store_buffer(MAGIC.to_ascii_buffer())
		file.store_64(raw.size())
		file.store_buffer(digest.to_ascii_buffer())
		file.store_buffer(packed)
	else:
		file.store_buffer(raw)
	file.flush()
	var success := file.get_error() == OK
	file.close()
	return success
