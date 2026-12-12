extends RefCounted

# Runtime-only boundary for one owned career. Never persist an in-flight
# marker: the previous complete disk checkpoint is the recovery point.
const KEY := "_identity_checkpoint_inflight"
const CALENDAR_KEY := "_calendar_checkpoint_inflight"

static func blocked(c: Dictionary) -> bool:
	return c.has(KEY) or c.has(CALENDAR_KEY)

static func begin(c: Dictionary) -> bool:
	if c.is_read_only() or c.has(KEY): return false
	c[KEY]=true
	return true

static func finish(c: Dictionary) -> void:
	c.erase(KEY)
