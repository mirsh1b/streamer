extends RefCounted
## A bounded LRU for UI textures. The byte estimate includes a mip chain.
const MAX_ENTRIES := 160
const MAX_BYTES := 64 * 1024 * 1024
var _entries: Dictionary = {}
var _order: Array[String] = []
var _bytes: int = 0

static func estimate(texture: Texture2D) -> int:
	if texture == null:
		return 0
	return ceili(float(texture.get_width()) * float(texture.get_height()) * 4.0 * 4.0 / 3.0)

func lookup(key: String) -> Texture2D:
	if not _entries.has(key):
		return null
	_order.erase(key)
	_order.append(key)
	return _entries[key]["texture"]

func _remove(key: String) -> void:
	if not _entries.has(key):
		return
	_bytes -= int(_entries[key]["bytes"])
	_entries.erase(key)
	_order.erase(key)

func store(key: String, texture: Texture2D) -> Texture2D:
	if texture == null:
		return null
	var weight := estimate(texture)
	_remove(key)
	# Do not retain oversized resources solely because they were viewed once.
	if weight > MAX_BYTES:
		return texture
	while not _order.is_empty() and (_entries.size() >= MAX_ENTRIES or _bytes + weight > MAX_BYTES):
		_remove(_order[0])
	_entries[key] = {"texture":texture,"bytes":weight}
	_order.append(key)
	_bytes += weight
	return texture

func metrics() -> Dictionary:
	return {"entries":_entries.size(),"estimated_bytes":_bytes,"limit_bytes":MAX_BYTES}

func clear() -> void:
	_entries.clear()
	_order.clear()
	_bytes = 0
