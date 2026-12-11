extends RefCounted
# Persistent, bounded market memory; never awards cash or simulates matches.
const REVIEW_LIMIT := 32
const LINK_LIMIT := 32
const Shift = preload("res://scripts/darknet_shift_plan.gd")
const Dates = preload("res://scripts/career_dates.gd")
const Policy = preload("res://scripts/darknet_worker_policy.gd")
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

static func record(s: Dictionary,id: String,client: String,partner: String,day: int,success: bool,paid: int,maps: int,status: String,contract: Dictionary={},role: String="") -> void:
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
	# Retain a small public summary after the global transaction archive rolls
	# over. Never store account IDs, client identity or match identifiers here.
	var review: Dictionary={"day":day,"success":success,"status":status,"paid":paid,"maps":maps}
	if not contract.is_empty():
		var detail: Dictionary={"role":role}
		for key in ["accepted","deadline","ready_day","start","target","final_elo","escrow","fee","refund","net_match_delta"]:
			var v: Variant=contract.get(key)
			if v is int or v is float: detail[key]=int(v)
		detail["failure_reason"]=str(contract.get("failure_reason",""))
		var recent: Array=[]
		for item in contract.get("recent_results",[]).slice(0,12):
			if item is Dictionary and item.has("day") and item.has("delta") and item.has("elo"):
				recent.append({"day":int(item["day"]),"delta":int(item["delta"]),"elo":int(item["elo"])})
		detail["recent_results"]=recent
		review["detail"]=detail
		# Private deduplication token, not a display identifier.
		var token:=str(contract.get("id",""))
		if not token.is_empty(): review["order_token"]=token.sha256_text()
	row["reviews"].push_front(review)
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
	# Shared calendar; mild demand seasonality only, no cash minting.
	var month:=int(Dates.date(maxi(1,day))["month"])
	return 115 if month in [6,7,8,12] else 90 if month in [5,9] else 100

# Capture the already-evaluated queue result only once per worker/tick.
# Store counts, never individual round or minute logs.
static func active_queue_contracts(c: Dictionary,day: int) -> Dictionary:
	var s: Dictionary=c.get("darknet_service",{})
	var result: Dictionary={}
	for id in s.get("npc_active",{}):
		var row: Dictionary=s["npc_active"][id]
		if not Policy.is_boost(row) or int(row.get("ready_day",0))>0 or day>int(row.get("deadline",0)): continue
		result[str(id)]=row
		var helper:=str(row.get("helper",""))
		if not helper.is_empty(): result[helper]=row
	var human: Dictionary=s.get("active",{})
	var partner:=str(human.get("helper",""))
	if Policy.is_boost(human) and not partner.is_empty() and int(human.get("ready_day",0))==0 and day<=int(human.get("deadline",0)):
		result[partner]=human
	return result

static func observe(row: Dictionary,worker: String,tick: int,reason: String,channel: String="queue") -> void:
	if row.is_empty() or reason.is_empty(): return
	var last: Dictionary=row.get(channel+"_last_tick",{})
	if int(last.get(worker,-1))>=tick: return
	last[worker]=tick
	var counts: Dictionary=row.get(channel+"_samples",{})
	counts[reason]=int(counts.get(reason,0))+1
	row[channel+"_last_tick"]=last
	row[channel+"_samples"]=counts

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
	if (a.has("kind") and not Policy.is_boost(a)) or int(a.get("ready_day",0))>0 or day>int(a.get("deadline",0)): return false
	var shift: Dictionary=a.get("work_shift",{})
	if int(shift.get("day",0))==day: return Shift.inside(shift,day,minute)
	# Legacy contracts and manual human invitations use their old intent until planned.
	# Same deterministic intent for a pair. Availability, sleep, work shifts,
	# club events, fatigue and all daily/weekly limits remain normal queue gates.
	return posmod(hash(str(a.get("id",lead))+"/work/"+str(day)+"/"+str(floori(float(minute)/15.0))),100)<65

# One record per customer, independent of bounded public reviews/history.
static func customer(s: Dictionary,id: String) -> Dictionary:
	return s.get("customer_memory",{}).get(id,{})

