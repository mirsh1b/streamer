extends RefCounted
# Historical repair: never simulate, infer starting sides, or change Elo.
const Rating = preload("res://scripts/match_rating_v2.gd")
const SIDE_FIELDS := ["ct_rounds","ct_wins","t_rounds","t_wins"]

static func side_counts(result: Dictionary) -> Dictionary:
	var rounds: Variant=result.get("rounds",[])
	if not rounds is Array or rounds.is_empty(): return {}
	var out := {"ct_rounds":0,"ct_wins":0,"t_rounds":0,"t_wins":0}
	for raw in rounds:
		if not raw is Dictionary: return {}
		var side := str(raw.get("side",""))
		var winner := str(raw.get("winner",""))
		if side not in ["CT","T"] or winner not in ["YOU","OPPONENT"]: return {}
		var prefix := side.to_lower()
		out[prefix+"_rounds"]+=1
		out[prefix+"_wins"]+=int(winner=="YOU")
	if rounds.size()!=int(result.get("our_score",-1))+int(result.get("enemy_score",-1)) or int(out["ct_wins"])+int(out["t_wins"])!=int(result.get("our_score",-1)): return {}
	return out

static func valid_side_counts(raw: Variant,rounds: int,wins: int) -> bool:
	if not raw is Dictionary: return false
	for key in SIDE_FIELDS:
		if not Rating.valid_count(raw.get(key)): return false
	return int(raw["ct_rounds"])+int(raw["t_rounds"])==rounds and int(raw["ct_wins"])+int(raw["t_wins"])==wins and int(raw["ct_wins"])<=int(raw["ct_rounds"]) and int(raw["t_wins"])<=int(raw["t_rounds"])

static func for_team(raw: Dictionary,team: int) -> Dictionary:
	if team==0: return raw.duplicate()
	if team!=1 or not raw.has_all(SIDE_FIELDS): return {}
	return {"ct_rounds":int(raw["t_rounds"]),"ct_wins":int(raw["t_rounds"])-int(raw["t_wins"]),"t_rounds":int(raw["ct_rounds"]),"t_wins":int(raw["ct_rounds"])-int(raw["ct_wins"])}

static func side_consistent(bucket: Dictionary) -> bool:
	return valid_side_counts(bucket,int(bucket.get("rounds",0)),int(bucket.get("round_wins",0)))

static func _add_sides(target: Dictionary,side: Dictionary) -> void:
	for key in SIDE_FIELDS: target[key]=int(target.get(key,0))+int(side[key])

static func subtract_sides(bucket: Dictionary,side: Dictionary) -> bool:
	if not bucket.has_all(SIDE_FIELDS) or side.is_empty(): return false
	for key in SIDE_FIELDS:
		if int(bucket[key])<int(side.get(key,0)): return false
	for key in SIDE_FIELDS: bucket[key]=int(bucket[key])-int(side[key])
	return true

static func subtract_rating(bucket: Dictionary,entry: Dictionary) -> void:
	if not bucket.get("rating_records") is Dictionary or not Rating.valid_number(entry.get("rating")): return
	var version := Rating.recorded_version(entry)
	if version==0: return
	var records: Dictionary=bucket["rating_records"]
	var key := str(version)
	var r: Variant=records.get(key,{})
	if not r is Dictionary or int(r.get("matches",0))<=0: return
	r["matches"]=int(r["matches"])-1
	r["rating_sum"]=maxf(0.0,float(r.get("rating_sum",0.0))-float(entry["rating"]))
	if int(r["matches"])==0: r["best_rating"]=0.0

static func _score(entry: Dictionary) -> Vector2i:
	var parts := str(entry.get("score","")).replace("-",":").split(":")
	if parts.size()!=2 or not parts[0].is_valid_int() or not parts[1].is_valid_int(): return Vector2i(-1,-1)
	return Vector2i(int(parts[0]),int(parts[1]))

