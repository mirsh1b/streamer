extends SceneTree

const Stats = preload("res://scripts/career_stats.gd")
const GameData = preload("res://scripts/game_data.gd")
const Simulator = preload("res://scripts/match_simulator.gd")
const FaceitWorld = preload("res://scripts/faceit_world.gd")
const SaveScript = preload("res://scripts/save_manager.gd")
const StatsUI = preload("res://scripts/stats_ui.gd")

func _initialize() -> void:
	var career: Dictionary = GameData.fresh_career()
	var simulator := Simulator.new()
	var old_elo := int(career["elo"])
	var expected_kills := 0
	var expected_deaths := 0
	var expected_rounds := 0
	var expected_matches := 0
	assert(Stats.rankings(career).size() == FaceitWorld.account_ladder(career).size())
	var old_history := FaceitWorld.stats({"history": [{"won": true, "kills": 15, "deaths": 10, "headshots": 5}]})
	assert(float(old_history["adr"]) == -1.0 and float(old_history["rating"]) == -1.0)
	var detailed := FaceitWorld.stats({"history": [{"kills": 10, "deaths": 8, "damage": 1000, "rounds": 10, "rating": 1.0}, {"kills": 20, "deaths": 10, "damage": 1000, "rounds": 20, "rating": 1.4}]})
	assert(is_equal_approx(float(detailed["adr"]), 2000.0 / 30.0))
	assert(is_equal_approx(float(detailed["rating"]), 1.2))
	var mixed := FaceitWorld.stats({"history":[{"kills":20,"deaths":10,"rounds":20},{"kills":99},{"kills":12,"deaths":-1},{"kills":8,"deaths":25,"rounds":20},{"kills":10,"deaths":15,"rounds":20},null]})
	assert(int(mixed["count"])==2 and int(mixed["sample_size"])==6)
	assert(int(mixed["kills"])==30 and int(mixed["deaths"])==25 and is_equal_approx(float(mixed["kd"]),1.2))
	assert(not bool(FaceitWorld.stats({"history":[{"kills":5,"deaths":0}]})["kd_available"]))
	var long_history: Array=[]
	for i in range(5): long_history.append({"kills":40,"deaths":5})
	for i in range(20): long_history.append({"kills":18,"deaths":20})
	var split := {"history":[{"day":-1,"kills":6,"deaths":12},{"day":1,"kills":24,"deaths":12}]}
	assert(is_equal_approx(float(FaceitWorld.stats(split)["kd"]),1.25))
	assert(is_equal_approx(float(FaceitWorld.stats(split,"live")["kd"]),2.0))
	assert(is_equal_approx(float(FaceitWorld.stats(split,"prehistory")["kd"]),0.5))
	var recent_only := FaceitWorld.stats({"history":long_history})
	assert(int(recent_only["count"])==20 and int(recent_only["kills"])==360 and int(recent_only["deaths"])==400 and is_equal_approx(float(recent_only["kd"]),0.9))
	for i in range(205):
		var result: Dictionary = simulator.simulate_match(career, Stats.MAPS[i % Stats.MAPS.size()], i+1)
		var board: Array = result["scoreboard"]
		var rounds: Array = result["rounds"]
		assert(board.size() == 10)
		for team in range(2):
			var sorted: Array = StatsUI.sorted_team(board, team, "RATING", false, rounds.size())
			assert(sorted.size() == 5)
			for j in range(1, sorted.size()):
				assert(float(sorted[j-1]["rating"]) >= float(sorted[j]["rating"]))
			var by_adr: Array = StatsUI.sorted_team(board, team, "ADR", true, rounds.size())
			for j in range(1, by_adr.size()):
				assert(int(by_adr[j-1]["damage"]) <= int(by_adr[j]["damage"]))
		assert(board[0]["id"] == "you", "Display sorting must not reorder canonical scoreboard.")
		assert(result["player_rating"] == board[0]["rating"])
		var team_kills: Array[int] = [0, 0]
		var team_deaths: Array[int] = [0, 0]
		for p in board:
			var team := int(p["team"])
			team_kills[team] += int(p["kills"])
			team_deaths[team] += int(p["deaths"])
			assert(int(p["deaths"]) <= rounds.size())
			assert(int(p["headshots"]) <= int(p["kills"]))
			assert(int(p["kas"]) <= rounds.size())
			assert(int(p["multi"]) <= rounds.size())
			assert(float(p["rating"]) <= float(board[int(result["mvp_index"])]["rating"]))
		assert(team_kills[0] == int(result["our_kills"]))
		assert(team_kills[1] == int(result["enemy_kills"]))
		assert(team_kills[0] == team_deaths[1] and team_kills[1] == team_deaths[0])
		career["matches"] += 1
		career["wins"] += int(bool(result["won"]))
		career["losses"] += int(not bool(result["won"]))
		career["elo"] = maxi(400, int(career["elo"])+int(result["elo_delta"]))
		Stats.record(career, result)
		expected_kills += int(board[0]["kills"])
		expected_deaths += int(board[0]["deaths"])
		expected_rounds += rounds.size()
		expected_matches += 1
	var totals: Dictionary = career["stats_totals"]
	assert(int(totals["matches"]) == expected_matches)
	assert(int(totals["kills"]) == expected_kills)
	assert(int(totals["deaths"]) == expected_deaths)
	assert(int(totals["rounds"]) == expected_rounds)
	assert(int(totals["ct_rounds"])+int(totals["t_rounds"]) == expected_rounds)
	assert(career["match_archive"].size() == 200)
	assert(int(career["match_archive"][0]["number"]) == 6)
	var map_matches := 0
	for d in career["map_stats"].values():
		map_matches += int(d["matches"])
	assert(map_matches == expected_matches)
	assert(int(career["peak_elo"]) >= old_elo)
	var rows: Array = Stats.rankings(career)
	var ids := {}
	var last_rating := 999999
	for row in rows:
		assert(not ids.has(row["id"]))
		ids[row["id"]] = true
		assert(int(row["elo"]) <= last_rating)
		last_rating = int(row["elo"])
	assert(rows.size() == FaceitWorld.account_ladder(career).size())
	var lobby: Dictionary = FaceitWorld.make_lobby(career, [], "ANCIENT", 205)
	var real_result: Dictionary = simulator.simulate_match(career, "ANCIENT", 205, lobby)
	FaceitWorld.apply_match(career, lobby, real_result)
	assert(real_result["player_stats"].size() == 10)
	for p in real_result["scoreboard"]:
		assert(real_result["player_stats"][p["id"]]["kills"] == p["kills"])
	assert(career["faceit_history"][0]["kills"] == real_result["scoreboard"][0]["kills"])
	assert(int(career["faceit_history"][0]["rounds"]) == real_result["rounds"].size())
	var recent := FaceitWorld.stats(FaceitWorld.player_profile(career))
	assert(is_equal_approx(float(recent["adr"]), float(real_result["scoreboard"][0]["damage"]) / real_result["rounds"].size()))
	var saves := SaveScript.new()
	saves.save_path = "user://stats_test_%d.json" % Time.get_ticks_usec()
	assert(saves.save_career(career))
	var restored: Dictionary = saves.load_career()
	assert(int(restored["stats_totals"]["kills"]) == expected_kills)
	assert(Stats.rankings(restored).size() == FaceitWorld.account_ladder(restored).size())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(saves.save_path))
	saves.free()
	print("PASS: 205 scoreboards, team conservation, lifetime totals, 5 maps, 200 archive cap, ladder evolution, save/load.")
	quit()
