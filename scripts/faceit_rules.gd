extends RefCounted

const Accounts = preload("res://scripts/faceit_accounts.gd")
const SeasonAwards = preload("res://scripts/faceit_season_awards.gd")
const Schema = preload("res://scripts/save_schema.gd")

const Dialogue = preload("res://scripts/social_dialogue.gd")

const LEVEL_MAX = [500, 750, 900, 1050, 1200, 1350, 1530, 1750, 2000]
const ELITE_ELO := 3000
const SEASON_DAYS := 182
const SEASON_RESET_THRESHOLD := 3000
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
	var s: Dictionary = career.get("faceit_social", {}) if career.get("faceit_social", {}) is Dictionary else {}
	var defaults := {"friends": ["npc_0000", "npc_0001", "npc_0002", "npc_0003"], "invites": [], "relationships": {}, "country": "EU", "last_invite_day": 0, "muted": [], "blocked": [], "shared_matches": {}, "queue_hour": 19, "community": "", "qualification": {}, "qualification_titles": 0, "invite_expiry": {}, "invite_cooldown": {}, "community_stats": {}, "commendations": {}, "season_titles": {}, "rivals": {}, "bonds": {}, "dialogue_feed": [], "dialogue_serial": 0, "last_social_tick": -10000, "last_unsolicited": -10000}
	for key in defaults:
		var fallback = defaults[key]
		var value = s.get(key)
		if not s.has(key) or (not (value is int or value is float) if fallback is int or fallback is float else typeof(value) != typeof(fallback)):
			s[key] = fallback
	s["country"] = "EU"
	var day := int(career.get("day", 1))
	for id in s["invites"].duplicate():
		if not s["invite_expiry"].has(id):
			s["invite_expiry"][id] = day + 3
		if day >= int(s["invite_expiry"][id]) or id in s["blocked"]:
			s["invites"].erase(id)
			s["invite_expiry"].erase(id)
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
		Dialogue.emit(career, social(career), id, "ADD", "FRIEND")
	elif not enabled:
		friends.erase(id)

# The calendar, not the active FACEIT account, owns the season clock.
static func season_period(day: int) -> int:
	return floori(float(maxi(1, day) - 1) / SEASON_DAYS) + 1

static func season_number(career: Dictionary) -> int:
	return season_period(int(career.get("day", 1))) + int(career.get("faceit_season_clock", {}).get("offset", 0))

static func season_days_left(career: Dictionary) -> int:
	return SEASON_DAYS - (maxi(1, int(career.get("day", 1))) - 1) % SEASON_DAYS

static func reset_elo(elo: int) -> int:
	return mini(elo, SEASON_RESET_THRESHOLD)

static func _season_baseline(career: Dictionary, accounts: Dictionary) -> Dictionary:
	var baseline := {}
	for p in career.get("faceit_players", []):
		baseline[p["id"]] = int(p["elo"])
	for p in accounts["npc"].values():
		baseline[p["id"]] = int(p["elo"])
	return baseline

static func _season_account(data: Dictionary, number: int, baseline: Dictionary, archive: Array, last_reset: int = 0) -> void:
	data["faceit_season"] = {"number": number, "own_start": int(data.get("elo", 650)), "npc_start": baseline.duplicate(), "matches_start": int(data.get("matches", 0)), "wins_start": int(data.get("wins", 0)), "archive": archive, "last_reset": last_reset}

static func _repair_season(data: Dictionary, number: int, baseline: Dictionary) -> void:
	var s: Dictionary = data.get("faceit_season", {}) if data.get("faceit_season", {}) is Dictionary else {}
	var defaults := {"number": number, "own_start": int(data.get("elo", 650)), "npc_start": baseline.duplicate(), "matches_start": int(data.get("matches", 0)), "wins_start": int(data.get("wins", 0)), "archive": [], "last_reset": 0}
	for key in defaults:
		var fallback = defaults[key]
		var value = s.get(key)
		if not s.has(key) or (not (value is int or value is float) if fallback is int or fallback is float else typeof(value) != typeof(fallback)):
			s[key] = fallback
	data["faceit_season"] = s


