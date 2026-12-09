extends RefCounted

const Attributes = preload("res://scripts/player_attributes.gd")

const GameData = preload("res://scripts/game_data.gd")
const MatchSimulator = preload("res://scripts/match_simulator.gd")
const Roles = preload("res://scripts/role_system.gd")
const World = preload("res://scripts/faceit_world.gd")
const Life = preload("res://scripts/living_world.gd")
const TIERS := ["T3", "T2", "T1"]
const MIN_MATCHES := [15, 15, 20]
const MIN_SKILL := [55, 70, 85]
const SALARY := [140, 700, 2100]
const TERM := [56, 84, 112]

static func fresh() -> Dictionary:
	return {"balance": 0, "earned": 0, "contract": {}, "invitations": [], "trial": {}, "next_scout": 1, "paid_through": 1, "confidence": 60, "bench_since": 0, "appearances": {"T3": 0, "T2": 0, "T1": 0}, "wins": 0, "matches": 0, "rating_sum": 0.0, "history": [], "events": []}

static func state(c: Dictionary) -> Dictionary:
	if not c.has("pro_career") or not c["pro_career"] is Dictionary:
		c["pro_career"] = fresh()
	var s: Dictionary = c["pro_career"]
	for key in fresh():
		if not s.has(key):
			s[key] = fresh()[key]
	return s

static func team(tag: String, c: Dictionary = {}) -> Dictionary:
	if not c.is_empty():
		World.ensure_world(c)
	var divisions := GameData.scene_rosters() if c.is_empty() else Life.scene(c)
	for tier in divisions:
		for entry in tier["teams"]:
			if str(entry["tag"]) == tag:
				var found: Dictionary = entry.duplicate(true)
				found["tier"] = tier["tier"]
				found["threshold"] = tier["threshold"]
				return found
	return {}

static func status(c: Dictionary) -> String:
	var s := state(c)
	var contract: Dictionary = s["contract"]
	if contract.is_empty():
		return "FREE AGENT"
	return "%s / %s" % [contract["tag"], "BENCHED" if int(s["bench_since"]) > 0 else "STARTER"]

static func note(c: Dictionary, message: String) -> void:
	var events: Array = state(c)["events"]
	events.push_front("DAY %d  ·  %s" % [int(c["day"]), message])
	while events.size() > 30:
		events.pop_back()

static func eligible(c: Dictionary, tier: int) -> bool:
	var s := state(c)
	var threshold := int(GameData.scene_rosters()[tier]["threshold"])
	if int(c["elo"]) < threshold or float(c["skill"]) < MIN_SKILL[tier]:
		return false
	if tier == 0:
		return int(c["matches"]) >= MIN_MATCHES[0]
	return int(s["appearances"].get(TIERS[tier - 1], 0)) >= MIN_MATCHES[tier]

static func scout(c: Dictionary) -> void:
	var s := state(c)
	var day := int(c["day"])
	if day < int(s["next_scout"]) or not s["trial"].is_empty() or not s["invitations"].is_empty():
		return
	var current: Dictionary = s["contract"]
	var current_tier := -1 if current.is_empty() else TIERS.find(current["tier"])
	for i in range(2, -1, -1):
		if i <= current_tier or not eligible(c, i):
			continue
		var teams: Array = GameData.scene_rosters()[i]["teams"]
		var index := (day + int(c["matches"])) % teams.size()
		for offset in range(2):
			var tag: String = teams[(index + offset) % teams.size()]["tag"]
			s["invitations"].append({"tag": tag, "expires": day + 7})
			note(c, "Trial invitation from %s." % tag)
		s["next_scout"] = day + 14
		return

static func tick(c: Dictionary, recovery: int = 0) -> void:
	var s := state(c)
	var day := int(c["day"])
	var contract: Dictionary = s["contract"]
	if not contract.is_empty():
		var until := mini(day, int(contract["end"]))
		var elapsed := maxi(0, until - int(s["paid_through"]))
		var amount := elapsed * int(contract["daily"])
		s["balance"] = int(s["balance"]) + amount
		s["earned"] = int(s["earned"]) + amount
		s["paid_through"] = maxi(int(s["paid_through"]), until)
		if day >= int(contract["end"]):
			release(c, "Contract expired")
		elif int(s["bench_since"]) > 0:
			s["confidence"] = mini(100, int(s["confidence"]) + recovery)
			if int(s["confidence"]) >= 55:
				s["bench_since"] = 0
				note(c, "Coach restored your starting spot.")
			elif day - int(s["bench_since"]) >= 14:
				release(c, "Released after unsuccessful bench period")
	var invitations: Array = s["invitations"]
	for i in range(invitations.size() - 1, -1, -1):
		if day >= int(invitations[i]["expires"]):
			invitations.remove_at(i)
	var trial: Dictionary = s["trial"]
	if not trial.is_empty() and day >= int(trial["expires"]):
		note(c, "Trial / offer expired: %s." % trial["tag"])
		s["trial"] = {}
	scout(c)

