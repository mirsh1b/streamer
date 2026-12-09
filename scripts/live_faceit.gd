extends RefCounted
const Schema = preload("res://scripts/save_schema.gd")

const World = preload("res://scripts/faceit_world.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Moderation = preload("res://scripts/faceit_moderation.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Simulator = preload("res://scripts/match_simulator.gd")
const LIMIT := 5
const ROUND_MINUTES := 3
var simulators: Dictionary = {}


func state(career: Dictionary) -> Dictionary:
	var s: Dictionary = career.get("live_faceit", {}) if career.get("live_faceit", {}) is Dictionary else {}
	Schema.fill(s, {"active": [], "recent": [], "serial": 0, "carry": 0})
	s["carry"] = clampi(int(s["carry"]),0,ROUND_MINUTES-1)
	career["live_faceit"] = s
	return s


func ensure(career: Dictionary, day: int, hour: int, excluded: Array = []) -> void:
	var s := state(career)
	var active: Array = s["active"]
	if active.size() >= LIMIT:
		return
	World.ensure_world(career)
	var busy := World.live_ids(career)
	var excluded_owners := {}
	for id in excluded:
		excluded_owners[Accounts.owner_id(str(id))] = true
	var candidates: Array = career["faceit_players"].filter(func(p: Dictionary) -> bool:
		return not busy.has(p["id"]) and not excluded_owners.has(p["id"]) and not Moderation.banned(career, str(p["id"]), day) and Rules.online_at(str(p["id"]), day, hour))
	var rare: Array = candidates.filter(func(p: Dictionary) -> bool: return World.potential_account_buyer(p))
	candidates = candidates.filter(func(p: Dictionary) -> bool: return not World.potential_account_buyer(p))
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["elo"]) > int(b["elo"]))
	while active.size() < LIMIT and candidates.size() >= 10:
		var rng := RandomNumberGenerator.new()
		rng.seed = ("%d/%d/%d" % [day, hour, int(s["serial"])]).hash()
		var center := World.average(candidates.slice(0, 10))
		var eligible: Array = rare.filter(func(p: Dictionary) -> bool: return absf(float(p["elo"]) - center) <= World.ACCOUNT_BUYER_MAX_GAP)
		var special: Dictionary = {}
		if World.rare_account_buyer_roll(rng) and not eligible.is_empty():
			special = eligible[rng.randi_range(0, eligible.size() - 1)]
			rare.erase(special)
		var ours: Array = []
		var theirs: Array = []
		for i in range(10):
			var selected: Dictionary = special if i == 9 and not special.is_empty() else candidates.pop_front()
			var p: Dictionary = selected.duplicate(true)
			p["potential_account_buyer"] = World.potential_account_buyer(selected)
			p.erase("history")
			if i % 2 == 0:
				ours.append(p)
			else:
				theirs.append(p)
		s["serial"] = int(s["serial"]) + 1
		var id := str(int(s["serial"]))
		var map_name: String = Rules.MAPS[(int(s["serial"]) - 1) % Rules.MAPS.size()]
		var lobby := {"ours": ours, "theirs": theirs, "our_avg": World.average(ours), "enemy_avg": World.average(theirs), "map": map_name}
		active.append({"id": id, "seed": absi(("%s:%s" % [career.get("player_name", ""), id]).hash()) % 2147483647, "rounds": 0, "lobby": lobby, "finished": false})


func engine(game: Dictionary) -> Simulator:
	var id := str(game["id"])
	if not simulators.has(id):
		var match_engine := Simulator.new()
		match_engine.start_match({}, str(game["lobby"]["map"]), int(game["seed"]), game["lobby"].duplicate(true))
		for i in range(int(game["rounds"])):
			if match_engine.finished:
				break
			match_engine.play_round()
		simulators[id] = match_engine
	return simulators[id]


func match_result(game: Dictionary) -> Dictionary:
	return engine(game).result


func advance(career: Dictionary, start: int, minutes: int, excluded: Array = []) -> void:
	var s := state(career)
	var elapsed := 0
	ensure(career, floori(float(start) / 1440.0) + 1, floori(float(start % 1440) / 60.0), excluded)
	while elapsed < maxi(0, minutes):
		var step := mini(minutes - elapsed, ROUND_MINUTES - int(s["carry"]))
		s["carry"] = int(s["carry"]) + step
		elapsed += step
		if int(s["carry"]) < ROUND_MINUTES:
			break
		s["carry"] = 0
		var active: Array = s["active"]
		var recent: Array = s["recent"]
		for game in active.duplicate():
			var match_engine := engine(game)
			if not match_engine.finished:
				match_engine.play_round()
			game["rounds"] = match_engine.result["rounds"].size()
			if match_engine.finished:
				World.settle_live(career, match_engine.result)
				game["finished"] = true
				active.erase(game)
				recent.push_front(game)
				while recent.size() > 5:
					var old: Dictionary = recent.pop_back()
					simulators.erase(str(old["id"]))
		var now := start + elapsed
		ensure(career, floori(float(now) / 1440.0) + 1, floori(float(now % 1440) / 60.0), excluded)


func top_games(career: Dictionary) -> Array:
	var games: Array = state(career)["active"].duplicate()
	games.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["lobby"]["our_avg"]) + float(a["lobby"]["enemy_avg"]) > float(b["lobby"]["our_avg"]) + float(b["lobby"]["enemy_avg"]))
	return games


func find_game(career: Dictionary, id: String) -> Dictionary:
	var s := state(career)
	for game in s["active"] + s["recent"]:
		if str(game["id"]) == id:
			return game
	return {}
