extends RefCounted

const Attributes = preload("res://scripts/player_attributes.gd")
const Form = preload("res://scripts/player_form.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const World = preload("res://scripts/faceit_world.gd")
const Moderation = preload("res://scripts/faceit_moderation.gd")
const Pro = preload("res://scripts/career_contract_data.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const REVENGE_COOLDOWN := 14
const MODES = ["RIFLE", "PISTOL", "AWP"]
const WEIGHTS = {
	"RIFLE": {"aim": 0.30, "reaction": 0.16, "spray": 0.25, "movement": 0.12, "crosshair": 0.12, "clutch": 0.05},
	"PISTOL": {"aim": 0.30, "reaction": 0.22, "movement": 0.20, "crosshair": 0.18, "clutch": 0.10},
	"AWP": {"aim": 0.27, "reaction": 0.35, "movement": 0.08, "crosshair": 0.18, "positioning": 0.07, "clutch": 0.05}
}
const MAPS = {"RIFLE": "AIM ARENA", "PISTOL": "PISTOL BOX", "AWP": "SNIPER YARD"}
const PRIZES = [0, 0, 50, 200]

static func state(c: Dictionary) -> Dictionary:
	var s: Dictionary = c.get("aim_hub", {}) if c.get("aim_hub", {}) is Dictionary else {}
	var defaults := {"elo": 1000, "peak": 1000, "played": 0, "wins": 0, "losses": 0, "streak": 0, "history": [], "npc_delta": {}, "cup": {}, "cups": [], "titles": 0, "prize": 0, "next_cup_day": 1, "mode_stats": {}, "serial": 0}
	for key in defaults:
		if not s.has(key):
			s[key] = defaults[key]
	var extra := {"challenge": {}, "challenge_cooldown": {}, "private_played": 0, "public_played": int(s["played"]), "last_revenge_day": -10000, "last_revenge_match": ""}
	for key in extra:
		if not s.has(key):
			s[key] = extra[key]
	c["aim_hub"] = s
	return s

static func power(p: Dictionary, mode: String) -> float:
	return _weighted(Attributes.ensure(p)["attributes"], mode)

static func _weighted(a: Dictionary, mode: String) -> float:
	var weights: Dictionary = WEIGHTS.get(mode, WEIGHTS["RIFLE"])
	var value := 0.0
	for key in weights:
		value += float(a.get(key, 35.0)) * float(weights[key])
	return value

static func rating(c: Dictionary, p: Dictionary) -> int:
	if p.get("id", "you") == "you":
		return int(state(c)["elo"])
	var a := Attributes.ensure(p)
	var average := (_weighted(a["attributes"], "RIFLE") + _weighted(a["attributes"], "PISTOL") + _weighted(a["attributes"], "AWP")) / 3.0
	return clampi(roundi(1000.0 + (average - 35.0) * 24.0) + int(state(c)["npc_delta"].get(p["id"], 0)) + int((float(a.get("consistency", 50.0)) - 50.0) * 2.0), 100, 4000)

static func eligible_players(c: Dictionary) -> Array:
	var pool: Array = []
	var blocked: Array = Rules.social(c)["blocked"]
	var live := World.live_ids(c)
	var hour := Rules.queue_hour(c)
	var day := int(c["day"])
	for p in c.get("faceit_players", []):
		var id := str(p["id"])
		if id in blocked or id in live or not Rules.online_at(id, day, hour):
			continue
		pool.append(p)
	return pool

static func opponents(c: Dictionary, count: int, seed_value: int, mode: String = "RIFLE") -> Array:
	var pool := eligible_players(c)
	var candidates: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var target := int(state(c)["elo"])
	var own_power := power(c, mode)
	for p in pool:
		var id := str(p["id"])
		# Sample a sufficiently wide pool, then rank by rating and a small random offset.
		candidates.append({"id": id, "distance": absf(float(rating(c, p) - target)) + absf(power(p, mode) - own_power) * 3.0 + rng.randf_range(0.0, 180.0)})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["distance"]) < float(b["distance"]))
	var ids: Array = []
	for row in candidates:
		var id := str(row["id"])
		if not Moderation.banned(c, id):
			ids.append(id)
		if ids.size() >= count:
			break
	return ids

