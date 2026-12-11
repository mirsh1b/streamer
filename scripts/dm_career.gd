extends RefCounted
# Compact live aggregates. No replay, simulated bonus points, or fabricated
# historical records. The same slice feeds both the human and NPC ladders.
const Dates = preload("res://scripts/career_dates.gd")
const PRICE := 50
const PLAN_PRICES := [0,50,500,1000]
const PLAN_NAMES := ["FREE","COACH BASIC","COACH PRO","COACH ELITE"]
const Progress = preload("res://scripts/dm_progress.gd")
const TERM := 30*1440
const MIN_RANK_MINUTES := 120
const MIN_RANK_ENCOUNTERS := 100
const MAX_SEASONS := 12
const PRIZES := [200,120,80,60,40]
const PRIZE_FUND := 500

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
	if s.get("season_awards",{}).get("archive",{}).has(key): return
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
	var closed: Dictionary=s.get("season_awards",{}).get("archive",{}).get(str(first),{})
	if not closed.is_empty(): return closed.get("rows",[])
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

# The first eligible month is the current month on installation. Existing
# historical tables remain readable but never create retroactive awards.
static func prize(rank: int) -> int:
	return int(PRIZES[rank-1]) if rank>0 and rank<=PRIZES.size() else 0

static func award_state(s: Dictionary,day: int) -> Dictionary:
	if not s.get("season_awards") is Dictionary:
		var first := Dates.month_bounds(day).x
		s["season_awards"]={"first":first,"next":first,"archive":{},"pending":{},"earned":{},"last_day":-1}
	return s["season_awards"]

static func _credit_award(c: Dictionary,id: String,amount: int,day: int) -> bool:
	if id=="you":
		var contract: Script=load("res://scripts/career_contract_data.gd")
		var wallet: Dictionary=contract.state(c)
		wallet["balance"]=int(wallet.get("balance",0))+amount
		return true
	# Same physical cash wallet as AIM monthly prizes. No extra Chronicle
	# credit here: the daily finance ledger would otherwise pay it twice.
	var market: Script=load("res://scripts/skin_market.gd")
	var wallet: Dictionary=c.get("skin_market",{}).get("npc",{}).get(id,{})
	if wallet.is_empty():
		var world: Script=load("res://scripts/faceit_world.gd")
		var profile: Dictionary=world.profile(c,id)
		if profile.is_empty(): return false
		wallet=market._seed(c,market.state(c),profile,day)
	if wallet.is_empty(): return false
	wallet["balance"]=int(wallet.get("balance",0))+amount
	wallet["prizes"]=int(wallet.get("prizes",0))+amount
	return true

static func sync_awards(c: Dictionary,s: Dictionary,day: int) -> void:
	var awards := award_state(s,day)
	# Called from the DM clock at bucket boundaries; cheap on normal ticks.
	if day<=int(awards["last_day"]): return
	var current := Dates.month_bounds(day).x
	var first := int(awards["next"])
	var archive: Dictionary=awards["archive"]
	var pending: Dictionary=awards["pending"]
	while first<current:
		var key := str(first)
		if not archive.has(key):
			var rows := ladder(s,first).duplicate(true)
			var snapshot := {"rows":rows,"fund":PRIZE_FUND,"awards":{},"paid_days":{},"closed_day":day,"own_total":s.get("career_seasons",{}).get(key,{}).get("you",{}).get("total",blank()).duplicate()}
			for i in range(mini(PRIZES.size(),rows.size())):
				var id := str(rows[i]["id"])
				var amount := prize(i+1)
				snapshot["awards"][id]=amount
				pending[key+":"+id]={"month":first,"id":id,"amount":amount}
			archive[key]=snapshot
			# Frozen final rows replace mutable aggregates for completed prize seasons.
			if s.get("career_seasons") is Dictionary: s["career_seasons"].erase(key)
		first=Dates.month_bounds(first).y+1
		awards["next"]=first
	for token in pending.keys():
		var award: Dictionary=pending[token]
		var id := str(award["id"])
		var amount := int(award["amount"])
		var snapshot: Dictionary=archive[str(award["month"])]
		if snapshot["paid_days"].has(id):
			pending.erase(token)
			continue
		if not _credit_award(c,id,amount,day): continue
		snapshot["paid_days"][id]=day
		awards["earned"][id]=int(awards["earned"].get(id,0))+amount
		pending.erase(token)
	# Mail only after the actual wallet credit (or for a ranked non-winner).
	for key in archive:
		var snapshot: Dictionary=archive[key]
		if bool(snapshot.get("notified",false)): continue
		var rows: Array=snapshot["rows"]
		var own_rank := 0
		for i in range(rows.size()):
			if rows[i]["id"]=="you": own_rank=i+1; break
		if own_rank>0:
			var amount := int(snapshot["awards"].get("you",0))
			if amount>0 and not snapshot["paid_days"].has("you"): continue
			var mail: Script=load("res://scripts/player_mail.gd")
			mail.send(c,"dm-month:"+str(key),"INFO","CYBERSHOKE","DM_MONTHLY_RESULT","","",0,day,{"month":int(key),"rank":own_rank,"points":int(rows[own_rank-1]["points"]),"prize":amount})
		snapshot["notified"]=true
	awards["last_day"]=day

static func active(f: Dictionary,at: int) -> bool:
	return int(f.get("dm_coach_until",0))>at

# Old paid licences retain BASIC access until their original expiry.
static func tier(f: Dictionary,at: int) -> int:
	return clampi(int(f.get("dm_coach_tier",1)),1,3) if active(f,at) else 0

