extends RefCounted

# Compact identity-local ledger. Weekly samples never evict earlier years.
# The recent match window remains unchanged; only career records are retained.
const BEST_LIMIT := 10
const VERSION := 1

static func state(p: Dictionary, day: int) -> Dictionary:
	var h: Dictionary = p.get("career_chronicle",{}) if p.get("career_chronicle",{}) is Dictionary else {}
	if h.get("version",0)!=VERSION:
		h = {"version":VERSION,"since":day,"samples":[],"teams":[],"best":[],"phases":[],"wages":0,"paid_day":-1,"prizes":0,"prize_events":{}}
		p["career_chronicle"] = h
	for key in ["samples","teams","best","phases"]:
		if not h.get(key) is Array: h[key] = []
	for key in ["since","wages","paid_day","prizes"]:
		if not (h.get(key) is int or h.get(key) is float) or not is_finite(float(h[key])):
			h[key] = day if key=="since" else (-1 if key=="paid_day" else 0)
	if not h.get("prize_events") is Dictionary: h["prize_events"]={}
	return h

static func team(p: Dictionary, day: int, tag: String) -> void:
	var h := state(p,day)
	var rows: Array = h["teams"]
	if not rows.is_empty() and rows[-1] is Array and rows[-1].size()==2:
		if int(rows[-1][0])>day or str(rows[-1][1])==tag: return
	rows.append([day,tag])

static func sample(p: Dictionary, day: int, force: bool = false) -> void:
	var h := state(p,day)
	var rows: Array = h["samples"]
	var point := [day,int(p.get("elo",650)),roundi(float(p.get("skill",0.0))*10.0)]
	if not rows.is_empty() and rows[-1] is Array and rows[-1].size()==3:
		var previous := int(rows[-1][0])
		if day<previous: return
		if day==previous:
			rows[-1]=point
			return
		if not force and day-previous<7: return
	rows.append(point)

static func observe(p: Dictionary, day: int, force: bool = false) -> void:
	var life: Dictionary = p.get("career_life",{})
	var tag := str(life.get("club",""))
	if tag.is_empty() and not str(life.get("mix","")).is_empty():
		tag = "MIX:"+str(life["mix"])
	team(p,day,tag)
	sample(p,day,force)

static func salary(p: Dictionary, day: int, amount: int) -> void:
	var h := state(p,day)
	if amount<=0 or day<=int(h["paid_day"]): return
	h["wages"] = int(h["wages"])+amount
	h["paid_day"] = day

static func phase(p: Dictionary,day: int,value: String) -> void:
	var h := state(p,day)
	var rows: Array = h["phases"]
	if not rows.is_empty() and rows[-1] is Array and rows[-1].size()==2:
		if int(rows[-1][0])>day or str(rows[-1][1])==value: return
	rows.append([day,value])

static func prize(p: Dictionary,day: int,event_id: String,amount: int) -> bool:
	var h := state(p,day)
	if amount<=0 or h["prize_events"].has(event_id): return false
	h["prize_events"][event_id]=true
	h["prizes"]=int(h["prizes"])+amount
	return true

static func _rank(a: Dictionary,b: Dictionary) -> bool:
	if not is_equal_approx(float(a["rating"]),float(b["rating"])):
		return float(a["rating"])>float(b["rating"])
	if int(a["kills"])!=int(b["kills"]): return int(a["kills"])>int(b["kills"])
	return int(a["day"])>int(b["day"])

static func _record(row: Dictionary, day: int, source: String) -> Dictionary:
	if not (row.get("rating") is float or row.get("rating") is int) or not is_finite(float(row["rating"])) or float(row["rating"])<0.0:
		return {}
	return {"day":day,"source":source,"map":str(row.get("map","")),"score":str(row.get("score","")),"rating":float(row["rating"]),"kills":int(row.get("kills",0)),"deaths":int(row.get("deaths",0)),"assists":int(row.get("assists",0))}

