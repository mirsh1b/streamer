extends RefCounted

const GameData = preload("res://scripts/game_data.gd")
const FaceitWorld = preload("res://scripts/faceit_world.gd")
const CareerStats = preload("res://scripts/career_stats.gd")

const MAP_BONUS := {
	"MIRAGE": 8.0,
	"INFERNO": 3.0,
	"ANCIENT": 6.0,
	"NUKE": -2.0,
	"ANUBIS": 1.0
}

const ROUND_NOTES := [
	"FAST EXECUTE",
	"CLUTCH CONVERSION",
	"EARLY PICK",
	"RETAKE SUCCESS",
	"UTILITY DAMAGE",
	"LAST-SECOND DEFUSE",
	"ECONOMY BREAK"
]


func simulate_match(career: Dictionary, map_name: String, seed: int = -1, lobby: Dictionary = {}) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	if seed >= 0:
		rng.seed = seed
	else:
		rng.randomize()

	var our_elo := int(career.get("elo", 650))
	var player_skill := clampf(float(career.get("skill", 34.0)), 0.0, 100.0)
	var opponent_elo := clampi(our_elo + rng.randi_range(-90, 90), 450, 2800)
	var opponent_tier := GameData.tier_for_elo(opponent_elo)
	var opponent_name := _opponent_name(opponent_tier, rng)

	var opponent_skill := clampf(30.0 + float(opponent_elo - 650) * 0.035, 30.0, 92.0)
	var our_power := 800.0 + float(our_elo) * 0.35 + player_skill * 0.5
	var enemy_power := 800.0 + float(opponent_elo) * 0.35 + opponent_skill * 0.5 + rng.randf_range(-18.0, 18.0)
	if not lobby.is_empty():
		our_elo = roundi(float(lobby["our_avg"]))
		opponent_elo = roundi(float(lobby["enemy_avg"]))
		opponent_tier = GameData.tier_for_elo(opponent_elo)
		opponent_name = "team_" + str(lobby["theirs"][0]["name"])
		our_power = 800.0 + float(lobby["our_avg"]) * 0.35 + player_skill * 0.5
		enemy_power = 800.0 + float(lobby["enemy_avg"]) * 0.35 + clampf(30.0 + float(opponent_elo - 650) * 0.035, 30.0, 92.0) * 0.5
	var map_key := map_name.to_upper()
	var map_bonus: float = MAP_BONUS.get(map_key, 0.0)
	var starts_ct := rng.randf() >= 0.5

	var score: Array[int] = [0, 0]
	var rounds: Array[Dictionary] = []

	for round_index in range(24):
		if score[0] >= 13 or score[1] >= 13:
			break

		var our_ct: bool = starts_ct if round_index < 12 else not starts_ct
		var side_bonus := 10.0 if our_ct else -5.0
		var difference := our_power - enemy_power + map_bonus + side_bonus + rng.randf_range(-125.0, 125.0)
		var win_chance := clampf(0.5 + difference / 610.0, 0.13, 0.87)
		var our_round := rng.randf() < win_chance
		if our_round:
			score[0] += 1
		else:
			score[1] += 1

		var note := _round_note(rng, our_round)
		if round_index == 11:
			note = "HALFTIME · SIDE SWITCH"
		rounds.append({
			"number": rounds.size() + 1,
			"winner": "YOU" if our_round else "OPPONENT",
			"our_score": score[0],
			"enemy_score": score[1],
			"side": "CT" if our_ct else "T",
			"note": note,
			"our_kills": rng.randi_range(2, 5) if our_round else rng.randi_range(0, 4),
			"enemy_kills": rng.randi_range(0, 4) if our_round else rng.randi_range(2, 5)
		})

	if score[0] == 12 and score[1] == 12:
		var overtime_score: Array[int] = [0, 0]
		var overtime_start_ct := not starts_ct
		for overtime_index in range(180):
			if _overtime_complete(overtime_score):
				break

			var our_ct: bool = overtime_start_ct if overtime_index % 6 < 3 else not overtime_start_ct
			var side_bonus := 10.0 if our_ct else -5.0
			var difference := our_power - enemy_power + map_bonus + side_bonus + rng.randf_range(-125.0, 125.0)
			var win_chance := clampf(0.5 + difference / 610.0, 0.13, 0.87)
			var our_round := rng.randf() < win_chance
			if our_round:
				overtime_score[0] += 1
			else:
				overtime_score[1] += 1

			rounds.append({
				"number": rounds.size() + 1,
				"winner": "YOU" if our_round else "OPPONENT",
				"our_score": 12 + overtime_score[0],
				"enemy_score": 12 + overtime_score[1],
				"side": "CT" if our_ct else "T",
				"note": "OVERTIME · " + _round_note(rng, our_round),
				"our_kills": rng.randi_range(2, 5) if our_round else rng.randi_range(0, 4),
				"enemy_kills": rng.randi_range(0, 4) if our_round else rng.randi_range(2, 5)
			})

		if not _overtime_complete(overtime_score):
			var forced_winner := 0 if our_power >= enemy_power else 1
			while not _overtime_complete(overtime_score):
				if forced_winner == 0:
					overtime_score[0] += 1
				else:
					overtime_score[1] += 1
				rounds.append({
					"number": rounds.size() + 1,
					"winner": "YOU" if forced_winner == 0 else "OPPONENT",
					"our_score": 12 + overtime_score[0],
					"enemy_score": 12 + overtime_score[1],
					"side": "CT",
					"note": "OVERTIME · DECIDER",
					"our_kills": 4 if forced_winner == 0 else 1,
					"enemy_kills": 1 if forced_winner == 0 else 4
				})

		score[0] = 12 + overtime_score[0]
		score[1] = 12 + overtime_score[1]

	var won: bool = score[0] > score[1]
	var expected := 1.0 / (1.0 + pow(10.0, float(opponent_elo - our_elo) / 400.0))
	var actual := 1.0 if won else 0.0
	var elo_delta := clampi(roundi(32.0 * (actual - expected)), -32, 32)

	if not lobby.is_empty():
		elo_delta = FaceitWorld.reward(float(lobby["our_avg"]), float(lobby["enemy_avg"]), won)

	var our_kills := 0
	var enemy_kills := 0
	for round_data in rounds:
		our_kills += int(round_data.get("our_kills", 0))
		enemy_kills += int(round_data.get("enemy_kills", 0))

	var player_rating := clampf(
		0.92 + float(our_kills - enemy_kills) / maxf(1.0, float(rounds.size()) * 5.0) * 0.7 + rng.randf_range(-0.08, 0.08),
		0.55,
		1.75
	)

	var result := {
		"won": won,
		"lobby": lobby,
		"our_score": score[0],
		"enemy_score": score[1],
		"opponent": opponent_name,
		"opponent_tier": opponent_tier,
		"opponent_elo": opponent_elo,
		"map": map_name,
		"elo_delta": elo_delta,
		"player_rating": snappedf(player_rating, 0.01),
		"mvp": "YOU" if player_rating >= 1.08 else opponent_name,
		"rounds": rounds,
		"our_kills": our_kills,
		"enemy_kills": enemy_kills
	}
	var board: Array[Dictionary] = CareerStats.build_scoreboard(career, result, rng)
	var mvp_index := 0
	for i in range(1, board.size()):
		if float(board[i]["rating"]) > float(board[mvp_index]["rating"]):
			mvp_index = i
	result["scoreboard"] = board
	result["player_rating"] = board[0]["rating"]
	result["mvp_index"] = mvp_index
	result["mvp"] = "YOU" if mvp_index == 0 else str(board[mvp_index]["name"])
	return result


func _overtime_complete(score: Array[int]) -> bool:
	return (score[0] >= 4 and score[0] - score[1] >= 2) or (score[1] >= 4 and score[1] - score[0] >= 2)


func _round_note(rng: RandomNumberGenerator, our_round: bool) -> String:
	var note: String = ROUND_NOTES[rng.randi_range(0, ROUND_NOTES.size() - 1)]
	return note if our_round else "OPPONENT " + note


func _opponent_name(tier: String, rng: RandomNumberGenerator) -> String:
	var pools := {
		"ROOKIE": ["DUST RUNNERS", "NO SCOPE", "ECO WARRIORS", "LAST BULLET"],
		"SEMI-PRO": ["STACK TRACE", "NIGHT SHIFT", "MID CONTROL", "PIXEL PEAK"],
		"T3": ["POLAR CIRCUIT", "LOWBUY CLUB", "NORTHSTAR"],
		"T2": ["VANTA", "COLDFRONT", "ZERO HOUR"],
		"T1": ["NOVA PROTOCOL", "AURORA FIVE", "VERTEX"]
	}
	var names: Array = pools.get(tier, pools["ROOKIE"])
	return str(names[rng.randi_range(0, names.size() - 1)])
