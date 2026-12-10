extends RefCounted
const Dates=preload("res://scripts/career_dates.gd")
# Public evidence only. Estimates do not affect match outcomes or mint money.
static func blank() -> Dictionary:
	return {"earned":0,"spent":0,"fee":0,"completed":0,"failed":0,"maps":0,"orders":0}

static func month_key(day: int) -> String:
	var d:=Dates.date(maxi(1,day))
	return "%04d-%02d"%[int(d["year"]),int(d["month"])]

static func _add(s: Dictionary,id: String,day: int,values: Dictionary) -> void:
	if id.is_empty(): return
	var accounts: Dictionary=s.get("business_months",{})
	var months: Dictionary=accounts.get(id,{})
	var key:=month_key(day)
	var row: Dictionary=months.get(key,blank())
	for field in values: row[field]=int(row.get(field,0))+int(values[field])
	months[key]=row
	accounts[id]=months
	s["business_months"]=accounts

# Called once by the existing settlement transaction. Old retained rows
# are imported once; missing old history is explicitly not reconstructed.
static func record(s: Dictionary,row: Dictionary,worker: String) -> void:
	if str(row.get("status","")) in ["UNASSIGNED","SERVICE_REMOVED"] or worker.is_empty(): return
	var day:=int(row.get("closed",1))
	var paid:=int(row.get("executor_paid",row.get("paid",0)))
	var share:=int(row.get("helper_paid",0))
	var fee:=int(row.get("fee",0))
	var success:=str(row.get("status",""))=="COMPLETED"
	var maps:=int(row.get("maps",0))
	_add(s,worker,day,{"earned":paid,"fee":fee,"completed":int(success),"failed":int(not success),"maps":maps})
	var helper:=str(row.get("helper",""))
	if not helper.is_empty(): _add(s,helper,day,{"earned":share,"completed":int(success),"failed":int(not success),"maps":maps})
	_add(s,str(row.get("client","")),day,{"spent":paid+share+fee,"orders":1})
	var evidence: Dictionary=s.get("business_evidence",{})
	var data: Dictionary=evidence.get(worker,{"maps":0,"delta":0,"days":0,"done":0,"failed":0})
	data["maps"]=int(data["maps"])+maps
	data["delta"]=int(data["delta"])+int(row.get("net_match_delta",int(row.get("final_elo",row.get("start",0)))-int(row.get("start",0))))
	data["days"]=int(data["days"])+maxi(1,day-int(row.get("accepted",day))+1)
	data["done"]=int(data["done"])+int(success)
	data["failed"]=int(data["failed"])+int(not success)
	evidence[worker]=data
	s["business_evidence"]=evidence

static func ensure(s: Dictionary,day: int) -> void:
	if bool(s.get("business_v1",false)): return
	s["business_v1"]=true
	s["business_since"]=day
	for row in s.get("history",[]): record(s,row,"you")
	for row in s.get("npc_history",[]): record(s,row,str(row.get("executor","")))

static func evidence(s: Dictionary,id: String) -> Dictionary:
	return s.get("business_evidence",{}).get(id,{})

static func totals(s: Dictionary,id: String,period: String) -> Dictionary:
	var total:=blank()
	for key in s.get("business_months",{}).get(id,{}):
		if not str(key).begins_with(period): continue
		var row: Dictionary=s["business_months"][id][key]
		for field in total: total[field]+=int(row.get(field,0))
	return total

static func months(s: Dictionary,id: String) -> Array:
	var keys: Array=s.get("business_months",{}).get(id,{}).keys()
	keys.sort()
	keys.reverse()
	return keys

# Conservative normal approximation of final net rating. Not a calibrated
# chance of hitting a barrier; future opponent strength and availability vary.
static func forecast(job: Dictionary,claimed: int,capacity: int,days: int,observed: Dictionary={}) -> Dictionary:
	if capacity<0 or days<1: return {"percent":-1,"maps":0,"sample":int(observed.get("maps",0))}
	var gap:=maxi(1,int(job.get("target",0))-int(job.get("start",0)))
	var count:=maxi(0,int(observed.get("maps",0)))
	var prior:=clampf(0.5+float(claimed-int(job.get("target",0)))/4000.0,0.50,0.76)
	var wins:=clampf((float(count)+float(observed.get("delta",0))/25.0)*0.5,0.0,float(count))
	var p:=clampf((prior*24.0+wins)/(24.0+count),0.05,0.95)
	var observed_rate:=float(count)/maxf(1.0,float(observed.get("days",0)))
	var rate: float=lerpf(float(capacity)/days*0.70,observed_rate,clampf(float(count)/80.0,0.0,0.85))
	var maps:=mini(capacity,maxi(0,roundi(rate*days)))
	if maps<3 or maps*25<gap: return {"percent":0,"maps":maps,"sample":count}
	var mean:=25.0*maps*(2.0*p-1.0)
	var sigma:=maxf(1.0,50.0*sqrt(float(maps)*p*(1.0-p)))
	var z: float=(mean-gap+12.5)/sigma
	# Logistic approximation of standard normal CDF; bounded, deterministic.
	var chance:=1.0/(1.0+exp(-clampf(1.702*z,-30.0,30.0)))
	var n:=int(observed.get("done",0))+int(observed.get("failed",0))
	var survival:=float(int(observed.get("done",0))+3)/float(n+4)
	var percent:=clampi(roundi(100.0*chance*lerpf(0.85,survival,clampf(float(n)/12.0,0.0,0.5))),0,95)
	return {"percent":percent,"maps":maps,"sample":count}

static func extension_days(row: Dictionary) -> int:
	var term:=int(row.get("term",21))
	return mini(14,maxi(3,ceili(float(term)*0.2)))

static func repeat_priority(memory: Dictionary,day: int) -> int:
	if day<int(memory.get("next_day",0)) or str(memory.get("preferred","")).is_empty(): return 0
	if int(memory.get("done",0))<=int(memory.get("failed",0)): return 0
	return mini(90,35+15*int(memory.get("done",0)))