static func release(c: Dictionary, reason: String) -> void:
	var s := state(c)
	if s["contract"].is_empty():
		return
	note(c, "%s — %s." % [reason, s["contract"]["tag"]])
	s["contract"] = {}
	s["confidence"] = 60
	s["bench_since"] = 0
	s["next_scout"] = maxi(int(s["next_scout"]), int(c["day"]) + 3)

static func start_trial(c: Dictionary, tag: String) -> bool:
	var s := state(c)
	if not s["trial"].is_empty():
		return false
	for invitation in s["invitations"]:
		if str(invitation["tag"]) == tag and int(c["day"]) < int(invitation["expires"]):
			s["trial"] = {"tag": tag, "games": 0, "wins": 0, "rating_sum": 0.0, "expires": int(c["day"]) + 10, "offer": false}
			s["invitations"] = []
			note(c, "Started a three-map trial at %s." % tag)
			return true
	return false

static func decline(c: Dictionary) -> void:
	var s := state(c)
	s["trial"] = {}
	s["invitations"] = []
	s["next_scout"] = maxi(int(s["next_scout"]), int(c["day"]) + 7)
	note(c, "Declined current opportunities.")

static func terms(tag: String) -> Dictionary:
	var t := team(tag)
	if t.is_empty():
		return {}
	var i := TIERS.find(t["tier"])
	return {"tag": tag, "tier": t["tier"], "daily": int(SALARY[i]) / 7, "duration": TERM[i], "buyout": SALARY[i] * 8}

static func sign(c: Dictionary) -> bool:
	var s := state(c)
	var trial: Dictionary = s["trial"]
	if trial.is_empty() or not bool(trial.get("offer", false)) or int(c["day"]) >= int(trial["expires"]):
		return false
	var deal := terms(str(trial["tag"]))
	if deal.is_empty():
		return false
	var previous: Dictionary = s["contract"]
	if not previous.is_empty():
		note(c, "Transfer %s → %s; club fee $%d." % [previous["tag"], deal["tag"], int(previous["buyout"])])
	else:
		note(c, "Signed first-team contract with %s." % deal["tag"])
	deal["start"] = int(c["day"])
	deal["end"] = int(c["day"]) + int(deal["duration"])
	s["contract"] = deal
	s["trial"] = {}
	s["invitations"] = []
	s["paid_through"] = int(c["day"])
	s["confidence"] = 60
	s["bench_since"] = 0
	s["next_scout"] = int(c["day"]) + 14
	return true

static func renew(c: Dictionary) -> bool:
	var s := state(c)
	var deal: Dictionary = s["contract"]
	if deal.is_empty() or int(s["confidence"]) < 55 or int(deal["end"]) - int(c["day"]) > 14 or int(c["day"]) >= int(deal["end"]):
		return false
	deal["end"] = int(deal["end"]) + int(deal["duration"])
	note(c, "Contract extended with %s." % deal["tag"])
	return true

static func lineup(c: Dictionary, t: Dictionary, player: bool) -> Array:
	World.ensure_world(c)
	var result: Array = []
	if player:
		var own := Roles.player_data(c)
		own["name"] = c["player_name"]
		own["elo"] = int(c["elo"])
		own["development"] = Attributes.ensure(c, "you").duplicate(true)
		result.append(own)
	var roster := Life.club_players(c, str(t["tag"]))
	roster.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Life.strength(a) > Life.strength(b))
	for i in range(mini(roster.size(), 4 if player else 5)):
		var p: Dictionary = roster[i]
		var snapshot := {"id": p["id"], "name": p["name"], "skill": p["skill"], "elo": p["elo"], "preferred_role": p["preferred_role"], "role_skills": p["role_skills"].duplicate(true), "role_matches": p["role_matches"].duplicate(true), "form": p["career_life"]["form"], "development": Attributes.ensure(p).duplicate(true)}
		result.append(snapshot)
	return result

