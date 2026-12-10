extends SceneTree
const Data = preload("res://scripts/game_data.gd")
const Sim = preload("res://scripts/match_simulator.gd")
const Roles = preload("res://scripts/role_system.gd")
const World = preload("res://scripts/faceit_world.gd")
const Maps = ["MIRAGE", "INFERNO", "ANCIENT", "NUKE", "ANUBIS"]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var shard := int(args[0]) if not args.is_empty() else 0
	var c := Data.fresh_career()
	World.ensure_world(c)
	var sim := Sim.new()
	var wins := 0
	var total_rounds := 0
	var conditions := [ {"form":90.0,"fatigue":0.0,"confidence":80.0}, {"form":20.0,"fatigue":85.0,"confidence":25.0}, {"form":55.0,"fatigue":0.0,"confidence":50.0}, {"form":55.0,"fatigue":100.0,"confidence":50.0} ]
	var condition_wins := [0,0,0,0]
	var condition_games := [0,0,0,0]
	for n in range(1000):
		var seed_value := shard * 1000 + n + 1
		var map_name: String = Maps[n % Maps.size()]
		var role: String = Roles.ROLES[floori(float(n) / Maps.size()) % Roles.ROLES.size()]
		var condition_index := floori(float(n)/25.0)%4
		c["condition"].merge(conditions[condition_index],true)
		# Cycle through roles, maps and condition, using the existing matchmaking and role engine.
		var lobby := World.make_lobby(c, [], map_name, seed_value)
		if lobby.get("ours",[]).size()!=5 or lobby.get("theirs",[]).size()!=5:
			push_error("Incomplete lobby at seed %d" % seed_value)
			quit(1)
			return
		Roles.prepare(lobby, role, true, "", map_name)
		var r := sim.simulate_match(c, map_name, seed_value, lobby)
		var a := int(r["our_score"])
		var b := int(r["enemy_score"])
		var rounds: Array = r["rounds"]
		var version := Sim.ScoreRules.version_of(r)
		var regulation := Sim.ScoreRules.regulation(version)
		var half := Sim.ScoreRules.half(version)
		if a == b or not Sim.ScoreRules.finished(a,b,version) or rounds.size() != a+b or bool(r["won"]) != (a>b):
			push_error("Invalid match at seed %d: %d:%d" % [seed_value,a,b])
			quit(1)
			return
		if rounds.size() <= regulation and maxi(a,b) != half+1:
			push_error("Regulation scoring error")
			quit(1)
			return
		if rounds.size() > regulation and (int(rounds[regulation-1]["our_score"]) != half or int(rounds[regulation-1]["enemy_score"]) != half):
			push_error("Overtime scoring error")
			quit(1)
			return
		var board: Array = r["scoreboard"]
		if board.size() != 10 or board[0]["role"] != role:
			push_error("Invalid scoreboard or role assignment")
			quit(1)
			return
		var kills := [0,0]
		var deaths := [0,0]
		for p in board:
			var side := int(p["team"])
			kills[side] += int(p["kills"])
			deaths[side] += int(p["deaths"])
			if int(p["headshots"]) > int(p["kills"]):
				push_error("Invalid headshots")
				quit(1)
				return
		if kills[0] != deaths[1] or kills[1] != deaths[0]:
			push_error("Kill/death ledger mismatch")
			quit(1)
			return
		var unique_ids := {}
		for p in board:
			if unique_ids.has(p["id"]) or int(p["deaths"])>rounds.size() or float(p["rating"])<0.0 or not is_finite(float(p["rating"])):
				push_error("Invalid player statistics at seed %d" % seed_value)
				quit(1)
				return
			unique_ids[p["id"]] = true
		var sum_a := 0
		var sum_b := 0
		for row in rounds:
			if Sim.ScoreRules.finished(int(row["our_score"]),int(row["enemy_score"]),version) != (int(row["number"]) == rounds.size()):
				push_error("Premature or delayed finish")
				quit(1)
				return
			sum_a += int(row["our_kills"])
			sum_b += int(row["enemy_kills"])
		if sum_a!=kills[0] or sum_b!=kills[1]:
			push_error("Round / scoreboard mismatch at seed %d" % seed_value)
			quit(1)
			return
		wins += int(r["won"])
		total_rounds += rounds.size()
		condition_wins[condition_index] += int(r["won"])
		condition_games[condition_index] += 1
	print("PASS: release shard %d; 1000 matches; %d wins; %d rounds; condition wins %s / games %s" % [shard,wins,total_rounds,condition_wins,condition_games])
	quit(0)
