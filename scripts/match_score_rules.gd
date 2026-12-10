extends RefCounted

const LEGACY := 1
const CURRENT := 2

# MR12 regulation, followed by independent MR3 overtime blocks.
# Retain the old rule only for replaying already persisted match rooms.
static func finished(a: int, b: int, version: int = CURRENT) -> bool:
	var high := maxi(a, b)
	var low := mini(a, b)
	if low < 12:
		return high >= 13
	if version == LEGACY:
		return high >= 16 and high - low >= 2
	var overtime_base := 12 + 3 * floori(float(low - 12) / 3.0)
	return high >= overtime_base + 4
