extends RefCounted
# Observations are supplied by actual encounters, never by DARKNET contracts.
# No owner lookup, hidden skill, sanctions or global broadcasts.
const FIELD := "identity_account_suspicion_v1"
const CHANNELS := ["STYLE","COMMUNICATION","PERFORMANCE"]
const WINDOW := 90
const LIMIT := 64
const SUBJECT_LIMIT := 32

static func _valid(s: Variant) -> bool:
	return s is String and not s.is_empty() and s.length()<=256 and s==s.strip_edges()

static func _dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}

static func _day(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value)>=1.0 and float(value)<=2147483647.0 and floor(float(value))==float(value)

static func _rows(c: Dictionary, observer: String, uid: String) -> Array:
	var local:=_dict(_dict(c.get(FIELD)).get(observer))
	var rows: Variant=local.get(uid,[])
	return rows if rows is Array else []

static func _canonical(raw: Variant) -> Dictionary:
	if not raw is Dictionary or not _valid(raw.get("event")) or not _day(raw.get("day")) or not _valid(raw.get("origin")) or not raw.get("rumor") is bool or not raw.get("changed") is bool: return {}
	var channel: Variant=raw.get("channel")
	if not channel is String: return {}
	if (raw["rumor"] and (channel!="RUMOR" or raw["changed"])) or (not raw["rumor"] and not channel in CHANNELS): return {}
	return {"event":raw["event"],"day":int(raw["day"]),"channel":channel,"changed":raw["changed"],"origin":raw["origin"],"rumor":raw["rumor"]}

static func _append(c: Dictionary, observer: String, uid: String, candidate: Dictionary) -> bool:
	if c.is_read_only() or not _valid(observer) or not _valid(uid): return false
	var root: Variant=c.get(FIELD,{})
	if not root is Dictionary or root.is_read_only(): return false
	var local: Variant=root.get(observer,{})
	if not local is Dictionary or local.is_read_only(): return false
	var raw_rows: Variant=local.get(uid,[])
	if not raw_rows is Array or raw_rows.is_read_only(): return false
	var row:=_canonical(candidate)
	if row.is_empty(): return false
	if not row["rumor"]: row["event"]=event_key(row["event"])
	var rows: Array=[]
	var seen: Dictionary={}
	for raw in raw_rows:
		var old:=_canonical(raw)
		if old.is_empty(): continue
		if not old["rumor"]: old["event"]=event_key(old["event"])
		if old==row: return false
		if row["rumor"] and old["rumor"] and old["origin"]==row["origin"] and absi(int(old["day"])-int(row["day"]))<=WINDOW: return false
		# Duplicate namespaces and repeated serialized rows must not consume
		# the finite history budget. Preserve genuinely conflicting evidence.
		var key:=JSON.stringify(old)
		if seen.has(key): continue
		seen[key]=true
		rows.append(old)
	rows.append(row)
	rows.sort_custom(func(a,b): return int(a["day"])<int(b["day"]) if a["day"]!=b["day"] else str(a["event"])<str(b["event"]))
	while rows.size()>LIMIT: rows.pop_front()
	local[uid]=rows
	# A rumor or observation can never grow a single observer's ledger forever.
	while local.size()>SUBJECT_LIMIT:
		var oldest: String=""
		var oldest_day:=2147483647
		for subject in local:
			if subject==uid or not subject is String: continue
			var last_day:=0
			var existing: Variant=local[subject]
			if existing is Array:
				for raw in existing:
					var item:=_canonical(raw)
					if not item.is_empty(): last_day=maxi(last_day,int(item["day"]))
			if oldest.is_empty() or last_day<oldest_day or (last_day==oldest_day and subject<oldest):
				oldest=subject
				oldest_day=last_day
		if oldest.is_empty(): break
		local.erase(oldest)
	root[observer]=local
	c[FIELD]=root
	return true

static func observe(c: Dictionary, observer: String, uid: String, event: String, day: int, channel: String, changed: bool) -> bool:
	if not channel in CHANNELS: return false
	return _append(c,observer,uid,{"event":event,"day":day,"channel":channel,"changed":changed,"origin":observer,"rumor":false})

