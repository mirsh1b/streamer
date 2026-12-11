extends RefCounted

# Private, person-owned intent. Randomness only varies an already meaningful
# preference; it cannot invent a reason or select a different account on refresh.
const Traits = preload("res://scripts/npc_chat_personality.gd")
const Lookup = preload("res://scripts/roster_lookup.gd")
const MOTIVES := ["TILT","PROTECT_ELO","FRIENDS","EXPERIMENT","RELAX","ANONYMITY"]
const ROLES := ["ENTRY","RIFLER","AWP","SUPPORT","IGL"]

static func _roll(id: String, salt: String, span: int) -> int:
	return posmod((id+"/alt-intent-v1/"+salt).hash(),span)

static func _number(value: Variant, fallback: float = 0.0) -> float:
	return float(value) if (value is int or value is float) and is_finite(float(value)) else fallback

static func _dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}

static func _recent_losses(p: Dictionary, day: int) -> int:
	var rows: Variant = p.get("history",[])
	if not rows is Array: return 0
	var losses := 0
	for i in range(rows.size()-1,-1,-1):
		var r := _dict(rows[i])
		if not r.has("won") or int(r.get("day",-999))<day-3 or int(r.get("day",day))>day or bool(r["won"]): break
		losses+=1
		if losses>=8: break
	return losses

static func _last_played(a: Dictionary) -> int:
	var rows: Variant=a.get("history",[])
	if rows is Array and not rows.is_empty():
		return int(_dict(rows.back()).get("day",-999))
	return -999

# An existing, recent and compatible friendship is a reason to consider an alt,
# not a fabricated party invitation. Actual queue/party admission still decides.
static func _friend(c: Dictionary,p: Dictionary,elo: int,day: int) -> Dictionary:
	var life := _dict(p.get("career_life"))
	var bonds := _dict(life.get("social_bonds"))
	var best := {}
	var best_score := -1.0
	for raw in bonds:
		var b := _dict(bonds[raw])
		var trust := _number(b.get("trust"),40.0)
		if b.get("status","")!="FRIEND" or trust<55.0 or int(b.get("tension",0))>=35 or int(b.get("cooldown",0))>day or day-int(b.get("last_day",0))>30: continue
		var other := Lookup.active(c.get("faceit_players",[]),str(raw))
		if other.is_empty() or bool(other.get("faceit_no_account",false)): continue
		if int(c.get("faceit_moderation",{}).get("bans",{}).get(str(raw),0))>day: continue
		var rank := int(other.get("elo",650))
		if absi(int(p.get("elo",650))-rank)<900 or absi(elo-rank)>450: continue
		var score := 42.0+trust*0.35-float(absi(elo-rank))*0.025
		if score>best_score or (is_equal_approx(score,best_score) and str(raw)<str(best.get("id",""))):
			best_score=score
			best={"id":str(raw),"elo":rank,"trust":trust,"score":score}
	return best

static func _experiment_role(p: Dictionary) -> String:
	var skills := _dict(p.get("role_skills"))
	var main := str(p.get("preferred_role","RIFLER"))
	var best := ""
	var score := -1.0
	for role in ROLES:
		if role==main: continue
		var value := _number(skills.get(role),-1.0)
		if value>=1.0 and value>score:
			score=value
			best=role
	return best

