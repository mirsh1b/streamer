extends RefCounted
# Compact live aggregates. No replay, simulated bonus points, or fabricated
# historical records. The same slice feeds both the human and NPC ladders.
const Dates = preload("res://scripts/career_dates.gd")
const PRICE := 50
const TERM := 30*1440
const MIN_RANK_MINUTES := 120
const MIN_RANK_ENCOUNTERS := 100
const MAX_SEASONS := 12

static func blank() -> Array:
	return [0,0,0,0]

static func add(a: Array,count: Array,minutes: int) -> void:
	a[0]=int(a[0])+minutes
	for i in range(3): a[i+1]=int(a[i+1])+int(count[i])

static func month(s: Dictionary,day: int) -> int:
	if int(s.get("career_month_day",-1))!=day:
		s["career_month_day"]=day
		s["career_month"]=Dates.month_bounds(day).x
	return int(s["career_month"])

static func record(s: Dictionary,p: Dictionary,map_name: String,day: int,minutes: int,count: Array,n: int,opposition: float) -> void:
	if minutes<=0 or n<2: return
	var id := str(p.get("id",""))
	if id.is_empty(): return
	if not s.get("career_profiles") is Dictionary: s["career_profiles"]={}
	var profiles: Dictionary=s["career_profiles"]
	var profile: Dictionary=profiles.get(id,{})
	if profile.is_empty(): profile={"since":day,"total":blank(),"maps":{},"weapons":{},"sessions":0,"last_visit":"","last_day":day}
	add(profile["total"],count,minutes)
	for pair in [["maps",map_name],["weapons",str(p["weapon"])]]:
		var group: Dictionary=profile[pair[0]]
		var value: Array=group.get(pair[1],blank())
		add(value,count,minutes)
		group[pair[1]]=value
	# Existing live NPC rows have joined_at; unknown legacy visits are not guessed.
	if p.has("joined_at"):
		var visit := map_name+"/"+str(p["joined_at"])
		if str(profile["last_visit"])!=visit:
			profile["sessions"]=int(profile["sessions"])+1
			profile["last_visit"]=visit
	profile["last_day"]=day
	profile["name"]=str(p.get("name",id))
	profiles[id]=profile
	# Crowded DM only; do not farm a single weak opponent for ranked points.
	if n<6: return
	var key := str(month(s,day))
	if not s.get("career_seasons") is Dictionary: s["career_seasons"]={}
	var seasons: Dictionary=s["career_seasons"]
	if not seasons.has(key):
		seasons[key]={}
		var keys := seasons.keys()
		keys.sort_custom(func(a,b): return int(a)<int(b))
		while keys.size()>MAX_SEASONS: seasons.erase(keys.pop_front())
	var season: Dictionary=seasons[key]
	var r: Dictionary=season.get(id,{})
	if r.is_empty(): r={"name":str(p.get("name",id)),"total":blank(),"weighted_k":0.0,"weighted_d":0.0}
	add(r["total"],count,minutes)
	# Opponent strength is the actual mean power of the other occupants.
	# Shrink the effect so strong opponents matter without dominating results.
	var weight := clampf(0.75+opposition/100.0*0.5,0.75,1.25)
	r["weighted_k"]=float(r["weighted_k"])+float(count[0])*weight
	r["weighted_d"]=float(r["weighted_d"])+float(count[1])/weight
	# Daily rate variance is independent of how each combat day was sliced.
	if int(r.get("rate_day",-1))!=day:
		if float(r.get("rate_k",0.0))+float(r.get("rate_d",0.0))>=50.0:
			var rate := _daily_rate(r)
			r["rate_days"]=int(r.get("rate_days",0))+1
			r["rate_sum"]=float(r.get("rate_sum",0.0))+rate
			r["rate_sq"]=float(r.get("rate_sq",0.0))+rate*rate
		r["rate_day"]=day
		r["rate_k"]=0.0
		r["rate_d"]=0.0
	r["rate_k"]=float(r["rate_k"])+float(count[0])*weight
	r["rate_d"]=float(r["rate_d"])+float(count[1])/weight
	r["name"]=str(p.get("name",id))
	season[id]=r

static func _daily_rate(r: Dictionary) -> float:
	var k := float(r.get("rate_k",0.0))
	var d := float(r.get("rate_d",0.0))
	return (k+20.0)/(k+d+40.0)

static func points(r: Dictionary) -> int:
	# Bayesian smoothing: small samples cannot dominate via a lucky streak.
	var k := float(r.get("weighted_k",0.0))
	var d := float(r.get("weighted_d",0.0))
	var days := int(r.get("rate_days",0))
	var sum := float(r.get("rate_sum",0.0))
	var squared := float(r.get("rate_sq",0.0))
	if float(r.get("rate_k",0.0))+float(r.get("rate_d",0.0))>=50.0:
		var rate := _daily_rate(r)
		days+=1
		sum+=rate
		squared+=rate*rate
	var deviation := sqrt(maxf(0.0,squared/days-pow(sum/days,2.0))) if days>=3 else 0.0
	return clampi(roundi(2000.0*(k+100.0)/(k+d+200.0)-100.0*deviation),0,2000)

static func ladder(s: Dictionary,first: int) -> Array:
	var result := []
	var season: Dictionary=s.get("career_seasons",{}).get(str(first),{})
	for id in season:
		var r: Dictionary=season[id]
		var totals: Array=r["total"]
		if int(totals[0])<MIN_RANK_MINUTES or int(totals[1])+int(totals[2])<MIN_RANK_ENCOUNTERS: continue
		result.append({"id":str(id),"name":str(r["name"]),"total":totals,"points":points(r)})
	result.sort_custom(func(a,b):
		if int(a["points"])==int(b["points"]): return str(a["id"])<str(b["id"])
		return int(a["points"])>int(b["points"]))
	return result

