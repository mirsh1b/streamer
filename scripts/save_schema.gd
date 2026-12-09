extends RefCounted

const Data = preload("res://scripts/game_data.gd")

static func compatible(value: Variant, fallback: Variant) -> bool:
	if fallback is int or fallback is float:
		return value is int or value is float
	return typeof(value) == typeof(fallback)

static func fill(data: Dictionary, defaults: Dictionary) -> void:
	for key in defaults:
		if not data.has(key) or not compatible(data[key], defaults[key]):
			data[key] = defaults[key]

static func dictionary_rows(value: Variant) -> Array:
	var result: Array = []
	if value is Array:
		for entry in value:
			if entry is Dictionary:
				result.append(entry)
	return result

# Only the identity/rating are required to recognize a career. Optional
# ledgers added by different versions must not invalidate the entire file.
static func readable(data: Dictionary) -> bool:
	return data.get("player_name") is String and not str(data["player_name"]).strip_edges().is_empty() and (data.get("elo") is int or data.get("elo") is float)

static func normalize(data: Dictionary) -> Dictionary:
	var c := data.duplicate(true)
	fill(c, Data.fresh_career())
	c["day"] = maxi(1, int(c["day"]))
	c["elo"] = maxi(400, int(c["elo"]))
	for key in ["matches", "wins", "losses"]:
		c[key] = maxi(0, int(c[key]))
	c["peak_elo"] = maxi(int(c["peak_elo"]), int(c["elo"]))
	for key in ["history", "faceit_history", "match_archive"]:
		c[key] = dictionary_rows(c[key])
	# Keep valid NPC records, even when a previous population migration was interrupted.
	var players: Array = []
	var seen := {}
	for p in dictionary_rows(c["faceit_players"]):
		var id := str(p.get("id", ""))
		if id.is_empty() or id == "you" or seen.has(id):
			continue
		seen[id] = true
		fill(p, {"name": id, "country": "EU", "elo": 650, "skill": 34.0, "matches": 0, "history": [], "role_skills": {}, "role_matches": {}, "development": {}, "condition": {}, "career_life": {}})
		p["elo"] = maxi(400, int(p["elo"]))
		p["history"] = dictionary_rows(p["history"])
		players.append(p)
	c["faceit_players"] = players
	# A complete match report is needed for replay. Incomplete legacy reports
	# are retained separately, and the career's counters/history remain intact.
	var last: Dictionary = c["last_match"]
	if not last.is_empty() and not valid_match(last):
		c["legacy_last_match"] = last
		c["last_match"] = {}
	for key in ["development", "calendar", "club_market", "faceit_season_clock", "aim_hub"]:
		if not c.get(key, {}) is Dictionary:
			c[key] = {}
	# Revalidate after loading rather than trusting a flag written by an older build.
	c.erase("population_schema_v3")
	c.erase("world_fields_checked_v4")
	c["faceit_accounts"].erase("account_schema_v4")
	c["living_world"].erase("startup_schema_v3")
	return c

static func valid_match(match_data: Dictionary) -> bool:
	if not match_data.get("rounds", []) is Array or not match_data.get("scoreboard", []) is Array or not match_data.get("lobby", {}) is Dictionary:
		return false
	var lobby: Dictionary = match_data.get("lobby", {})
	if lobby.is_empty():
		return match_data.has("won") and match_data.has("our_score") and match_data.has("enemy_score")
	if not lobby.get("ours") is Array or not lobby.get("theirs") is Array:
		return false
	if lobby["ours"].size() != 5 or lobby["theirs"].size() != 5 or match_data.get("scoreboard", []).size() != 10 or match_data.get("rounds", []).is_empty():
		return false
	if not lobby.has("map") or not lobby.has("server") or not match_data.has("won") or not match_data.has("our_score") or not match_data.has("enemy_score"):
		return false
	for p in lobby["ours"] + lobby["theirs"]:
		if not p is Dictionary or not p.has("id") or not p.has("name") or not p.has("elo") or not p.get("stats") is Dictionary:
			return false
	for row in match_data["scoreboard"]:
		if not row is Dictionary or not row.has("id") or not row.has("name") or not row.has("rating"):
			return false
	return true
