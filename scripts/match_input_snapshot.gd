extends RefCounted

# A frozen combat input has no need for the owner's lifetime diaries.
# Detach before copying, never erase anything from the persistent profile.
static func field(key: String,value: Variant) -> Variant:
	if value is Dictionary:
		var shallow: Dictionary=value.duplicate()
		if key=="development":
			shallow.erase("history_v1")
		elif key=="condition":
			shallow.erase("history")
			shallow.erase("injury_history")
		return shallow.duplicate(true)
	if value is Array: return value.duplicate(true)
	return value

# Preserve all other profile fields for club/team callers.
static func profile(person: Dictionary) -> Dictionary:
	var shallow:=person.duplicate()
	shallow.erase("development")
	shallow.erase("condition")
	var copy:=shallow.duplicate(true)
	for key in ["development","condition"]:
		if person.has(key): copy[key]=field(key,person[key])
	return copy
