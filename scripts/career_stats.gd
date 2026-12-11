extends RefCounted
const RatingModel = preload("res://scripts/match_rating.gd")
const RatingV2 = preload("res://scripts/match_rating_v2.gd")
const MatchFormat = preload("res://scripts/match_score_rules.gd")

const GameData = preload("res://scripts/game_data.gd")
const Schema = preload("res://scripts/save_schema.gd")
const Headshots = preload("res://scripts/match_performance.gd")
const FaceitWorld = preload("res://scripts/faceit_world.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const FaceitRules = preload("res://scripts/faceit_rules.gd")
const MAPS = ["MIRAGE", "INFERNO", "ANCIENT", "NUKE", "ANUBIS"]
const ROLES = ["ENTRY", "RIFLER", "SUPPORT", "AWP", "IGL"]
const COUNTERS = ["matches", "wins", "rounds", "round_wins", "kills", "deaths", "assists", "damage", "headshots", "multi", "kas", "ct_rounds", "ct_wins", "t_rounds", "t_wins", "mvps", "overtimes"]

static func empty_stats() -> Dictionary:
	var data := {"rating_sum": 0.0, "best_kills": 0, "best_rating": 0.0}
	for key in COUNTERS:
		data[key] = 0
	return data

static func safe_stats(value: Variant) -> Dictionary:
	var bucket: Dictionary = value.duplicate() if value is Dictionary else {}
	Schema.fill(bucket,empty_stats())
	return bucket

static func format_records(bucket: Dictionary) -> Dictionary:
	# Before the first MR15 map, existing aggregate records belong to MR12.
	if bucket.get("format_records") is Dictionary:
		return bucket["format_records"]
	return {"MR12":{"matches":int(bucket.get("matches",0)),"best_kills":int(bucket.get("best_kills",0)),"best_rating":float(bucket.get("best_rating",0.0))}}

static func ratio(n: float, d: float) -> String:
	return "%.2f" % (n / d) if d > 0 else "—"

static func percent(n: float, d: float) -> String:
	return "%.1f%%" % (100.0 * n / d) if d > 0 else "—"

static func build_scoreboard(career: Dictionary, result: Dictionary, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var names: Array = [str(career.get("player_name", "ROOKIE")), "f0x", "mellow", "rune", "vex", "enemy-1", "enemy-2", "enemy-3", "enemy-4", "enemy-5"]
	for tier in GameData.scene_rosters():
		for team in tier["teams"]:
			if team["name"] == result["opponent"]:
				for j in range(5):
					names[5+j] = team["players"][j]
	var lobby: Dictionary = result.get("lobby", {})
	var profiles: Array = []
	if not lobby.is_empty():
		profiles = lobby["ours"] + lobby["theirs"]
	var players: Array[Dictionary] = []
	for i in range(10):
		var profile: Dictionary = profiles[i] if profiles.size() == 10 else {}
		players.append({"id": profile.get("id", "you" if i == 0 else "local_%d" % i), "name": profile.get("name", names[i]), "role": str(profile.get("role",profile.get("preferred_role",career.get("preferred_role",ROLES[i%5]) if i==0 else ROLES[i%5]))), "team": 0 if i < 5 else 1, "kills": 0, "deaths": 0, "assists": 0, "damage": 0, "headshots": 0, "multi": 0, "kas": 0})
	var skill := clampf(float(career.get("skill", 34.0)), 0.0, 100.0)
	var rounds: Array = result["rounds"]
	for round_data in rounds:
		var kills: Array[int] = [int(round_data["our_kills"]), int(round_data["enemy_kills"])]
		var rk: Array[int] = []
		var rd: Array[int] = []
		var ra: Array[int] = []
		rk.resize(10)
		rd.resize(10)
		ra.resize(10)
		rk.fill(0)
		rd.fill(0)
		ra.fill(0)
		for side in range(2):
			var start := side * 5
			var victims: Array[int] = [0, 1, 2, 3, 4]
			for j in range(kills[side]):
				var shooter := start + rng.randi_range(0, 4)
				if profiles.size() == 10:
					var candidates: Array[int] = []
					for k in range(start, start+5):
						for weight in range(maxi(1, roundi(float(profiles[k]["skill"])/12.0))):
							candidates.append(k)
					shooter = candidates[rng.randi_range(0, candidates.size()-1)]
				elif side == 0 and rng.randf() < skill / 400.0:
					shooter = 0
				var victim_index := rng.randi_range(0, victims.size() - 1)
				var victim: int = (1 - side) * 5 + victims[victim_index]
				victims.remove_at(victim_index)
				rk[shooter] += 1
				rd[victim] = 1
				players[shooter]["damage"] += rng.randi_range(70, 100)
				var shooting_profile: Dictionary = profiles[shooter] if profiles.size()==10 else {"skill":skill if shooter==0 else 55.0,"role":players[shooter]["role"]}
				if rng.randf() < Headshots.aggregate_headshot_chance(shooting_profile):
					players[shooter]["headshots"] += 1
				if rng.randf() < 0.38:
					var helper := start + (shooter - start + rng.randi_range(1, 4)) % 5
					ra[helper] += 1
					players[helper]["damage"] += rng.randi_range(10, 30)
		for i in range(10):
			players[i]["kills"] += rk[i]
			players[i]["deaths"] += rd[i]
			players[i]["assists"] += ra[i]
			if rk[i] >= 2:
				players[i]["multi"] += 1
			if rk[i] > 0 or ra[i] > 0 or rd[i] == 0:
				players[i]["kas"] += 1
	var count := maxf(1.0, float(rounds.size()))
	for player in players:
		player["rounds"] = rounds.size()
		player["rating"] = RatingModel.calculate(float(player["kills"]),float(player["deaths"]),float(player["assists"]),float(player["kas"])/count,count)
	return players

static func record(career: Dictionary, result: Dictionary) -> void:
	var personal: Dictionary = result["scoreboard"][0]
	var totals: Dictionary = career.get("stats_totals", {}) if career.get("stats_totals", {}) is Dictionary else {}
	Schema.fill(totals,empty_stats())
	var maps: Dictionary = career.get("map_stats", {}) if career.get("map_stats", {}) is Dictionary else {}
	var map_name := str(result["map"])
	var map_data: Dictionary = maps.get(map_name, {}) if maps.get(map_name,{}) is Dictionary else {}
	Schema.fill(map_data,empty_stats())
	for bucket in [totals, map_data]:
		RatingV2.record_rating(bucket,personal)
		var records := format_records(bucket)
		var format := MatchFormat.label(MatchFormat.version_of(result))
		var record: Dictionary = records.get(format,{"matches":0,"best_kills":0,"best_rating":0.0})
		record["matches"] = int(record.get("matches",0))+1
		record["best_kills"] = maxi(int(record.get("best_kills",0)),int(personal["kills"]))
		record["best_rating"] = maxf(float(record.get("best_rating",0.0)),float(personal["rating"]))
		records[format] = record
		bucket["format_records"] = records
		bucket["matches"] += 1
		bucket["wins"] += int(bool(result["won"]))
		bucket["rounds"] += result["rounds"].size()
		bucket["round_wins"] += int(result["our_score"])
		bucket["overtimes"] += int(result["rounds"].size() > MatchFormat.regulation(MatchFormat.version_of(result)))
		bucket["mvps"] += int(int(result.get("mvp_index", -1)) == 0)
		for key in ["kills", "deaths", "assists", "damage", "headshots", "multi", "kas"]:
			bucket[key] += int(personal[key])
		bucket["rating_sum"] += float(personal["rating"])
		bucket["best_kills"] = maxi(int(bucket["best_kills"]), int(personal["kills"]))
		bucket["best_rating"] = maxf(float(bucket["best_rating"]), float(personal["rating"]))
		for round_data in result["rounds"]:
			var prefix := "ct" if round_data["side"] == "CT" else "t"
			bucket[prefix + "_rounds"] += 1
			bucket[prefix + "_wins"] += int(round_data["winner"] == "YOU")
	maps[map_name] = map_data
	career["stats_totals"] = totals
	career["map_stats"] = maps
	career["peak_elo"] = maxi(int(career.get("peak_elo", 650)), int(career["elo"]))
	var archive: Array = career.get("match_archive", [])
	archive.append({"day": int(career.get("day",1)), "number": int(career["matches"]), "map": map_name, "role": personal["role"], "form": personal.get("form",55.0), "fatigue": personal.get("fatigue",0.0), "opponent": result["opponent"], "won": result["won"], "score": "%d:%d" % [int(result["our_score"]), int(result["enemy_score"])], "elo": int(career["elo"]), "delta": int(result["elo_delta"]), "kills": personal["kills"], "deaths": personal["deaths"], "assists": personal["assists"], "rating": personal["rating"], "adr": float(personal["damage"]) / maxf(1.0, float(result["rounds"].size()))})
	RatingV2.copy_evidence(archive[-1],personal)
	if RatingV2.version_of(personal)==RatingV2.CURRENT:
		for field in ["damage","kas","rounds"]: archive[-1][field]=personal[field]
	archive[-1]["overtime_rules_version"]=MatchFormat.version_of(result)
	var news_card := preload("res://scripts/news_event_snapshot.gd").match_card(result)
	if not news_card.is_empty(): archive[-1]["news_match"]=news_card
	if result.has("profile_match_id"): archive[-1]["profile_match_id"]=result["profile_match_id"]
	while archive.size() > 200:
		archive.pop_front()
	career["match_archive"] = archive

# Ranking metadata is sufficient for Elo, season and match-count ordering.
# Retain the exact source profile only for the current synchronous UI build;
# never store this reference in a career or across simulation ticks.
static func rankings(career: Dictionary, include_recent: bool = true) -> Array:
	FaceitWorld.ensure_world(career)
	var rows: Array = []
	var table: Array = FaceitWorld.account_ladder(career)
	for i in range(table.size()):
		var p: Dictionary = table[i]
		var entry := {"age": int(p.get("development", {}).get("age", 0)), "id": p["id"], "name": p["name"], "country": p["country"], "elo": int(p["elo"]), "matches": int(p["matches"]), "rank": i+1, "tier": GameData.tier_for_elo(int(p["elo"])), "level": FaceitRules.label(int(p["elo"])), "season_gain": FaceitRules.season_gain(career, p)}
		if include_recent:
			_fill_ranking_recent(entry,p)
		else:
			entry["_ranking_source"] = p
		rows.append(entry)
	return rows

static func complete_ranking_row(entry: Dictionary) -> void:
	if not entry.has("_ranking_source"): return
	var p: Dictionary = entry["_ranking_source"]
	entry.erase("_ranking_source")
	_fill_ranking_recent(entry,p)

static func _fill_ranking_recent(entry: Dictionary,p: Dictionary) -> void:
	var recent: Dictionary = FaceitWorld.stats(p,"all",true)
	var count := int(recent["count"])
	entry.merge({"count": count, "sample_size":int(recent["sample_size"]), "kills":int(recent["kills"]), "deaths":int(recent["deaths"]), "kd_available":bool(recent["kd_available"]), "live_kd":float(recent["live_kd"]), "live_count":int(recent["live_count"]), "live_kd_available":bool(recent["live_kd_available"]), "pre_kd":float(recent["pre_kd"]), "pre_count":int(recent["pre_count"]), "pre_kd_available":bool(recent["pre_kd_available"]), "winrate": float(recent["winrate"]), "kd": float(recent["kd"]), "hs": float(recent["hs"]), "avg_kills": float(recent["avg_kills"]), "adr": float(recent["adr"]), "rating": float(recent["rating"]), "potential_smurf": Accounts.suspected(p, recent), "potential_account_buyer": FaceitWorld.potential_account_buyer(p, recent)},true)
