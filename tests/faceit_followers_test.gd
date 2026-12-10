extends SceneTree
const Data = preload("res://scripts/game_data.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Fans = preload("res://scripts/faceit_followers.gd")
const Respect = preload("res://scripts/player_respect.gd")

func _initialize() -> void:
	var c := Data.fresh_career()
	c["elo"]=1700
	var people: Array = []
	for i in range(1000):
		people.append({"id":"npc_%04d" % i,"elo":1000+i,"matches":100})
	c["faceit_players"]=people
	assert(not Fans.ranks(c).has("you"))
	var board: Array = [{"id":"you","team":0,"rating":1.85}]
	for i in range(9):
		board.append({"id":"npc_%04d" % i,"team":0 if i<4 else 1,"rating":0.95})
	var result := {"scoreboard":board,"won":true,"round_count":24,"seed":0}
	for seed in range(200):
		result["seed"]=seed
		assert(Fans.observe(c,result,Fans.ranks(c),1).is_empty())
	assert(Fans.count(c,"you:main")==0)
	c["elo"]=1701
	var rank := Fans.ranks(c)
	assert(rank["you"]==300)
	assert(Fans.match_ranks(c,result)=={"you":300})
	var before := Respect.score(c,{},300,true)
	var added := 0
	for seed in range(200):
		result["seed"]=seed
		added+=Fans.observe(c,result,rank,1).size()
	assert(added>0 and added<=9)
	assert(Fans.count(c,"you:main")==added)
	assert(Respect.score(c,{},300,true)>before)
	for seed in range(200):
		result["seed"]=seed
		assert(Fans.observe(c,result,rank,1).is_empty())
	assert(Fans.count(c,"you:main")==added)
	assert(Fans.chance(301,2.0,true,true,24)==0.0)
	assert(Fans.chance(300,1.29,true,true,24)==0.0)
	assert(Fans.chance(300,2.0,true,true,11)==0.0)
	assert(Fans.chance(10,1.8,true,true,24)>Fans.chance(300,1.8,true,true,24))
	assert(not Fans.set_follow(c,"you:main","you:alt_1",true,1))
	assert(Fans.set_follow(c,"npc_0031","you:main",true,1))
	assert(not Fans.set_follow(c,"npc_0031","you:main",true,1))
	assert(Fans.set_follow(c,"npc_0031","you:main",false,1))
	assert(not Fans.follows(c,"npc_0031","you:main"))
	var restored: Dictionary=JSON.parse_string(JSON.stringify(c))
	assert(Fans.count(restored,"you:main")==added)
	restored["faceit_accounts"]={"active":"alt_1"}
	assert(Fans.count(restored,Fans.key(restored,"you"))==0)
	# NPC maps earn recognition as well, never forced follows from the human.
	var npc_board := board.duplicate(true)
	npc_board[0]["rating"]=0.95
	npc_board[1]["rating"]=1.9
	result["scoreboard"]=npc_board
	for seed in range(200):
		result["seed"]=seed
		Fans.observe(c,result,{"npc_0000":20},2)
	assert(Fans.count(c,"npc_0000")>0)
	assert(not Fans.follows(c,"npc_0000","you:main"))
	_check_targeted_ranks()
	print("PASS: follower gate at EU rank 300/301, strong results, unique real accounts, NPC matches, respect and save isolation")
	# The rookie can send a request, but the star does not have to read it.
	var rookie := Data.fresh_career()
	rookie["elo"]=600
	rookie["faceit_players"]=[{"id":"npc_0031","name":"m0NESY","elo":3500,"skill":95.0,"matches":1500,"career_life":{"club":"TEST","mix":""}}]
	rookie["calendar"]={"minute":19*60}
	assert(Rules.request_friend(rookie,"npc_0031")=="FRIEND REQUEST SENT")
	var s := Rules.social(rookie)
	for day in range(2,15):
		rookie["day"]=day
		assert(Rules.social(rookie)["friend_requests"]["npc_0031"]["status"]=="PENDING")
		assert(not s["friend_requests"]["npc_0031"].has("read_minute"))
	rookie["day"]=15
	assert(Rules.social(rookie)["friend_requests"]["npc_0031"]["status"]=="EXPIRED")
	assert(not s["friend_requests"]["npc_0031"].has("read_minute"))
	s["friend_requests"]["npc_0039"]={"status":"INCOMING","direction":"IN","sent":15,"due":18}
	assert(Rules.request_rows(s,"OUT").size()==1)
	assert(Rules.request_rows(s,"IN").size()==1)
	print("PASS: ignored star request remains pending 14 days, expires unread, incoming/outgoing separated")
	quit(0)

# Exact targeted ranks and graph evolution with ties, aliases, retired accounts
# and changing Elo. Compare the original whole-ladder sort on every match.
func _check_targeted_ranks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed=45102
	var people: Array=[]
	var aliases: Dictionary={}
	for i in range(1200):
		var id := "npc_%04d"%i
		people.append({"id":id,"elo":800+25*(i%67)})
		if i%13==0:
			var aid := "npc_alt_%04d_1"%i
			aliases[aid]={"id":aid,"owner":id,"elo":people.back()["elo"]}
		if i%71==0: people.back()["retired_day"]=5
	var c := {"elo":1875,"faceit_players":people,"faceit_accounts":{"npc":aliases},"npc_generations":{"retired":{"npc_0013":{}}}}
	var other: Dictionary=c.duplicate(true)
	var ids: Array=people.map(func(p):return p["id"])+aliases.keys()+["you"]
	for trial in range(160):
		var board: Array=[]
		for i in range(10):
			board.append({"id":ids[rng.randi_range(0,ids.size()-1)],"team":0 if i<5 else 1,"rating":rng.randf_range(0.65,2.1)})
		board[0]["id"]="you"
		if trial%5==0: board[0]["rating"]=1.30
		var result := {"scoreboard":board,"won":trial%2==0,"seed":trial,"round_count":11 if trial%8==0 else 24}
		var full := Fans.ranks(c)
		var targeted := Fans.match_ranks(c,result)
		var expected := {}
		if int(result["round_count"])>=12:
			for row in board:
				if float(row["rating"])>=1.30 and full.has(row["id"]): expected[row["id"]]=full[row["id"]]
		assert(targeted==expected)
		assert(Fans.observe(c,result,full,12)==Fans.observe(other,result,targeted,12))
		assert(Fans.graph(c)==Fans.graph(other))
		var slot := rng.randi_range(0,people.size()-1)
		people[slot]["elo"]=int(people[slot]["elo"])+25
		other["faceit_players"][slot]["elo"]=people[slot]["elo"]
	# Legacy duplicate IDs must still reproduce the sort's last visible rank.
	people.append({"id":"npc_0066","elo":3000})
	people.append({"id":"npc_0066","elo":2500})
	var board: Array=[]
	for i in range(10): board.append({"id":"npc_0066","rating":1.8})
	assert(Fans.match_ranks(c,{"scoreboard":board,"round_count":24})=={"npc_0066":Fans.ranks(c)["npc_0066"]})
	print("PASS exact targeted follower ranks, aliases, retired identities, tie breaks and graph evolution")
