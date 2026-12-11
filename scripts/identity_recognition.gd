extends RefCounted
## Stage 7: derived evidence between observed accounts, not an ownership oracle.
## The caller (stage 6) supplies only observer-authorized observations. This
## module does not authenticate a source, access the roster or resolve owners.
## No persistent registry, probability, hidden skill, or gameplay side effect.

const SOURCES := ["MATCH_STYLE", "PUBLIC_HISTORY", "MUTUAL_CONTACT"]
const DIRECTIONS := ["SUPPORT", "COUNTER"]

static func _key(value: Variant) -> bool:
	return value is String and not value.is_empty() and value==value.strip_edges()

static func _day(value: Variant) -> bool:
	if not (value is int or value is float): return false
	return is_finite(float(value)) and float(value)>=1.0 and float(value)<=2147483647.0 and floor(float(value))==float(value)

# Stable account UIDs only; display names and inventory slots are not keys.
# Callers must supply the actual observer person ID and observed account UIDs.
static func clue(observer: String, first: String, second: String, event: String, day: int, source: String, direction: String) -> Dictionary:
	if not _key(observer) or not _key(first) or not _key(second) or first==second or not _key(event) or not _day(day): return {}
	if not source in SOURCES or not direction in DIRECTIONS: return {}
	var pair: Array[String]=[first,second]
	pair.sort()
	return {"observer":observer,"first":pair[0],"second":pair[1],"event":event,"day":day,"source":source,"direction":direction}

static func _canonical(raw: Variant) -> Dictionary:
	if not raw is Dictionary: return {}
	for key in ["observer","first","second","event","source","direction"]:
		if not _key(raw.get(key)): return {}
	if not _day(raw.get("day")): return {}
	return clue(raw["observer"],raw["first"],raw["second"],raw["event"],int(raw["day"]),raw["source"],raw["direction"])

# Append a canonical event to a stage-6-owned observation list. Exact repeats
# are harmless. Conflicting records are retained for review, not overwritten.
static func record(observations: Array, candidate: Dictionary) -> bool:
	var entry:=_canonical(candidate)
	if entry.is_empty(): return false
	for raw in observations:
		if _canonical(raw)==entry: return false
	observations.append(entry)
	return true

# Read-only projection. A source event contributes once per observer/account
# pair, even if replayed after reload. Conflicting versions contribute nothing.
# Evidence is not verification: even several supporting events never disclose
# an owner, promote a candidate to confirmed identity, or impose a sanction.
static func summary(observations: Array, observer: String, first: String, second: String, as_of_day: int) -> Dictionary:
	var result: Dictionary={"state":"UNKNOWN","support":0,"counter":0,"ambiguous":0,"sources":[],"events":[],"confirmed":false}
	if not _key(observer) or not _key(first) or not _key(second) or first==second or not _day(as_of_day): return result
	var pair: Array[String]=[first,second]
	pair.sort()
	var unique: Dictionary={}
	var ambiguous: Dictionary={}
	for raw in observations:
		var entry:=_canonical(raw)
		if entry.is_empty() or entry["observer"]!=observer or entry["first"]!=pair[0] or entry["second"]!=pair[1] or int(entry["day"])>as_of_day: continue
		var event: String=entry["event"]
		if unique.has(event) and unique[event]!=entry:
			ambiguous[event]=true
		else:
			unique[event]=entry
	var sources: Array=[]
	var events: Array=[]
	var ids:=unique.keys()
	ids.sort()
	for event in ids:
		if ambiguous.has(event): continue
		var entry: Dictionary=unique[event]
		if entry["direction"]=="SUPPORT": result["support"]+=1
		else: result["counter"]+=1
		if not entry["source"] in sources: sources.append(entry["source"])
		# Whitelisted projection, never the supplied raw payload.
		events.append({"event":event,"day":entry["day"],"source":entry["source"],"direction":entry["direction"]})
	sources.sort()
	result["sources"]=sources
	result["events"]=events
	result["ambiguous"]=ambiguous.size()
	if int(result["support"])>0 and int(result["counter"])>0: result["state"]="MIXED"
	elif int(result["support"])>0: result["state"]="POSSIBLE"
	elif int(result["counter"])>0: result["state"]="COUNTER_EVIDENCE"
	return result
