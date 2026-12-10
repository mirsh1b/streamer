extends RefCounted

const LEGACY := 1
const CURRENT := 2
const FIELDS := ["impact_points","team_points","objective_points"]
const WEAPON_VALUE := {"PISTOL":0,"SMG":1,"RIFLE":2,"AWP":2}
const COMPONENTS := ["KPR","ADR","SURVIVAL","KAST","IMPACT","TEAMPLAY","OBJECTIVE"]

static func blank() -> Dictionary:
	return {"impact_points":0.0,"team_points":0.0,"objective_points":0.0}

# Read the actual chronological ledger, never the participant's identity or OVR.
static func round_contributions(events: Array, purchases: Array, winner: int) -> Array:
	var rows: Array=[]
	var weapons: Array[String]=["PISTOL","PISTOL","PISTOL","PISTOL","PISTOL","PISTOL","PISTOL","PISTOL","PISTOL","PISTOL"]
	for i in range(10): rows.append(blank())
	for buy in purchases:
		var i:=int(buy.get("player",-1))
		if i>=0 and i<10: weapons[i]=str(buy.get("weapon","PISTOL"))
	var alive: Array[int]=[5,5]
	var dead: Array[bool]=[false,false,false,false,false,false,false,false,false,false]
	var opening:=true
	var planted:=false
	for e in events:
		var i:=int(e.get("actor",-1))
		var j:=int(e.get("target",-1))
		if i<0 or i>=10 or dead[i]: continue
		var side:=int(i>=5)
		var rival:=1-side
		match str(e.get("type","")):
			"kill":
				if j<0 or j>=10 or dead[j] or int(j>=5)==side: continue
				var weight:=1.0
				if opening: weight+=0.30
				if bool(e.get("trade",false)):
					weight+=0.15
					rows[i]["team_points"]+=0.60
				# Context at the moment of the duel, not hindsight from the final score.
				if alive[side]==1 and alive[rival]>=2: weight+=0.30
				elif alive[side]>=alive[rival]+3: weight*=0.85
				if alive[side]+2<=alive[rival] and not planted and not opening: weight*=0.90
				var weapon:=str(e.get("weapon",weapons[i]))
				var gap:=int(WEAPON_VALUE.get(weapon,0))-int(WEAPON_VALUE.get(weapons[j],0))
				if gap>0: weight*=1.0-0.125*gap
				elif gap<0: weight*=1.0+0.075*(-gap)
				rows[i]["impact_points"]+=weight
				alive[rival]-=1
				dead[j]=true
				opening=false
			"assist","grenade","flash":
				if j>=0 and j<10 and not dead[j] and int(j>=5)!=side:
					rows[i]["team_points"]+=1.0 if e.get("type")=="flash" else clampf(float(e.get("damage",0))/55.0,0.0,1.0)
			"plant":
				if not planted:
					rows[i]["objective_points"]+=0.50 if side==winner else 0.35
					planted=true
			"defuse":
				if planted and side==winner: rows[i]["objective_points"]+=1.0
			"clutch":
				if side==winner: rows[i]["impact_points"]+=0.35
	return rows

# Fixed calibration anchors from V4 neutral/ordinary matches; no lobby-based
# normalization, no rating ceiling. Objective credit has diminishing returns
# because the same designated planter can act in every T-side round.
static func components(row: Dictionary, rounds: int) -> Array[float]:
	if rounds<=0: return [0.0,0.0,0.0,0.0,0.0,0.0,0.0]
	var n:=float(rounds)
	var kpr:=float(row.get("kills",0))/n
	var dpr:=float(row.get("deaths",0))/n
	var adr:=float(row.get("damage",0))/n
	var kast:=clampf(float(row.get("kas",0))/n,0.0,1.0)
	var impact:=float(row.get("impact_points",0.0))/n
	var team:=float(row.get("team_points",0.0))/n
	var objective:=maxf(0.0,float(row.get("objective_points",0.0))/n)
	return [0.25*kpr/0.68,0.20*adr/68.0,0.15*clampf(1.0-dpr,0.0,1.0)/0.32,0.10*kast/0.63,0.15*impact/0.71,0.10*team/0.23,0.20*objective/(objective+0.12)]

static func calculate(row: Dictionary, rounds: int) -> float:
	var total:=0.0
	for part in components(row,rounds): total+=part
	return snappedf(maxf(0.0,total),0.01)

static func version_of(row: Dictionary) -> int:
	return clampi(int(row.get("rating_model_version",LEGACY)),LEGACY,CURRENT)

static func copy_evidence(target: Dictionary, row: Dictionary) -> void:
	if version_of(row)!=CURRENT: return
	target["rating_model_version"]=CURRENT
	for field in FIELDS: target[field]=float(row.get(field,0.0))

# Existing aggregate stats are all legacy until the first versioned result.
# Keep the original aggregate and original match values untouched.
static func rating_records(bucket: Dictionary) -> Dictionary:
	if bucket.get("rating_records") is Dictionary:
		return bucket["rating_records"]
	return {"1":{"matches":int(bucket.get("matches",0)),"rating_sum":float(bucket.get("rating_sum",0.0)),"best_rating":float(bucket.get("best_rating",0.0))}}

# Must be called before the aggregate match count/sum increments.
static func record_rating(bucket: Dictionary, row: Dictionary) -> void:
	var records:=rating_records(bucket)
	var key:=str(version_of(row))
	var record: Dictionary=records.get(key,{"matches":0,"rating_sum":0.0,"best_rating":0.0})
	var rating:=float(row.get("rating",0.0))
	record["matches"]=int(record.get("matches",0))+1
	record["rating_sum"]=float(record.get("rating_sum",0.0))+rating
	record["best_rating"]=maxf(float(record.get("best_rating",0.0)),rating)
	records[key]=record
	bucket["rating_records"]=records
