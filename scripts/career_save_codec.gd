extends RefCounted
# Versioned lossless JSON container. Small and legacy saves remain plain JSON.
const MAGIC := "NRZ1"
const MIN_COMPRESS_BYTES := 1024 * 1024
const MAX_RAW_BYTES := 512 * 1024 * 1024
const HEADER_BYTES := 76 # 4 magic, 8 uncompressed length, 64 ASCII SHA-256

static func compressed(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null: return false
	var result := file.get_buffer(4).get_string_from_ascii() == MAGIC
	file.close()
	return result

static func read_text(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null: return ""
	if file.get_buffer(4).get_string_from_ascii() != MAGIC:
		file.seek(0)
		var plain := file.get_as_text()
		file.close()
		return plain
	if file.get_length() <= HEADER_BYTES:
		file.close()
		return ""
	var expected_size := file.get_64()
	var digest := file.get_buffer(64).get_string_from_ascii()
	if expected_size <= 0 or expected_size > MAX_RAW_BYTES or file.get_length() - HEADER_BYTES > MAX_RAW_BYTES:
		file.close()
		return ""
	var packed := file.get_buffer(file.get_length() - HEADER_BYTES)
	file.close()
	var raw := packed.decompress(expected_size, FileAccess.COMPRESSION_ZSTD)
	if raw.size() != expected_size: return ""
	var value := raw.get_string_from_utf8()
	return value if value.sha256_text() == digest else ""

static func write_text(path: String, serialized: String) -> bool:
	var raw := serialized.to_utf8_buffer()
	var packed := PackedByteArray()
	if raw.size() >= MIN_COMPRESS_BYTES and raw.size() <= MAX_RAW_BYTES:
		packed = raw.compress(FileAccess.COMPRESSION_ZSTD)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null: return false
	if not packed.is_empty() and packed.size() + HEADER_BYTES < raw.size():
		file.store_buffer(MAGIC.to_ascii_buffer())
		file.store_64(raw.size())
		file.store_buffer(serialized.sha256_text().to_ascii_buffer())
		file.store_buffer(packed)
	else:
		file.store_buffer(raw)
	file.flush()
	var success := file.get_error() == OK
	file.close()
	return success
