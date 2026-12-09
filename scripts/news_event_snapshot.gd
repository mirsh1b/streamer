extends RefCounted
# Compact immutable snapshots of settled results. No simulated replay, no
# live profile lookup, no RNG, and no copies of the round-event ledger.
static func match_card(result: Dictionary) -> Dictionary:
	var board = result.get("scoreboard",[])
	if not board is Array or board.size()!=10: return {}
	var rows: Array = []
	var ids := {}
	var sides := [0,0]
	for raw in board:
		if not raw is Dictionary: return {}
		var id := str(raw.get("id",""))
		var side := int(raw.get("team",-1))
		if id.is_empty() or ids.has(id) or side<0 or side>1: return {}
		ids[id]=true
		sides[side]+=1
		var p := {"id":id.left(128),"name":str(raw.get("name",id)).left(100),"team":side}
		for key in ["kills","deaths","assists","rating","damage","headshots","elo","role"]:
			var v = raw.get(key)
			if v is int or v is float: p[key]=v
			elif v is String: p[key]=v.left(80)
		rows.append(p)
	if sides!=[5,5]: return {}
	var a := int(result.get("our_score",-1))
	var b := int(result.get("enemy_score",-1))
	if a<0 or b<0: return {}
	return {"map":str(result.get("map","")).left(40),"our_score":a,"enemy_score":b,"scoreboard":rows}

static func cup_card(cup: Dictionary) -> Array:
	var result := []
	var matches = cup.get("matches",[])
	if not matches is Array: return result
	for raw in matches.slice(0,12):
		if not raw is Dictionary or not raw.has("a") or not raw.has("b"): continue
		var series := {"a":str(raw["a"]).left(80),"b":str(raw["b"]).left(80),"a_maps":int(raw.get("a_maps",0)),"b_maps":int(raw.get("b_maps",0)),"final":bool(raw.get("final",false)),"maps":[]}
		var maps = raw.get("maps",[])
		if maps is Array:
			for m in maps.slice(0,5):
				if m is Dictionary and m.has("map") and m.has("a") and m.has("b"):
					series["maps"].append({"map":str(m["map"]).left(40),"a":int(m["a"]),"b":int(m["b"])})
		result.append(series)
	return result

static func year_card(top: Variant) -> Array:
	var result := []
	if not top is Array: return result
	for raw in top.slice(0,20):
		if not raw is Dictionary or not raw.has("rank") or not raw.has("name"): continue
		var p := {"rank":int(raw["rank"]),"name":str(raw["name"]).left(100),"id":str(raw.get("id","")).left(128)}
		if raw.has("rating"): p["rating"]=float(raw["rating"])
		result.append(p)
	return result
