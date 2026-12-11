extends SceneTree
const Activity=preload("res://scripts/npc_activity.gd")
const Attributes=preload("res://scripts/player_attributes.gd")
const Round=preload("res://scripts/native_faceit_round.gd")
const Training=preload("res://scripts/npc_training_plan.gd")
func _initialize() -> void:
	var expected := OS.get_environment("NR_DISABLE_NATIVE")!="1"
	assert(Activity.native_daily_enabled==expected)
	assert(Activity.native_ranked_enabled==expected)
	assert(Attributes.native_growth_enabled==expected)
	var expected_round := expected and OS.get_environment("NR_ENABLE_NATIVE_ROUND")=="1" and Round.available()
	assert(Round.enabled==expected_round)
	assert(Training.native_motivation_enabled==expected)
	print("PASS native runtime flags ",expected)
	quit()
