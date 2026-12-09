extends RefCounted

const World = preload("res://scripts/faceit_world.gd")
const Data = preload("res://scripts/game_data.gd")
const Art = preload("res://scripts/visual_assets.gd")

static func find(career: Dictionary, id: String, nickname: String = "") -> Dictionary:
	var ladder := World.account_ladder(career)
	for i in range(ladder.size()):
		var p: Dictionary = ladder[i]
		if str(p["id"]) == id:
			return {"player": p, "rank": i+1, "population": ladder.size()}
	# Official team lineup IDs differ from FACEIT IDs; match the persistent nickname.
	if not nickname.is_empty():
		for i in range(ladder.size()):
			var p: Dictionary = ladder[i]
			if p["id"] != "you" and str(p["name"]) == nickname:
				return {"player": p, "rank": i+1, "population": ladder.size()}
	return {}

