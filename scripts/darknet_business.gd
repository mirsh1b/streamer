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
		var bucket:=str(int(estimate.get("model",1)))+":"+str(mini(9,floori(float(percent)/10.0)))
		var summary: Dictionary=all.get(bucket,{"orders":0,"expected_sum":0,"completed":0,"brier_sum":0.0})
		summary["orders"]=int(summary["orders"])+1
		summary["expected_sum"]=int(summary["expected_sum"])+percent
		summary["completed"]=int(summary["completed"])+int(success)
		var error:=float(percent)/100.0-float(int(success))
		summary["brier_sum"]=float(summary["brier_sum"])+error*error
		all[bucket]=summary
		s["forecast_calibration"]=all
	# Settlement cohorts distinguish repeat demand from actual successful retention.
	var cohorts: Dictionary=s.get("business_cohorts",{})
	var key:="returning" if str(row.get("reason",""))=="REPEAT" else "new_or_other"
	var cohort: Dictionary=cohorts.get(key,{"closed":0,"completed":0,"failed":0,"same_worker":0,"maps":0})
	cohort["closed"]=int(cohort["closed"])+1
	cohort["completed"]=int(cohort["completed"])+int(success)
	cohort["failed"]=int(cohort["failed"])+int(not success)
	cohort["maps"]=int(cohort["maps"])+maps
	cohort["same_worker"]=int(cohort["same_worker"])+int(key=="returning" and worker==str(row.get("preferred_worker","")))
	cohorts[key]=cohort
	s["business_cohorts"]=cohorts
	var request: Dictionary=row.get("extension_request",{})
	if not request.is_empty():
		var counters: Dictionary=s.get("business_extensions",{})
		var status:=str(request.get("status","PENDING"))
		counters[status]=int(counters.get(status,0))+1
		if status=="ACCEPTED" and success: counters["accepted_completed"]=int(counters.get("accepted_completed",0))+1
		s["business_extensions"]=counters
	var evidence: Dictionary=s.get("business_evidence",{})
	var data: Dictionary=evidence.get(worker,{})
	_accumulate(data,row,maps,day,success)
	var bands: Dictionary=data.get("bands",{})
	var band:=rating_band(int(row.get("target",0)))
	var local: Dictionary=bands.get(band,{})
	_accumulate(local,row,maps,day,success)
	bands[band]=local
	data["bands"]=bands
	evidence[worker]=data
	s["business_evidence"]=evidence

static func rating_band(elo: int) -> String:
	return str(clampi(floori(float(elo)/500.0),0,10))

static func _accumulate(data: Dictionary,row: Dictionary,maps: int,day: int,success: bool) -> void:
	for key in ["maps","delta","days","done","failed"]:
		if not data.has(key): data[key]=0
	data["maps"]=int(data["maps"])+maps
	data["delta"]=int(data["delta"])+int(row.get("net_match_delta",int(row.get("final_elo",row.get("start",0)))-int(row.get("start",0))))
	data["days"]=int(data["days"])+maxi(1,day-int(row.get("accepted",day))+1)
	data["sample_count"]=int(data.get("sample_count",0))+int(row.get("observed_delta_count",0))
	data["sample_sum"]=int(data.get("sample_sum",0))+int(row.get("observed_delta_sum",0))
	data["sample_sq"]=int(data.get("sample_sq",0))+int(row.get("observed_delta_sq",0))
	data["done"]=int(data["done"])+int(success)
	data["failed"]=int(data["failed"])+int(not success)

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

static func year_months(s: Dictionary,id: String,year: String) -> Array:
	var result: Array=[]
	for month in range(1,13):
		var key:="%s-%02d"%[year,month]
		var row:=totals(s,id,key)
		row["month"]=key
		result.append(row)
	return result

static func market_report(s: Dictionary) -> Dictionary:
	var earned:=0
	var spent:=0
	var fees:=0
	for months_by_worker in s.get("business_months",{}).values():
		for row in months_by_worker.values():
			earned+=int(row.get("earned",0))
			spent+=int(row.get("spent",0))
			fees+=int(row.get("fee",0))
	var extension_counts: Dictionary=s.get("business_extensions",{})
	var repeat:=0
	var loyal:=0
	for customer in s.get("customer_memory",{}).values():
		repeat+=int(customer.get("repeated",0))
		loyal+=int(customer.get("repeat_worker",0))
	return {"earned":earned,"spent":spent,"fees":fees,"repeat_orders":repeat,"same_worker":loyal,"extensions":extension_counts,"cohorts":s.get("business_cohorts",{}),"calibration":s.get("forecast_calibration",{})}

# Count only persisted order relationships, never inspect hidden player skill.
static func client_summary(s: Dictionary,worker: String) -> Dictionary:
	var repeat:=0
	var satisfied:=0
	var eligible:=0
	for memory in s.get("customer_memory",{}).values():
		if str(memory.get("preferred",""))!=worker: continue
		eligible+=1
		if int(memory.get("done",0))>int(memory.get("failed",0)): satisfied+=1
		repeat+=int(int(memory.get("repeat_worker",0))>0)
	return {"preferred":eligible,"satisfied":satisfied,"repeat":repeat}

static func months(s: Dictionary,id: String) -> Array:
	var keys: Array=s.get("business_months",{}).get(id,{}).keys()
	keys.sort()
	keys.reverse()
	return keys

