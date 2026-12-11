extends RefCounted

# Input: validated official maps and current roster projection. No account data.
static func build(maps: Array,roster: Array,tag: String) -> Dictionary:
	var out := {"maps":0,"wins":0,"losses":0,"rounds_for":0,"rounds_against":0,"tiers":{"T1":0,"T2":0,"T3":0},"roster":[],"recent":[],"players":[]}
	if tag.is_empty(): return out
	var totals := {}
	for member in roster:
		if member.get("team","")==tag:
			out["roster"].append(member.duplicate(true))
	out["roster"].sort_custom(func(a: Dictionary,b: Dictionary): return str(a["name"]).naturalnocasecmp_to(str(b["name"]))<0 if a["name"]!=b["name"] else str(a["id"])<str(b["id"]))
	var played: Array=[]
	for m in maps:
		if tag not in [m["a"],m["b"]]: continue
		var side := 0 if m["a"]==tag else 1
		var a := int(m["score_a"] if side==0 else m["score_b"])
		var b := int(m["score_b"] if side==0 else m["score_a"])
		out["maps"]+=1
		out["wins"]+=int(a>b)
		out["losses"]+=int(a<b)
		out["rounds_for"]+=a
		out["rounds_against"]+=b
		if out["tiers"].has(m["tier"]): out["tiers"][m["tier"]]+=1
		played.append({"id":int(m["id"]),"day":int(m["day"]),"map":m["map"],"event":m["event"],"opponent":m["b"] if side==0 else m["a"],"score_for":a,"score_against":b,"won":a>b})
		for row in m["rows"]:
			if int(row[2])!=side: continue
			var id := str(row[0])
			var t: Dictionary=totals.get(id,{"id":id,"maps":0,"rating_sum":0.0,"last_day":-1,"last_id":-1,"name":""})
			t["maps"]+=1
			t["rating_sum"]+=float(row[9])
			if int(m["day"])>int(t["last_day"]) or (int(m["day"])==int(t["last_day"]) and int(m["id"])>int(t["last_id"])):
				t["name"]=str(row[1])
				t["last_day"]=m["day"]
				t["last_id"]=m["id"]
			totals[id]=t
	played.sort_custom(func(a: Dictionary,b: Dictionary): return int(a["day"])>int(b["day"]) if a["day"]!=b["day"] else int(a["id"])>int(b["id"]))
	out["recent"]=played.slice(0,5)
	for member in out["roster"]:
		var t: Dictionary=totals.get(member["id"],{})
		member["maps"]=int(t.get("maps",0))
		if member["maps"]>0: member["rating"]=float(t["rating_sum"])/float(member["maps"])
	out["players"]=totals.keys()
	return out