static func active(f: Dictionary,at: int) -> bool:
	return int(f.get("dm_coach_until",0))>at

static func buy(f: Dictionary,at: int,reserve: int = 0) -> bool:
	if f.is_empty() or active(f,at) or int(f.get("balance",0))-maxi(0,reserve)<PRICE: return false
	f["balance"]=int(f["balance"])-PRICE
	f["dm_coach_until"]=at+TERM
	f["dm_coach_spent"]=int(f.get("dm_coach_spent",0))+PRICE
	return true

static func observe(p: Dictionary,entry: Dictionary,day: int) -> void:
	if not entry.has("rating") or not entry.has("won"): return
	var diary: Array=p.get("dm_coach_matches",[])
	var match_id := str(entry.get("profile_match_id",""))
	if not match_id.is_empty() and match_id!="0" and diary.any(func(r): return str(r.get("id",""))==match_id): return
	diary.append({"id":match_id,"day":day,"rating":float(entry["rating"]),"ow":int(entry.get("opening_win",0)),"ol":int(entry.get("opening_loss",0)),"opening_known":entry.has("opening_win") and entry.has("opening_loss")})
	while diary.size()>20: diary.pop_front()
	p["dm_coach_matches"]=diary

static func report(p: Dictionary,s: Dictionary,id: String,day: int) -> Dictionary:
	var rows: Array=p.get("dm_coach_matches",p.get("adaptive_training",{}).get("matches",[]) if id!="you" else [])
	var n := 0
	var rating := 0.0
	var ow := 0
	var ol := 0
	for r in rows:
		if int(r.get("day",0))<day-29 or int(r.get("day",0))>day: continue
		n+=1
		rating+=float(r.get("rating",0))
		if bool(r.get("opening_known",false)):
			ow+=int(r.get("ow",0))
			ol+=int(r.get("ol",0))
	var dm: Array=blank()
	var weapons := {}
	var book: Dictionary=s.get("profile_days",{}).get(id,{}).get("days",{})
	for key in book:
		if int(key)<day-29 or int(key)>day: continue
		for w in book[key].get("weapons",{}):
			var a: Array=book[key]["weapons"][w]
			add(dm,[a[1],a[2],a[3]],int(a[0]))
			var total: Array=weapons.get(w,blank())
			add(total,[a[1],a[2],a[3]],int(a[0]))
			weapons[w]=total
	var out := {"matches":n,"rating":rating/maxf(1.0,float(n)),"ow":ow,"ol":ol,"dm":dm,"weapon":"AK-47","style":"BALANCED","duration":30,"reason":"INSUFFICIENT"}
	if n>=5 and ow+ol>=8 and float(ow)/float(ow+ol)<0.45:
		out["reason"]="OPENING"
		out["style"]="TAP"
	elif int(dm[0])>=60:
		var worst := 1.0
		for w in weapons:
			var a: Array=weapons[w]
			if int(a[0])<30 or int(a[1])+int(a[2])<50: continue
			var rate := float(a[1]+20)/float(a[1]+a[2]+40)
			if rate<worst and rate<0.47:
				worst=rate
				out["weapon"]=w
				out["style"]="SPRAY" if w in ["AK-47","M4A1-S","M4A4"] else ("FLICK" if w=="AWP" else "TAP")
				out["reason"]="WEAPON"
		if out["reason"]=="INSUFFICIENT":
			out["reason"]="MAINTAIN"
	elif n>=5:
		out["reason"]="MAINTAIN"
	return out

static func consider(c: Dictionary,p: Dictionary,f: Dictionary,day: int,reserve: int) -> void:
	var at := (day-1)*1440
	if p.has("retired_day") or bool(p.get("is_alias",false)) or active(f,at) or day<int(f.get("dm_coach_review",1)): return
	if int(f.get("balance",0))-reserve<PRICE: return
	var diary: Array=p.get("dm_coach_matches",p.get("adaptive_training",{}).get("matches",[]))
	var practice: Dictionary=p.get("dm_practice",{})
	if diary.size()<5 or int(practice.get("day",0))<day-7: return
	var id := str(p.get("id",""))
	if id.is_empty() or id=="you" or id.begins_with("npc_alt_"): return
	f["dm_coach_review"]=day+7+posmod((id+"/coach-review/"+str(day)).hash(),7)
	if posmod((id+"/coach-interest").hash(),100)>=18: return
	var evidence := report(p,c.get("cybershoke",{}),id,day)
	if evidence["reason"] not in ["OPENING","WEAPON"]: return
	if posmod((id+"/coach-buy/"+str(day)).hash(),100)<65: buy(f,at,reserve)

static func npc_drill(c: Dictionary,p: Dictionary,at: int) -> Dictionary:
	var f: Dictionary=c.get("skin_market",{}).get("npc",{}).get(str(p.get("id","")),{})
	if not active(f,at): return {}
	var day := floori(float(at)/1440.0)+1
	var id := str(p["id"])
	# Paid advice is optional. No extra hours or skill multipliers.
	if posmod((id+"/coach-follow/"+str(day)).hash(),100)>=65: return {}
	var r := report(p,c.get("cybershoke",{}),id,day)
	return r if r["reason"] in ["OPENING","WEAPON","MAINTAIN"] else {}