# Historical producers used different prefixes for the same archive serial.
static func event_key(event: String) -> String:
	for prefix in ["ranked:","match:","faceit-match:"]:
		if event.begins_with(prefix):
			var id:=event.trim_prefix(prefix)
			if id.is_valid_int() and int(id)>0 and str(int(id))==id: return "ranked:"+id
	return event

static func summary(c: Dictionary, observer: String, uid: String, day: int) -> Dictionary:
	var support:=0
	var counter:=0
	var channels: Dictionary={}
	var events: Dictionary={}
	var days: Dictionary={}
	var rumors: Dictionary={}
	var unique := {}
	var conflicts := {}
	for raw in _rows(c,observer,uid):
		var row:=_canonical(raw)
		if row.is_empty(): continue
		var age:=day-int(row["day"])
		if age<0 or age>WINDOW: continue
		if row["rumor"]:
			if row["origin"]!=observer: rumors[row["origin"]]=true
			continue
		if row["origin"]!=observer: continue
		row["event"]=event_key(row["event"])
		var key:=JSON.stringify([row["event"],row["channel"]])
		if unique.has(key) and unique[key]!=row: conflicts[key]=true
		else: unique[key]=row
	# A long play/chat session is not many independent observations. A
	# contradictory day/channel is inconclusive, not extra evidence.
	var daily: Dictionary={}
	var mixed: Dictionary={}
	for key in unique:
		if conflicts.has(key): continue
		var row: Dictionary=unique[key]
		var bucket:=JSON.stringify([row["day"],row["channel"]])
		if daily.has(bucket):
			if daily[bucket]["changed"]!=row["changed"]: mixed[bucket]=true
			elif str(row["event"])<str(daily[bucket]["event"]): daily[bucket]=row
		else: daily[bucket]=row
	for bucket in daily:
		if mixed.has(bucket): continue
		var row: Dictionary=daily[bucket]
		if row["changed"]:
			support+=1
			channels[row["channel"]]=true
			events[row["event"]]=true
			days[row["day"]]=true
		else: counter+=1
	var state:="UNKNOWN"
	if support>counter and events.size()>=2 and days.size()>=2: state="POSSIBLE"
	if support-counter>=3 and events.size()>=3 and days.size()>=3 and channels.size()>=2: state="SUSPICIOUS"
	if state=="UNKNOWN" and counter>0 and support<=counter: state="COUNTER_EVIDENCE"
	if state=="UNKNOWN" and not rumors.is_empty(): state="HEARSAY"
	var kinds:=channels.keys()
	kinds.sort()
	return {"state":state,"support":support,"counter":counter,"channels":kinds,"rumors":rumors.size(),"ambiguous":conflicts.size()+mixed.size(),"confirmed":false}

# Internal writer, after a caller has authenticated a private conversation and
# independently verified the sender's direct evidence. Never a broadcast.
static func record_rumor(c: Dictionary, sender: String, receiver: String, uid: String, event: String, day: int) -> bool:
	if not _valid(sender) or sender==receiver: return false
	return _append(c,receiver,uid,{"event":event,"day":day,"channel":"RUMOR","changed":false,"origin":sender,"rumor":true})

static func share(c: Dictionary, sender: String, receiver: String, uid: String, event: String, day: int, acquainted: bool) -> bool:
	if not acquainted or summary(c,sender,uid,day)["state"]!="SUSPICIOUS": return false
	return record_rumor(c,sender,receiver,uid,event,day)


