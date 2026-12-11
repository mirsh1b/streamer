extends SceneTree

const Expansion = preload("res://scripts/roster_expansion.gd")

func _initialize() -> void:
	assert(Expansion.DATA.size() == Expansion.COUNT, "Roster expansion COUNT does not match DATA")
	print("PASS: roster_expansion.gd loaded; ", Expansion.COUNT, " append-only NPC records")
	quit()