static func note_customer(s: Dictionary,id: String,executor: String,day: int,status: String) -> void:
	if id.is_empty() or status=="SERVICE_REMOVED": return
	if not s.get("customer_memory") is Dictionary: s["customer_memory"]={}
	var row: Dictionary=s["customer_memory"].get(id,{"done":0,"failed":0,"unassigned":0,"preferred":"","repeated":0,"repeat_worker":0})
	# Long-lived private customer -> lead links, independent of the public
	# review limit. One row per actual business relationship, not per match.
	if not executor.is_empty() and executor!=id and status!="UNASSIGNED":
		var links: Dictionary=row.get("worker_links",{}) if row.get("worker_links",{}) is Dictionary else {}
		var link: Dictionary=links.get(executor,{})
		# Legacy direct evidence is the completed customer link of this worker.
		# Work.record has already counted the current outcome in production.
		if link.is_empty() and str(row.get("preferred",""))==executor:
			var old: Dictionary=profile(s,executor).get("customers",{}).get(id,{})
			link={"done":maxi(1,int(old.get("done",0))-int(status=="COMPLETED")),"failed":maxi(0,int(old.get("failed",0))-int(status!="COMPLETED"))}
		var key:="done" if status=="COMPLETED" else "failed"
		link[key]=int(link.get(key,0))+1
		link["last"]=day
		link["last_status"]=status
		links[executor]=link
		row["worker_links"]=links
	if status=="COMPLETED":
		if int(row["done"])>0: row["repeated"]=int(row["repeated"])+1
		if not executor.is_empty() and executor==str(row["preferred"]): row["repeat_worker"]=int(row["repeat_worker"])+1
		row["done"]=int(row["done"])+1
		row["preferred"]=executor
		row["next_day"]=day+21
	elif status=="UNASSIGNED":
		row["unassigned"]=int(row["unassigned"])+1
		row["next_day"]=day+28
	else:
		row["failed"]=int(row["failed"])+1
		if executor==str(row["preferred"]):
			row["preferred"]=""
			# A failed order revokes the preferred worker; another proven lead
			# may remain trusted. The existing retry cooldown still applies.
			var links: Dictionary=row.get("worker_links",{})
			var best:=-1
			for other in links:
				if str(other)==executor or not trusted_link(links[other]): continue
				var score:=int(links[other].get("done",0))-int(links[other].get("failed",0))
				if score>best or (score==best and str(other)<str(row["preferred"])):
					best=score
					row["preferred"]=str(other)
		row["next_day"]=day+(84 if status=="BANNED" else 56)
	row["last_day"]=day
	row["last_status"]=status
	s["customer_memory"][id]=row

# Private projections, never exposed by the global executor directory.
static func trusted_link(link: Dictionary) -> bool:
	return int(link.get("done",0))>=2 and int(link.get("done",0))>int(link.get("failed",0)) and str(link.get("last_status",""))=="COMPLETED"

static func customer_network(s: Dictionary,client: String) -> Dictionary:
	var memory:=customer(s,client)
	var direct: Dictionary={}
	for id in memory.get("worker_links",{}):
		var raw: Variant=memory["worker_links"][id]
		if raw is Dictionary and not str(id).is_empty() and str(id)!=client:
			direct[str(id)]=raw
	# The old preferred field is evidence of a past successful order, not
	# evidence of every past contract. Never reconstruct unknown clients.
	var previous:=str(memory.get("preferred",""))
	if not previous.is_empty() and previous!=client and not direct.has(previous) and int(memory.get("done",0))>0:
		var old: Dictionary=profile(s,previous).get("customers",{}).get(client,{})
		direct[previous]={"done":maxi(1,int(old.get("done",0))),"failed":int(old.get("failed",0)),"last":int(memory.get("last_day",0)),"last_status":"COMPLETED"}
	var recommended: Dictionary={}
	var circle: Array[String]=[]
	var sources: Array=direct.keys()
	sources.sort()
	for source in sources:
		var link: Dictionary=direct[source]
		if str(link.get("last_status",""))!="COMPLETED" or int(link.get("done",0))<=int(link.get("failed",0)): continue
		if trusted_link(link): circle.append(str(source))
		# One hop only: a known successful worker can introduce an actual
		# proven coworker. No roster scan, no public skill or ownership lookup.
		var partners: Dictionary=profile(s,str(source)).get("partners",{})
		for id in partners:
			var partner: Dictionary=partners[id]
			if str(id).is_empty() or str(id)==client or str(id)==str(source) or direct.has(str(id)): continue
			if int(partner.get("done",0))<2 or int(partner.get("done",0))<=int(partner.get("failed",0)): continue
			var reverse: Dictionary=profile(s,str(id)).get("partners",{}).get(str(source),{})
			if int(reverse.get("done",0))<2 or int(reverse.get("done",0))<=int(reverse.get("failed",0)): continue
			if not recommended.has(str(id)):
				recommended[str(id)]=str(source)
	return {"direct":direct,"recommended":recommended,"circle":circle}

