extends RefCounted
const GROUPS := ["AGGRESSIVE","SNIPER","PASSIVE","PRO","PEER"]
const RIVAL_LIMIT := 512
const MIN_DUELS := 8

static func groups(other: Dictionary,own_elo: int) -> Array:
	var result := []
	var style := str(other.get("playing_style",""))
	if style=="AGGRESSIVE": result.append("AGGRESSIVE")
	if str(other.get("weapon",""))=="AWP": result.append("SNIPER")
	if style in ["POSITIONAL","TEAM_SUPPORT","TACTICIAN"]: result.append("PASSIVE")
	if bool(other.get("pro",false)): result.append("PRO")
	if absi(int(other.get("elo",0))-own_elo)<=200: result.append("PEER")
	return result

static func add_pair(target: Dictionary,key: String,k: int,d: int) -> void:
	var entry: Array = target.get(key,[0,0])
	entry[0]=int(entry[0])+k
	entry[1]=int(entry[1])+d
	target[key]=entry

# Only this slice's real encounters are passed in. Categories overlap.
static func observe_slice(active: Dictionary,rows: Array,pairs: Dictionary,day: int) -> void:
	if pairs.is_empty(): return
	var own_elo := 0
	for row in rows:
		if row["id"]=="you": own_elo=int(row["elo"])
	var breakdown: Dictionary = active.get("opponent_types",{})
	var names: Dictionary = active.get("rival_names",{})
	var rivals: Dictionary = active.get("rival_pairs",{})
	var total: Array = active.get("classified_duels",[0,0])
	for row in rows:
		var id := str(row["id"])
		if not pairs.has(id): continue
		var pair: Array = pairs[id]
		var k := int(pair[0])
		var d := int(pair[1])
		total[0]=int(total[0])+k
		total[1]=int(total[1])+d
		for group in groups(row,own_elo): add_pair(breakdown,group,k,d)
		names[id]=str(row.get("name",id))
		var rival: Dictionary = rivals.get(id,{"wins":0,"losses":0})
		rival["wins"]=int(rival["wins"])+k
		rival["losses"]=int(rival["losses"])+d
		rivals[id]=rival
	active["rival_pairs"]=rivals
	active["opponent_types"]=breakdown
	active["rival_names"]=names
	active["classified_duels"]=total
	if not active.has("analytics_since"): active["analytics_since"]=day

static func finish(s: Dictionary,active: Dictionary) -> void:
	if not active.has("analytics_since"): return
	var totals: Dictionary = s.get("opponent_analysis",{})
	if not totals.has("since"): totals["since"]=int(active["analytics_since"])
	var all: Array = active.get("classified_duels",[0,0])
	add_pair(totals,"ALL",int(all[0]),int(all[1]))
	for key in active.get("opponent_types",{}):
		var pair: Array = active["opponent_types"][key]
		add_pair(totals,str(key),int(pair[0]),int(pair[1]))
	s["opponent_analysis"]=totals
	var rivals: Dictionary = s.get("rivalries",{})
	# Only new measured encounters; legacy active sessions can have a partial
	# pre-patch encounter ledger, so exclude unmeasured old duels.
	for id in active.get("rival_names",{}):
		var pair: Dictionary = active.get("rival_pairs",{}).get(id,{})
		var k := int(pair.get("wins",0))
		var d := int(pair.get("losses",0))
		if k+d<=0: continue
		var record: Dictionary = rivals.get(id,{"k":0,"d":0,"meetings":0,"early":[],"recent":[]})
		record["name"]=str(active["rival_names"][id])
		record["k"]=int(record["k"])+k
		record["d"]=int(record["d"])+d
		record["last_day"]=int(active.get("day",1))
		# One meaningful shared session requires eight actual encounters.
		# Small samples still contribute to lifetime head-to-head totals.
		if k+d>=MIN_DUELS:
			record["meetings"]=int(record["meetings"])+1
			var sample := [k,d,int(active.get("day",1))]
			if record["early"].size()<5: record["early"].append(sample)
			record["recent"].append(sample)
			while record["recent"].size()>5: record["recent"].pop_front()
		rivals[id]=record
	while rivals.size()>RIVAL_LIMIT:
		var weakest := ""
		var score := INF
		for id in rivals:
			var r: Dictionary = rivals[id]
			var value := float(r.get("meetings",0))*100000.0+float(r.get("last_day",0))
			if value<score:
				score=value
				weakest=str(id)
		if weakest.is_empty(): break
		rivals.erase(weakest)
	s["rivalries"]=rivals

static func sample_sum(rows: Array) -> Array:
	var pair := [0,0]
	for row in rows:
		pair[0]+=int(row[0])
		pair[1]+=int(row[1])
	return pair

static func kd(pair: Array) -> String:
	var k := int(pair[0])
	var d := int(pair[1])
	return "%.2f"%(float(k)/d) if d>0 else ("∞" if k>0 else "—")

static func recommendation(totals: Dictionary) -> String:
	var worst := ""
	var rate := 0.45
	for key in ["SNIPER","AGGRESSIVE","PASSIVE","PRO","PEER"]:
		var pair: Array = totals.get(key,[0,0])
		var n := int(pair[0])+int(pair[1])
		if n<60: continue
		var win_rate := float(pair[0])/n
		if win_rate<rate:
			rate=win_rate
			worst=key
	return worst