static func _insert(rows: Array, entry: Dictionary) -> void:
	if entry.is_empty(): return
	for i in range(rows.size()-1,-1,-1):
		if not rows[i] is Dictionary or not rows[i].has("rating") or not rows[i].has("kills") or not rows[i].has("day"): rows.remove_at(i)
	if rows.size()>=BEST_LIMIT and not _rank(entry,rows[-1]): return
	rows.append(entry)
	rows.sort_custom(_rank)
	if rows.size()>BEST_LIMIT: rows.resize(BEST_LIMIT)

static func match_result(p: Dictionary, row: Dictionary, day: int, source: String) -> void:
	var h := state(p,day)
	_insert(h["best"],_record(row,day,source))

# Historical ELO can be reconstructed from real archived prehistory rows.
# No OVR, salary, club membership or match statistics are guessed for missing years.
static func report(c: Dictionary,p: Dictionary) -> Dictionary:
	var day := int(p.get("retired_day",c.get("day",1)))
	var id := str(p.get("id",""))
	var h: Dictionary = p.get("career_chronicle",{}) if p.get("career_chronicle",{}) is Dictionary else {}
	var points: Array = []
	var pre := {}
	var best: Array = []
	for game in c.get("world_prehistory",{}).get("maps",[]):
		if not game is Dictionary: continue
		for row in game.get("rows",[]):
			if not row is Dictionary or str(row.get("id",""))!=id: continue
			var d := int(row.get("day",game.get("day",0)))
			if row.has("elo_before") and row.has("elo_after"):
				if not pre.has(d-1): pre[d-1] = int(row["elo_before"])
				pre[d] = int(row["elo_after"])
			_insert(best,_record(row,d,"FACEIT"))
	var keys := pre.keys()
	keys.sort()
	for d in keys: points.append([int(d),int(pre[d]),-1])
	for row in h.get("samples",[]):
		if row is Array and row.size()==3 and (row[0] is int or row[0] is float) and (row[1] is int or row[1] is float) and (row[2] is int or row[2] is float):
			points.append(row.duplicate())
	var live := [day,int(p.get("elo",0)),roundi(float(p.get("skill",0.0))*10.0)]
	if not points.is_empty() and int(points[-1][0])==day: points[-1]=live
	else: points.append(live)
	for row in h.get("best",[]):
		if row is Dictionary: _insert(best,_record(row,int(row.get("day",day)),str(row.get("source","FACEIT"))))
	# Existing saves keep their actual last matches even before this patch.
	for row in p.get("history",[]):
		if not row is Dictionary or row.has("prehistory_id"): continue
		if h.has("since") and row.has("day") and int(row["day"])>=int(h["since"]): continue
		_insert(best,_record(row,int(row.get("day",-999999)),"FACEIT"))
	var teams: Array = []
	# Recover still-retained, structured market events without estimating missing dates.
	var market_news: Array = c.get("club_market",{}).get("news",[])
	for i in range(market_news.size()-1,-1,-1):
		var event = market_news[i]
		if not event is Dictionary or str(event.get("id",""))!=id or not str(event.get("kind","")) in ["SIGN","RELEASE","TRANSFER","RETIREMENT"]: continue
		var event_day := int(event.get("day",day))
		if not event.has("day") or event_day>=int(h.get("since",day)): continue
		var destination := str(event.get("to",""))
		if destination=="FREE": destination=""
		if teams.is_empty() or str(teams[-1][1])!=destination: teams.append([event_day,destination])
	for row in h.get("teams",[]):
		if row is Array and row.size()==2 and (teams.is_empty() or str(teams[-1][1])!=str(row[1])): teams.append(row.duplicate())
	var current := str(p.get("career_life",{}).get("club",""))
	if current.is_empty() and not str(p.get("career_life",{}).get("mix","")).is_empty():
		current = "MIX:"+str(p["career_life"]["mix"])
	if teams.is_empty() or str(teams[-1][1])!=current: teams.append([day,current])
	return {"samples":points,"teams":teams,"best":best,"phases":h.get("phases",[]),"wages":int(h.get("wages",0)),"prizes":int(h.get("prizes",0)),"since":int(h.get("since",day)),"day":day}
