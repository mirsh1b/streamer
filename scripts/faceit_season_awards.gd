extends RefCounted

const Accounts = preload("res://scripts/faceit_accounts.gd")
const Moderation = preload("res://scripts/faceit_moderation.gd")
const MIN_MATCHES := 10
const Stats = preload("res://scripts/faceit_account_statistics.gd")
const STAT_KEYS := ["matches","wins","kills","deaths","damage","rounds"]

# Career-wide archive: switching accounts must never replace it.
static func state(c: Dictionary) -> Dictionary:
	var s: Dictionary = c.get("faceit_season_awards", {}) if c.get("faceit_season_awards", {}) is Dictionary else {}
	for key in ["baseline", "archive", "honors"]:
		if not s.get(key) is Dictionary:
			s[key] = {}
	if not (s.get("number") is int or s.get("number") is float):
		s["number"] = 0
	if not (s.get("tracked_from") is int or s.get("tracked_from") is float):
		s["tracked_from"] = 1
	c["faceit_season_awards"] = s
	return s

static func begin(c: Dictionary, number: int) -> void:
	var s := state(c)
	if int(s["number"]) == number:
		return
	var accounts := Accounts.state(c)
	var baseline := {}
	for p in c.get("faceit_players", []):
		baseline[str(p["id"])] = int(p.get("matches", 0))
	for p in accounts["npc"].values():
		baseline[str(p["id"])] = int(p.get("matches", 0))
	var detail := {}
	for p in c.get("faceit_players", []):
		if p is Dictionary: detail[str(p["id"])]=_totals(p,false)
	for p in accounts["npc"].values():
		if p is Dictionary: detail[str(p["id"])]=_totals(p,false)
	for account_id in accounts["own"]:
		var data: Dictionary=c if str(account_id)==str(accounts["active"]) else accounts["own"][account_id]["data"]
		detail["you:"+str(account_id)]=_totals(data,true)
	s["detail_baseline"]=detail
	s["baseline"] = baseline
	s["number"] = number
	s["tracked_from"] = int(c.get("day", 1))

# Full-season metrics from comparable lifetime totals. Legacy saves use
# only dated available matches and expose the sample size to the UI.
static func _counter(v: Variant) -> bool:
	return (v is int or v is float) and is_finite(float(v)) and float(v)>=0.0 and floorf(float(v))==float(v)

static func _totals(p: Dictionary, own: bool) -> Dictionary:
	var raw: Dictionary=p.get("stats_totals",{}) if own else Stats.snapshot(p).get("stats_totals",{})
	var out := {}
	for k in STAT_KEYS:
		var v: Variant=raw.get(k,0)
		if not _counter(v): return {}
		out[k]=int(v)
	return out

static func _metrics(t: Dictionary) -> Dictionary:
	var count:=int(t.get("matches",0))
	if count<=0: return {}
	var wins:=int(t.get("wins",0))
	return {"sample":count,"wins":wins,"losses":count-wins,"avg_kills":float(t.get("kills",0))/count,"kdr":float(t.get("kills",0))/int(t["deaths"]) if int(t.get("deaths",0))>0 else null,"adr":float(t.get("damage",0))/int(t["rounds"]) if int(t.get("rounds",0))>0 else null}

static func _season_details(p: Dictionary, row: Dictionary, baseline: Dictionary, start_day: int, end_day: int) -> Dictionary:
	var own:=bool(row["own"])
	var played:=int(row["played"])
	var prior: Dictionary=baseline.get(str(row["id"]),{})
	if not prior.is_empty():
		var now:=_totals(p,own)
		var delta: Dictionary={}
		for k in STAT_KEYS:
			if not now.has(k) or not prior.has(k) or int(now[k])<int(prior[k]): break
			delta[k]=int(now[k])-int(prior[k])
		if delta.size()==STAT_KEYS.size() and int(delta["matches"])==played and int(delta["wins"])<=played and int(delta["rounds"])>0:
			return _metrics(delta)
	var payload: Dictionary=p.get("faceit_account_payload",{})
	var best: Dictionary={}
	for history in [p.get("match_archive",[]),payload.get("match_archive",[]),p.get("faceit_history",[]),payload.get("history",[]),p.get("history",[])]:
		if not history is Array: continue
		var t: Dictionary={"matches":0,"wins":0,"kills":0,"deaths":0,"damage":0.0,"rounds":0}
		var seen: Dictionary={}
		var damage_matches:=0
		for raw in history:
			if not raw is Dictionary: continue
			var day:=int(raw.get("day",0))
			if day<start_day or day>end_day or bool(raw.get("generated_history",false)) or raw.has("prehistory_id"): continue
			if not raw.get("won") is bool or not _counter(raw.get("kills")) or not _counter(raw.get("deaths")): continue
			var match_id:=str(raw.get("profile_match_id",""))
			if not match_id.is_empty():
				if seen.has(match_id): continue
				seen[match_id]=true
			t["matches"]+=1
			t["wins"]+=int(raw["won"])
			t["kills"]+=int(raw["kills"])
			t["deaths"]+=int(raw["deaths"])
			var rounds:=int(raw.get("rounds",0))
			if rounds<=0:
				var score:=str(raw.get("score","")).split(":")
				if score.size()==2 and score[0].is_valid_int() and score[1].is_valid_int(): rounds=int(score[0])+int(score[1])
			if rounds>0:
				if _counter(raw.get("damage")):
					t["damage"]+=float(raw["damage"])
					t["rounds"]+=rounds
					damage_matches+=1
				elif (raw.get("adr") is float or raw.get("adr") is int) and is_finite(float(raw["adr"])) and float(raw["adr"])>=0.0:
					t["damage"]+=float(raw["adr"])*rounds
					t["rounds"]+=rounds
					damage_matches+=1
		t["adr_sample"]=damage_matches
		if int(t["matches"])<=played and int(t["matches"])>int(best.get("matches",0)): best=t
	var metrics:=_metrics(best)
	if not metrics.is_empty(): metrics["adr_sample"]=int(best.get("adr_sample",0))
	if own:
		var s: Dictionary=p.get("faceit_season",{})
		if s.has("wins_start") and p.has("wins"):
			var wins:=int(p["wins"])-int(s["wins_start"])
			if wins>=0 and wins<=played:
				metrics["wins"]=wins
				metrics["losses"]=played-wins
				metrics["wl_full"]=true
	return metrics