static func _archive_season(data: Dictionary, end_ratings: Dictionary, next_elo: int) -> Array:
	var s: Dictionary = data.get("faceit_season", {}) if data.get("faceit_season", {}) is Dictionary else {}
	var archive: Array = Schema.dictionary_rows(s.get("archive", []))
	if int(s.get("number", 0)) <= 0:
		return archive
	var elo := int(data.get("elo", 650))
	var own_delta := elo - int(s.get("own_start", elo))
	var old_base: Dictionary = s.get("npc_start", {}) if s.get("npc_start", {}) is Dictionary else {}
	var rank := 1
	for id in end_ratings:
		if int(end_ratings[id]) - int(old_base.get(id, end_ratings[id])) > own_delta:
			rank += 1
	var played := maxi(0, int(data.get("matches", 0)) - int(s.get("matches_start", data.get("matches", 0))))
	var prize := season_reward(played, rank, elo)
	if prize != "NO REWARD":
		var social_data: Dictionary = data.get("faceit_social", {})
		var titles: Dictionary = social_data.get("season_titles", {})
		titles[str(s["number"])] = prize
		social_data["season_titles"] = titles
		data["faceit_social"] = social_data
	archive.append({"number": s["number"], "elo": elo, "delta": own_delta, "matches": played, "rank": rank, "reward": prize, "reset_elo": next_elo, "reset_loss": elo - next_elo})
	while archive.size() > 40:
		archive.pop_front()
	return archive

