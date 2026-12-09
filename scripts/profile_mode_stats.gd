extends RefCounted

const Pro = preload("res://scripts/pro_stats.gd")
const DM = preload("res://scripts/cybershoke.gd")
const Aim = preload("res://scripts/aim_hub.gd")

# All public statistics are keyed by visible identity. Never resolve a smurf
# to its hidden owner, or mix FACEIT account numbers into independent modes.
static func accessible(p: Dictionary) -> bool:
	return not p.is_empty() and not bool(p.get("is_alias",false)) and not str(p.get("id","")).begins_with("npc_alt_")

static func professional(c: Dictionary,id: String,days: int = 0) -> Dictionary:
	var played := Pro.player_maps(Pro.filtered(c,days),id)
	return {"summary":Pro.player_summary(played),"matches":played}

static func _dm_total(rows: Array) -> Dictionary:
	var total := {"windows":rows.size(),"minutes":rows.size()*DM.WINDOW,"k":0,"d":0,"hs":0}
	for r in rows:
		total["k"] += int(r[5])
		total["d"] += int(r[6])
		total["hs"] += int(r[7])
	return total

static func deathmatch(c: Dictionary,id: String) -> Dictionary:
	var s: Dictionary = c.get("cybershoke",{})
	var raw: Variant = s.get("comparison_samples",{}).get(id,[])
	var windows: Array = []
	if raw is Array:
		for r in raw:
			if r is Array and r.size()==8 and int(r[1])>=0 and int(r[1])<DM.MAPS.size():
				windows.append(r)
	var by_weapon := {}
	for weapon in DM.WEAPONS:
		var subset := windows.filter(func(r: Array) -> bool: return str(r[2])==weapon)
		if not subset.is_empty():
			by_weapon[weapon] = _dm_total(subset)
	var personal: Dictionary = DM.personal(c) if id=="you" else {}
	var cumulative: Dictionary = s.get("npc_totals",{}).get(id,{})
	if not cumulative.is_empty():
		by_weapon = cumulative.get("weapons",{})
	var best: Dictionary = s.get("records",{}).get(id,{})
	var live := {}
	for index in range(s.get("servers",[]).size()):
		if index>=DM.MAPS.size(): break
		for member in s["servers"][index].get("rows",[]):
			if str(member.get("id",""))==id:
				live = member.duplicate()
				live["map"] = DM.MAPS[index]
				break
		if not live.is_empty(): break
	var recent := windows.duplicate()
	recent.reverse()
	return {"summary":personal if id=="you" else (cumulative if not cumulative.is_empty() else _dm_total(windows)),"personal":id=="you","cumulative":not cumulative.is_empty(),"weapons":by_weapon,"recent":recent,"best":best,"live":live}

# Legacy recent results are displayed from the two existing logs. New ranked
# duels have a per-identity bounded archive, written when their Elo is settled.
static func _duel_row(result: Dictionary,id: String,day: int,delta: Variant = null) -> Dictionary:
	var side_a := str(result.get("a",""))==id
	if not side_a and str(result.get("b",""))!=id: return {}
	var opponent := str(result.get("b","")) if side_a else str(result.get("a",""))
	var name := str(result.get("name",opponent)) if side_a else str(result.get("a_name",opponent))
	var score := int(result.get("our_score",0)) if side_a else int(result.get("enemy_score",0))
	var against := int(result.get("enemy_score",0)) if side_a else int(result.get("our_score",0))
	return {"day":day,"opponent":opponent,"name":name,"mode":str(result.get("mode","")),"score":score,"against":against,"won":score>against,"ranked":bool(result.get("ranked",true)),"delta":delta}

static func duels(c: Dictionary,p: Dictionary) -> Dictionary:
	var id := str(p["id"])
	var s := Aim.state(c)
	var own := id=="you"
	var totals: Dictionary = s if own else s["npc_stats"].get(id,{})
	var recent: Array = []
	if own:
		for row in s["history"]:
			if row is Dictionary:
				var entry := _duel_row(row,id,int(row.get("day",0)),int(row.get("elo_delta",0)) if bool(row.get("ranked",false)) else null)
				if not entry.is_empty(): recent.append(entry)
	elif totals.get("recent",[]) is Array and not totals.get("recent",[]).is_empty():
		recent = totals["recent"].duplicate()
	else:
		for row in s["npc_history"]+s["history"]:
			if not row is Dictionary or not bool(row.get("ranked",false)): continue
			var delta: Variant = null
			if row.get("a")==id and row.has("a_delta"): delta = int(row["a_delta"])
			elif row.get("b")==id and row.has("b_delta"): delta = int(row["b_delta"])
			var entry := _duel_row(row,id,int(row.get("day",0)),delta)
			if not entry.is_empty(): recent.append(entry)
		recent.sort_custom(func(x: Dictionary,y: Dictionary) -> bool: return int(x["day"])>int(y["day"]))
	var modes: Dictionary = totals.get("mode_stats",{})
	return {"rating":Aim.rating(c,p),"peak":totals.get("peak",null),"played":int(totals.get("played",0)),"wins":int(totals.get("wins",0)),"losses":int(totals.get("losses",0)),"titles":int(totals.get("titles" if own else "cup_titles",0)),"prize":int(totals.get("prize" if own else "cup_prize",0)),"recent":recent,"modes":modes,"own":own}