static func _row(id: String, nickname: String, elo: int, gain: int, played: int, own: bool) -> Dictionary:
	return {"id": id, "name": nickname, "elo": elo, "gain": gain, "played": played, "own": own, "rank": 0}

# Final Elo, not Elo gain, decides the ladder trophy. Gains remain available
# as a separate statistic and do not alter the existing season reward system.
static func standings(c: Dictionary, day: int = -1) -> Array:
	var s := state(c)
	var accounts := Accounts.state(c)
	var season: Dictionary = c.get("faceit_season", {})
	var elo_base: Dictionary = season.get("npc_start", {}) if season.get("npc_start", {}) is Dictionary else {}
	var baseline: Dictionary = s["baseline"]
	var result: Array = []
	var records: Dictionary = {}
	var at := int(c.get("day", 1)) if day < 0 else day
	var profiles: Array = c.get("faceit_players", []).duplicate()
	profiles.append_array(accounts["npc"].values())
	for p in profiles:
		if bool(p.get("faceit_no_account",false)): continue
		var id := str(p["id"])
		var played := maxi(0, int(p.get("matches", 0)) - int(baseline.get(id, 0)))
		if played < MIN_MATCHES or Moderation.banned(c, id, at):
			continue
		var elo := int(p["elo"])
		result.append(_row(id, str(p.get("name", id)), elo, elo - int(elo_base.get(id, Accounts.START_ELO)), played, false))
		records[id]=p
	for account_id in accounts["own"]:
		var id := str(account_id)
		var data: Dictionary = c if id == str(accounts["active"]) else accounts["own"][id]["data"]
		var account_season: Dictionary = data.get("faceit_season", {}) if data.get("faceit_season", {}) is Dictionary else {}
		if int(account_season.get("number", 0)) != int(s["number"]):
			continue
		var played := maxi(0, int(data.get("matches", 0)) - int(account_season.get("matches_start", data.get("matches", 0))))
		if played < MIN_MATCHES or Moderation.banned(c, "you:" + id, at):
			continue
		var elo := int(data.get("elo", Accounts.START_ELO))
		result.append(_row("you:" + id, str(accounts["own"][id]["name"]), elo, elo - int(account_season.get("own_start", elo)), played, true))
		records["you:"+id]=data
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["elo"]) != int(b["elo"]):
			return int(a["elo"]) > int(b["elo"])
		if int(a["gain"]) != int(b["gain"]):
			return int(a["gain"]) > int(b["gain"])
		if int(a["played"]) != int(b["played"]):
			return int(a["played"]) > int(b["played"])
		return str(a["id"]) < str(b["id"]))
	var start_day:=maxi(1,int(s["tracked_from"]))
	var details: Dictionary=s.get("detail_baseline",{})
	for index in range(result.size()):
		var row: Dictionary=result[index]
		row["rank"]=index+1
		if index<200 or bool(row["own"]):
			var p: Dictionary=records.get(str(row["id"]),{})
			row["preferred_role"]=str(p.get("preferred_role",""))
			row.merge(_season_details(p,row,details,start_day,at),true)
	return result

static func close(c: Dictionary, number: int, end_day: int, start_day: int) -> void:
	var s := state(c)
	var key := str(number)
	if s["archive"].has(key) or int(s["number"]) != number:
		return
	var ranked := standings(c, end_day)
	var top := ranked.slice(0, 20)
	var own := {}
	for row in ranked:
		if bool(row["own"]):
			own[row["id"]] = row.duplicate(true)
	s["archive"][key] = {"number": number, "start_day": start_day, "end_day": end_day, "tracked_from": int(s["tracked_from"]), "partial": int(s["tracked_from"]) > start_day, "eligible": ranked.size(), "top": top.duplicate(true), "top200": ranked.slice(0,200).duplicate(true), "own": own}
	# A partially tracked season is still viewable, but never represented as a
	# complete historical achievement: no medals are invented from missing data.
	if int(s["tracked_from"]) > start_day:
		return
	for row in top:
		var id := str(row["id"])
		var h: Dictionary = s["honors"].get(id, {"top20": 0, "top10": 0, "champion": 0, "best_rank": 21})
		var rank := int(row["rank"])
		h["top20"] = int(h["top20"]) + 1
		h["top10"] = int(h["top10"]) + int(rank <= 10)
		h["champion"] = int(h["champion"]) + int(rank == 1)
		h["best_rank"] = mini(int(h["best_rank"]), rank)
		s["honors"][id] = h

static func honors(c: Dictionary, id: String) -> Dictionary:
	var key := "you:" + Accounts.active_id(c) if id == "you" else id
	return state(c)["honors"].get(key, {})