static func network_signal(network: Dictionary,worker: String) -> Dictionary:
	var direct: Dictionary=network.get("direct",{}).get(worker,{})
	if not direct.is_empty():
		var done:=int(direct.get("done",0))
		var failed:=int(direct.get("failed",0))
		var last_failed:=str(direct.get("last_status","")) not in ["","COMPLETED"]
		return {"kind":"DISTRUST" if last_failed or failed>=done else ("CIRCLE" if trusted_link(direct) else "KNOWN"),"score":clampf(done*18.0-failed*26.0-(25.0 if last_failed else 0.0),-125.0,65.0),"done":done,"failed":failed}
	var source:=str(network.get("recommended",{}).get(worker,""))
	if not source.is_empty(): return {"kind":"REFERRED","score":25.0,"source":source}
	return {"kind":"UNKNOWN","score":0.0}

# Only return the worker's own aggregate business relationships to their UI.
static func relationship_summary(s: Dictionary,worker: String) -> Dictionary:
	var result: Dictionary={"known":0,"circle":0,"distrust":0}
	for client in s.get("customer_memory",{}):
		var row:=customer(s,str(client))
		var link: Dictionary=row.get("worker_links",{}).get(worker,{})
		if link.is_empty() and str(row.get("preferred",""))==worker and int(row.get("done",0))>0:
			var old: Dictionary=profile(s,worker).get("customers",{}).get(str(client),{})
			link={"done":maxi(1,int(old.get("done",0))),"failed":int(old.get("failed",0)),"last_status":"COMPLETED"}
		if link.is_empty(): continue
		result["known"]+=1
		if trusted_link(link): result["circle"]+=1
		elif str(link.get("last_status",""))!="COMPLETED" or int(link.get("failed",0))>=int(link.get("done",0)): result["distrust"]+=1
	return result

static func repeat_interest(row: Dictionary) -> int:
	return 60 if int(row.get("done",0))>0 and not str(row.get("preferred","")).is_empty() and str(row.get("last_status","")) in ["COMPLETED","UNASSIGNED"] else 0

static func _slots(person: Dictionary,day: int,c: Dictionary={},from_minute: int=0) -> Array:
	if person.is_empty(): return []
	var activity=load("res://scripts/npc_activity.gd")
	if activity.personal_day_off(person,day) or activity.rating_reaction(person,day)=="REST": return []
	# Whole-day fixtures still block contracts. A training reservation only
	# blocks its actual time range, not the person's entire evening.
	if not c.is_empty() and not activity.commitment(c,person,day,0,true,true).is_empty(): return []
	var slots:=Shift.slots_in_windows(activity.forecast_ranked_windows(person,day,from_minute))
	if c.is_empty(): return slots
	var team: Dictionary=c.get("team_life",{}).get("plan",{})
	var id:=str(person.get("id",""))
	var reserved:=int(team.get("day",0))==day and team.get("reserved",{}).has(id)
	var end:=clampi(int(team.get("ends",{}).get(id,1170)),990,1440)
	# Keep the entire match-sized session outside known club practice and
	# the evening preparation gate. No new availability or extra quota.
	var preparation: bool=not str(activity.commitment(c,person,day,1260,false,true)).is_empty()
	return slots.filter(func(minute):
		var at:=int(minute)
		return (not reserved or at+Shift.STEP<=990 or at>=end) and (not preparation or at+Shift.STEP<=1260))

