extends RefCounted

const LEGACY := 1
const MR12 := 2
const CURRENT := 3
const ROUND_MINUTES := 3

static func half(version: int = CURRENT) -> int:
	return 15 if version >= CURRENT else 12

static func regulation(version: int = CURRENT) -> int:
	return half(version) * 2

static func label(version: int = CURRENT) -> String:
	return "MR%d" % half(version)

static func version_of(result: Dictionary) -> int:
	var raw: Variant=result.get("overtime_rules_version",MR12)
	return clampi(int(raw),LEGACY,CURRENT) if (raw is int or raw is float) and is_finite(float(raw)) and float(raw)==floorf(float(raw)) and absf(float(raw))<=1000000.0 else MR12

static func pistol(index: int, version: int = CURRENT) -> bool:
	return index == 0 or index == half(version)

static func overtime_reset(index: int, version: int = CURRENT) -> bool:
	var limit := regulation(version)
	return index >= limit and (index - limit) % 3 == 0

static func ct_side(starts_ct: bool, index: int, version: int = CURRENT) -> bool:
	if index < regulation(version):
		return starts_ct if index < half(version) else not starts_ct
	return not starts_ct if (index - regulation(version)) % 6 < 3 else starts_ct

static func match_point(ours: int, rival: int, version: int = CURRENT) -> bool:
	if rival <= ours: return false
	if version < CURRENT: return rival >= 12
	var h := half(version)
	if ours < h: return rival >= h
	return rival >= h + 3 * floori(float(ours - h) / 3.0) + 3

static func finished(a: int, b: int, version: int = CURRENT) -> bool:
	var high := maxi(a, b)
	var low := mini(a, b)
	var h := half(version)
	if low < h: return high >= h + 1
	if version == LEGACY: return high >= 16 and high - low >= 2
	var overtime_base := h + 3 * floori(float(low - h) / 3.0)
	return high >= overtime_base + 4
