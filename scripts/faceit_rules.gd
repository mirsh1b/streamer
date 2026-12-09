extends RefCounted

const LEVEL_MAX = [500, 750, 900, 1050, 1200, 1350, 1530, 1750, 2000]
const ELITE_ELO := 3000
const SEASON_DAYS := 90
const MAPS = ["MIRAGE", "INFERNO", "ANCIENT", "NUKE", "ANUBIS"]
const SERVERS = ["EU CENTRAL"]
const SEARCH_RANGES = [100, 200, 400, 800, 1600, 999999]
const REGIONS = ["ALL"]
const COMMUNITIES = ["OPEN MIX", "TACTICAL HUB", "NIGHT OWLS"]

static func level(elo: int) -> int:
	for i in range(LEVEL_MAX.size()):
		if elo <= LEVEL_MAX[i]:
			return i+1
	return 10

static func label(elo: int) -> String:
	return "ELITE" if elo >= ELITE_ELO else "LVL %d" % level(elo)

static func next_elo(elo: int) -> int:
	var current := level(elo)
	return int(LEVEL_MAX[current-1])+1 if current < 10 else ELITE_ELO

static func personality(id: String) -> String:
	var bucket := absi(id.hash()) % 100
	return "TOXIC" if bucket < 14 else ("FRIENDLY" if bucket < 48 else "SILENT")

static func social(career: Dictionary) -> Dictionary:
	var s: Dictionary = career.get("faceit_social", {})
	var defaults := {"friends": ["npc_0000", "npc_0001", "npc_0002", "npc_0003"], "invites": [], "relationships": {}, "country": "EU", "last_invite_day": 0, "muted": [], "blocked": [], "shared_matches": {}, "queue_hour": 19, "community": "", "qualification": {}, "qualification_titles": 0}
	for key in defaults:
		if not s.has(key):
			s[key] = defaults[key]
	s["country"] = "EU"
	career["faceit_social"] = s
	return s

static func is_friend(career: Dictionary, id: String) -> bool:
	return id in social(career)["friends"] and not is_blocked(career, id)

static func set_friend(career: Dictionary, id: String, enabled: bool) -> void:
	if id == "you" or (enabled and is_blocked(career, id)):
		return
	var friends: Array = social(career)["friends"]
	if enabled and not friends.has(id):
		friends.append(id)
	elif not enabled:
		friends.erase(id)

static func season_number(career: Dictionary) -> int:
	return floori(float(maxi(1, int(career.get("day", 1)))-1)/SEASON_DAYS)+1

static func sync_season(career: Dictionary) -> Dictionary:
	var current := season_number(career)
	var s: Dictionary = career.get("faceit_season", {})
	if int(s.get("number", 0)) == current:
		return s
	var archive: Array = s.get("archive", [])
	if not s.is_empty():
		var own_delta := int(career["elo"]) - int(s.get("own_start", career["elo"]))
		var old_base: Dictionary = s.get("npc_start", {})
		var rank := 1
		for p in career.get("faceit_players", []):
			var delta := int(p["elo"]) - int(old_base.get(p["id"], p["elo"]))
			if delta > own_delta:
				rank += 1
		var played := int(career["matches"])-int(s.get("matches_start", career["matches"]))
		var prize := season_reward(played, rank, int(career["elo"]))
		archive.append({"number": s["number"], "elo": int(career["elo"]), "delta": own_delta, "matches": played, "rank": rank, "reward": prize})
		while archive.size() > 12:
			archive.pop_front()
	var baseline := {}
	for p in career.get("faceit_players", []):
		baseline[p["id"]] = int(p["elo"])
	s = {"number": current, "own_start": int(career["elo"]), "npc_start": baseline, "matches_start": int(career["matches"]), "wins_start": int(career["wins"]), "archive": archive}
	career["faceit_season"] = s
	return s

static func season_gain(career: Dictionary, profile: Dictionary) -> int:
	var s: Dictionary = career.get("faceit_season", {})
	if profile["id"] == "you":
		return int(profile["elo"]) - int(s.get("own_start", profile["elo"]))
	return int(profile["elo"]) - int(s.get("npc_start", {}).get(profile["id"], profile["elo"]))

static func vote(lobby: Dictionary, map_vote: String, server_vote: String, rng: RandomNumberGenerator) -> void:
	var maps := {}
	var servers := {}
	for m in MAPS:
		maps[m] = 0
	for s in SERVERS:
		servers[s] = 0
	var preferred_map: String = map_vote if map_vote in MAPS else MAPS[0]
	var preferred_server: String = server_vote if server_vote in SERVERS else SERVERS[0]
	maps[preferred_map] += 1
	servers[preferred_server] += 1
	for p in lobby["ours"] + lobby["theirs"]:
		if p["id"] == "you":
			continue
		var m: String = MAPS[absi(str(p["id"]).hash()) % MAPS.size()] if rng.randf() < 0.65 else MAPS[rng.randi_range(0, MAPS.size()-1)]
		var server: String = SERVERS[0]
		if rng.randf() < 0.25:
			server = SERVERS[rng.randi_range(0, SERVERS.size()-1)]
		maps[m] += 1
		servers[server] += 1
	lobby["map"] = _winner(maps, preferred_map)
	lobby["server"] = _winner(servers, preferred_server)
	lobby["map_votes"] = maps
	lobby["server_votes"] = servers

static func _winner(votes: Dictionary, preferred: String) -> String:
	var winner := preferred
	for option in votes:
		if int(votes[option]) > int(votes[winner]):
			winner = str(option)
	return winner

