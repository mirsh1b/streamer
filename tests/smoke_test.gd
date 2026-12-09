extends SceneTree

const GameData = preload("res://scripts/game_data.gd")
const MatchSimulator = preload("res://scripts/match_simulator.gd")


func _initialize() -> void:
	var simulator := MatchSimulator.new()
	var career: Dictionary = GameData.fresh_career()
	var checked_rounds := 0

	for seed_value in range(1, 501):
		var result: Dictionary = simulator.simulate_match(career, "MIRAGE", seed_value)
		assert(result.has("rounds"), "Match result must include a round log.")
		assert(result["our_score"] >= 13 or result["enemy_score"] >= 13, "A match must have a winner at 13+ rounds.")
		assert(result["our_score"] != result["enemy_score"], "A match cannot finish tied.")
		assert(result["rounds"].size() == result["our_score"] + result["enemy_score"], "Every scored round must have a log entry.")
		assert(result["rounds"].size() <= 220, "Overtime must always terminate.")
		assert(result["won"] == (result["our_score"] > result["enemy_score"]), "Winner flag must match the final score.")
		checked_rounds += result["rounds"].size()

	assert(GameData.tier_for_elo(1399) == "SEMI-PRO")
	assert(GameData.tier_for_elo(1400) == "T3")
	assert(GameData.tier_for_elo(1750) == "T2")
	assert(GameData.tier_for_elo(2100) == "T1")

	print("PASS: 500 simulated matches; %d rounds; score, overtime, winner and tier boundaries validated." % checked_rounds)
	quit()
