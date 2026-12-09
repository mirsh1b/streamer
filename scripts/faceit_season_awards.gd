extends RefCounted

const Accounts = preload("res://scripts/faceit_accounts.gd")
const Moderation = preload("res://scripts/faceit_moderation.gd")
const MIN_MATCHES := 10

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
	s["baseline"] = baseline
	s["number"] = number
	s["tracked_from"] = int(c.get("day", 1))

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
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["elo"]) != int(b["elo"]):
			return int(a["elo"]) > int(b["elo"])
		if int(a["gain"]) != int(b["gain"]):
			return int(a["gain"]) > int(b["gain"])
		if int(a["played"]) != int(b["played"]):
			return int(a["played"]) > int(b["played"])
		return str(a["id"]) < str(b["id"]))
	for index in range(result.size()):
		result[index]["rank"] = index + 1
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
	s["archive"][key] = {"number": number, "start_day": start_day, "end_day": end_day, "tracked_from": int(s["tracked_from"]), "partial": int(s["tracked_from"]) > start_day, "eligible": ranked.size(), "top": top.duplicate(true), "own": own}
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
