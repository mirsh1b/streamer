extends RefCounted

# A small, account-local memory of actual social initiative. One credit per
# kind per calendar day; no artificial trust from repeated invitation clicks.
const WINDOW_DAYS := 30
const MIN_INTERVAL := 120
const KINDS := ["outgoing","played","incoming","accepted","declined"]

static func record(s: Dictionary,id: String,kind: String,day: int) -> bool:
	if not kind in KINDS or id.is_empty() or id=="you" or day<1: return false
	var all: Dictionary = s.get("party_reciprocity",{}) if s.get("party_reciprocity",{}) is Dictionary else {}
	var data: Dictionary = all.get(id,{}) if all.get(id,{}) is Dictionary else {}
	var rows: Array = data.get(kind,[]) if data.get(kind,[]) is Array else []
	rows = rows.filter(func(value): return (value is int or value is float) and int(value)>day-WINDOW_DAYS and int(value)<=day)
	if day in rows: return false
	rows.append(day)
	data[kind] = rows
	all[id] = data
	s["party_reciprocity"] = all
	return true

static func recent(s: Dictionary,id: String,kind: String,day: int) -> int:
	var all: Variant = s.get("party_reciprocity",{})
	if not all is Dictionary: return 0
	var data: Variant = all.get(id,{})
	if not data is Dictionary: return 0
	var rows: Variant = data.get(kind,[])
	if not rows is Array: return 0
	var seen := {}
	for value in rows:
		if (value is int or value is float) and int(value)>day-WINDOW_DAYS and int(value)<=day:
			seen[int(value)] = true
	return seen.size()

static func summary(s: Dictionary,id: String,day: int) -> Dictionary:
	return {"outgoing":recent(s,id,"outgoing",day),"played":recent(s,id,"played",day),"incoming":recent(s,id,"incoming",day),"accepted":recent(s,id,"accepted",day),"declined":recent(s,id,"declined",day)}

static func chance(s: Dictionary,id: String,day: int,bond: Dictionary,sociability: float) -> float:
	var history := summary(s,id,day)
	var outgoing := int(history["outgoing"])
	var played := int(history["played"])
	var trust := float(bond.get("trust",40))
	var tension := float(bond.get("tension",0))
	if (outgoing<2 and played<3 and not (played>=2 and trust>=55)) or trust<30 or tension>=55:
		return 0.0
	# No immediate response to today's invitation: start seeking the player
	# on a later day, rather than inviting each other back and forth.
	var data: Dictionary = s["party_reciprocity"][id]
	if day in data.get("outgoing",[]) or day in data.get("incoming",[]):
		return 0.0
	var chemistry := float(bond.get("chemistry",0))
	var response := 0.015*minf(4.0,float(history["accepted"]))-0.045*minf(4.0,float(history["declined"]))
	var value := 0.025+0.021*minf(6.0,outgoing)+0.016*minf(8.0,played)+(trust-40.0)*0.0012+chemistry*0.0007+(sociability-50.0)*0.001+response-tension*0.002
	return clampf(value,0.0,0.30)

# Keep the entire store bounded by recent real contacts. Called once per day,
# never in a UI getter.
static func prune(s: Dictionary,day: int) -> void:
	var all: Dictionary = s.get("party_reciprocity",{})
	for id in all.keys():
		var data: Variant = all[id]
		if not data is Dictionary:
			all.erase(id)
			continue
		var retained := false
		for kind in KINDS:
			var rows: Variant = data.get(kind,[])
			if not rows is Array:
				data.erase(kind)
				continue
			rows = rows.filter(func(value): return (value is int or value is float) and int(value)>day-WINDOW_DAYS and int(value)<=day)
			if rows.is_empty(): data.erase(kind)
			else:
				data[kind] = rows
				retained = true
		if not retained: all.erase(id)
