extends RefCounted

# Symmetric teammate graph, independent of social friendship.
# Record: maps, wins, trades, assists, available trade opportunities,
# last played day, smoothed cooperation evidence.
const FIELD := "team_chemistry"
const LIMIT := 24
const NEUTRAL := 50.0
const VERSION := 1
const MAX_COUNT := 1000000

static func _dict(v: Variant) -> Dictionary:
	return v if v is Dictionary else {}

static func _number(v: Variant, fallback: float = 0.0) -> float:
	return float(v) if (v is int or v is float) and is_finite(float(v)) else fallback

static func valid_record(v: Variant) -> bool:
	if not v is Array or v.size()!=7: return false
	for x in v:
		if not (x is int or x is float) or not is_finite(float(x)): return false
	return int(v[0])>0 and int(v[0])<=MAX_COUNT and int(v[1])>=0 and int(v[1])<=int(v[0]) and int(v[2])>=0 and int(v[3])>=0 and int(v[4])>=int(v[2]) and float(v[6])>=0.0 and float(v[6])<=100.0

static func identity(c: Dictionary,p: Dictionary,official: bool = false) -> String:
	var id := str(p.get("id",""))
	if id!="you" or official: return id
	var account := str(p.get("account_id",""))
	if account.is_empty(): account=str(_dict(c.get("faceit_accounts")).get("active","main"))
	return "you" if account in ["","main"] else "you@"+account

static func row(c: Dictionary,a: String,b: String) -> Array:
	var v: Variant = _dict(_dict(c.get(FIELD)).get(a)).get(b,[])
	return v if valid_record(v) else []

static func score(v: Array,day: int) -> float:
	if not valid_record(v): return NEUTRAL
	var games := float(v[0])
	var evidence := (float(v[6])-50.0)*0.75
	var experience := minf(13.0,games*0.55)
	var confidence := minf(1.0,games/8.0)
	var age := maxi(0,day-int(v[5])-30)
	var retention := 1.0/(1.0+float(age)/90.0)
	return snappedf(clampf(NEUTRAL+(experience+evidence)*confidence*retention,25.0,85.0),0.1)

static func pair_score(c: Dictionary,a: String,b: String,day: int) -> float:
	return score(row(c,a,b),day)

# Freeze ten identities and a tiny matrix, never the social graph.
static func freeze(c: Dictionary,lobby: Dictionary,day: int = -1) -> void:
	var roster: Array = lobby.get("ours",[])+lobby.get("theirs",[])
	if roster.size()!=10: return
	var ids: Array=[]
	var scores: Array=[]
	scores.resize(100)
	scores.fill(NEUTRAL)
	var at := int(c.get("day",1)) if day<0 else day
	var official := not str(lobby.get("pro_tier","")).is_empty() or bool(lobby.get("chemistry_official",false))
	for p in roster: ids.append(identity(c,p,official))
	for side in range(2):
		for i in range(side*5,side*5+5):
			for j in range(i+1,side*5+5):
				var value := pair_score(c,str(ids[i]),str(ids[j]),at)
				scores[i*10+j]=value
				scores[j*10+i]=value
	lobby["chemistry"]={"version":VERSION,"ids":ids,"scores":scores}

static func snapshot(c: Dictionary,lobby: Dictionary) -> Dictionary:
	var s := _dict(lobby.get("chemistry"))
	if int(s.get("version",0))==VERSION and s.get("ids") is Array and s["ids"].size()==10 and s.get("scores") is Array and s["scores"].size()==100:
		var valid := true
		for v in s["scores"]:
			if _number(v,-1.0)<25.0 or _number(v,-1.0)>85.0: valid=false
		if valid: return s
	freeze(c,lobby)
	return _dict(lobby.get("chemistry"))

static func team_mean(scores: Array,side: int) -> float:
	if scores.size()!=100: return NEUTRAL
	var sum := 0.0
	for i in range(side*5,side*5+5):
		for j in range(i+1,side*5+5): sum+=float(scores[i*10+j])
	return sum/10.0

static func factor(value: float) -> float:
	return clampf(1.0+(value-NEUTRAL)*0.005,0.875,1.175)

static func _unlink(graph: Dictionary,a: String,b: String) -> void:
	var aa := _dict(graph.get(a))
	var bb := _dict(graph.get(b))
	aa.erase(b)
	bb.erase(a)
	if aa.is_empty(): graph.erase(a)
	if bb.is_empty(): graph.erase(b)

