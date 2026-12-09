extends SceneTree

const GameData = preload("res://scripts/game_data.gd")
const MatchSimulator = preload("res://scripts/match_simulator.gd")
const SaveManagerScript = preload("res://scripts/save_manager.gd")


func _initialize() -> void:
	var simulator := MatchSimulator.new()
	var career: Dictionary = GameData.fresh_career()
	var checked_rounds := 0
	var overtime_count := 0

	for seed_value in range(1, 501):
		var result: Dictionary = simulator.simulate_match(career, "MIRAGE", seed_value)
		var our_score := int(result["our_score"])
		var enemy_score := int(result["enemy_score"])
		var rounds: Array = result["rounds"]

		assert(result.has("rounds"), "Match result must include a round log.")
		assert(our_score >= 13 or enemy_score >= 13, "A match must have a winner at 13+ rounds.")
		assert(our_score != enemy_score, "A match cannot finish tied.")
		assert(rounds.size() == our_score + enemy_score, "Every scored round must have a log entry.")
		assert(rounds.size() <= 220, "Overtime must always terminate.")
		assert(result["won"] == (our_score > enemy_score), "Winner flag must match the final score.")
		assert(rounds[0]["side"] != rounds[12]["side"], "Teams must switch sides after 12 regulation rounds.")

		if rounds.size() > 24:
			overtime_count += 1
			assert(rounds[23]["our_score"] == 12 and rounds[23]["enemy_score"] == 12, "Overtime must start only after 12:12.")
			var overtime_our := our_score - 12
			var overtime_enemy := enemy_score - 12
			assert(maxi(overtime_our, overtime_enemy) >= 4, "Overtime winner must reach at least four rounds.")
			assert(absi(overtime_our - overtime_enemy) >= 2, "Overtime must be won by two rounds.")
		else:
			assert(maxi(our_score, enemy_score) == 13, "Regulation must finish at exactly 13 rounds.")
		checked_rounds += rounds.size()

	assert(GameData.tier_for_elo(1399) == "SEMI-PRO")
	assert(GameData.tier_for_elo(1400) == "T3")
	assert(GameData.tier_for_elo(1750) == "T2")
	assert(GameData.tier_for_elo(2100) == "T1")

	var trained_career: Dictionary = GameData.fresh_career()
	trained_career["skill"] = 95.0
	var base_wins := 0
	var trained_wins := 0
	for seed_value in range(1001, 1501):
		if simulator.simulate_match(career, "MIRAGE", seed_value)["won"]:
			base_wins += 1
		if simulator.simulate_match(trained_career, "MIRAGE", seed_value)["won"]:
			trained_wins += 1
	assert(trained_wins > base_wins, "Training must improve match outcomes over the same seed set.")

	var save_manager := SaveManagerScript.new()
	save_manager.save_path = "user://smoke_%d.json" % Time.get_ticks_usec()
	var save_probe: Dictionary = GameData.fresh_career()
	save_probe["elo"] = 777
	assert(save_manager.save_career(save_probe), "Career save must succeed.")
	assert(int(save_manager.load_career()["elo"]) == 777, "Career save must round-trip.")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_manager.save_path))
	save_manager.free()

	print("PASS: 500 match simulations, %d overtimes, %d rounds, tier gates, training impact and save/load validated." % [overtime_count, checked_rounds])
	quit()
