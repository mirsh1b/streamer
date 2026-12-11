extends RefCounted

# Shared historical projection for LINK and FACEIT. This only consumes
# acknowledged selective disclosures in the observer's private knowledge.
# It does not resolve a current owner or grant profile navigation.
const Knowledge=preload("res://scripts/identity_knowledge.gd")
const PREFIX:="link-disclosure:"

static func _dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}

static func _day(value: Variant) -> int:
	if not (value is int or value is float) or not is_finite(float(value)) or float(value)<1.0 or float(value)>2147483647.0 or floor(float(value))!=float(value): return 0
	return int(value)

static func event_id(subject: String,uid: String) -> String:
	return PREFIX+JSON.stringify([subject,uid]).sha256_text()

static func history(c: Dictionary,viewer: String,subject: String) -> Dictionary:
	var out: Dictionary={}
	var today:=_day(c.get("day"))
	if viewer==subject or today==0: return out
	var rows:=Knowledge.evidence(c,viewer,subject,"account_link")
	for event in rows:
		var row:=_dict(rows[event])
		var uid: Variant=row.get("value")
		var day:=_day(row.get("day"))
		if not event is String or not uid is String or not Knowledge.valid_text(uid) or event!=event_id(subject,uid) or row.get("source")!="disclosure" or day==0 or day>today: continue
		out[uid]=day
	return out

# Return only dates and anonymous pair relationships. A shared discloser at
# different dates does not prove common ownership now (sale/loan/revocation).
# The private subject keys, current roster and inventory never leave this API.
static func comparison(c: Dictionary,viewer: String,first: String,second: String="") -> Dictionary:
	var out: Dictionary={"first_days":[],"second_days":[],"shared":[]}
	if not Knowledge.valid_person(viewer) or not Knowledge.valid_text(first) or first==second or (not second.is_empty() and not Knowledge.valid_text(second)): return out
	var local:=_dict(_dict(c.get(Knowledge.FIELD)).get(viewer))
	for subject in local:
		if not subject is String or subject==viewer or not Knowledge.valid_person(subject): continue
		var known:=history(c,viewer,subject)
		if known.has(first): out["first_days"].append(known[first])
		if not second.is_empty() and known.has(second):
			out["second_days"].append(known[second])
			if known.has(first): out["shared"].append({"first_day":known[first],"second_day":known[second]})
	out["first_days"].sort()
	out["second_days"].sort()
	out["shared"].sort_custom(func(a,b): return int(a["first_day"])<int(b["first_day"]) if a["first_day"]!=b["first_day"] else int(a["second_day"])<int(b["second_day"]))
	return out
