extends RefCounted

# A private append-only diary of actual social transitions. It does not feed
# matchmaking or social score. No account aliases are recorded.
const Identity = preload("res://scripts/identity_link.gd")
const HISTORY := "bond_events_v1"

static func _integer(value: Variant) -> int:
	if not (value is int or value is float) or not is_finite(float(value)) or floorf(float(value))!=float(value) or float(value)<0 or float(value)>1000000000: return -1
	return int(value)

static func _eligible(a: Dictionary,b: Dictionary,day: int) -> bool:
	# Retired NPCs remain people in the social graph; retirement ends competition, not memory.
	return day>0 and a.get("id")==str(a.get("id","")) and a.get("id")!=b.get("id") and not Identity.npc_identity(a,str(a.get("id",""))).is_empty() and not Identity.npc_identity(b,str(b.get("id",""))).is_empty()

static func _append(person: Dictionary,peer: Dictionary,day: int,kind: String) -> void:
	var life: Variant=person.get("career_life",{})
	if not life is Dictionary or life.is_read_only(): return
	var rows: Variant=life.get(HISTORY,[])
	if not rows is Array or rows.is_read_only(): return
	var id := str(peer["id"])
	# Consecutive identical events on one day are one diary entry.
	for event in rows:
		if event is Dictionary and event.get("day")==day and event.get("peer")==id and event.get("kind")==kind: return
	rows.push_front({"day":day,"peer":id,"kind":kind})
	life[HISTORY]=rows

static func observe(a: Dictionary,b: Dictionary,day: int,before: Dictionary,after: Dictionary,reason: String) -> void:
	var old_status := str(before.get("status",""))
	var new_status := str(after.get("status",""))
	var kind := ""
	if old_status!=new_status and new_status=="FRIEND":
		kind="RECONCILED" if old_status=="FORMER" else "FRIENDSHIP"
	elif old_status=="FRIEND" and new_status=="FORMER":
		kind="DRIFTED" if reason=="REVIEW" else "SEPARATED"
	elif int(before.get("tension",0))<55 and int(after.get("tension",0))>=55:
		kind="STRAINED"
	elif int(before.get("tension",0))>25 and int(after.get("tension",0))<=25:
		kind="COOLED"
	if kind.is_empty() or not _eligible(a,b,day): return
	_append(a,b,day,kind)
	_append(b,a,day,kind)

# Private simulation diagnostic only: never render this on another person's
# public LINK profile or treat it as player knowledge.
static func history(person: Dictionary,today: int) -> Array:
	var result: Array=[]
	var raw: Variant=person.get("career_life",{}).get(HISTORY,[])
	if not raw is Array: return result
	for row in raw:
		if not row is Dictionary or row.get("kind") not in ["FRIENDSHIP","RECONCILED","DRIFTED","SEPARATED","STRAINED","COOLED"]: continue
		var day := _integer(row.get("day"))
		var peer: Variant=row.get("peer")
		if day<1 or day>today or not peer is String or peer==person.get("id") or peer=="you" or Identity.uid_for(peer).is_empty(): continue
		result.append(row.duplicate())
	return result
