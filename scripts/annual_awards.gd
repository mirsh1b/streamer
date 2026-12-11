extends RefCounted
const Memories = preload("res://scripts/career_memories.gd")
const IdentityEvidence = preload("res://scripts/identity_pro_evidence.gd")

# Awards use completed official cups only, not Elo, training, trial maps or
# repeatable friendlies. All data belongs to the individual career save.
const Dates = preload("res://scripts/career_dates.gd")
const EPOCH := Dates.EPOCH
const MIN_MAPS := 12
const MIN_EVENTS := 3
const TIER_WEIGHT := {"T3": 1.0, "T2": 1.35, "T1": 1.75}
const TIER_PENALTY := {"T3": 0.16, "T2": 0.08, "T1": 0.0}

static func year_at(day: int) -> int:
	return int(Time.get_datetime_dict_from_unix_time(EPOCH + (maxi(1, day) - 1) * 86400)["year"])

static func state(c: Dictionary) -> Dictionary:
	var s: Dictionary = c.get("annual_awards", {}) if c.get("annual_awards", {}) is Dictionary else {}
	var defaults := {"active": {}, "years": {}, "honors": {}, "hall": {}, "news": [], "started_day": int(c.get("day", 1))}
	for key in defaults:
		if not s.has(key) or typeof(s[key]) != typeof(defaults[key]):
			s[key] = defaults[key]
	c["annual_awards"] = s
	return s

static func _bucket(s: Dictionary, year: int) -> Dictionary:
	var key := str(year)
	if not s["active"].has(key):
		s["active"][key] = {"players": {}, "clubs": {}, "events": [], "seen": {}}
	return s["active"][key]

static func _player(id: String, nickname: String, age: int) -> Dictionary:
	return {"id": id, "name": nickname, "age": age, "maps": 0, "wins": 0, "rating_sum": 0.0, "final_maps": 0, "final_rating_sum": 0.0, "weighted_rating": 0.0, "weighted_wins": 0.0, "weight": 0.0, "events": 0, "titles": 0, "mvps": 0, "t1_titles": 0, "t1_mvps": 0, "clubs": {}, "score": 0.0}

# The quick NPC simulation emits a single shared performance board. It is
# consumed by the market, Living World and awards; no independent MVP roll.
static func npc_board(ours: Array, theirs: Array, a_won: bool, rng: RandomNumberGenerator) -> Array:
	var board: Array = []
	for side in range(2):
		var team: Array = ours if side == 0 else theirs
		var mean := 0.0
		for p in team:
			mean += float(p.get("skill", 50.0))
		mean /= maxf(1.0, team.size())
		for p in team:
			var won := a_won == (side == 0)
			var skill := float(p.get("skill", 50.0))
			var form := float(p.get("career_life", {}).get("form", 0.0))
			var rating := clampf(1.02 + (skill - mean) * 0.006 + (skill - 65.0) * 0.002 + form * 0.004 + (0.12 if won else -0.10) + rng.randfn(0.0, 0.13), 0.35, 1.85)
			board.append({"id": str(p["id"]), "name": str(p.get("name", p["id"])), "team": side, "rating": snappedf(rating, 0.01)})
	return board

static func track_map(event: Dictionary, board: Array, ours: Array, theirs: Array, a: String, b: String, a_won: bool, is_final: bool) -> void:
	# No partial awards when a board disagrees with the selected people or sides.
	if not IdentityEvidence.lineup_valid(board,ours,theirs): return
	if not event.has("award_players"):
		event["award_players"] = {}
	var rows: Dictionary = event["award_players"]
	var participants := {}
	for p in ours + theirs:
		participants[str(p["id"])] = p
	var seen := {}
	for item in board:
		var id := str(item.get("id", ""))
		if id.is_empty() or seen.has(id) or not participants.has(id):
			continue
		var side := int(item.get("team", -1))
		var rating := float(item.get("rating", -1.0))
		if side not in [0, 1] or rating < 0.0:
			continue
		seen[id] = true
		var p: Dictionary = participants[id]
		var row: Dictionary = rows.get(id, _player(id, str(p.get("name", id)), int(p.get("development", {}).get("age", 0))))
		row["name"] = str(p.get("name", id))
		row["age"] = int(p.get("development", {}).get("age", row["age"]))
		var tag := a if side == 0 else b
		row["clubs"][tag] = int(row["clubs"].get(tag, 0)) + 1
		row["maps"] = int(row["maps"]) + 1
		row["wins"] = int(row["wins"]) + int(a_won == (side == 0))
		row["rating_sum"] = float(row["rating_sum"]) + rating
		if is_final:
			row["final_maps"] = int(row["final_maps"]) + 1
			row["final_rating_sum"] = float(row["final_rating_sum"]) + rating
		rows[id] = row
	# A complete board is necessary for a fair event award.
	if seen.size() == 10:
		event["award_maps"] = int(event.get("award_maps", 0)) + 1