static func evaluate(c: Dictionary,p: Dictionary,a: Dictionary,day: int) -> Dictionary:
	var id := str(p.get("id",""))
	var traits := Traits.traits(id)
	var ambition := _number(traits.get("ambition"),50.0)
	var patience := _number(traits.get("patience"),50.0)
	var sociability := _number(traits.get("sociability"),50.0)
	var style := str(traits.get("style",""))
	var condition := _dict(p.get("condition"))
	var fatigue := clampf(_number(condition.get("fatigue")),0.0,100.0)
	var confidence := clampf(_number(condition.get("confidence"),50.0),0.0,100.0)
	var motivation := clampf(_number(_dict(p.get("dynamic_career")).get("motivation"),70.0),0.0,100.0)
	var primary_elo := int(p.get("elo",650))
	var alt_elo := int(a.get("elo",650))
	var peak := maxi(primary_elo,int(p.get("peak_elo",_dict(p.get("career_life")).get("peak_elo",primary_elo))))
	var losses := _recent_losses(p,day)
	var friend := _friend(c,p,alt_elo,day)
	var experiment := _experiment_role(p)
	var role_skills := _dict(p.get("role_skills"))
	var role_gap := _number(role_skills.get(str(p.get("preferred_role","RIFLER"))))- _number(role_skills.get(experiment))
	var recent_alt := day-_last_played(a)
	var scores := {}
	if losses>=3 and fatigue<65.0:
		scores["TILT"]=32.0+losses*7.0+(100.0-patience)*0.20+(55.0-confidence)*0.25
	if primary_elo>=2000 and peak-primary_elo>=50 and confidence<58.0 and ambition>=60.0:
		scores["PROTECT_ELO"]=30.0+minf(24.0,float(peak-primary_elo)*0.10)+ambition*0.30+(58.0-confidence)*0.20
	if not friend.is_empty():
		scores["FRIENDS"]=float(friend["score"])+sociability*0.18
	if not experiment.is_empty() and role_gap>=5.0 and fatigue<45.0 and motivation>=55.0:
		scores["EXPERIMENT"]=24.0+minf(18.0,role_gap*0.75)+patience*0.20+(10.0 if style=="ANALYTICAL" else 0.0)
	if motivation<65.0 and fatigue<60.0:
		scores["RELAX"]=23.0+(65.0-motivation)*0.7+(100.0-ambition)*0.26
	if style=="RESERVED" and (primary_elo>=2500 or str(p.get("npc_category",""))=="STREAMER"):
		scores["ANONYMITY"]=32.0+(100.0-sociability)*0.30+minf(16.0,float(primary_elo-2000)*0.018)
	var best := ""
	var strength := -100.0
	for motive in MOTIVES:
		if not scores.has(motive): continue
		var value := float(scores[motive])
		if recent_alt>=0 and recent_alt<=1 and motive!="FRIENDS": value-=18.0
		# Stable individual/date variation, not a separate lottery in matchmaking.
		value+=float(_roll(id,"%d/%s" % [day,motive],13)-6)
		if value>strength:
			strength=value
			best=motive
	return {"reason":best,"score":strength,"role":experiment if best=="EXPERIMENT" else "","friend":str(friend.get("id","")) if best=="FRIENDS" else "","inputs":{"primary_elo":primary_elo,"alt_elo":alt_elo,"peak_elo":peak,"losses":losses,"confidence":confidence,"fatigue":fatigue,"motivation":motivation,"patience":patience,"ambition":ambition,"sociability":sociability}}

static func registration(c: Dictionary,p: Dictionary,day: int) -> Dictionary:
	var candidate := evaluate(c,p,{"elo":650},day)
	# New registration has a materially higher personal threshold than using
	# an account already owned. A motivated candidate may still decide not to pay.
	var threshold := 83.0+float(_roll(str(p.get("id","")),"registration-threshold",16))
	return candidate if float(candidate["score"])>=threshold else {}

static func return_willing(p: Dictionary,expiry: int) -> bool:
	var traits := Traits.traits(str(p.get("id","")))
	var motivation := _number(_dict(p.get("dynamic_career")).get("motivation"),70.0)
	var drive := 25.0+motivation*0.5+_number(traits.get("ambition"),50.0)*0.25
	return drive>=70.0+float(_roll(str(p.get("id","")),"return/%d" % expiry,20))

static func choose(c: Dictionary,p: Dictionary,alternatives: Array,day: int) -> Dictionary:
	var id := str(p.get("id",""))
	var primary := {"day":day,"account":id,"reason":"PRIMARY","role":"","inputs":{}}
	var candidates := alternatives.filter(func(a): return a is Dictionary and not bool(a.get("darknet_contract",false)) and not a.has("retired_day"))
	if candidates.is_empty(): return primary
	candidates.sort_custom(func(a,b): return str(a["id"])<str(b["id"]))
	var return_id := str(p.get("_ac_return_account",""))
	var expiry := int(p.get("_ac_banned_until",0))
	if expiry>0 and day>=expiry and day<expiry+14 and int(p.get("_ac_return_expiry",0))==expiry and not return_id.is_empty():
		for a in candidates:
			if str(a["id"])==return_id:
				return {"day":day,"account":return_id,"reason":"RETURN_AFTER_BAN","role":"","inputs":{"ban_expired":expiry}}
	var best := {}
	for a in candidates:
		var intent := evaluate(c,p,a,day)
		intent["day"]=day
		intent["account"]=str(a["id"])
		if best.is_empty() or float(intent["score"])>float(best["score"]): best=intent
	if bool(p.get("faceit_no_account",false)):
		best["reason"]="ONLY_ACCOUNT"
		best["role"]=""
		return best
	var threshold := 57.0+float(_roll(id,"use-threshold",18))
	if str(best.get("reason","")).is_empty() or float(best.get("score",-100.0))<threshold: return primary
	return best
