extends RefCounted

# Shared rules for every participant. Identity, fame and Elo are not inputs.
const VERSION := 3
const CombatPerformance = preload("res://scripts/match_performance.gd")

static func role_fit(p: Dictionary, role: String) -> float:
	var a: Dictionary = p.get("development",{}).get("attributes",{})
	var base := float(p.get("skill",34.0))
	var keys: Array = {"ENTRY":["aim","reaction","movement"],"AWP":["aim","reaction","positioning"],"RIFLER":["aim","spray","crosshair"],"SUPPORT":["utility","communication","positioning"],"IGL":["game_sense","communication","positioning"]}.get(role,["aim","game_sense","positioning"])
	var total := 0.0
	for key in keys: total += float(a.get(key,base))
	return total / float(keys.size())

static func role_score(p: Dictionary, role: String) -> float:
	var mastery := float(p.get("role_skills",{}).get(role,p.get("skill",34.0)))
	return mastery*0.8 + role_fit(p,role)*0.2

static func primary_bonus(p: Dictionary, role: String, temperament: float) -> float:
	var mastery: Dictionary = p.get("role_skills",{})
	var main := float(mastery.get(role,p.get("skill",34.0)))
	var other := 0.0
	for key in ["ENTRY","AWP","RIFLER","SUPPORT","IGL"]:
		if key != role: other += float(mastery.get(key,p.get("skill",34.0)))/4.0
	return 12.0+maxf(0.0,role_score(p,role)-50.0)*0.65+clampf((main-other)*0.15,0.0,5.0)+temperament*2.0

# Stronger role specialists get the first claim, without locking a famous ID.
static func claim_priority(p: Dictionary, role: String, team: Array, requested: String) -> float:
	var best := role_score(p,role)
	for other in team:
		var wanted := requested if str(other.get("id",""))=="you" and not requested.is_empty() else str(other.get("preferred_role",""))
		if wanted==role: best=maxf(best,role_score(other,role))
	return 2.5*(role_score(p,role)-best)

static func execution_quality(a: Dictionary, weapon: String) -> float:
	# All weapon weight sets sum to 0.55; normalize to the existing 0-100 scale.
	return CombatPerformance.mechanical(a,weapon)/0.55*0.8 + (float(a.get("game_sense",34.0))+float(a.get("positioning",34.0)))*0.1

static func execution_bonus(a: Dictionary, weapon: String) -> float:
	return (execution_quality(a,weapon)-60.0)*0.50

static func initiative(a: Dictionary, weapon: String) -> float:
	return clampf(1.0+(execution_quality(a,weapon)-60.0)*0.003,0.85,1.12)

static func support_quality(a: Dictionary) -> float:
	return clampf((float(a.get("utility",34.0))*0.40+float(a.get("communication",34.0))*0.30+float(a.get("aim",34.0))*0.30)/100.0,0.0,1.0)

static func assist_weight(a: Dictionary, utility: int, role: String, chemistry: float) -> float:
	return (0.65+0.60*support_quality(a))*(1.35 if role=="SUPPORT" and utility>0 else 1.0)*chemistry

static func assist_chance(quality: float, count: int, cohesion: float, trade: bool) -> float:
	if count<=0: return 0.0
	return clampf(0.20+0.12*quality+0.035*float(count-1)+0.04*cohesion+(0.02 if trade else 0.0),0.0,0.46)

static func utility_chance(a: Dictionary, role: String) -> float:
	return clampf(0.30+float(a.get("utility",34.0))*0.004+(0.12 if role=="SUPPORT" else 0.0),0.0,0.85)

static func flash_chance(a: Dictionary, role: String) -> float:
	return clampf(0.45+float(a.get("communication",34.0))*0.002+(0.10 if role=="SUPPORT" else 0.0),0.0,0.80)

static func style(data: Dictionary, preferred_role: String) -> String:
	# An explicit tactical style is an ordinary profile choice; signature text
	# is historical metadata, never a hidden combat modifier.
	var explicit := str(data.get("playing_style",""))
	if explicit in CombatPerformance.STYLES: return explicit
	var a: Dictionary = data.get("attributes",{})
	if preferred_role=="ENTRY": return "AGGRESSIVE"
	if preferred_role=="SUPPORT": return "TEAM_SUPPORT"
	if preferred_role=="IGL": return "TACTICIAN"
	if preferred_role=="RIFLER":
		var awareness := (float(a.get("positioning",34.0))+float(a.get("game_sense",34.0)))*0.5
		var reaction := (float(a.get("aim",34.0))+float(a.get("reaction",34.0))+float(a.get("movement",34.0)))/3.0
		if awareness>=reaction+4.0: return "POSITIONAL"
	var low:=100.0
	var high:=0.0
	for key in ["aim","reaction","crosshair","movement","spray","game_sense","positioning","utility","communication","clutch"]:
		var value:=float(a.get(key,34.0))
		low=minf(low,value)
		high=maxf(high,value)
	if high-low<=12.0: return "COMPLETE"
	return "PRECISION_AWP" if preferred_role=="AWP" else "RIFLE_PRECISION"