static func _buckets(record: Dictionary) -> Dictionary:
	var out := {}
	if record.get("stats_totals") is Dictionary and not record["stats_totals"].is_empty(): out["*"]=record["stats_totals"]
	var maps: Variant=record.get("map_stats",{})
	if maps is Dictionary:
		for key in maps:
			if maps[key] is Dictionary: out[str(key)]=maps[key]
	return out

static func _rating_inconsistent(bucket: Dictionary) -> bool:
	if not bucket.get("rating_records") is Dictionary: return false
	var count := 0
	var sum := 0.0
	for r in bucket["rating_records"].values():
		if not r is Dictionary or not Rating.valid_count(r.get("matches")) or not Rating.valid_number(r.get("rating_sum")): return true
		count+=int(r["matches"])
		sum+=float(r["rating_sum"])
	return count>int(bucket.get("matches",0)) or sum>float(bucket.get("rating_sum",0.0))+0.001

static func needs_evidence(c: Dictionary) -> bool:
	for record in _owned_records(c).values():
		for bucket in _buckets(record).values():
			if bucket.has_all(SIDE_FIELDS) and int(bucket.get("ct_rounds",0))+int(bucket.get("t_rounds",0))>int(bucket.get("rounds",0)): return true
			if _rating_inconsistent(bucket): return true
	return false

# Actual account UID, not the current nickname or account slot.
static func _owned_records(c: Dictionary) -> Dictionary:
	var out := {}
	var accounts: Variant=c.get("faceit_accounts",{})
	if not accounts is Dictionary or accounts.is_empty():
		out["faceit_you_main"]=c
		return out
	var own: Variant=accounts.get("own",{})
	if not own is Dictionary: return out
	var active := str(accounts.get("active",""))
	for slot in own:
		var account: Variant=own[slot]
		if not account is Dictionary or str(account.get("owner","you"))!="you": continue
		var uid := str(account.get("account_uid","faceit_you_"+str(slot)))
		var data: Variant=c if str(slot)==active else account.get("data",{})
		if data is Dictionary and not uid.is_empty(): out[uid]=data
	if active.is_empty() and own.is_empty(): out["faceit_you_main"]=c
	return out

static func _same_career(c: Dictionary,old: Dictionary) -> bool:
	if old.is_empty() or str(c.get("player_name",""))!=str(old.get("player_name","")) or int(old.get("day",0))>int(c.get("day",0)): return false
	var uid := str(c.get("career_id",""))
	return uid.is_empty() or uid==str(old.get("career_id",""))

static func _removed_evidence(record: Dictionary,old: Dictionary) -> Array:
	var result: Array=[]
	if old.is_empty(): return result
	var retained := {}
	for row in record.get("match_archive",[]):
		if row is Dictionary:
			var id := str(row.get("profile_match_id",""))
			if not id.is_empty(): retained[id]=true
	var old_last: Variant=old.get("last_match",{})
	var replay_id := str(old_last.get("profile_match_id","")) if old_last is Dictionary else ""
	var seen := {}
	for row in old.get("match_archive",[]):
		if not row is Dictionary: continue
		var id := str(row.get("profile_match_id",""))
		if id.is_empty() or retained.has(id) or seen.has(id): continue
		var score := _score(row)
		if score.x<0 or score.y<0: continue
		var side: Variant=row.get("side_stats",{})
		if id==replay_id and str(old_last.get("map",""))==str(row.get("map","")) and int(old_last.get("our_score",-1))==score.x and int(old_last.get("enemy_score",-1))==score.y:
			side=side_counts(old_last)
		if not valid_side_counts(side,score.x+score.y,score.x): continue
		seen[id]=true
		result.append({"id":id,"map":str(row.get("map","")),"side":side,"entry":row})
	return result