static func simulate(a: Dictionary, b: Dictionary, mode: String, seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var sa := power(a, mode) + Form.modifier(Form.ensure(a)) * 0.65
	var sb := power(b, mode) + Form.modifier(Form.ensure(b)) * 0.65
	var av := float(Attributes.ensure(a).get("consistency", 50.0))
	var bv := float(Attributes.ensure(b).get("consistency", 50.0))
	sa += rng.randfn(0.0, 5.0 - av * 0.035)
	sb += rng.randfn(0.0, 5.0 - bv * 0.035)
	var score := [0, 0]
	var timeline: Array = []
	var momentum := 0.0
	# First to 13. No draws.
	while maxi(score[0], score[1]) < 13:
		var chance := 1.0 / (1.0 + exp(-(sa - sb + momentum) / 17.0))
		var winner := 0 if rng.randf() < clampf(chance, 0.08, 0.92) else 1
		score[winner] += 1
		momentum = clampf(momentum * 0.6 + (1.2 if winner == 0 else -1.2), -3.0, 3.0)
		timeline.append(winner)
	return {"a": str(a.get("id", "you")), "b": str(b.get("id", "you")), "name": str(b.get("name", b.get("player_name", ""))), "mode": mode, "map": MAPS.get(mode, MAPS["RIFLE"]), "our_score": score[0], "enemy_score": score[1], "won": score[0] > score[1], "rounds": timeline}

static func _remember(c: Dictionary, result: Dictionary, ranked: bool, private_match: bool = false, practice: bool = true) -> void:
	var s := state(c)
	result["day"] = int(c["day"])
	result["ranked"] = ranked
	result["private"] = private_match
	var counter := "private_played" if private_match else "public_played"
	s[counter] = int(s[counter]) + 1
	var won := bool(result["won"])
	var mode: String = result["mode"]
	var stats: Dictionary = s["mode_stats"].get(mode, {"played": 0, "wins": 0})
	stats["played"] = int(stats["played"]) + 1
	stats["wins"] = int(stats["wins"]) + int(won)
	s["mode_stats"][mode] = stats
	s["played"] = int(s["played"]) + 1
	s["wins"] = int(s["wins"]) + int(won)
	s["losses"] = int(s["losses"]) + int(not won)
	s["streak"] = maxi(0, int(s["streak"])) + 1 if won else mini(0, int(s["streak"])) - 1
	s["serial"] = int(s["serial"]) + 1
	result["elo_delta"] = 0
	if ranked:
		var opponent := World.profile(c, str(result["b"]))
		var old := int(s["elo"])
		var expected := 1.0 / (1.0 + pow(10.0, float(rating(c, opponent) - old) / 400.0))
		var delta := roundi(32.0 * (float(int(won)) - expected))
		s["elo"] = clampi(old + delta, 100, 4000)
		result["elo_delta"] = int(s["elo"]) - old
		var offsets: Dictionary = s["npc_delta"]
		offsets[result["b"]] = clampi(int(offsets.get(result["b"], 0)) - int(result["elo_delta"]), -800, 800)
		s["peak"] = maxi(int(s["peak"]), int(s["elo"]))
	s["history"].push_front(result.duplicate(true))
	while s["history"].size() > 40:
		s["history"].pop_back()
	if practice:
		Attributes.practice_aim(c, mode)
	Form.update(c, "AIM_DUEL", int(c["day"]), 1.0 + float(int(result["our_score"]) - int(result["enemy_score"])) / 26.0, won, result["rounds"].size())

static func ranked(c: Dictionary, id: String, mode: String, seed_value: int) -> Dictionary:
	if not mode in MODES or id == "you":
		return {}
	var p := World.profile(c, id)
	if p.is_empty() or Moderation.banned(c, id) or Rules.is_blocked(c, id):
		return {}
	var result := simulate(c, p, mode, seed_value)
	_remember(c, result, true)
	return result

static func expire(c: Dictionary) -> void:
	var s := state(c)
	var pending: Dictionary = s["challenge"]
	if not pending.is_empty() and pending.get("status", "") in ["INVITED", "READY"] and int(c["day"]) > int(pending["expires"]):
		pending["status"] = "EXPIRED"
	var cup: Dictionary = s["cup"]
	if cup.get("status", "") == "ACTIVE" and int(c["day"]) > int(cup["deadline"]):
		var remaining: Array = cup["remaining"]
		var stage := int(cup["stage"])
		# The absent player forfeits; NPC opponents still finish their bracket.
		var winners: Array = []
		for i in range(0, remaining.size(), 2):
			var a_id := str(remaining[i])
			var b_id := str(remaining[i+1])
			if a_id == "you":
				cup["results"].append({"stage": stage, "a": a_id, "b": b_id, "score": "0:13", "winner": b_id, "forfeit": true})
				winners.append(b_id)
			else:
				winners.append(_npc_cup_pair(c, cup, a_id, b_id, stage, i))
		cup["stage"] = stage + 1
		_finish_npc_bracket(c, cup, winners)
		_finish_cup(c, "EXPIRED", 0)

static func enter_cup(c: Dictionary, mode: String, seed_value: int) -> bool:
	expire(c)
	var s := state(c)
	if not mode in MODES or int(s["public_played"]) < 5 or int(c["day"]) < int(s["next_cup_day"]) or s["cup"].get("status", "") == "ACTIVE":
		return false
	var ids := opponents(c, 7, seed_value, mode)
	if ids.size() != 7:
		return false
	var roster: Array = ["you"] + ids
	s["cup"] = {"status": "ACTIVE", "mode": mode, "roster": roster, "remaining": roster.duplicate(), "stage": 0, "results": [], "start": int(c["day"]), "deadline": int(c["day"]) + 6, "seed": seed_value}
	s["next_cup_day"] = int(c["day"]) + 7
	return true

static func _finish_cup(c: Dictionary, status: String, prize: int) -> void:
	var s := state(c)
	var cup: Dictionary = s["cup"]
	cup["status"] = status
	cup["prize"] = prize
	s["prize"] = int(s["prize"]) + prize
	if prize > 0:
		var pro := Pro.state(c)
		pro["balance"] = int(pro["balance"]) + prize
	if status == "CHAMPION":
		s["titles"] = int(s["titles"]) + 1
	s["cups"].push_front(cup.duplicate(true))
	while s["cups"].size() > 12:
		s["cups"].pop_back()

static func cup_match(c: Dictionary) -> Dictionary:
	expire(c)
	var cup: Dictionary = state(c)["cup"]
	if cup.get("status", "") != "ACTIVE":
		return {}
	var remaining: Array = cup["remaining"]
	var stage := int(cup["stage"])
	var winners: Array = []
	var own := {}
	for i in range(0, remaining.size(), 2):
		var a_id := str(remaining[i])
		var b_id := str(remaining[i+1])
		var a: Dictionary = c if a_id == "you" else World.profile(c, a_id)
		var b := World.profile(c, b_id)
		if a.is_empty() or b.is_empty():
			_finish_cup(c, "EXPIRED", 0)
			return {}
		var result := simulate(a, b, str(cup["mode"]), int(cup["seed"]) + stage * 100 + i)
		cup["results"].append({"stage": stage, "a": a_id, "b": b_id, "score": "%d:%d" % [result["our_score"], result["enemy_score"]], "winner": a_id if result["won"] else b_id})
		winners.append(a_id if result["won"] else b_id)
		if a_id == "you":
			own = result
	cup["remaining"] = winners
	cup["stage"] = stage + 1
	if not own.is_empty():
		_remember(c, own, false)
	if winners.size() == 1:
		cup["champion"] = winners[0]
		_finish_cup(c, "CHAMPION" if winners[0] == "you" else "ELIMINATED", PRIZES[3] if winners[0] == "you" else PRIZES[stage])
	elif not "you" in winners:
		_finish_npc_bracket(c, cup, winners)
		_finish_cup(c, "ELIMINATED", PRIZES[stage])
	return own

static func _npc_cup_pair(c: Dictionary, cup: Dictionary, a_id: String, b_id: String, stage: int, index: int) -> String:
	var a := World.profile(c, a_id)
	var b := World.profile(c, b_id)
	var result := simulate(a, b, str(cup["mode"]), int(cup["seed"]) + stage * 100 + index)
	var winner := a_id if result["won"] else b_id
	cup["results"].append({"stage": stage, "a": a_id, "b": b_id, "score": "%d:%d" % [result["our_score"], result["enemy_score"]], "winner": winner})
	return winner

static func _finish_npc_bracket(c: Dictionary, cup: Dictionary, winners: Array) -> void:
	while winners.size() > 1:
		var next: Array = []
		for i in range(0, winners.size(), 2):
			next.append(_npc_cup_pair(c, cup, str(winners[i]), str(winners[i+1]), int(cup["stage"]), i))
		winners = next
		cup["stage"] = int(cup["stage"]) + 1
	cup["remaining"] = winners
	if winners.size() == 1:
		cup["champion"] = winners[0]

static func ladder(c: Dictionary) -> Array:
	var rows: Array = [{"id": "you", "name": str(c["player_name"]), "elo": int(state(c)["elo"])}]
	for p in c.get("faceit_players", []):
		rows.append({"id": p["id"], "name": p["name"], "elo": rating(c, p)})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["elo"]) > int(b["elo"]) if int(a["elo"]) != int(b["elo"]) else str(a["id"]) < str(b["id"]))
	return rows