static func _event_rating(row: Dictionary) -> float:
	return (float(row["rating_sum"]) + 0.25 * float(row["final_rating_sum"])) / maxf(1.0, float(row["maps"]) + 0.25 * float(row["final_maps"]))

static func _mvp_score(row: Dictionary, champion: String) -> float:
	return _event_rating(row) + (0.04 if row["clubs"].has(champion) else 0.0)

static func _honor(s: Dictionary, row: Dictionary) -> Dictionary:
	var id := str(row["id"])
	var h: Dictionary = s["honors"].get(id, {"id": id, "name": row["name"], "top20": 0, "top5": 0, "number_one": 0, "best_rank": 21, "mvps": 0, "titles": 0, "t1_mvps": 0, "t1_titles": 0, "young_awards": 0})
	h["name"] = row["name"]
	s["honors"][id] = h
	return h

static func _news(s: Dictionary, message: Dictionary) -> void:
	s["news"].push_front(message)
	while s["news"].size() > 25:
		s["news"].pop_back()

static func complete_event(c: Dictionary, event: Dictionary, day: int) -> bool:
	var s := state(c)
	var year := year_at(day)
	var year_key := str(year)
	var event_key := "%s/%d/%d" % [event["tier"], int(event["edition"]), int(event["start"])]
	if s["years"].has(year_key):
		return false
	var bucket := _bucket(s, year)
	if bucket["seen"].has(event_key):
		return false
	var maps := 0
	for series in event.get("matches", []):
		maps += series.get("maps", []).size()
	# Old saves can contain finished or partly played cups with no rating
	# ledger. Do not invent missing matches or retroactive winners.
	if not bool(event.get("finished", false)) or maps <= 0 or int(event.get("award_maps", 0)) != maps:
		return false
	var candidates: Array = []
	for row in event.get("award_players", {}).values():
		if int(row["maps"]) >= 2:
			candidates.append(row)
	if candidates.is_empty():
		return false
	var champion := str(event["champion"])
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var av := _mvp_score(a, champion)
		var bv := _mvp_score(b, champion)
		if not is_equal_approx(av, bv):
			return av > bv
		if int(a["maps"]) != int(b["maps"]):
			return int(a["maps"]) > int(b["maps"])
		return str(a["id"]) < str(b["id"]))
	var winner: Dictionary = candidates[0]
	var mvp := {"id": winner["id"], "name": winner["name"], "rating": _event_rating(winner), "maps": winner["maps"]}
	event["mvp"] = mvp.duplicate(true)
	var tier := str(event["tier"])
	var weight := float(TIER_WEIGHT.get(tier, 1.0))
	var penalty := float(TIER_PENALTY.get(tier, 0.16))
	for id in event["award_players"]:
		var entry: Dictionary = event["award_players"][id]
		var row: Dictionary = bucket["players"].get(id, _player(id, str(entry["name"]), int(entry["age"])))
		var n := int(entry["maps"])
		row["name"] = entry["name"]
		row["age"] = entry["age"]
		row["maps"] = int(row["maps"]) + n
		row["wins"] = int(row["wins"]) + int(entry["wins"])
		row["rating_sum"] = float(row["rating_sum"]) + float(entry["rating_sum"])
		row["weighted_rating"] = float(row["weighted_rating"]) + (float(entry["rating_sum"]) - penalty * n) * weight
		row["weighted_wins"] = float(row["weighted_wins"]) + int(entry["wins"]) * weight
		row["weight"] = float(row["weight"]) + n * weight
		row["events"] = int(row["events"]) + 1
		var title := int(entry["clubs"].has(champion))
		var medal := int(str(id) == str(winner["id"]))
		row["titles"] = int(row["titles"]) + title
		row["mvps"] = int(row["mvps"]) + medal
		row["t1_titles"] = int(row["t1_titles"]) + title * int(tier == "T1")
		row["t1_mvps"] = int(row["t1_mvps"]) + medal * int(tier == "T1")
		for tag in entry["clubs"]:
			row["clubs"][tag] = int(row["clubs"].get(tag, 0)) + int(entry["clubs"][tag])
		bucket["players"][id] = row
		var h := _honor(s, row)
		h["titles"] = int(h["titles"]) + title
		h["mvps"] = int(h["mvps"]) + medal
		h["t1_titles"] = int(h["t1_titles"]) + title * int(tier == "T1")
		h["t1_mvps"] = int(h["t1_mvps"]) + medal * int(tier == "T1")
	for tag in event["teams"]:
		var points := (100.0 if tag == champion else (60.0 if tag == event["runner_up"] else 25.0)) * weight
		bucket["clubs"][tag] = float(bucket["clubs"].get(tag, 0.0)) + points
	var result := {"key": event_key, "day": day, "name": event["name"], "tier": tier, "edition": event["edition"], "champion": champion, "mvp": mvp}
	bucket["events"].push_front(result)
	bucket["seen"][event_key] = true
	_news(s, {"kind": "MVP", "year": year, "event": event["name"], "name": winner["name"], "id": winner["id"], "rating": mvp["rating"]})
	load("res://scripts/link_profile_status.gd").tournament(c,event,day,event_key,str(winner["id"]))
	load("res://scripts/link_profile_relationships.gd").celebrate(c,event,day,event_key,str(winner["id"]))
	return true

