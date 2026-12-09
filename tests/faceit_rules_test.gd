extends SceneTree

const Data = preload("res://scripts/game_data.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const World = preload("res://scripts/faceit_world.gd")

func _initialize() -> void:
	var career := Data.fresh_career()
	World.ensure_world(career)
	assert(Rules.level(500)==1 and Rules.level(501)==2)
	assert(Rules.level(750)==2 and Rules.level(751)==3)
	assert(Rules.level(2000)==9 and Rules.level(2001)==10)
	assert(Rules.label(3000)=="ELITE")
	var friends: Array = Rules.social(career)["friends"]
	assert(friends.size()==4)
	Rules.set_friend(career, "npc_0040", true)
	assert(Rules.is_friend(career, "npc_0040"))
	Rules.set_friend(career, "npc_0040", false)
	assert(not Rules.is_friend(career, "npc_0040"))
	var season := Rules.sync_season(career)
	assert(int(season["number"])==1)
	career["elo"] = 700
	assert(Rules.season_gain(career, World.player_profile(career))==50)
	career["day"] = 91
	var next := Rules.sync_season(career)
	assert(int(next["number"])==2 and next["archive"].size()==1)
	assert(Rules.season_gain(career, World.player_profile(career))==0)
	var lobby: Dictionary = {}
	for radius in Rules.SEARCH_RANGES:
		lobby = World.make_lobby(career, friends, "MIRAGE", 22, radius)
		if not lobby.is_empty():
			break
	assert(lobby["ours"].size()==5 and lobby["theirs"].size()==5)
	for i in range(4):
		assert(lobby["ours"][i+1]["id"]==friends[i])
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	Rules.vote(lobby, "ANCIENT", "POLAND", rng)
	var map_total := 0
	var server_total := 0
	for count in lobby["map_votes"].values():
		map_total += int(count)
	for count in lobby["server_votes"].values():
		server_total += int(count)
	assert(map_total==10 and server_total==10)
	assert(lobby["map"] in Rules.MAPS and lobby["server"] in Rules.SERVERS)
	var replay := World.rematch(career, lobby)
	assert(not replay.is_empty())
	for side in ["ours","theirs"]:
		for i in range(5):
			assert(replay[side][i]["id"]==lobby[side][i]["id"])
	assert(World.profile(career, "npc_0040")["id"]=="npc_0040")
	var elite := 0
	for p in career["faceit_players"]:
		elite += int(int(p["elo"])>=3000)
	assert(elite>0 and elite<100)
	print("PASS: levels, season rollover, friendship, full party, voting, rematch, population.")
	quit()