static func sync_season(career: Dictionary) -> Dictionary:
	var accounts := Accounts.state(career)
	var period := season_period(int(career.get("day", 1)))
	var clock: Dictionary = career.get("faceit_season_clock", {}) if career.get("faceit_season_clock", {}) is Dictionary else {}
	var own: Array = [career]
	for id in accounts["own"]:
		if str(id) != str(accounts["active"]):
			own.append(accounts["own"][id]["data"])
	if not (clock.get("period") is int or clock.get("period") is float) or not (clock.get("offset") is int or clock.get("offset") is float):
		# Migrate legacy 90-day seasons without losing Elo, titles, or unfinished progress.
		var old_number := 0
		for data in own:
			var old_season: Dictionary = data.get("faceit_season", {}) if data.get("faceit_season", {}) is Dictionary else {}
			old_number = maxi(old_number, int(old_season.get("number", 0)))
		clock = {"period": period, "offset": maxi(0, old_number - period), "npc_removed": 0, "resets": 0}
		career["faceit_season_clock"] = clock
		var number := season_number(career)
		var baseline := _season_baseline(career, accounts)
		for data in own:
			var old_season: Dictionary = data.get("faceit_season", {}) if data.get("faceit_season", {}) is Dictionary else {}
			if old_season.is_empty():
				_season_account(data, number, baseline, [])
			else:
				old_season["number"] = number
				old_season["last_reset"] = 0
				_repair_season(data, number, baseline)
				var sd: Dictionary = data.get("faceit_social", {})
				var q: Dictionary = sd.get("qualification", {})
				if not q.is_empty():
					q["season"] = number
		SeasonAwards.begin(career, number)
		return career["faceit_season"]
	var current := season_number(career)
	if period > int(clock["period"]):
		var previous_period := int(clock["period"])
		var previous_number := previous_period + int(clock["offset"])
		SeasonAwards.close(career, previous_number, previous_period * SEASON_DAYS, (previous_period - 1) * SEASON_DAYS + 1)
		var final_ratings := _season_baseline(career, accounts)
		var archives: Array = []
		var losses: Array = []
		for data in own:
			var elo := int(data.get("elo", 650))
			var next := reset_elo(elo)
			archives.append(_archive_season(data, final_ratings, next))
			losses.append(elo - next)
			data["elo"] = next
			var sd: Dictionary = data.get("faceit_social", {})
			var q: Dictionary = sd.get("qualification", {})
			if q.get("status", "") == "ACTIVE":
				q["status"] = "EXPIRED"
		var removed := 0
		for p in career.get("faceit_players", []):
			var old_elo := int(p["elo"])
			p["elo"] = reset_elo(old_elo)
			removed += old_elo - int(p["elo"])
		for p in accounts["npc"].values():
			var old_elo := int(p["elo"])
			p["elo"] = reset_elo(old_elo)
			removed += old_elo - int(p["elo"])
		clock["npc_removed"] = int(clock.get("npc_removed", 0)) + removed
		clock["resets"] = int(clock.get("resets", 0)) + 1
		clock["period"] = period
		var baseline := _season_baseline(career, accounts)
		for i in range(own.size()):
			_season_account(own[i], current, baseline, archives[i], int(losses[i]))
	else:
		# Account created mid-season; NPCs must never reset again on account switch.
		var s: Dictionary = career.get("faceit_season", {}) if career.get("faceit_season", {}) is Dictionary else {}
		if s.is_empty() or int(s.get("number", 0)) != current:
			var archive: Array = s.get("archive", []) if s.get("archive", []) is Array else []
			_season_account(career, current, _season_baseline(career, accounts), archive)
		elif not s.get("npc_start") is Dictionary or not s.get("archive") is Array or not (s.get("own_start") is int or s.get("own_start") is float) or not (s.get("matches_start") is int or s.get("matches_start") is float) or not (s.get("wins_start") is int or s.get("wins_start") is float) or not (s.get("last_reset") is int or s.get("last_reset") is float):
			_repair_season(career, current, _season_baseline(career, accounts))
	SeasonAwards.begin(career, current)
	return career["faceit_season"]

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
		var reaction: Dictionary = lobby.get("role_plan_ours", {}).get("reactions", {}).get(id, {})
		var player_stats: Dictionary = result.get("player_stats", {}).get(id, {})
		record["conflicts"] = int(record.get("conflicts", 0)) + int(bool(reaction.get("role_conflict", false)) and float(reaction.get("stress", 0.0)) > 2.0)
		record["rating_sum"] = float(record.get("rating_sum", 0.0)) + float(player_stats.get("rating", 0.0))
		record["rated"] = int(record.get("rated", 0)) + int(player_stats.has("rating"))
		recent.append({"day": int(career["day"]), "map": str(result.get("map", "")), "won": bool(result["won"]), "score": "%d:%d" % [int(result.get("our_score", 0)), int(result.get("enemy_score", 0))], "role": str(p.get("role", p.get("preferred_role", ""))), "reaction": str(reaction.get("state", "")), "rating": float(player_stats.get("rating", -1.0))})
		if recent.size() > 20:
			recent.pop_front()
		records[id] = record
		var affinity := int(relations.get(id, 0))
		var change := 2 if kind == "FRIENDLY" else (-2 if kind == "TOXIC" else 1)
		if bool(result["won"]):
			change += 1
		change += int(reaction.get("relationship_delta", 0))
		relations[id] = clampi(affinity+change, -10, 10)
		if not is_blocked(career, id):
			maybe_invite(career, id, bool(result["won"]), rng)
		if is_blocked(career, id):
			continue
		var msg := Dialogue.on_match(career, s, id, result, reaction, p)
		if not msg.is_empty():
			chat.append("%s: %s" % [p["name"], Dialogue.render(str(msg["intent"]), int(msg["variant"]))])
	for p in lobby.get("theirs", []):
		var id := str(p["id"])
		var rivals: Dictionary = s["rivals"]
		var record: Dictionary = rivals.get(id, {"played": 0, "wins": 0})
		record["played"] = int(record["played"]) + 1
		record["wins"] = int(record["wins"]) + int(bool(result["won"]))
		rivals[id] = record
	var club := str(s["community"])
	if not club.is_empty():
		var progress: Dictionary = s["community_stats"].get(club, {"played": 0, "wins": 0, "points": 0})
		progress["played"] = int(progress["played"]) + 1
		progress["wins"] = int(progress["wins"]) + int(bool(result["won"]))
		var allies := 0
		for p in lobby["ours"]:
			if p["id"] != "you" and community_for(str(p["id"])) == club:
				allies += 1
		progress["points"] = int(progress["points"]) + (3 if result["won"] else 1) + allies
		s["community_stats"][club] = progress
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
		s["invite_expiry"].erase(id)
		var feed: Array = s["dialogue_feed"]
		for msg in feed.duplicate():
			if msg["id"] == id:
				feed.erase(msg)