# A pair needs sustainable common hours, not merely one overlapping session.
# Use the same calendar windows and normal daily/weekly quotas as solo play.
static func duo_schedule(lead: Dictionary,partner: Dictionary,day: int,c: Dictionary={},distance: int=200) -> bool:
	if lead.is_empty() or partner.is_empty(): return false
	var activity=load("res://scripts/npc_activity.gd")
	var a:=lead.duplicate()
	var b:=partner.duplicate()
	for p in [a,b]:
		for key in ["npc_activity","condition"]:
			if p.get(key) is Dictionary: p[key]=p[key].duplicate(true)
	var a_used: Dictionary={}
	var b_used: Dictionary={}
	var paired_a_used: Dictionary={}
	a_used[activity.week(day)]=activity.week_count(a,day)
	paired_a_used[activity.week(day)]=activity.week_count(a,day)
	b_used[activity.week(day)]=activity.week_count(b,day)
	var solo:=0
	var together:=0
	var budget:=Policy.daily_work_minutes(distance)
	var common_days:=0
	for at in range(day,day+7):
		var wk: int=activity.week(at)
		var minute:=int(c.get("calendar",{}).get("minute",0)) if at==int(c.get("day",0)) else 0
		var sa:=_slots(a,at,c,minute)
		var sb:=_slots(b,at,c,minute)
		var qa: int=activity.daily_limit(a,at)-int(activity.count(a,at) if at==day else 0)
		var qb: int=activity.daily_limit(b,at)-int(activity.count(b,at) if at==day else 0)
		var a_left:=maxi(0,int(activity.weekly_limit(a))-int(a_used.get(wk,0)))
		var b_left:=maxi(0,int(activity.weekly_limit(b))-int(b_used.get(wk,0)))
		var paired_a_left:=maxi(0,int(activity.weekly_limit(a))-int(paired_a_used.get(wk,0)))
		var a_maps:=maxi(0,mini(mini(qa,a_left),Shift.map_capacity(sa,[],false,budget)))
		var shared:=maxi(0,mini(mini(mini(qa,qb),mini(paired_a_left,b_left)),Shift.map_capacity(sa,sb,true,budget)))
		solo+=a_maps
		together+=shared
		common_days+=int(shared>0)
		a_used[wk]=int(a_used.get(wk,0))+a_maps
		b_used[wk]=int(b_used.get(wk,0))+shared
		paired_a_used[wk]=int(paired_a_used.get(wk,0))+shared
	return common_days>=2 and together>=3 and together*5>=solo*3

static func overlap(lead: Dictionary,partner: Dictionary,day: int,c: Dictionary={}) -> bool:
	if lead.is_empty() or partner.is_empty(): return false
	for d in range(day,day+3):
		var minute:=int(c.get("calendar",{}).get("minute",0)) if d==int(c.get("day",0)) else 0
		if int(Shift.choose("overlap",d,_slots(lead,d,c,minute),_slots(partner,d,c,minute),true)["start"])>=0: return true
	return false

# Compare real earned rating with elapsed contract time. Behind schedule?
# Prioritize additional free slots, without overriding sleep or match limits.
static func work_budget(contract: Dictionary,day: int) -> int:
	var gap:=absi(int(contract.get("target",0))-int(contract.get("start",0)))
	var base:=Policy.daily_work_minutes(gap)
	var accepted:=int(contract.get("accepted",day))
	var due:=int(contract.get("deadline",day))
	var duration:=maxi(1,due-accepted)
	var elapsed:=clampi(day-accepted,0,duration)
	var direction:=1 if int(contract.get("target",0))>=int(contract.get("start",0)) else -1
	var progress:=clampi(direction*int(contract.get("net_match_delta",0)),0,gap)
	var behind:=elapsed>=3 and progress*duration<gap*elapsed
	var urgent:=due-day<=maxi(3,ceili(float(duration)*0.25))
	return mini(540,base+(120 if behind or urgent else 0))

static func plan(contract: Dictionary,day: int,lead: Dictionary,partner: Dictionary={},not_before: int=0,c: Dictionary={}) -> void:
	if int(contract.get("work_shift",{}).get("day",0))==day: return
	if int(contract.get("ready_day",0))>0 or day>int(contract.get("deadline",0)): return
	var paired:=not str(contract.get("helper","")).is_empty()
	contract["work_shift"]=Shift.intensive(str(contract.get("id","")),day,_slots(lead,day,c,not_before),_slots(partner,day,c,not_before) if paired else [],paired,not_before,work_budget(contract,day))