static func price(plan: int) -> int:
	return int(PLAN_PRICES[plan]) if plan>=1 and plan<=3 else -1

static func quote(f: Dictionary,at: int,plan: int) -> int:
	var current := tier(f,at)
	if plan<1 or plan>3 or plan<=current: return -1
	if current==0: return price(plan)
	# Upgrade only for the remaining term. No reset of the paid calendar.
	var remaining := clampi(int(f.get("dm_coach_until",0))-at,1,TERM)
	return maxi(1,ceili(float(price(plan)-price(current))*float(remaining)/float(TERM)))

static func buy(f: Dictionary,at: int,reserve: int = 0,plan: int = 1) -> bool:
	var cost := quote(f,at,plan)
	if f.is_empty() or cost<0 or int(f.get("balance",0))-maxi(0,reserve)<cost: return false
	var current := tier(f,at)
	f["balance"]=int(f["balance"])-cost
	if current==0: f["dm_coach_until"]=at+TERM
	f["dm_coach_tier"]=plan
	f["dm_coach_spent"]=int(f.get("dm_coach_spent",0))+cost
	return true

static func observe(p: Dictionary,entry: Dictionary,day: int) -> void:
	if not entry.has("rating") or not entry.has("won"): return
	var diary: Array=p.get("dm_coach_matches",[])
	var match_id := str(entry.get("profile_match_id",""))
	if not match_id.is_empty() and match_id!="0" and diary.any(func(r): return str(r.get("id",""))==match_id): return
	diary.append({"id":match_id,"day":day,"rating":float(entry["rating"]),"ow":int(entry.get("opening_win",0)),"ol":int(entry.get("opening_loss",0)),"opening_known":entry.has("opening_win") and entry.has("opening_loss")})
	while diary.size()>20: diary.pop_front()
	p["dm_coach_matches"]=diary

static func report(p: Dictionary,s: Dictionary,id: String,day: int,plan: int = 1) -> Dictionary:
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
	if plan>=2:
		var recent := dm_window(s,id,day,7)
		var previous := dm_window(s,id,day-7,7)
		out["weapons"]=weapons
		out["recent"]=recent
		out["previous"]=previous
		# Recent weakness is actionable only with an adequate measured sample.
		if out["reason"]=="MAINTAIN":
			var weakest := 0.47
			for w in recent["weapons"]:
				var a: Array=recent["weapons"][w]
				if int(a[0])<30 or int(a[1])+int(a[2])<50: continue
				var rate := float(int(a[1])+20)/float(int(a[1])+int(a[2])+40)
				if rate<weakest:
					weakest=rate
					out["weapon"]=w
					out["style"]="SPRAY" if w in ["AK-47","M4A1-S","M4A4"] else ("FLICK" if w=="AWP" else "TAP")
					out["reason"]="WEAPON"
	if plan>=3:
		# A rolling, optional programme. The player still pays time and energy.
		var recent_total: Array=out["recent"]["total"]
		var busy := int(recent_total[0])>=300
		var focused: bool = str(out["reason"]) in ["OPENING","WEAPON"]
		out["duration"]=15 if busy else (45 if focused else 30)
		out["programme"]=[int(out["duration"]),0,30,0,30,0,15]
		if id=="you": out["warmup"]=Progress.faceit_period(s,day,30)
	return out

# Read-only aggregation. Missing days are not fabricated as zero-performance days.
static func dm_window(s: Dictionary,id: String,day: int,length: int) -> Dictionary:
	var total := blank()
	var weapons := {}
	var active_days := 0
	var book: Dictionary=s.get("profile_days",{}).get(id,{}).get("days",{})
	for key in book:
		if int(key)<maxi(1,day-length+1) or int(key)>day: continue
		var entries: Dictionary=book[key].get("weapons",{})
		var minutes := 0
		for w in entries:
			var a: Array=entries[w]
			if int(a[0])<=0: continue
			minutes+=int(a[0])
			add(total,[a[1],a[2],a[3]],int(a[0]))
			var v: Array=weapons.get(w,blank())
			add(v,[a[1],a[2],a[3]],int(a[0]))
			weapons[w]=v
		if minutes>0: active_days+=1
	return {"total":total,"weapons":weapons,"active_days":active_days}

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
	if posmod((id+"/coach-buy/"+str(day)).hash(),100)<65:
		var available := int(f.get("balance",0))-maxi(0,reserve)
		var preference := posmod((id+"/coach-plan").hash(),100)
		# Expensive analysis is a discretionary purchase, not a mandatory NPC tax.
		var plan := 1
		if available>=price(3)*5 and int(p.get("elo",0))>=2400 and preference<8: plan=3
		elif available>=price(2)*5 and int(p.get("elo",0))>=1800 and preference<30: plan=2
		buy(f,at,reserve,plan)

static func npc_drill(c: Dictionary,p: Dictionary,at: int) -> Dictionary:
	var f: Dictionary=c.get("skin_market",{}).get("npc",{}).get(str(p.get("id","")),{})
	if not active(f,at): return {}
	var day := floori(float(at)/1440.0)+1
	var id := str(p["id"])
	# Paid advice is optional. No extra hours or skill multipliers.
	if posmod((id+"/coach-follow/"+str(day)).hash(),100)>=65: return {}
	var r := report(p,c.get("cybershoke",{}),id,day,tier(f,at))
	return r if r["reason"] in ["OPENING","WEAPON","MAINTAIN"] else {}
