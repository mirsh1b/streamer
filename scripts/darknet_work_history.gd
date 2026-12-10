extends RefCounted
# Persistent, bounded market memory; never awards cash or simulates matches.
const REVIEW_LIMIT := 32
const LINK_LIMIT := 32
static func profile(s: Dictionary,id: String) -> Dictionary:
	return s.get("work_profiles",{}).get(id,{})

static func _link(rows: Dictionary,id: String,success: bool,day: int) -> void:
	if id.is_empty(): return
	var row: Dictionary=rows.get(id,{"done":0,"failed":0,"last":0})
	var key:="done" if success else "failed"
	row[key]=int(row[key])+1
	row["last"]=day
	rows[id]=row
	if rows.size()>LINK_LIMIT:
		var oldest:=""
		for k in rows:
			if str(k)==id: continue
			if oldest.is_empty() or int(rows[k]["last"])<int(rows[oldest]["last"]): oldest=str(k)
		rows.erase(oldest)

static func record(s: Dictionary,id: String,client: String,partner: String,day: int,success: bool,paid: int,maps: int,status: String) -> void:
	if id.is_empty(): return
	if not s.get("work_profiles") is Dictionary: s["work_profiles"]={}
	var row: Dictionary=s["work_profiles"].get(id,{"first":day,"last":day,"earned":0,"maps":0,"streak":0,"pause_until":0,"customers":{},"partners":{},"reviews":[]})
	row["last"]=day
	row["earned"]=int(row["earned"])+paid
	row["maps"]=int(row["maps"])+maps
	row["streak"]=0 if success else int(row["streak"])+1
	# Poor results lead to a break in market participation, not loss of skill.
	# Players keep agency; only autonomous NPCs use this cooldown.
	if id!="you" and int(row["streak"])>=3:
		row["pause_until"]=day+mini(56,7*(int(row["streak"])-2))
	_link(row["customers"],client,success,day)
	_link(row["partners"],partner,success,day)
	row["reviews"].push_front({"day":day,"success":success,"status":status,"paid":paid,"maps":maps})
	if row["reviews"].size()>REVIEW_LIMIT: row["reviews"].resize(REVIEW_LIMIT)
	s["work_profiles"][id]=row

static func paused(s: Dictionary,id: String,day: int) -> bool:
	return day<int(profile(s,id).get("pause_until",0))

static func affinity(links: Dictionary,id: String) -> float:
	var r: Dictionary=links.get(id,{})
	return clampf(float(r.get("done",0))*18.0-float(r.get("failed",0))*26.0,-100.0,65.0)

static func tariff(base: int,id: String,p: Dictionary) -> int:
	# Some poorly reviewed workers compete on price; others refuse to cut it.
	if int(p.get("streak",0))>=2 and posmod(hash(id+"/discount-after-loss"),100)<55:
		return maxi(60,base-mini(15,int(p["streak"])*3))
	return base

static func demand(day: int) -> int:
	# Career begins 5 January 2026. Mild demand seasonality only; no cash minting.
	var month:=int(Time.get_datetime_dict_from_unix_time(1767571200+(maxi(1,day)-1)*86400)["month"])
	return 115 if month in [6,7,8,12] else 90 if month in [5,9] else 100

static func wants_work(c: Dictionary,id: String,day: int,minute: int) -> bool:
	var s: Dictionary=c.get("darknet_service",{})
	var jobs: Dictionary=s.get("npc_active",{})
	var lead:=str(s.get("npc_helpers",{}).get(id,id))
	var a: Dictionary=jobs.get(lead,{})
	if a.is_empty():
		var human: Dictionary=s.get("active",{})
		if str(human.get("helper",""))!=id: return false
		a=human
		lead="you"
	if int(a.get("ready_day",0))>0 or day>int(a.get("deadline",0)): return false
	# Same deterministic intent for a pair. Availability, sleep, work shifts,
	# club events, fatigue and all daily/weekly limits remain normal queue gates.
	return posmod(hash(str(a.get("id",lead))+"/work/"+str(day)+"/"+str(floori(float(minute)/15.0))),100)<65
