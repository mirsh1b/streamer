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
	if str(row.get("kind","BOOST"))!="BOOST": return
	var estimate: Dictionary=row.get("completion_forecast",{})
	var percent:=int(estimate.get("percent",-1))
	if percent>=0:
		var all: Dictionary=s.get("forecast_calibration",{})
		var bucket:=str(mini(9,floori(float(percent)/10.0)))
		var summary: Dictionary=all.get(bucket,{"orders":0,"expected_sum":0,"completed":0,"brier_sum":0.0})
		summary["orders"]=int(summary["orders"])+1
		summary["expected_sum"]=int(summary["expected_sum"])+percent
		summary["completed"]=int(summary["completed"])+int(success)
		var error:=float(percent)/100.0-float(int(success))
		summary["brier_sum"]=float(summary["brier_sum"])+error*error
		all[bucket]=summary
		s["forecast_calibration"]=all
	var evidence: Dictionary=s.get("business_evidence",{})
	var data: Dictionary=evidence.get(worker,{"maps":0,"delta":0,"days":0,"done":0,"failed":0})
	data["maps"]=int(data["maps"])+maps
	data["delta"]=int(data["delta"])+int(row.get("net_match_delta",int(row.get("final_elo",row.get("start",0)))-int(row.get("start",0))))
	data["days"]=int(data["days"])+maxi(1,day-int(row.get("accepted",day))+1)
	data["sample_count"]=int(data.get("sample_count",0))+int(row.get("observed_delta_count",0))
	data["sample_sum"]=int(data.get("sample_sum",0))+int(row.get("observed_delta_sum",0))
	data["sample_sq"]=int(data.get("sample_sq",0))+int(row.get("observed_delta_sq",0))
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
	var prior_mean:=25.0*(2.0*prior-1.0)
	var sample_count:=clampi(int(observed.get("sample_count",0)),0,count)
	var old_count:=count-sample_count
	var old_delta:=float(observed.get("delta",0))-float(observed.get("sample_sum",0))
	var mean_per_map:=clampf((24.0*prior_mean+old_delta+float(observed.get("sample_sum",0)))/(24.0+count),-45.0,45.0)
	var second_moment: float=(625.0*(24.0+old_count)+float(observed.get("sample_sq",0)))/(24.0+count)
	var variance:=maxf(100.0,second_moment-mean_per_map*mean_per_map)
	var observed_rate:=float(count)/maxf(1.0,float(observed.get("days",0)))
	var rate: float=lerpf(float(capacity)/days*0.70,observed_rate,clampf(float(count)/80.0,0.0,0.85))
	var maps:=mini(capacity,maxi(0,roundi(rate*days)))
	if maps<3: return {"percent":0,"maps":maps,"sample":count}
	var mean:=mean_per_map*maps
	var sigma:=sqrt(float(maps)*variance)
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

static func reserved_for(job: Dictionary,day: int) -> String:
	return str(job.get("preferred_worker","")) if day<int(job.get("preferred_until",0)) else ""

static func repeat_size(memory: Dictionary,gap: int) -> int:
	# A satisfied customer may return for another modest step, not an
	# unlimited automatic purchase. Existing price and wallet gates remain.
	return mini(gap,125) if int(memory.get("done",0))>=2 and int(memory.get("done",0))>int(memory.get("failed",0)) else gap

static func repeat_priority(memory: Dictionary,day: int) -> int:
	if day<int(memory.get("next_day",0)) or str(memory.get("preferred","")).is_empty(): return 0
	if int(memory.get("done",0))<=int(memory.get("failed",0)): return 0
	return mini(90,35+15*int(memory.get("done",0)))