# Direct invitations are independent of public matchmaking and never award Elo.
static func challenge_available(c: Dictionary, id: String) -> bool:
	if id.is_empty() or id == "you":
		return false
	var owner := Accounts.owner_id(id)
	if Rules.is_blocked(c, id) or Rules.is_blocked(c, owner) or Moderation.banned(c, id) or World.profile(c,id).is_empty():
		return false
	var live := World.live_ids(c)
	var hour := floori(float(c.get("calendar", {}).get("minute", 1140)) / 60.0)
	return not id in live and not owner in live and Rules.online_at(id, int(c["day"]), hour)

static func challenge_pending(c: Dictionary) -> bool:
	var pending: Dictionary = state(c)["challenge"]
	return pending.get("status", "") in ["INVITED", "READY"] and int(c["day"]) <= int(pending.get("expires", 0))

static func request_challenge(c: Dictionary, id: String, mode: String, seed_value: int) -> String:
	expire(c)
	var s := state(c)
	if not mode in MODES or id == "you" or World.profile(c,id).is_empty() or challenge_pending(c):
		return "UNAVAILABLE"
	var owner := Accounts.owner_id(id)
	if Rules.is_blocked(c,id) or Rules.is_blocked(c,owner) or Moderation.banned(c,id):
		return "UNAVAILABLE"
	var day := int(c["day"])
	if day < int(s["challenge_cooldown"].get(owner,0)):
		return "COOLDOWN"
	if not challenge_available(c,id):
		return "OFFLINE"
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var p := World.profile(c,id)
	var affinity := int(Rules.social(c)["relationships"].get(id,0))
	var chance := 0.72 if Rules.is_friend(c,id) else 0.45
	chance += clampf(affinity*0.025,-0.20,0.20)
	chance -= maxf(0.0,absf(power(p,mode)-power(c,mode))-20.0)*0.004
	chance -= float(Form.ensure(p)["fatigue"])*0.002
	s["challenge_cooldown"][owner] = day+1
	var status := "READY" if rng.randf() < clampf(chance,0.10,0.95) else "DECLINED"
	s["challenge"] = {"id":id,"mode":mode,"direction":"OUT","status":status,"created":day,"expires":day+1}
	return status

