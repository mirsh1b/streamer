extends RefCounted

const LEVEL_MAX = [500, 750, 900, 1050, 1200, 1350, 1530, 1750, 2000]
const ELITE_ELO := 3000
const SEASON_DAYS := 90
const MAPS = ["MIRAGE", "INFERNO", "ANCIENT", "NUKE", "ANUBIS"]
const SERVERS = ["FINLAND", "GERMANY", "SWEDEN", "POLAND"]
const SEARCH_RANGES = [100, 200, 400, 800, 1600, 999999]
const REGIONS = ["ALL", "FI", "SE", "PL", "DE", "UA", "FR", "DK", "CZ", "GB", "NO", "NL", "ES"]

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
	return "TOXIC" if bucket < 14 else ("FRIENDLY" if bucket < 48 else "FOCUSED")

static func social(career: Dictionary) -> Dictionary:
	var s: Dictionary = career.get("faceit_social", {})
	var defaults := {"friends": ["npc_0000", "npc_0001", "npc_0002", "npc_0003"], "invites": [], "relationships": {}, "country": "PL", "last_invite_day": 0}
	for key in defaults:
		if not s.has(key):
			s[key] = defaults[key]
	career["faceit_social"] = s
	return s

static func is_friend(career: Dictionary, id: String) -> bool:
	return id in social(career)["friends"]

static func set_friend(career: Dictionary, id: String, enabled: bool) -> void:
	if id == "you":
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
		archive.append({"number": s["number"], "elo": int(career["elo"]), "delta": own_delta, "matches": int(career["matches"])-int(s.get("matches_start", career["matches"])), "rank": rank})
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
		var server: String = {"FI":"FINLAND","SE":"SWEDEN","PL":"POLAND","DE":"GERMANY","DK":"SWEDEN","NO":"SWEDEN","UA":"POLAND","CZ":"POLAND"}.get(p.get("country", ""), "GERMANY")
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
		var affinity := int(relations.get(id, 0))
		var change := 2 if kind == "FRIENDLY" else (-2 if kind == "TOXIC" else 1)
		if bool(result["won"]):
			change += 1
		relations[id] = clampi(affinity+change, -10, 10)
		if kind == "TOXIC":
			chat.append("%s: %s" % [p["name"], "We got away with that." if result["won"] else "That was rough. Play together next time."])
		elif kind == "FRIENDLY":
			chat.append("%s: %s" % [p["name"], "GG! Nice teamwork." if result["won"] else "Unlucky, we can run it back."])
		if kind == "FRIENDLY" and not is_friend(career, id) and rng.randf() < 0.35 and s["invites"].size() < 4 and not s["invites"].has(id) and int(career["day"]) > int(s["last_invite_day"]):
			s["invites"].append(id)
			s["last_invite_day"] = int(career["day"])
	result["team_chat"] = chat
