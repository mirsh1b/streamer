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
	for n in range(1000):
		var seed_value := shard * 1000 + n + 1
		var map_name: String = Maps[n % Maps.size()]
		var role: String = Roles.ROLES[floori(float(n) / Maps.size()) % Roles.ROLES.size()]
		# Cycle through roles and maps, using the existing matchmaking and role engine.
		var lobby := World.make_lobby(c, [], map_name, seed_value)
		Roles.prepare(lobby, role, true, "", map_name)
		var r := sim.simulate_match(c, map_name, seed_value, lobby)
		var a := int(r["our_score"])
		var b := int(r["enemy_score"])
		var rounds: Array = r["rounds"]
		if a == b or maxi(a,b) < 13 or rounds.size() != a+b or rounds.size() > 220 or bool(r["won"]) != (a>b):
			push_error("Invalid match at seed %d: %d:%d" % [seed_value,a,b])
			quit(1)
			return
		if rounds.size() <= 24 and maxi(a,b) != 13:
			push_error("Regulation scoring error")
			quit(1)
			return
		if rounds.size() > 24 and (int(rounds[23]["our_score"]) != 12 or int(rounds[23]["enemy_score"]) != 12 or absi(a-b) < 2):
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
		wins += int(r["won"])
	print("PASS: release shard %d; 1000 matches; %d wins" % [shard, wins])
	quit(0)
