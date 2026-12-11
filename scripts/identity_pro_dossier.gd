extends RefCounted
const Evidence = preload("res://scripts/identity_pro_evidence.gd")

# Read-only public professional evidence; no FACEIT UID, slot, hidden owner,
# follower count, skill or current account stats contribute to this report.
static func _dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}

static func _array(value: Variant) -> Array:
	return value if value is Array else []

static func _int(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value)==floorf(float(value))

static func _nonnegative(value: Variant) -> int:
	return int(value) if _int(value) and float(value)>=0.0 else 0

static func _active(deal: Dictionary,day: int,start_key: String) -> bool:
	return _int(deal.get(start_key)) and _int(deal.get("end")) and int(deal[start_key])<=day and day<int(deal["end"])

static func membership(c: Dictionary,id: String) -> Dictionary:
	if not Evidence.person_id(id): return {"status":"UNKNOWN"}
	var day := int(c.get("day",1))
	var clubs := _dict(_dict(c.get("club_market")).get("clubs"))
	var claims: Array=[]
	for tag in clubs:
		for raw in _array(_dict(clubs[tag]).get("roster")):
			var deal := _dict(raw)
			if deal.get("id")!=id: continue
			if not _active(deal,day,"signed_day"): continue
			claims.append({"team":str(tag),"role":str(deal.get("role",""))})
	if id=="you":
		var deal := _dict(_dict(c.get("pro_career")).get("contract"))
		var tag := str(deal.get("tag",""))
		if not tag.is_empty() and _active(deal,day,"start"):
			if not clubs.has(tag) or not claims.is_empty(): return {"status":"CONFLICT"}
			claims.append({"team":tag,"role":str(deal.get("role",c.get("preferred_role","")))})
		elif not claims.is_empty(): return {"status":"CONFLICT"}
	if claims.size()>1: return {"status":"CONFLICT"}
	if claims.is_empty(): return {"status":"NONE"}
	var result: Dictionary=claims[0]
	result["status"]="ACTIVE"
	return result

static func build(c: Dictionary,id: String) -> Dictionary:
	if not Evidence.person_id(id): return {}
	var stats := _dict(c.get("pro_stats"))
	var maps := _array(stats.get("maps"))
	var serials := {}
	for raw in maps:
		var m := _dict(raw)
		if _int(m.get("id")) and int(m["id"])>0:
			var serial := int(m["id"])
			serials[serial]=int(serials.get(serial,0))+1
	var out := {"maps":0,"verified_maps":0,"legacy_maps":0,"wins":0,"rating_sum":0.0,"rating":0.0,"tiers":{"T1":0,"T2":0,"T3":0},"discarded":_nonnegative(stats.get("discarded")),"membership":membership(c,id),"honors":{}}
	var today := int(c.get("day",1))
	for raw in maps:
		var m := _dict(raw)
		if not _int(m.get("id")) or int(serials.get(int(m["id"]),0))!=1: continue
		if not _int(m.get("day")) or int(m["day"])<1 or int(m["day"])>today: continue
		if not _int(m.get("score_a")) or not _int(m.get("score_b")): continue
		var a := int(m["score_a"])
		var b := int(m["score_b"])
		if a<0 or b<0 or a==b: continue
		var board: Array=[]
		var personal: Array=[]
		for p in _array(m.get("rows")):
			if not p is Array or p.size()<11: break
			board.append({"id":p[0],"team":p[2],"rating":p[9]})
			if p[0]==id: personal=p
		if personal.is_empty() or board.size()!=_array(m.get("rows")).size() or not Evidence.board_valid(board): continue
		out["maps"]+=1
		var verified: bool=_int(m.get("person_evidence_version")) and int(m["person_evidence_version"])==1
		out["verified_maps"]+=int(verified)
		out["legacy_maps"]+=int(not verified)
		out["wins"]+=int((int(personal[2])==0)==(a>b))
		out["rating_sum"]+=float(personal[9])
		var tier := str(m.get("tier",""))
		if out["tiers"].has(tier): out["tiers"][tier]+=1
	if int(out["maps"])>0: out["rating"]=float(out["rating_sum"])/float(out["maps"])
	var honors := _dict(_dict(_dict(c.get("annual_awards")).get("honors")).get(id))
	for key in ["titles","mvps","top20","number_one"]:
		out["honors"][key]=_nonnegative(honors.get(key))
	return out
