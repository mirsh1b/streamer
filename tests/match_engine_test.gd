extends SceneTree

const GameData = preload("res://scripts/game_data.gd")
const MatchSimulator = preload("res://scripts/match_simulator.gd")
const FaceitWorld = preload("res://scripts/faceit_world.gd")
const Batch = preload("res://scripts/npc_match_batch.gd")
const ScoreRules = preload("res://scripts/match_score_rules.gd")

func _initialize() -> void:
	# Each tied MR3 block starts a new target, not a generic win-by-two.
	assert(ScoreRules.finished(13,11,ScoreRules.MR12) and not ScoreRules.finished(12,12,ScoreRules.MR12))
	assert(not ScoreRules.finished(17,15,ScoreRules.MR12) and not ScoreRules.finished(18,16,ScoreRules.MR12))
	assert(ScoreRules.finished(19,15,ScoreRules.MR12) and ScoreRules.finished(17,19,ScoreRules.MR12))
	assert(ScoreRules.finished(17,15,ScoreRules.LEGACY))
	assert(ScoreRules.finished(16,14) and not ScoreRules.finished(15,15))
	assert(not ScoreRules.finished(20,18) and ScoreRules.finished(22,20))
	assert(ScoreRules.match_point(14,15) and not ScoreRules.match_point(15,17) and ScoreRules.match_point(16,18))
	for version in [ScoreRules.MR12,ScoreRules.CURRENT]:
		var half := ScoreRules.half(version)
		for base in range(half,400,3):
			for offset in range(4):
				assert(not ScoreRules.finished(base+3,base+offset,version))
				assert(not ScoreRules.finished(base+offset,base+3,version))
			for offset in range(3):
				assert(ScoreRules.finished(base+4,base+offset,version))
				assert(ScoreRules.finished(base+offset,base+4,version))
		for i in range(400):
			assert(ScoreRules.ct_side(true,i,version)!=ScoreRules.ct_side(false,i,version))
			assert(ScoreRules.pistol(i,version)==(i==0 or i==half))
			assert(ScoreRules.overtime_reset(i,version)==(i>=2*half and (i-2*half)%3==0))
	var career := GameData.fresh_career()
	var simulator := MatchSimulator.new()
	var rounds_checked := 0
	var kinds := {}
	var overtime := 0
	for seed_value in range(1, 121):
		var result := simulator.simulate_match(career, "MIRAGE", seed_value)
		assert(result["engine_version"] == 2)
		assert(result["overtime_rules_version"] == ScoreRules.CURRENT)
		if result["rounds"].size() > ScoreRules.regulation():
			overtime += 1
		var board: Array = result["scoreboard"]
		var totals: Array[Dictionary] = []
		for i in range(10):
			totals.append({"kills": 0, "deaths": 0, "assists": 0, "damage": 0, "headshots": 0, "multi": 0, "kas": 0})
		var prior: Array[int] = [0, 0]
		for entry in result["rounds"]:
			var n := int(entry["number"])
			assert(str(entry["side"]) == ("CT" if ScoreRules.ct_side(simulator.starts_ct,n-1) else "T"))
			var alive: Array[bool] = [true, true, true, true, true, true, true, true, true, true]
			var planted := false
			var objective_ended := false
			var kill_counts: Array[int] = [0, 0]
			var damage: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
			for purchase in entry["purchases"]:
				assert(int(purchase["cash_before"]) - int(purchase["spent"]) == int(purchase["cash_after_buy"]))
				assert(int(purchase["cash_after_buy"]) >= 0 and int(purchase["cash_end"]) <= 16000)
				assert(int(purchase["utility"]) <= (3 if board[int(purchase["player"])]["role"]=="SUPPORT" else 2))
				if ScoreRules.pistol(n-1):
					assert(int(purchase["cash_before"]) == 800 and purchase["weapon"] == "PISTOL")
				if ScoreRules.overtime_reset(n-1):
					assert(int(purchase["cash_before"]) == 10000)
			for event in entry["events"]:
				var kind := str(event["type"])
				kinds[kind] = int(kinds.get(kind, 0)) + 1
				var actor := int(event["actor"])
				var target := int(event["target"])
				if actor >= 0:
					assert(alive[actor], "A dead player cannot act.")
				if kind == "plant":
					assert(not planted)
					planted = true
				elif kind == "defuse" or kind == "explode":
					assert(planted, "Objective event requires a prior plant.")
					assert(not objective_ended, "Bomb must resolve once.")
					objective_ended = true
				elif kind == "kill":
					assert(alive[target] and (actor < 5) != (target < 5))
					alive[target] = false
					kill_counts[0 if actor < 5 else 1] += 1
				if actor >= 0 and event.has("damage"):
					damage[actor] += int(event["damage"])
			assert(kill_counts[0] == entry["our_kills"] and kill_counts[1] == entry["enemy_kills"])
			assert(entry["buy_plans"].size() == 2 and entry["team_budgets"].size() == 2)
			assert(int(entry["alive_counts"][0]) == 5 - kill_counts[1] and int(entry["alive_counts"][1]) == 5 - kill_counts[0])
			if planted:
				assert(objective_ended, "Every plant must end in defuse or explosion.")
			for purchase in entry["purchases"]:
				var team := 0 if int(purchase["player"]) < 5 else 1
				if entry["buy_plans"][team] == "SAVE":
					assert(int(purchase["spent"]) == 0)
				if entry["reason"] == "TIME EXPIRED" and team == (1 if entry["side"] == "CT" else 0) and bool(purchase["saved"]):
					assert(int(purchase["reward"]) == 0)
			var side := 0 if entry["winner"] == "YOU" else 1
			prior[side] += 1
			assert(prior[0] == entry["our_score"] and prior[1] == entry["enemy_score"])
			assert(ScoreRules.finished(prior[0],prior[1]) == (n == result["rounds"].size()), "Match must end exactly at the correct score.")
			for i in range(10):
				var delta: Dictionary = entry["player_rounds"][i]
				assert(int(delta["deaths"]) == int(not alive[i]))
				assert(int(delta["damage"]) == damage[i])
				for key in totals[i]:
					totals[i][key] += int(delta[key])
			rounds_checked += 1
		for i in range(10):
			for key in totals[i]:
				assert(totals[i][key] == int(board[i][key]), "Scoreboard must be the sum of round actions.")
		assert(prior[0] == result["our_score"] and prior[1] == result["enemy_score"])
		assert(simulator.play_round().is_empty(), "Finished match cannot advance.")
	for kind in ["kill", "plant", "defuse", "explode", "flash", "grenade", "clutch"]:
		assert(kinds.has(kind), "Missing event: " + kind)
	assert(overtime > 0)
	var economy := MatchSimulator.new()
	economy.start_match(career, "MIRAGE", 55)
	assert(economy.economy_preview(0)["plan"] == "PISTOL")
	economy.play_round()
	for i in range(5):
		economy.players[i]["money"] = 2000
		economy.players[i]["saved"] = false
	assert(economy.economy_preview(0)["plan"] == "SAVE")
	assert(economy.economy_preview(0, "FORCE")["plan"] == "FORCE")
	for i in range(3):
		economy.players[i]["money"] = 4000
	assert(economy.economy_preview(0)["plan"] == "FULL")
	var planned := economy.play_round()
	assert(planned["buy_plans"][0] == "FULL")
	assert(planned["team_budgets"][0]["ready"] == 3)
	var a := MatchSimulator.new()
	var b := MatchSimulator.new()
	var first := a.start_match(career, "MIRAGE", 42)
	var second := b.start_match(career, "MIRAGE", 42)
	assert(first["rounds"].is_empty() and second["rounds"].is_empty(), "Live start must not precompute the result.")
	var same_a := a.play_round()
	var same_b := b.play_round()
	assert(same_a == same_b, "Fixed seed must reproduce the same actions.")
	var original := same_a.duplicate(true)
	var next_a := a.play_round("FAST", "SAVE")
	var next_b := b.play_round("DEFAULT", "FORCE")
	assert(next_a["tactic"] == "FAST" and next_a["buy_mode"] == "SAVE")
	assert(next_a["purchases"] != next_b["purchases"], "Buy decisions must affect actual equipment and cash.")
	assert(first["rounds"][0] == original, "Later decisions cannot rewrite resolved rounds.")
	while not a.finished:
		a.play_round()
	while not b.finished:
		b.play_round()
	var world := GameData.fresh_career()
	FaceitWorld.ensure_world(world)
	var lobby := FaceitWorld.make_lobby(world, [], "ANCIENT", 77)
	var jobs: Array = []
	for seed_value in range(12):
		var team_a: Array = world["faceit_players"].slice(seed_value * 10, seed_value * 10 + 5)
		var team_b: Array = world["faceit_players"].slice(seed_value * 10 + 5, seed_value * 10 + 10)
		jobs.append(Batch.job(team_a, team_b, "ANCIENT", 2000 + seed_value))
	var serial: Array = Batch.new().run(jobs, false, true)
	var parallel: Array = Batch.new().run(jobs, true, true)
	assert(serial == parallel, "Parallel workers must produce identical round ledgers.")
	for i in range(jobs.size()):
		var reference := MatchSimulator.new()
		reference.power_cache_enabled = false
		assert(reference.simulate_match({}, "ANCIENT", int(jobs[i]["seed"]), jobs[i]["lobby"]) == parallel[i])
	var played := simulator.simulate_match(world, "ANCIENT", 77, lobby)
	FaceitWorld.apply_match(world, lobby, played)
	for p in played["scoreboard"]:
		assert(played["player_stats"][p["id"]]["kills"] == p["kills"])
	print("PASS: %d event-driven rounds, %d overtimes, event types %s, deterministic state, tactical purchases, scoreboard conservation and FACEIT settlement." % [rounds_checked, overtime, kinds.keys()])
	quit()
