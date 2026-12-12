extends RefCounted
const Policy = preload("res://scripts/ranked_search_policy.gd")

# Give the oldest viable search one matching opportunity before the next
# background lobby consumes the pool. This is a read-only selection: no
# arrivals, invitations, rating exceptions or reservations are manufactured.
# Callers supply distinct, currently eligible primary-account profiles.
static func hold(candidates: Array, entries: Dictionary, since: int, now: int, center: float, radius: int, needed: int) -> Dictionary:
	if needed<1 or needed>9 or radius<0 or since>=now: return {}
	var eligible: Array = []
	var seen := {}
	for person in candidates:
		if not person is Dictionary: continue
		var id := str(person.get("queue_owner",person.get("id","")))
		if id.is_empty() or id=="you" or seen.has(id) or not entries.has(id): continue
		var rating: Variant = person.get("elo")
		if not (rating is int or rating is float) or not is_finite(float(rating)) or absf(float(rating)-center)>float(radius): continue
		var row: Variant = entries[id]
		if not row is Dictionary: continue
		var arrived := int(row.get("since",now+1))
		if arrived>now or int(row.get("until",0))<=now: continue
		# All searches use the same age and rotating tie priority.
		if Policy.precedes(arrived,id,since,"you",now): return {}
		seen[id]=true
		eligible.append({"id":id,"since":arrived})
	if eligible.size()<needed: return {}
	eligible.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		return Policy.precedes(int(a["since"]),str(a["id"]),int(b["since"]),str(b["id"]),now))
	var held := {}
	for i in range(needed): held[eligible[i]["id"]]=true
	return held
