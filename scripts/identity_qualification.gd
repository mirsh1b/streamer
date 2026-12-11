extends RefCounted
const Person = preload("res://scripts/identity_pro_evidence.gd")

# Account badges remain account-local. New priority grants are personal.
# Only match-time operator evidence can establish a grant; never current owner.
const KEY := "identity_qualification"

static func _dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}

static func _state(c: Dictionary) -> Dictionary:
	var s := _dict(c.get(KEY))
	if not s.get("attempts") is Dictionary: s["attempts"]={}
	if not s.get("grants") is Dictionary: s["grants"]={}
	c[KEY]=s
	return s

static func active_uid(c: Dictionary) -> String:
	var accounts := _dict(c.get("faceit_accounts"))
	var slot := str(accounts.get("active",""))
	if slot.is_empty(): return ""
	var row := _dict(_dict(accounts.get("own")).get(slot))
	var uid: Variant=row.get("account_uid")
	return uid if uid is String and not uid.is_empty() and uid==uid.strip_edges() else ""

static func begin(c: Dictionary,person: String,uid: String,season: int,day: int) -> void:
	if not Person.person_id(person) or uid.is_empty(): return
	var s := _state(c)
	var attempts: Dictionary=s["attempts"]
	# An abandoned attempt cannot grant priority. Bound stale entries without
	# touching the account's original qualifier or any earned badge.
	for key in attempts.keys():
		if int(_dict(attempts[key]).get("day",0))<day-365: attempts.erase(key)
	attempts[uid]={"person":person,"season":season,"played":0,"day":day}
	for key in s["grants"].keys():
		if int(s["grants"][key])<day: s["grants"].erase(key)

# Observe before incrementing account-local played. Once a match is missing
# or inconsistent the attempt can still earn an account badge, never a grant.
static func observe(c: Dictionary,q: Dictionary,person: String,uid: String,stamp: Dictionary,day: int) -> bool:
	if int(q.get("identity_version",0))!=1 or uid.is_empty(): return false
	var attempts := _dict(_dict(c.get(KEY)).get("attempts"))
	var a := _dict(attempts.get(uid))
	if a.is_empty(): return false
	var valid: bool = a.get("person")==person and int(a.get("season",-1))==int(q.get("season",0)) and int(a.get("played",-1))==int(q.get("played",0)) and stamp.get("operator_id")==person and stamp.get("account_uid")==uid
	if not valid:
		attempts.erase(uid)
		return false
	a["played"]=int(a["played"])+1
	a["day"]=day
	return true

static func finish(c: Dictionary,q: Dictionary,person: String,uid: String,day: int) -> void:
	var s := _dict(c.get(KEY))
	var attempts := _dict(s.get("attempts"))
	var a := _dict(attempts.get(uid))
	if a.is_empty(): return
	if a.get("person")==person and int(a.get("season",-1))==int(q.get("season",0)) and int(a.get("played",0))==5 and int(q.get("played",0))==5 and int(q.get("wins",0))>=3 and q.get("status")=="QUALIFIED":
		var grants: Dictionary=s["grants"]
		grants[person]=maxi(int(grants.get(person,0)),day+30)
	attempts.erase(uid)

static func until(c: Dictionary,person: String,day: int,legacy: Dictionary={}) -> int:
	if not Person.person_id(person): return 0
	var expiry := int(_dict(_dict(c.get(KEY)).get("grants")).get(person,0))
	# Preserve pre-update behavior for old human saves; no invented migration.
	if person=="you" and not legacy.has("identity_version") and legacy.get("status")=="QUALIFIED":
		expiry=maxi(expiry,int(legacy.get("scouting_until",0)))
	return expiry if expiry>=day and expiry>0 else 0

static func consume(c: Dictionary,person: String,legacy: Dictionary={}) -> void:
	_dict(_dict(c.get(KEY)).get("grants")).erase(person)
	if person=="you" and not legacy.has("identity_version") and legacy.get("status")=="QUALIFIED": legacy["scouting_until"]=0