static func reputation(career: Dictionary, id: String) -> int:
	var base := 38 if personality(id) == "TOXIC" else (80 if personality(id) == "FRIENDLY" else 60)
	var s := social(career)
	var votes: Dictionary = s["commendations"].get(id, {})
	var history: Dictionary = s["shared_matches"].get(id, {})
	return clampi(base + int(s["relationships"].get(id, 0))*2 + clampi(int(votes.get("positive", 0))-int(votes.get("negative", 0)), -10, 10)*2 - mini(10, int(history.get("conflicts", 0))), 0, 100)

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
	if rank == 1:
		return "SEASON CHAMPION"
	if rank <= 10:
		return "TOP 10"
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
	if social(career)["qualification"].get("status", "") == "ACTIVE" and name != social(career)["community"]:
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
			q["scouting_until"] = int(career["day"]) + 30

static func visible_chat(career: Dictionary, team: Array, line: String) -> bool:
	for p in team:
		var id := str(p["id"])
		if id != "you" and line.begins_with(str(p["name"]) + ":"):
			return not is_muted(career, id) and not is_blocked(career, id) and personality(id) != "SILENT"
	return true


static func maybe_invite(career: Dictionary, id: String, won: bool, rng: RandomNumberGenerator) -> void:
	var s := social(career)
	var day := int(career["day"])
	if id in s["friends"] or id in s["blocked"] or id in s["invites"] or s["invites"].size() >= 4 or day <= int(s["last_invite_day"]) or day < int(s["invite_cooldown"].get(id, 0)):
		return
	var affinity := int(s["relationships"].get(id, 0))
	var chance := 0.18 if personality(id) == "FRIENDLY" else (0.07 if personality(id) == "SILENT" else 0.02)
	chance += maxf(0.0, affinity * 0.015) + (0.08 if won else 0.0)
	if s["community"] == community_for(id):
		chance += 0.10
	if rng.randf() < chance:
		s["invites"].append(id)
		s["invite_expiry"][id] = day + 3
		s["last_invite_day"] = day

static func consume_invite(career: Dictionary, id: String, accept: bool, room_available: bool) -> bool:
	var s := social(career)
	if not id in s["invites"] or (accept and (not room_available or id in s["blocked"])):
		return false
	s["invites"].erase(id)
	s["invite_expiry"].erase(id)
	s["invite_cooldown"][id] = int(career["day"]) + (3 if accept else 7)
	return true

static func can_rate(career: Dictionary, id: String) -> bool:
	var s := social(career)
	var record: Dictionary = s["shared_matches"].get(id, {})
	return int(record.get("played", 0)) > int(s["commendations"].get(id, {}).get("last_played", 0))

static func rate_teammate(career: Dictionary, id: String, positive: bool) -> bool:
	if not can_rate(career, id):
		return false
	var s := social(career)
	var votes: Dictionary = s["commendations"].get(id, {})
	var key := "positive" if positive else "negative"
	votes[key] = int(votes.get(key, 0)) + 1
	votes["last_played"] = int(s["shared_matches"][id]["played"])
	s["commendations"][id] = votes
	return true

static func community_rank(points: int) -> String:
	return "CORE MEMBER" if points >= 100 else ("REGULAR" if points >= 30 else "NEW MEMBER")
