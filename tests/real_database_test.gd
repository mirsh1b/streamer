extends SceneTree
const Data = preload("res://scripts/game_data.gd")
const Names = preload("res://scripts/npc_nicknames.gd")
const Cups = preload("res://scripts/tournaments.gd")

func _initialize() -> void:
	var handles := {}
	for handle in Names.NAMES:
		var key := str(handle).to_lower()
		assert(not handles.has(key))
		handles[key] = true
	assert(handles.size()==1000)
	var teams := {}
	var players := {}
	for division in Data.scene_rosters():
		assert(division["teams"].size()==16)
		var visited := {}
		for edition in range(1,17):
			var entries := Cups._entrants(division["teams"],edition)
			assert(entries.size()==3)
			for tag in entries:
				visited[tag]=true
		assert(visited.size()==16)
		for club in division["teams"]:
			assert(not teams.has(club["tag"]))
			teams[club["tag"]]=true
			assert(club["players"].size()==5)
			for handle in club["players"]:
				assert(handles.has(str(handle).to_lower()))
				assert(not players.has(str(handle).to_lower()))
				players[str(handle).to_lower()]=true
	assert(teams.size()==48 and players.size()==240)
	assert(Names.NAMES[30]=="donk" and Names.NAMES[31]=="m0NESY" and Names.NAMES[35]=="ZywOo")
	for i in range(4):
		assert(not players.has(Names.NAMES[i].to_lower()))
	print("PASS: real database: 1000 distinct public handles, 48 clubs, 240 unique core players, cup rotation")
	quit()