static func standings(c: Dictionary, year: int) -> Array:
	var s := state(c)
	var key := str(year)
	if s["years"].has(key):
		return s["years"][key]["top"].duplicate(true)
	var bucket: Dictionary = s["active"].get(key, {})
	var ranked: Array = []
	for p in bucket.get("players", {}).values():
		if int(p["maps"]) < MIN_MAPS or int(p["events"]) < MIN_EVENTS:
			continue
		var row: Dictionary = p.duplicate(true)
		var w := maxf(1.0, float(row["weight"]))
		# Rating dominates. Volume and honors have diminishing/capped effects.
		row["rating"] = float(row["rating_sum"]) / maxf(1.0, float(row["maps"]))
		row["score"] = snappedf(100.0 * float(row["weighted_rating"]) / w + 15.0 * float(row["weighted_wins"]) / w + minf(20.0, sqrt(w) * 1.5) + minf(18.0, 1.5 * float(row["mvps"]) + 1.8 * float(row["t1_mvps"])) + minf(10.0, 0.6 * float(row["titles"]) + 0.8 * float(row["t1_titles"])), 0.01)
		ranked.append(row)
	ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if not is_equal_approx(float(a["score"]), float(b["score"])):
			return float(a["score"]) > float(b["score"])
		if int(a["t1_mvps"]) != int(b["t1_mvps"]):
			return int(a["t1_mvps"]) > int(b["t1_mvps"])
		if int(a["maps"]) != int(b["maps"]):
			return int(a["maps"]) > int(b["maps"])
		return str(a["id"]) < str(b["id"]))
	for index in range(ranked.size()):
		ranked[index]["rank"] = index + 1
	return ranked

static func _club_winner(bucket: Dictionary) -> String:
	var best := ""
	var score := -1.0
	for tag in bucket["clubs"]:
		var points := float(bucket["clubs"][tag])
		if points > score or (is_equal_approx(points, score) and str(tag) < best):
			best = str(tag)
			score = points
	return best

static func close_before(c: Dictionary, day: int) -> void:
	var s := state(c)
	var current := year_at(day)
	var keys: Array = s["active"].keys()
	keys.sort()
	for key in keys:
		var year := int(key)
		if year >= current or s["years"].has(key):
			continue
		var bucket: Dictionary = s["active"][key]
		if bucket["events"].is_empty():
			s["active"].erase(key)
			continue
		var ranked := standings(c, year)
		var young: Dictionary = {}
		for row in ranked:
			if int(row["age"]) >= 16 and int(row["age"]) <= 20:
				young = row.duplicate(true)
				var h := _honor(s, row)
				h["young_awards"] = int(h["young_awards"]) + 1
				break
		var top := ranked.slice(0, 20)
		for row in top:
			var h := _honor(s, row)
			var rank := int(row["rank"])
			h["top20"] = int(h["top20"]) + 1
			if str(row["id"]) == "you":
				Memories.unlock(c,"WORLD_TOP20",day,"%d · #%d" % [year,rank])
			h["top5"] = int(h["top5"]) + int(rank <= 5)
			h["number_one"] = int(h["number_one"]) + int(rank == 1)
			h["best_rank"] = mini(int(h["best_rank"]), rank)
		s["years"][key] = {"year": year, "top": top, "young": young, "team": _club_winner(bucket), "events": bucket["events"].duplicate(true), "eligible": ranked.size()}
		s["active"].erase(key)
		load("res://scripts/link_profile_status.gd").top20(c,day,year,top)
		if not top.is_empty():
			_news(s, {"kind": "YEAR", "year": year, "id": top[0]["id"], "name": top[0]["name"], "rating": top[0]["rating"]})
		for id in s["honors"]:
			var h: Dictionary = s["honors"][id]
			if s["hall"].has(id):
				continue
			var qualified := int(h["number_one"]) >= 2 or (int(h["top20"]) >= 5 and int(h["top5"]) >= 2) or (int(h["top20"]) >= 3 and int(h["t1_mvps"]) >= 6 and int(h["t1_titles"]) >= 3)
			if qualified:
				s["hall"][id] = {"id": id, "name": h["name"], "year": year}
				_news(s, {"kind": "HALL", "year": year, "id": id, "name": h["name"]})

static func honors(c: Dictionary, id: String) -> Dictionary:
	return state(c)["honors"].get(id, {})

static func events(c: Dictionary, year: int) -> Array:
	var s := state(c)
	var key := str(year)
	if s["years"].has(key):
		return s["years"][key]["events"]
	return s["active"].get(key, {}).get("events", [])