static func accept_challenge(c: Dictionary) -> bool:
	expire(c)
	var p: Dictionary = state(c)["challenge"]
	if p.get("status","") != "INVITED" or not challenge_available(c,str(p["id"])):
		return false
	p["status"] = "READY"
	return true

static func cancel_challenge(c: Dictionary) -> bool:
	if not challenge_pending(c):
		return false
	state(c)["challenge"]["status"] = "CANCELLED"
	return true

static func private_duel(c: Dictionary, seed_value: int) -> Dictionary:
	expire(c)
	var s := state(c)
	var pending: Dictionary = s["challenge"]
	if pending.get("status","") != "READY" or not challenge_available(c,str(pending["id"])):
		return {}
	var p := World.profile(c,str(pending["id"]))
	var mode := str(pending["mode"])
	var gap := absf(power(c,mode)-power(p,mode))
	var result := simulate(c,p,mode,seed_value)
	# Claim the lobby before applying any persistent progression.
	pending["status"] = "PLAYED"
	result["challenge_direction"] = pending["direction"]
	_remember(c,result,false,true,gap <= 35.0)
	return result

# Called once after a completed FACEIT match. Only a genuinely dominant
# personal performance can trigger a challenge, and never more than once/14 days.
static func revenge_probability(result: Dictionary) -> float:
	if not bool(result.get("won",false)) or float(result.get("player_rating",0.0)) < 1.45:
		return 0.0
	var board: Array = result.get("scoreboard",[])
	if board.is_empty():
		return 0.0
	var own: Dictionary = board[0]
	var diff := int(own.get("kills",0))-int(own.get("deaths",0))
	if diff < 10:
		return 0.0
	return clampf(0.008 + maxf(0.0,float(result["player_rating"])-1.45)*0.012,0.008,0.02)

