extends SceneTree

func _initialize() -> void:
	var special: Script = load("res://scripts/special_npc.gd")
	if special == null:
		push_error("special_npc.gd failed to load")
		quit(1)
		return
	print("PASS: special_npc.gd loaded")
	var expansion: Script = load("res://scripts/roster_expansion.gd")
	if expansion == null:
		push_error("roster_expansion.gd failed to load")
		quit(1)
		return
	var constants: Dictionary = expansion.get_script_constant_map()
	var data: Array = constants.get("DATA", [])
	var count: int = int(constants.get("COUNT", -1))
	assert(data.size() == count, "Roster expansion COUNT does not match DATA")
	print("PASS: roster_expansion.gd loaded; ", count, " append-only NPC records")
	quit()