# Stable log-normal CDF approximation; the negative tail avoids multiplying
# a very large reflection factor by an underflowed probability.
static func log_cdf(z: float) -> float:
	if z < -8.0:
		var x: float=-z
		return -0.5*x*x-log(x)-0.9189385332+log(1.0-1.0/(x*x)+3.0/pow(x,4.0))
	var x:=absf(z)
	var t:=1.0/(1.0+0.2316419*x)
	var tail:=exp(-0.5*x*x)*0.3989422804*t*(0.319381530+t*(-0.356563782+t*(1.781477937+t*(-1.821255978+t*1.330274429))))
	return log(maxf(1.0e-30,tail if z<0.0 else 1.0-tail))

# Drift-diffusion first-passage approximation: orders stop on reaching the
# target, not on the final scheduled map. Discrete maps, minimum map count,
# fatigue and rating-dependent opposition still limit real accuracy.
static func hitting_chance(gap: float,mean: float,variance: float,maps: int) -> float:
	if maps<1: return 0.0
	if gap<=0.0: return 1.0
	var v:=maxf(100.0,variance)
	var sigma:=sqrt(v*maps)
	var drift:=mean*maps
	var a:=exp(log_cdf((drift-gap)/sigma))
	var b:=exp(minf(0.0,2.0*mean*gap/v+log_cdf((-drift-gap)/sigma)))
	return clampf(a+b,0.0,1.0)

static func relevant_evidence(observed: Dictionary,target: int) -> Dictionary:
	var local: Dictionary=observed.get("bands",{}).get(rating_band(target),{})
	return local if int(local.get("maps",0))>=12 else observed

# Model estimate, not a calibrated probability or guaranteed result.
static func forecast(job: Dictionary,claimed: int,capacity: int,days: int,observed: Dictionary={}) -> Dictionary:
	if capacity<0 or days<1: return {"percent":-1,"maps":0,"sample":int(observed.get("maps",0))}
	var gap:=maxi(1,int(job.get("target",0))-int(job.get("start",0)))
	var selected:=relevant_evidence(observed,int(job.get("target",0)))
	var count:=maxi(0,int(selected.get("maps",0)))
	var prior:=clampf(0.5+float(claimed-int(job.get("target",0)))/4000.0,0.50,0.76)
	var prior_mean:=25.0*(2.0*prior-1.0)
	var sample_count:=clampi(int(selected.get("sample_count",0)),0,count)
	var old_count:=count-sample_count
	var old_delta:=float(selected.get("delta",0))-float(selected.get("sample_sum",0))
	var mean_per_map:=clampf((24.0*prior_mean+old_delta+float(selected.get("sample_sum",0)))/(24.0+count),-45.0,45.0)
	var second_moment: float=(625.0*(24.0+old_count)+float(selected.get("sample_sq",0)))/(24.0+count)
	var variance:=maxf(100.0,second_moment-mean_per_map*mean_per_map)
	var observed_rate:=float(count)/maxf(1.0,float(selected.get("days",0)))
	var rate: float=lerpf(float(capacity)/days*0.70,observed_rate,clampf(float(count)/80.0,0.0,0.85))
	var maps:=mini(capacity,maxi(0,roundi(rate*days)))
	if maps<=0: return {"percent":0,"maps":maps,"sample":count}
	var chance:=hitting_chance(float(gap),mean_per_map,variance,maps)
	var n:=int(selected.get("done",0))+int(selected.get("failed",0))
	var survival:=float(int(selected.get("done",0))+3)/float(n+4)
	var percent:=clampi(roundi(100.0*chance*lerpf(0.85,survival,clampf(float(n)/12.0,0.0,0.5))),0,95)
	return {"percent":percent,"maps":maps,"sample":count,"similar_rating":selected!=observed,"model":2}

static func extension_days(row: Dictionary) -> int:
	var term:=int(row.get("term",21))
	return mini(14,maxi(3,ceili(float(term)*0.2)))

static func reserved_for(job: Dictionary,day: int) -> String:
	return str(job.get("preferred_worker","")) if day<int(job.get("preferred_until",0)) else ""

# Existing one-day private window, now accessible to a small earned circle.
# Old posted orders keep their original single-worker reservation.
static func priority_workers(job: Dictionary,day: int) -> Array[String]:
	var result: Array[String]=[]
	var preferred:=reserved_for(job,day)
	if preferred.is_empty() or preferred==str(job.get("client","")): return result
	result.append(preferred)
	var circle: Variant=job.get("circle_workers",[])
	if not circle is Array: return result
	for id in circle:
		if not id is String: continue
		var worker:=str(id)
		if not worker.is_empty() and worker!=str(job.get("client","")) and not result.has(worker):
			result.append(worker)
	return result

static func priority_allows(job: Dictionary,worker: String,day: int) -> bool:
	var allowed:=priority_workers(job,day)
	return allowed.is_empty() or allowed.has(worker)


static func repeat_size(memory: Dictionary,gap: int) -> int:
	# A satisfied customer may return for another modest step, not an
	# unlimited automatic purchase. Existing price and wallet gates remain.
	return mini(gap,125) if int(memory.get("done",0))>=2 and int(memory.get("done",0))>int(memory.get("failed",0)) else gap

static func repeat_priority(memory: Dictionary,day: int) -> int:
	if day<int(memory.get("next_day",0)) or str(memory.get("preferred","")).is_empty(): return 0
	if int(memory.get("done",0))<=int(memory.get("failed",0)): return 0
	return mini(90,35+15*int(memory.get("done",0)))