static func observe_faceit(c: Dictionary, result: Dictionary, seed_value: int) -> bool:
	expire(c)
	var s := state(c)
	var day := int(c["day"])
	var match_key := "%s:%d" % [Accounts.active_id(c),int(c.get("matches",0))]
	if s["last_revenge_match"] == match_key:
		return false
	s["last_revenge_match"] = match_key
	var chance := revenge_probability(result)
	if chance <= 0.0 or challenge_pending(c) or day-int(s["last_revenge_day"]) < REVENGE_COOLDOWN:
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	if rng.randf() >= chance:
		return false
	var candidates: Array = []
	for row in result.get("scoreboard",[]):
		var id := str(row.get("id",""))
		var owner := Accounts.owner_id(id)
		if int(row.get("team",0)) != 1 or id.is_empty() or Rules.is_blocked(c,id) or Rules.is_blocked(c,owner) or Rules.is_muted(c,id) or Moderation.banned(c,id) or World.profile(c,id).is_empty():
			continue
		candidates.append(row)
	if candidates.is_empty():
		return false
	candidates.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return float(a.get("rating",1.0)) < float(b.get("rating",1.0)))
	var rival: Dictionary = candidates[rng.randi_range(0,mini(2,candidates.size()-1))]
	var mode := "AWP" if rival.get("role","") == "AWP" else "RIFLE"
	s["challenge"] = {"id":str(rival["id"]),"mode":mode,"direction":"IN","status":"INVITED","created":day,"expires":day+2,"score":"%d:%d" % [int(result.get("our_score",0)),int(result.get("enemy_score",0))]}
	s["last_revenge_day"] = day
	return true
