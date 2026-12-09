extends RefCounted

# One compact record per official map; no FACEIT, trials or training.
# Layout: ID, nickname, side, kills, deaths, assists, damage, HS, KAST rounds, rating, role.
const MAX_MAPS := 6000
const ID := 0
const NAME := 1
const SIDE := 2
const K := 3
const D := 4
const A := 5
const DMG := 6
const HS := 7
const KAST := 8
const RATING := 9
const ROLE := 10

static func state(c: Dictionary) -> Dictionary:
	var s: Dictionary = c.get("pro_stats",{}) if c.get("pro_stats",{}) is Dictionary else {}
	if not s.get("maps") is Array:
		s["maps"] = []
	if not s.has("serial"):
		s["serial"] = 0
	if not s.has("discarded"):
		s["discarded"] = 0
	c["pro_stats"] = s
	return s

static func record(c: Dictionary,result: Dictionary,day: int,tag_a: String,tag_b: String,tier: String,event_name: String) -> bool:
	var board: Array = result.get("scoreboard",[])
	var a_score := int(result.get("our_score",0))
	var b_score := int(result.get("enemy_score",0))
	var rounds := a_score+b_score
	if board.size() != 10 or rounds <= 0 or a_score == b_score or tag_a == tag_b:
		return false
	var seen := {}
	var sides := [0,0]
	var rows: Array = []
	for p in board:
		var id := str(p.get("id",""))
		var side := int(p.get("team",-1))
		if id.is_empty() or seen.has(id) or side not in [0,1] or not p.has("rating"):
			return false
		seen[id] = true
		sides[side] += 1
		rows.append([id,str(p.get("name",id)),side,int(p.get("kills",0)),int(p.get("deaths",0)),int(p.get("assists",0)),int(p.get("damage",0)),int(p.get("headshots",0)),int(p.get("kas",0)),float(p["rating"]),str(p.get("role",""))])
	if sides != [5,5]:
		return false
	var s := state(c)
	s["serial"] = int(s["serial"])+1
	s["maps"].append({"id":int(s["serial"]),"day":day,"a":tag_a,"b":tag_b,"tier":tier,"event":event_name,"map":str(result.get("map","")),"score_a":a_score,"score_b":b_score,"rounds":rounds,"rows":rows})
	if s["maps"].size() > MAX_MAPS:
		var excess: int = s["maps"].size()-MAX_MAPS
		s["maps"] = s["maps"].slice(excess)
		s["discarded"] = int(s["discarded"])+excess
	return true

static func filtered(c: Dictionary,days: int = 0,tier: String = "",map_name: String = "",event_name: String = "",team: String = "") -> Array:
	var result: Array = []
	var cutoff := int(c.get("day",1))-days+1
	for m in state(c)["maps"]:
		if not m is Dictionary or not m.get("rows") is Array:
			continue
		if days > 0 and int(m.get("day",0)) < cutoff:
			continue
		if not tier.is_empty() and m.get("tier","") != tier:
			continue
		if not map_name.is_empty() and m.get("map","") != map_name:
			continue
		if not event_name.is_empty() and str(m.get("event","")) != event_name:
			continue
		if not team.is_empty() and team not in [str(m.get("a","")),str(m.get("b",""))]:
			continue
		result.append(m)
	return result

static func rankings(maps: Array,minimum: int = 1,query: String = "",sort_key: String = "rating",team_filter: String = "") -> Array:
	var totals := {}
	for m in maps:
		var rounds := int(m.get("rounds",0))
		for p in m["rows"]:
			if not p is Array or p.size() < 11:
				continue
			var id := str(p[ID])
			var tag := str(m["a"] if int(p[SIDE]) == 0 else m["b"])
			if not team_filter.is_empty() and tag != team_filter:
				continue
			var t: Dictionary = totals.get(id,{"id":id,"name":str(p[NAME]),"teams":{},"maps":0,"rounds":0,"kills":0,"deaths":0,"assists":0,"damage":0,"hs":0,"kas":0,"rating_sum":0.0,"wins":0})
			t["name"] = str(p[NAME])
			t["teams"][tag] = true
			t["maps"] += 1
			t["rounds"] += rounds
			t["kills"] += int(p[K])
			t["deaths"] += int(p[D])
			t["assists"] += int(p[A])
			t["damage"] += int(p[DMG])
			t["hs"] += int(p[HS])
			t["kas"] += int(p[KAST])
			t["rating_sum"] += float(p[RATING])
			t["wins"] += int((int(p[SIDE])==0)==(int(m["score_a"])>int(m["score_b"])))
			totals[id] = t
	var result: Array = []
	for t in totals.values():
		if int(t["maps"]) < minimum or (not query.is_empty() and not str(t["name"]).to_lower().contains(query.to_lower())):
			continue
		t["rating"] = float(t["rating_sum"])/maxf(1.0,float(t["maps"]))
		t["kd"] = float(t["kills"])/maxf(1.0,float(t["deaths"]))
		t["diff"] = int(t["kills"])-int(t["deaths"])
		t["adr"] = float(t["damage"])/maxf(1.0,float(t["rounds"]))
		t["kast"] = 100.0*float(t["kas"])/maxf(1.0,float(t["rounds"]))
		t["kpr"] = float(t["kills"])/maxf(1.0,float(t["rounds"]))
		t["dpr"] = float(t["deaths"])/maxf(1.0,float(t["rounds"]))
		t["hs_pct"] = 100.0*float(t["hs"])/maxf(1.0,float(t["kills"]))
		result.append(t)
	result.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		var av := float(a.get(sort_key,a["rating"]))
		var bv := float(b.get(sort_key,b["rating"]))
		if not is_equal_approx(av,bv):
			return av > bv
		if int(a["maps"]) != int(b["maps"]):
			return int(a["maps"]) > int(b["maps"])
		return str(a["id"]) < str(b["id"]))
	return result

static func player_maps(maps: Array,id: String,team_filter: String = "") -> Array:
	var result: Array = []
	for m in maps:
		for p in m["rows"]:
			if p is Array and p.size() >= 11 and str(p[ID]) == id:
				if team_filter.is_empty() or str(m["a"] if int(p[SIDE])==0 else m["b"]) == team_filter:
					result.append({"match":m,"row":p})
				break
	result.reverse()
	return result

static func groups(maps: Array,key: String) -> Array:
	var entries := {}
	for m in maps:
		var tags: Array = [m["a"],m["b"]] if key == "team" else [m["event"]]
		for tag in tags:
			var p: Dictionary = entries.get(str(tag),{"name":str(tag),"maps":0,"wins":0,"last_day":0,"rounds":0,"players":{}})
			p["maps"] += 1
			p["rounds"] += int(m["rounds"])
			p["last_day"] = maxi(int(p["last_day"]),int(m["day"]))
			if key == "team":
				p["wins"] += int((tag==m["a"])==(int(m["score_a"])>int(m["score_b"])))
			for row in m["rows"]:
				if key != "team" or (m["a"] if int(row[SIDE])==0 else m["b"])==tag:
					p["players"][str(row[ID])] = true
			entries[str(tag)] = p
	var out: Array = entries.values()
	out.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
		if int(a["last_day"]) != int(b["last_day"]):
			return int(a["last_day"]) > int(b["last_day"])
		return str(a["name"]) < str(b["name"]))
	return out