static func _space(graph: Dictionary,a: String,b: String,day: int) -> void:
	var links := _dict(graph.get(a))
	if links.has(b) or links.size()<LIMIT: return
	var weakest := ""
	var weakest_value := INF
	for key in links:
		var v: Variant = links[key]
		var strength := -10000.0
		if valid_record(v): strength=minf(30.0,float(v[0]))*2.0-maxf(0.0,float(day-int(v[5])))/5.0
		if strength<weakest_value or (strength==weakest_value and str(key)<weakest):
			weakest=str(key)
			weakest_value=strength
	if not weakest.is_empty(): _unlink(graph,a,weakest)

static func _store(graph: Dictionary,a: String,b: String,v: Array,day: int) -> void:
	_space(graph,a,b,day)
	_space(graph,b,a,day)
	if not graph.get(a) is Dictionary: graph[a]={}
	if not graph.get(b) is Dictionary: graph[b]={}
	graph[a][b]=v
	graph[b][a]=v.duplicate()

# Only completed maps are recorded, once, on the owning thread.
static func record(c: Dictionary,result: Dictionary,day: int = -1) -> void:
	if bool(result.get("chemistry_recorded",false)): return
	var s := _dict(_dict(result.get("lobby")).get("chemistry"))
	var ids: Variant = s.get("ids")
	var evidence: Variant = result.get("chemistry_evidence")
	if not ids is Array or ids.size()!=10 or not evidence is Array or evidence.size()!=20: return
	var at := int(c.get("day",1)) if day<0 else day
	var graph := _dict(c.get(FIELD))
	c[FIELD]=graph
	for e in evidence:
		if not e is Array or e.size()!=5: continue
		var i := int(e[0])
		var j := int(e[1])
		if i<0 or j>=10 or i>=j or (i<5)!=(j<5): continue
		var a := str(ids[i])
		var b := str(ids[j])
		if a.is_empty() or b.is_empty() or a==b: continue
		var opportunities := maxi(0,int(e[2]))
		var trades := clampi(int(e[3]),0,opportunities)
		var assists := maxi(0,int(e[4]))
		var v := row(c,a,b).duplicate()
		if v.is_empty(): v=[0,0,0,0,0,at,50.0]
		var won := bool(result.get("won",false))==(i<5)
		var observed := 50.0
		if opportunities>0: observed+=clampf((float(trades)/float(opportunities)-0.07)*145.0,-15.0,25.0)
		observed+=clampf((float(assists)-1.0)*5.0,-8.0,18.0)
		observed+=3.0 if won else -3.0
		v[0]=mini(MAX_COUNT,int(v[0])+1)
		v[1]=mini(int(v[0]),int(v[1])+int(won))
		v[2]=mini(MAX_COUNT,int(v[2])+trades)
		v[3]=mini(MAX_COUNT,int(v[3])+assists)
		v[4]=mini(MAX_COUNT,int(v[4])+opportunities)
		v[5]=maxi(int(v[5]),at)
		v[6]=snappedf(lerpf(float(v[6]),clampf(observed,0.0,100.0),0.14),0.1)
		_store(graph,a,b,v,at)
	result["chemistry_recorded"]=true

static func prune(c: Dictionary,day: int) -> void:
	var graph := _dict(c.get(FIELD))
	for a in graph.keys():
		var links := _dict(graph.get(a))
		for b in links.keys():
			var v: Variant=links[b]
			if not valid_record(v) or day-int(v[5])>365: _unlink(graph,str(a),str(b))

static func normalize(c: Dictionary) -> void:
	var raw := _dict(c.get(FIELD))
	var clean := {}
	for a in raw:
		if not a is String or a.is_empty(): continue
		var links := _dict(raw[a])
		for b in links:
			if not b is String or b.is_empty() or a>=b or not valid_record(links[b]): continue
			if _dict(raw.get(b)).get(a,[])!=links[b]: continue
			# JSON loads all numbers as floats; restore the canonical counter types.
			var v: Array=links[b].duplicate()
			for i in range(6): v[i]=int(v[i])
			v[6]=snappedf(float(v[6]),0.1)
			_store(clean,a,b,v,int(c.get("day",1)))
	c[FIELD]=clean

static func partners(c: Dictionary,id: String,day: int) -> Array:
	var out: Array=[]
	var links := _dict(_dict(c.get(FIELD)).get(id))
	for other in links:
		var v: Variant=links[other]
		if valid_record(v): out.append({"id":str(other),"score":score(v,day),"record":v})
	out.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		if a["score"]!=b["score"]: return a["score"]>b["score"]
		if a["record"][0]!=b["record"][0]: return a["record"][0]>b["record"][0]
		return a["id"]<b["id"])
	return out
