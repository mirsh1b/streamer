extends RefCounted
const RatingV2 = preload("res://scripts/match_rating_v2.gd")
const MatchFormat = preload("res://scripts/match_score_rules.gd")
# Compact account-level totals; the rolling last 20 rows are not lifetime data.
const COUNTERS := ["kills","deaths","assists","damage","headshots","multi","kas"]
static func _add(s: Dictionary,row: Dictionary) -> void:
	if not row.has("map") or not row.has("won") or not row.has("kills") or not row.has("deaths") or not row.has("rating") or not row.has("damage") or int(row.get("rounds",0))<=0: return
	var map_name:=str(row["map"])
	if map_name.is_empty(): return
	var bucket: Dictionary=s["map_stats"].get(map_name,{})
	var scores:=str(row.get("score","")).split(":")
	var won_rounds:=int(scores[0]) if scores.size()==2 and scores[0].is_valid_int() else 0
	for b in [s["stats_totals"],bucket]:
		RatingV2.record_rating(b,row)
		b["matches"]=int(b.get("matches",0))+1
		b["wins"]=int(b.get("wins",0))+int(bool(row["won"]))
		b["rounds"]=int(b.get("rounds",0))+int(row["rounds"])
		b["round_wins"]=int(b.get("round_wins",0))+won_rounds
		b["overtimes"]=int(b.get("overtimes",0))+int(int(row["rounds"])>MatchFormat.regulation(MatchFormat.version_of(row)))
		for key in COUNTERS: b[key]=int(b.get(key,0))+int(row.get(key,0))
		b["rating_sum"]=float(b.get("rating_sum",0.0))+float(row["rating"])
		b["best_kills"]=maxi(int(b.get("best_kills",0)),int(row["kills"]))
		b["best_rating"]=maxf(float(b.get("best_rating",0)),float(row["rating"]))
	s["map_stats"][map_name]=bucket

static func snapshot(record: Dictionary) -> Dictionary:
	var payload: Dictionary=record.get("faceit_account_payload",{})
	if payload.get("stats_totals",{}).get("matches",0)>0:
		return {"stats_totals":payload["stats_totals"],"map_stats":payload.get("map_stats",{}),"streak":int(payload.get("streak",0))}
	if record.get("faceit_detailed_stats") is Dictionary: return record["faceit_detailed_stats"]
	var s: Dictionary={"stats_totals":{},"map_stats":{},"streak":0}
	for row in record.get("history",[]):
		if not row is Dictionary: continue
		_add(s,row)
		if row.has("won"): s["streak"]=maxi(0,int(s["streak"]))+1 if bool(row["won"]) else mini(0,int(s["streak"]))-1
	return s

static func record_match(record: Dictionary,entry: Dictionary,delta: int) -> void:
	var s:=snapshot(record)
	_add(s,entry)
	if entry.has("won"): s["streak"]=maxi(0,int(s["streak"]))+1 if bool(entry["won"]) else mini(0,int(s["streak"]))-1
	if record.has("faceit_account_payload"):
		var payload: Dictionary=record["faceit_account_payload"]
		payload.merge(s,true)
		# Transferred accounts keep the same bounded match archive as the hero.
		if entry.has("map") and entry.has("kills") and entry.has("deaths"):
			var archive: Array=payload.get("match_archive",[])
			var brief:=entry.duplicate(true)
			brief["number"]=int(record["matches"])
			brief["elo"]=int(record["elo"])
			brief["delta"]=int(entry.get("elo_delta_actual",delta))
			brief["adr"]=float(entry.get("damage",0))/maxf(1.0,float(entry.get("rounds",0)))
			brief["opponent"]=""
			archive.append(brief)
			if archive.size()>200: archive.pop_front()
			payload["match_archive"]=archive
	else: record["faceit_detailed_stats"]=s