static func after_match(career: Dictionary, result: Dictionary) -> void:
	var s := social(career)
	var relations: Dictionary = s["relationships"]
	var lobby: Dictionary = result.get("lobby", {})
	if lobby.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var chat: Array = []
	for p in lobby["ours"]:
		var id: String = p["id"]
		if id == "you":
			continue
		var kind := personality(id)
		var records: Dictionary = s["shared_matches"]
		var record: Dictionary = records.get(id, {"played": 0, "wins": 0, "recent": []})
		record["played"] = int(record["played"]) + 1
		record["wins"] = int(record["wins"]) + int(bool(result["won"]))
		var recent: Array = record["recent"]
		recent.append({"day": int(career["day"]), "map": str(result.get("map", "")), "won": bool(result["won"])})
		if recent.size() > 20:
			recent.pop_front()
		records[id] = record
		var affinity := int(relations.get(id, 0))
		var change := 2 if kind == "FRIENDLY" else (-2 if kind == "TOXIC" else 1)
		if bool(result["won"]):
			change += 1
		relations[id] = clampi(affinity+change, -10, 10)
		if is_muted(career, id) or is_blocked(career, id):
			continue
		if kind == "TOXIC":
			chat.append("%s: %s" % [p["name"], "We got away with that." if result["won"] else "That was rough. Play together next time."])
		elif kind == "FRIENDLY":
			chat.append("%s: %s" % [p["name"], "GG! Nice teamwork." if result["won"] else "Unlucky, we can run it back."])
		if kind == "FRIENDLY" and not is_friend(career, id) and rng.randf() < 0.35 and s["invites"].size() < 4 and not s["invites"].has(id) and int(career["day"]) > int(s["last_invite_day"]):
			s["invites"].append(id)
			s["last_invite_day"] = int(career["day"])
	result["team_chat"] = chat
	advance_qualification(career, bool(result["won"]))


static func is_blocked(career: Dictionary, id: String) -> bool:
	return id in social(career)["blocked"]

static func is_muted(career: Dictionary, id: String) -> bool:
	return id in social(career)["muted"]

static func set_restriction(career: Dictionary, id: String, kind: String, enabled: bool) -> void:
	if id == "you" or not kind in ["muted", "blocked"]:
		return
	var s := social(career)
	var entries: Array = s[kind]
	if enabled and not entries.has(id):
		entries.append(id)
	elif not enabled:
		entries.erase(id)
	if kind == "blocked" and enabled:
		s["friends"].erase(id)
		s["invites"].erase(id)

static func reputation(career: Dictionary, id: String) -> int:
	var base := 38 if personality(id) == "TOXIC" else (80 if personality(id) == "FRIENDLY" else 60)
	return clampi(base + int(social(career)["relationships"].get(id, 0))*2, 0, 100)

# This is simulated queue time, not the computer's clock.
static func online_at(id: String, day: int, hour: int) -> bool:
	var bucket := absi(("%s:%d" % [id, day]).hash()) % 100
	var limit := 75 if hour >= 17 and hour <= 23 else (48 if hour >= 10 and hour < 17 else 22)
	return bucket < limit

static func queue_hour(career: Dictionary) -> int:
	if career.get("calendar", {}) is Dictionary and career.get("calendar", {}).has("minute"):
		return clampi(floori(float(career["calendar"]["minute"]) / 60.0), 0, 23)
	return clampi(int(social(career)["queue_hour"]), 0, 23)

static func online_count(career: Dictionary) -> int:
	var count := 0
	var hour := queue_hour(career)
	var day := int(career.get("day", 1))
	for p in career.get("faceit_players", []):
		count += int(online_at(str(p["id"]), day, hour))
	return count

static func role_coverage(team: Array) -> int:
	var seen := {}
	for p in team:
		seen[str(p.get("preferred_role", "ENTRY"))] = true
	return seen.size()

static func season_reward(matches: int, rank: int, elo: int) -> String:
	if matches < 10:
		return "NO REWARD"
	if rank <= 10:
		return "SEASON CHAMPION"
	if rank <= 100:
		return "TOP 100"
	if elo >= ELITE_ELO:
		return "ELITE VETERAN"
	return "SEASON PARTICIPANT"

static func community_for(id: String) -> String:
	return COMMUNITIES[absi(id.hash()) % COMMUNITIES.size()]

static func join_community(career: Dictionary, name: String) -> bool:
	if not name.is_empty() and not name in COMMUNITIES:
		return false
	social(career)["community"] = name
	return true

static func start_qualification(career: Dictionary) -> bool:
	var s := social(career)
	var q: Dictionary = s["qualification"]
	if str(s["community"]).is_empty() or int(career["elo"]) < 1400 or int(career["matches"]) < 15:
		return false
	if q.get("status", "") == "ACTIVE" or int(q.get("season", 0)) == season_number(career):
		return false
	s["qualification"] = {"status": "ACTIVE", "season": season_number(career), "played": 0, "wins": 0}
	return true

static func advance_qualification(career: Dictionary, won: bool) -> void:
	var s := social(career)
	var q: Dictionary = s["qualification"]
	if q.get("status", "") != "ACTIVE":
		return
	q["played"] = int(q["played"]) + 1
	q["wins"] = int(q["wins"]) + int(won)
	if int(q["played"]) >= 5:
		q["status"] = "QUALIFIED" if int(q["wins"]) >= 3 else "FAILED"
		if q["status"] == "QUALIFIED":
			s["qualification_titles"] = int(s["qualification_titles"]) + 1

static func visible_chat(career: Dictionary, team: Array, line: String) -> bool:
	for p in team:
		var id := str(p["id"])
		if id != "you" and line.begins_with(str(p["name"]) + ":"):
			return not is_muted(career, id) and not is_blocked(career, id) and personality(id) != "SILENT"
	return true
