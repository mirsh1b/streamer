extends RefCounted

# Private career-local evidence. Never populate from hidden owner/skill data.
const Identity = preload("res://scripts/identity_link.gd")
const FIELD := "identity_knowledge_v1"
const SOURCES := ["direct", "disclosure", "public"]
const KINDS := ["link_name", "account_name", "account_link"]

static func valid_person(id: String) -> bool:
	return not Identity.uid_for(id).is_empty()

static func valid_text(value: String) -> bool:
	return not value.is_empty() and value.length() <= 256 and value == value.strip_edges()

# Caller must establish that this observer actually received the evidence.
# No global fan-out, inference, or automatic verification.
static func observe(c: Dictionary, observer: String, subject: String, kind: String, value: String, source: String, event_id: String, day: int) -> bool:
	if not valid_person(observer) or not valid_person(subject) or not kind in KINDS or not source in SOURCES:
		return false
	if day < 1 or not valid_text(value) or not valid_text(event_id):
		return false
	if c.is_read_only():
		return false
	var root: Variant = c.get(FIELD, {})
	if not root is Dictionary or root.is_read_only():
		return false
	var local: Variant = root.get(observer, {})
	if not local is Dictionary or local.is_read_only():
		return false
	var facts: Variant = local.get(subject, {})
	if not facts is Dictionary or facts.is_read_only():
		return false
	var events: Variant = facts.get(kind, {})
	if not events is Dictionary or events.is_read_only():
		return false
	var row := {"value": value, "source": source, "day": day}
	if events.has(event_id):
		var old: Variant = events[event_id]
		return old is Dictionary and old.get("value") == value and old.get("source") == source
	events[event_id] = row
	facts[kind] = events
	local[subject] = facts
	root[observer] = local
	c[FIELD] = root
	return true

# Missing evidence is unknown. Return detached records, not mutable save refs.
static func evidence(c: Dictionary, observer: String, subject: String, kind: String) -> Dictionary:
	if not valid_person(observer) or not valid_person(subject) or not kind in KINDS:
		return {}
	var node: Variant = c.get(FIELD, {})
	for key in [observer, subject, kind]:
		if not node is Dictionary:
			return {}
		node = node.get(key, {})
	if not node is Dictionary:
		return {}
	return node.duplicate(true)

# Only a message actually read or answered is evidence. Legacy messages
# without explicit LINK authorship are deliberately not reconstructed.
static func read_link_message(c: Dictionary, observer: String, message: Dictionary, day: int) -> bool:
	var subject: Variant = message.get("id")
	var name: Variant = message.get("name")
	var uid: Variant = message.get("link_uid")
	var seq: Variant = message.get("seq")
	if not subject is String or not name is String or not uid is String:
		return false
	if subject == observer or not valid_person(subject) or uid != Identity.uid_for(subject) or not Identity.valid_name(name):
		return false
	if not (seq is int or seq is float):
		return false
	if not is_finite(float(seq)) or float(seq) < 1 or float(seq) > 9007199254740991.0 or floor(float(seq)) != float(seq):
		return false
	return observe(c, observer, subject, "link_name", name, "direct", "link-group:%d" % int(seq), day)
