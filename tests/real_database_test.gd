extends SceneTree
const Data = preload("res://scripts/game_data.gd")
const Names = preload("res://scripts/npc_nicknames.gd")
const Cups = preload("res://scripts/tournaments.gd")
const A = preload("res://scripts/player_attributes.gd")
const Streamers = preload("res://scripts/russian_streamers.gd")

func _initialize() -> void:
	assert(Streamers.lookup_profile("you").is_empty())
	assert(Streamers.lookup_profile("npc_899999").is_empty())
	assert(Streamers.lookup_profile("npc_900030").is_empty())
	for slot in range(Streamers.BASE_POPULATION, Streamers.TOTAL):
		var id := Streamers.identity(slot)
		var creator := Streamers.lookup_profile(id)
		assert(not creator.is_empty())
		assert(creator == Streamers.DATA[slot - Streamers.BASE_POPULATION])
		assert(A.talent_class(id) == str(creator["talent"]))
	var handles := {}
	for handle in Names.NAMES:
		var key := str(handle).to_lower()
		assert(not handles.has(key))
		handles[key] = true
	assert(handles.size()==1000)
	var counts := {}
	for category in Names.CATEGORIES:
		counts[category] = int(counts.get(category,0))+1
	assert(int(counts["PRO"])==240)
	assert(int(counts.get("VETERAN",0))>=15 and int(counts.get("STREAMER",0))>=10)
	assert(int(counts.get("FACEIT",0))+int(counts.get("CIS",0))+int(counts.get("ANIME",0))+int(counts.get("DEAD_INSIDE",0))+int(counts.get("OLD_SCHOOL",0))>=600)
	assert(Names.TALENT_IDS.size()==20 and Names.PROMISING_IDS.size()==75)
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
	var ids := {"donk":"npc_0030","m0NESY":"npc_0031"}
	for nick in ["sh1ro","apEX","b1t","flameZ","mezii"]:
		ids[nick] = "npc_%04d" % Names.NAMES.find(nick)
	for nick in ids:
		var p := {"id":ids[nick],"name":nick,"skill":50.0}
		var model := A.ensure(p)
		assert(model.get("real_profile_v1",false))
		assert(p["preferred_role"]==Names.REAL_PROFILES[ids[nick]]["role"])
		for key in A.MECHANICS+A.MENTAL:
			assert(float(model["attributes"][key])<=A.attribute_limit(model,key))
	print("PASS: real database: 1000 mixed unique handles, 48 clubs, 240 unique core players, cup rotation")
	quit()
