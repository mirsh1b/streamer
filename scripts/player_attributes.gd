extends RefCounted

const MECHANICS = ["aim", "reaction", "spray", "movement", "crosshair"]
const MENTAL = ["game_sense", "positioning", "utility", "communication", "clutch"]
const ROLES = ["RIFLER", "ENTRY", "SUPPORT", "AWP", "IGL"]
const MAPS = ["MIRAGE", "INFERNO", "ANCIENT", "NUKE", "ANUBIS"]
const LABELS = {"aim": "Aim", "reaction": "Reaction", "spray": "Spray control", "movement": "Movement", "crosshair": "Crosshair placement", "game_sense": "Game sense", "positioning": "Positioning", "utility": "Utility", "communication": "Communication", "clutch": "Clutch"}
const FOCUS = {"AIM": ["aim", "reaction", "spray", "crosshair"], "UTILITY": ["utility", "communication", "positioning"], "GAME SENSE": ["game_sense", "positioning", "clutch", "communication"], "MOVEMENT": ["movement", "crosshair", "reaction"]}
const ROLE_KEYS = {"RIFLER": ["aim", "spray", "crosshair"], "ENTRY": ["reaction", "movement", "aim"], "SUPPORT": ["utility", "communication", "positioning"], "AWP": ["reaction", "positioning", "crosshair"], "IGL": ["game_sense", "communication", "positioning"]}

static func _bounded(value: float) -> float:
	return snappedf(clampf(value, 0.0, 100.0), 0.1)

static func average(attributes: Dictionary, keys: Array) -> float:
	var total := 0.0
	for key in keys:
		total += float(attributes.get(key, 34.0))
	return total / maxf(1.0, keys.size())

static func overall(data: Dictionary) -> float:
	return snappedf(average(data["attributes"], MECHANICS + MENTAL), 0.1)

# Lazy migration keeps old save files, old tests and standalone lineups compatible.
static func ensure(profile: Dictionary, identity: String = "") -> Dictionary:
	var existing: Dictionary = profile.get("development", {})
	if not existing.is_empty():
		profile["skill"] = overall(existing)
		return existing
	var base := clampf(float(profile.get("skill", 34.0)), 0.0, 100.0)
	var id := identity if not identity.is_empty() else str(profile.get("id", "you"))
	var rng := RandomNumberGenerator.new()
	rng.seed = id.hash()
	var attributes := {}
	var keys: Array = MECHANICS + MENTAL
	# Paired offsets retain the old OVR exactly (even at the bounds).
	for i in range(0, keys.size(), 2):
		var offset := rng.randf_range(-10.0, 10.0) if id != "you" else rng.randf_range(-5.0, 5.0)
		var limit := minf(base, 100.0 - base)
		offset = clampf(offset, -limit, limit)
		attributes[keys[i]] = _bounded(base + offset)
		attributes[keys[i+1]] = _bounded(base - offset)
	var maps := {}
	for map_name in MAPS:
		maps[map_name] = _bounded(base + rng.randf_range(-15.0, 15.0))
	var data := {"attributes": attributes, "maps": maps, "potential": maxf(base, 100.0 if id == "you" else rng.randf_range(maxf(55.0, base), 100.0)), "consistency": _bounded(rng.randf_range(35.0, 90.0)), "age": 20 if id == "you" else rng.randi_range(18, 32)}
	profile["development"] = data
	profile["skill"] = overall(data)
	return data

static func _improve(data: Dictionary, keys: Array, amount: float) -> void:
	var a: Dictionary = data["attributes"]
	var potential := float(data["potential"])
	for key in keys:
		var old := float(a[key])
		var ceiling := maxf(old, potential)
		a[key] = _bounded(minf(ceiling, old + amount * clampf((100.0 - old) / 65.0, 0.15, 1.0)))

static func train(profile: Dictionary, focus: String) -> bool:
	if not FOCUS.has(focus):
		return false
	var data := ensure(profile)
	_improve(data, FOCUS[focus], 5.5)
	profile["skill"] = overall(data)
	return true

static func practice(profile: Dictionary, map_name: String, role: String, rating: float, npc: bool = false) -> void:
	var data := ensure(profile)
	var gain := clampf(rating, 0.5, 1.5)
	if map_name in MAPS:
		data["maps"][map_name] = _bounded(float(data["maps"][map_name]) + gain * (0.25 if npc else 0.65))
	if not npc or int(profile.get("matches", 0)) % 20 == 0:
		_improve(data, ROLE_KEYS.get(role, MENTAL), gain * (0.3 if npc else 0.5))
	profile["skill"] = overall(data)