# A private exchange during an actual attended team session. The caller
# supplies the two participants, not an arbitrary list of world identities.
# Only a direct suspicion can be passed; hearing a rumor is never enough.
# At most one voluntary disclosure per sender per 14 days.
static func conversation(c: Dictionary,sender: String,receiver: String,event: String,day: int,acquainted: bool) -> bool:
	if c.is_read_only() or bool(c.get("_world_generation_active",false)) or not acquainted or sender==receiver or sender=="you" or not _valid(sender) or not _valid(receiver) or not _valid(event) or not _day(day): return false
	var local:=_dict(_dict(c.get(FIELD)).get(sender))
	if local.is_empty(): return false
	var raw_cooldown: Variant=c.get("identity_suspicion_last_shared",{})
	if not raw_cooldown is Dictionary or raw_cooldown.is_read_only(): return false
	var cooldown: Dictionary=raw_cooldown
	if cooldown.has(sender) and (not _day(cooldown[sender]) or day-int(cooldown[sender])<14): return false
	# Stable personality variation; no global RNG consumption.
	if posmod(hash(sender+"/"+event+"/private-rumor"),100)>=20: return false
	var candidates:=local.keys().filter(func(uid): return _valid(uid))
	candidates.sort()
	for uid in candidates:
		if not _valid(uid) or summary(c,sender,str(uid),day)["state"]!="SUSPICIOUS": continue
		# Do not transmit a claim to somebody who already has direct evidence
		# about this account. The rumor cannot upgrade their confidence.
		var known:=summary(c,receiver,str(uid),day)
		if int(known["support"])+int(known["counter"])>0: continue
		if share(c,sender,receiver,str(uid),event,day,true):
			cooldown[sender]=day
			c["identity_suspicion_last_shared"]=cooldown
			return true
	return false

# A team session is an actual opportunity for a private conversation. Only
# one pair is selected, not all five members and never the opposing team.
static func team_conversation(c: Dictionary,ids: Array,event: String,day: int) -> bool:
	var people: Array[String]=[]
	for raw in ids:
		if raw is String and (raw=="you" or (raw.begins_with("npc_") and not raw.begins_with("npc_alt_"))) and not people.has(raw):
			people.append(raw)
	if people.size()<2: return false
	people.sort()
	var sender_index:=posmod(hash(event+"/speaker"),people.size())
	var receiver_index:=(sender_index+1+posmod(hash(event+"/listener"),people.size()-1))%people.size()
	return conversation(c,people[sender_index],people[receiver_index],event,day,true)


# Detached observer-only timeline. Conflicting entries are shown as disputed
# rather than silently promoted to evidence; raw internal identities are not
# needed for the screen and never returned.
static func timeline(c: Dictionary,observer: String,uid: String,day: int) -> Array:
	var unique: Dictionary={}
	var conflicts: Dictionary={}
	var rumors: Dictionary={}
	for raw in _rows(c,observer,uid):
		var row:=_canonical(raw)
		if row.is_empty() or int(row["day"])>day or int(row["day"])<day-WINDOW: continue
		if row["rumor"]:
			if row["origin"]==observer: continue
			var old: Dictionary=rumors.get(row["origin"],{})
			if old.is_empty() or int(row["day"])>int(old["day"]): rumors[row["origin"]]=row
			continue
		if row["origin"]!=observer: continue
		row["event"]=event_key(row["event"])
		var key:=JSON.stringify([row["event"],row["channel"]])
		if unique.has(key) and unique[key]!=row: conflicts[key]=true
		else: unique[key]=row
	var daily: Dictionary={}
	var mixed: Dictionary={}
	var result: Array=[]
	for key in unique:
		var row: Dictionary=unique[key]
		if conflicts.has(key):
			result.append({"day":row["day"],"channel":row["channel"],"kind":"DISPUTED"})
			continue
		var bucket:=JSON.stringify([row["day"],row["channel"]])
		if daily.has(bucket):
			if daily[bucket]["changed"]!=row["changed"]: mixed[bucket]=true
		else: daily[bucket]=row
	for bucket in daily:
		var row: Dictionary=daily[bucket]
		result.append({"day":row["day"],"channel":row["channel"],"kind":"DISPUTED" if mixed.has(bucket) else ("SUPPORT" if row["changed"] else "COUNTER")})
	for row in rumors.values():
		result.append({"day":row["day"],"channel":"RUMOR","kind":"HEARSAY"})
	result.sort_custom(func(a,b):
		if a["day"]!=b["day"]: return int(a["day"])>int(b["day"])
		if a["channel"]!=b["channel"]: return str(a["channel"])<str(b["channel"])
		return str(a["kind"])<str(b["kind"]))
	return result
