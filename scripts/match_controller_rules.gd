extends RefCounted

# Shared combat inputs. No controller identity, display name or fame bonus.
const VERSION := 5

static func motivation(p: Dictionary) -> float:
	var raw: Variant = p.get("dynamic_career",{})
	var value: Variant = raw.get("motivation",70.0) if raw is Dictionary else 70.0
	return clampf(float(value),0.0,100.0) if (value is int or value is float) and is_finite(float(value)) else 70.0

static func training_factor(p: Dictionary) -> float:
	return clampf(0.65+motivation(p)*0.005,0.65,1.15)

static func record_training(p: Dictionary,day: int,fatigue: float,units: float = 1.0) -> void:
	var raw: Dictionary = p.get("dynamic_career",{}) if p.get("dynamic_career",{}) is Dictionary else {}
	raw["motivation"]=snappedf(clampf(motivation(p)+(0.5 if fatigue<65.0 else -1.0)*maxf(0.0,units),0.0,100.0),0.1)
	raw["last_action"]=day
	p["dynamic_career"]=raw

static func motivation_modifier(p: Dictionary) -> float:
	return (motivation(p)-70.0)*0.10

static func match_delta(rating: float, won: bool) -> float:
	return clampf((rating-1.0)*9.0,-4.5,4.5)+(1.5 if won else -1.5) if is_finite(rating) else 0.0

static func record_match(p: Dictionary, day: int, rating: float, won: bool) -> void:
	if not is_finite(rating): return
	var raw: Dictionary = p.get("dynamic_career",{}) if p.get("dynamic_career",{}) is Dictionary else {}
	raw["motivation"]=snappedf(clampf(motivation(p)+match_delta(rating,won),0.0,100.0),0.1)
	raw["last_action"]=day
	p["dynamic_career"]=raw

static func record_recovery(p: Dictionary, day: int, kind: String) -> void:
	var raw: Dictionary = p.get("dynamic_career",{}) if p.get("dynamic_career",{}) is Dictionary else {}
	if int(raw.get("last_recovery",-1))!=day:
		raw["last_recovery"]=day
		raw["recovery_count"]=0
	if int(raw.get("recovery_count",0))<2:
		raw["recovery_count"]=int(raw.get("recovery_count",0))+1
		raw["motivation"]=snappedf(clampf(motivation(p)+(3.0 if kind=="REST" else 4.0),0.0,100.0),0.1)
	raw["last_action"]=day
	p["dynamic_career"]=raw

# Every premade teammate contributes the existing 0.10 per additional member.
# Merge overlapping/duplicate group records without paying for the same link twice.
static func party_bonus(lobby: Dictionary, roster: Array, side: int) -> float:
	if roster.size()!=10 or side not in [0,1]: return 0.0
	var by_id := {}
	for i in range(5): by_id[str(roster[side*5+i]["id"])]=i
	var groups: Array=lobby.get("party_groups",[]).duplicate() if lobby.get("party_groups",[]) is Array else []
	if lobby.get("party_ids",[]) is Array and not lobby.get("party_ids",[]).is_empty():
		groups.append(["you"]+lobby["party_ids"])
	var labels := [0,1,2,3,4]
	var links := 0
	for group in groups:
		if not group is Array: continue
		var members: Array=[]
		for id in group:
			if by_id.has(str(id)): members.append(int(by_id[str(id)]))
		if members.size()<2: continue
		var first: int=labels[members[0]]
		for i in range(1,members.size()):
			var other: int=labels[members[i]]
			if first==other: continue
			for j in range(5):
				if labels[j]==other: labels[j]=first
			links+=1
	return float(links)*0.10

# Ranked loss state is shared by all controllers. A reaction is a preference,
# not immunity from tilt when the person keeps playing.
static func record_ranked(p: Dictionary, delta: int, day: int) -> void:
	var state: Dictionary = p.get("ranked_psychology",{})
	var elapsed := day-int(state.get("last_day",day))
	var streak := int(state.get("losses",0)) if elapsed>=0 and elapsed<=3 else 0
	streak = mini(8,streak+1) if delta<0 else (0 if delta>0 else streak)
	if delta>0 and day<=int(state.get("until",0)) and str(state.get("reaction","")) in ["CHASE","REST","TRAIN"]:
		state["recovery_wins"]=int(state.get("recovery_wins",0))+1
		if int(state["recovery_wins"])>=2:
			state["reaction"]=""
			state["until"]=0
	elif delta<0:
		state["recovery_wins"]=0
	state["losses"]=streak
	state["last_day"]=day
	if delta<0 and streak>=3 and day>int(state.get("until",0)):
		var style := posmod((str(p.get("id","you"))+"/ranked-personality").hash(),100)
		state["reaction"]="TRAIN" if style<40 else ("REST" if style<75 else "CHASE")
		state["until"]=day+1
	p["ranked_psychology"]=state