static func average(players: Array) -> float:
	var total := 0.0
	for p in players:
		total += float(p["elo"])
	return total / float(players.size())

static func play(c: Dictionary, trial_match: bool, seed_value: int = -1, advance_day: bool = true) -> bool:
	var s := state(c)
	var deal: Dictionary = s["trial"] if trial_match else s["contract"]
	if deal.is_empty():
		return false
	if trial_match:
		if bool(deal.get("offer", false)) or int(c["day"]) >= int(deal["expires"]):
			return false
	elif int(s["bench_since"]) > 0 or int(c["day"]) >= int(deal["end"]):
		return false
	var ours := team(str(deal["tag"]), c)
	if ours.is_empty():
		return false
	var tier := TIERS.find(ours["tier"])
	var rivals: Array = GameData.scene_rosters()[tier]["teams"]
	var rival_tag := ""
	for offset in range(rivals.size()):
		var candidate: String = rivals[(int(c["day"]) + offset) % rivals.size()]["tag"]
		if candidate != ours["tag"]:
			rival_tag = candidate
			break
	var theirs := team(rival_tag, c)
	var own_players := lineup(c, ours, true)
	var enemy_players := lineup(c, theirs, false)
	var lobby := {"ours": own_players, "theirs": enemy_players, "our_avg": average(own_players), "enemy_avg": average(enemy_players)}
	var maps := ["MIRAGE", "INFERNO", "ANCIENT", "NUKE", "ANUBIS"]
	var result := MatchSimulator.new().simulate_match(c, maps[int(c["day"]) % maps.size()], seed_value, lobby)
	result["opponent"] = theirs["name"]
	Roles.experience(Roles.player_data(c),str(result["scoreboard"][0]["role"]),0.45)
	Attributes.practice(c, str(result["map"]), str(result["scoreboard"][0]["role"]), float(result["player_rating"]))
	if advance_day:
		c["day"] = int(c["day"]) + 1
	if not trial_match:
		Life.record_pro(c, str(ours["tag"]), own_players, bool(result["won"]), result["scoreboard"])
		Life.record_pro(c, str(theirs["tag"]), enemy_players, not bool(result["won"]), result["scoreboard"])
	record(c, trial_match, result)
	tick(c)
	return true

static func record(c: Dictionary, trial_match: bool, result: Dictionary) -> void:
	var s := state(c)
	var deal: Dictionary = s["trial"] if trial_match else s["contract"]
	if deal.is_empty():
		return
	var rating := float(result["player_rating"])
	var won := bool(result["won"])
	var history: Array = s["history"]
	history.push_front({"day": c["day"], "tag": deal["tag"], "trial": trial_match, "opponent": result["opponent"], "map": result["map"], "score": "%d:%d" % [result["our_score"], result["enemy_score"]], "won": won, "rating": rating})
	while history.size() > 40:
		history.pop_back()
	if trial_match:
		deal["games"] = int(deal["games"]) + 1
		deal["wins"] = int(deal["wins"]) + int(won)
		deal["rating_sum"] = float(deal["rating_sum"]) + rating
		if int(deal["games"]) >= 3:
			var mean := float(deal["rating_sum"]) / 3.0
			if mean >= 1.0 or (int(deal["wins"]) >= 2 and mean >= 0.90):
				deal["offer"] = true
				deal["expires"] = int(c["day"]) + 7
				note(c, "%s offered you a contract." % deal["tag"])
			else:
				note(c, "%s declined after the trial." % deal["tag"])
				s["trial"] = {}
				s["next_scout"] = maxi(int(s["next_scout"]), int(c["day"]) + 7)
		return
	s["matches"] = int(s["matches"]) + 1
	s["wins"] = int(s["wins"]) + int(won)
	s["rating_sum"] = float(s["rating_sum"]) + rating
	var appearances: Dictionary = s["appearances"]
	var tier: String = deal["tier"]
	appearances[tier] = int(appearances.get(tier, 0)) + 1
	var change := 6 if rating >= 1.05 else (-10 if rating < 0.85 else -2)
	change += 3 if won else -2
	s["confidence"] = clampi(int(s["confidence"]) + change, 0, 100)
	if int(s["confidence"]) <= 25:
		s["bench_since"] = int(c["day"])
		note(c, "Coach benched you. Train or perform well in FACEIT to regain trust.")