static func _rebuild_exact(bucket: Dictionary,rows: Array,map_name: String) -> void:
	var count := 0
	var sum := 0.0
	var round_count := 0
	var won_rounds := 0
	var valid_sides := true
	var valid_ratings := true
	var side := {"ct_rounds":0,"ct_wins":0,"t_rounds":0,"t_wins":0}
	var records := {}
	var seen := {}
	for row in rows:
		if not row is Dictionary or (map_name!="*" and str(row.get("map",""))!=map_name): continue
		var id := str(row.get("profile_match_id",""))
		if id.is_empty() or seen.has(id): return
		seen[id]=true
		count+=1
		var score := _score(row)
		if score.x<0 or score.y<0: return
		round_count+=score.x+score.y
		won_rounds+=score.x
		var raw: Variant=row.get("side_stats",{})
		if valid_side_counts(raw,score.x+score.y,score.x): _add_sides(side,raw)
		else: valid_sides=false
		var version := Rating.recorded_version(row)
		if version==0 or not Rating.valid_number(row.get("rating")):
			valid_ratings=false
			continue
		var rating := float(row["rating"])
		sum+=rating
		var key := str(version)
		var r: Dictionary=records.get(key,{"matches":0,"rating_sum":0.0,"best_rating":0.0})
		r["matches"]+=1
		r["rating_sum"]+=rating
		r["best_rating"]=maxf(float(r["best_rating"]),rating)
		records[key]=r
	# A bounded archive is authoritative only if it represents every map in
	# the aggregate. No invented values for truncated historical archives.
	if count!=int(bucket.get("matches",0)) or round_count!=int(bucket.get("rounds",0)) or won_rounds!=int(bucket.get("round_wins",0)): return
	if valid_sides:
		for key in SIDE_FIELDS: bucket[key]=side[key]
	if valid_ratings and absf(sum-float(bucket.get("rating_sum",0.0)))<0.001:
		for key in ["1","2"]:
			if not records.has(key): records[key]={"matches":0,"rating_sum":0.0,"best_rating":0.0}
		bucket["rating_records"]=records
		bucket["best_rating"]=maxf(float(records["1"]["best_rating"]),float(records["2"]["best_rating"]))

static func reconcile(c: Dictionary,backup: Dictionary={}) -> void:
	if int(c.get("combat_stats_repair_v1",0))>=1: return
	var prior := _owned_records(backup) if _same_career(c,backup) else {}
	for uid in _owned_records(c):
		var record: Dictionary=_owned_records(c)[uid]
		var removed := _removed_evidence(record,prior.get(uid,{}))
		for map_name in _buckets(record):
			var bucket: Dictionary=_buckets(record)[map_name]
			_rebuild_exact(bucket,record.get("match_archive",[]),str(map_name))
			if not side_consistent(bucket) and bucket.has_all(SIDE_FIELDS):
				var side := {"ct_rounds":0,"ct_wins":0,"t_rounds":0,"t_wins":0}
				var candidates: Array=[]
				for item in removed:
					if map_name!="*" and item["map"]!=map_name: continue
					_add_sides(side,item["side"])
					candidates.append(item)
				# The exact excess must equal the removed evidence in both
				# rounds and wins, not simply be proportional to CT/T totals.
				var rounds := int(side["ct_rounds"])+int(side["t_rounds"])
				var wins := int(side["ct_wins"])+int(side["t_wins"])
				if rounds>0 and int(bucket["ct_rounds"])+int(bucket["t_rounds"])-int(bucket.get("rounds",0))==rounds and int(bucket["ct_wins"])+int(bucket["t_wins"])-int(bucket.get("round_wins",0))==wins:
					var trial := bucket.duplicate()
					if subtract_sides(trial,side) and side_consistent(trial):
						for key in SIDE_FIELDS: bucket[key]=trial[key]
						if _rating_inconsistent(bucket):
							var rating_trial := bucket.duplicate(true)
							for item in candidates: subtract_rating(rating_trial,item["entry"])
							if not _rating_inconsistent(rating_trial): bucket["rating_records"]=rating_trial["rating_records"]
			# When evidence is incomplete, the UI suppresses invalid CT/T
			# percentages instead of displaying invented "repaired" values.
	c["combat_stats_repair_v1"]=1
