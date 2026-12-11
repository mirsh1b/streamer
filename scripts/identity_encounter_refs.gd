extends RefCounted

# Shared private encounter reference window. Canonical arrays are already
# sorted, unique and bounded; keep the exact legacy fallback for damaged data.
const WINDOW:=20

static func _event(value: Variant) -> bool:
	return value is String and value.is_valid_int() and int(value)>0 and str(int(value))==value

static func normalize(raw: Variant) -> Array:
	if not raw is Array: return []
	if raw.size()<=WINDOW:
		var previous:=0
		var canonical:=true
		for id in raw:
			if not _event(id) or int(id)<=previous:
				canonical=false
				break
			previous=int(id)
		if canonical: return raw.duplicate()
	var ids: Dictionary={}
	for id in raw:
		if _event(id): ids[id]=true
	var out:=ids.keys()
	out.sort_custom(func(a,b): return int(a)<int(b))
	return out.slice(-WINDOW)

# Input is the detached result of normalize; never mutate it or the caller's
# persisted branch. Inserting a single event cannot revive an evicted ID.
static func with_event(prior: Array,event: String) -> Array:
	var out:=prior.duplicate()
	if not _event(event): return out
	var number:=int(event)
	for i in range(out.size()-1,-1,-1):
		var existing:=int(out[i])
		if existing==number: return out
		if existing<number:
			out.insert(i+1,event)
			if out.size()>WINDOW: out.pop_front()
			return out
	if out.size()<WINDOW: out.push_front(event)
	return out
