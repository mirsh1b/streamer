extends RefCounted
# Observations are supplied by actual encounters, never by DARKNET contracts.
# No owner lookup, hidden skill, sanctions or global broadcasts.
const FIELD := "identity_account_suspicion_v1"
const CHANNELS := ["STYLE","COMMUNICATION","PERFORMANCE"]
const WINDOW := 90
const LIMIT := 64

static func _valid(s: String) -> bool:
	return not s.is_empty() and s.length()<=256 and s==s.strip_edges()

static func _rows(c: Dictionary, observer: String, uid: String) -> Array:
	var root: Dictionary=c.get(FIELD,{})
	var local: Dictionary=root.get(observer,{})
	return local.get(uid,[])

static func observe(c: Dictionary, observer: String, uid: String, event: String, day: int, channel: String, changed: bool) -> bool:
	if not _valid(observer) or not _valid(uid) or not _valid(event) or day<1 or not channel in CHANNELS: return false
	var root: Dictionary=c.get(FIELD,{})
	var local: Dictionary=root.get(observer,{})
	var rows: Array=local.get(uid,[])
	for row in rows:
		if row.get("event")==event and row.get("channel")==channel: return false
	rows.append({"event":event,"day":day,"channel":channel,"changed":changed,"origin":observer,"rumor":false})
	rows.sort_custom(func(a,b): return int(a["day"])<int(b["day"]))
	while rows.size()>LIMIT: rows.pop_front()
	local[uid]=rows
	root[observer]=local
	c[FIELD]=root
	return true

static func summary(c: Dictionary, observer: String, uid: String, day: int) -> Dictionary:
	var support:=0
	var counter:=0
	var channels: Dictionary={}
	var events: Dictionary={}
	var rumors: Dictionary={}
	for row in _rows(c,observer,uid):
		var age:=day-int(row["day"])
		if age<0 or age>WINDOW: continue
		if bool(row["rumor"]):
			rumors[row["origin"]]=true
			continue
		if bool(row["changed"]):
			support+=1
			channels[row["channel"]]=true
			events[row["event"]]=true
		else: counter+=1
	var state:="UNKNOWN"
	if support>counter and events.size()>=2: state="POSSIBLE"
	if support-counter>=3 and events.size()>=3 and channels.size()>=2: state="SUSPICIOUS"
	if state=="UNKNOWN" and not rumors.is_empty(): state="HEARSAY"
	return {"state":state,"support":support,"counter":counter,"channels":channels.keys(),"rumors":rumors.size(),"confirmed":false}

# Call only on an actual private conversation between acquainted people.
# A rumor cannot be retransmitted as direct evidence or create confirmation.
static func share(c: Dictionary, sender: String, receiver: String, uid: String, event: String, day: int, acquainted: bool) -> bool:
	if not acquainted or sender==receiver or not _valid(receiver) or not _valid(event): return false
	if summary(c,sender,uid,day)["state"]!="SUSPICIOUS": return false
	var root: Dictionary=c.get(FIELD,{})
	var local: Dictionary=root.get(receiver,{})
	var rows: Array=local.get(uid,[])
	for row in rows:
		if row.get("origin")==sender and bool(row.get("rumor",false)): return false
	rows.append({"event":event,"day":day,"channel":"RUMOR","changed":false,"origin":sender,"rumor":true})
	rows.sort_custom(func(a,b): return int(a["day"])<int(b["day"]))
	while rows.size()>LIMIT: rows.pop_front()
	local[uid]=rows
	root[receiver]=local
	c[FIELD]=root
	return true
