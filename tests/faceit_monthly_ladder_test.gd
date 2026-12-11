extends SceneTree
const L = preload("res://scripts/faceit_monthly_ladder.gd")
const Data = preload("res://scripts/game_data.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
func _initialize() -> void:
	var c:=Data.fresh_career()
	c["day"]=1
	Accounts.state(c)
	c["faceit_players"]=[]
	var key:=L.month(1)
	assert(L.month(31)==key and L.month(32)==key+1)
	var serial:=0
	for i in range(12):
		var id: String="npc_%04d"%i
		var p: Dictionary={"id":id,"name":"P%d"%i,"elo":650+i*10,"skill":35.0,"career_life":{"club":""}}
		c["faceit_players"].append(p)
		for j in range(20-i):
			serial+=1
			assert(L.record(c,p,id,j%2==0,31,str(serial)))
			assert(not L.record(c,p,id,j%2==0,31,str(serial)))
		assert(not L.record(c,p,"npc_alt_%04d_1"%i,true,31,str(serial+1)))
	var pro: Dictionary={"id":"pro","name":"Pro","elo":5000,"career_life":{"club":"T3 CLUB"}}
	c["faceit_players"].append(pro)
	for i in range(9):
		assert(L.record(c,pro,"pro",true,31,str(9000+i)))
		assert(not L.record(c,pro,"pro",true,31,str(9000+i)))
	assert(not L.state(c)["months"][str(key)].has("pro"))
	assert(L.state(c)["global_months"][str(key)]["pro"]["played"]==9)
	assert(not L.standings(c,key,31,true).any(func(row):return row["id"]=="pro"))
	assert(L.record(c,pro,"pro",false,31,"9009"))
	assert(L.standings(c,key,31,true)[0]["id"]=="pro")
	assert(L.standings(c,key,31,true)[0]["prize"]==0)
	assert(not L.record(c,pro,"npc_alt_0001_1",true,31,"9010"))
	c["_world_generation_active"]=true
	assert(not L.record(c,pro,"pro",true,31,"9010"))
	c.erase("_world_generation_active")
	assert(not L.record(c,{}, "you",true,0,"9000"))
	var rows:=L.standings(c,key,31)
	assert(rows.size()==11 and rows[0]["id"]=="npc_0010")
	assert(rows[0]["elo"]==750 and rows[0]["wins"]==5)
	# A player with more wins and games must not outrank a higher Elo.
	c["faceit_players"][0]["elo"]=780
	assert(L.standings(c,key,31)[0]["id"]=="npc_0000")
	c["faceit_players"][0]["elo"]=650
	assert(L.standings(c,key,31)[0]["id"]=="npc_0010")
	assert(rows[0]["prize"]==250 and rows[9]["prize"]==20)
	var funds:=0
	for p in L.PRIZES: funds+=p
	assert(funds==900)
	# Human competes by the same scoring rule; no prize for inactive account.
	c["faceit_accounts"]["signed_in"]=true
	c["faceit_accounts"]["active"]="main"
	c["elo"]=1200
	for j in range(25):
		serial+=1
		assert(L.record(c,c,"you",true,31,str(serial)))
	rows=L.standings(c,key,31)
	assert(rows[0]["id"]=="you" and rows[0]["elo"]==1200)
	assert(rows[1]["id"]=="npc_0010")
	assert(L.standings(c,key,31,true)[1]["id"]=="you")
	# The hero's professional contract has exactly the same OPEN/GLOBAL split.
	var wallet:=L.Contract.state(c)
	var previous_contract: Dictionary=wallet.get("contract",{}).duplicate(true)
	wallet["contract"]={"club":"T3 CLUB"}
	serial+=1
	assert(L.record(c,c,"you",true,31,str(serial)))
	assert(not L.standings(c,key,31).any(func(row):return row["id"]=="you"))
	assert(L.state(c)["months"][str(key)]["you"]["played"]==25)
	assert(L.state(c)["global_months"][str(key)]["you"]["played"]==26)
	assert(L.standings(c,key,31,true)[1]["id"]=="you")
	wallet["contract"]=previous_contract
	var before:=int(L.Contract.state(c)["balance"])
	c["day"]=32
	L.close_before(c,32)
	assert(int(c["pro_career"]["balance"])==before+250)
	assert(int(c["faceit_players"][10]["career_chronicle"]["prizes"])==180)
	assert(L.state(c)["archive"][str(key)]["ranking"]=="elo")
	assert(int(c["elo"])==1200)
	assert(L.state(c)["archive"][str(key)]["paid"]==900)
	var global_result: Dictionary=L.state(c)["global_archive"][str(key)]
	assert(global_result["top"][0]["id"]=="pro")
	assert(global_result["top"][0]["played"]==10)
	assert(global_result["own"]["rank"]==2)
	assert(global_result["paid"]==0)
	assert(global_result["entries"].size()==14)
	assert(L.standings(c,key+1,32,true).is_empty())
	assert(L.standings(c,key+1,32).is_empty())
	var copy: Dictionary=JSON.parse_string(JSON.stringify(c))
	L.close_before(copy,32)
	assert(int(copy["pro_career"]["balance"])==before+250)
	assert(L.state(copy)["global_archive"][str(key)]==global_result)
	assert(not L.record(copy,copy["faceit_players"][0],"npc_0000",true,31,"9999"))
	assert(L.record(copy,copy["faceit_players"][0],"npc_0000",true,32,"9999"))
	assert(L.state(copy)["months"][str(key+1)]["npc_0000"]["played"]==1)
	# A player below the minimum keeps the actual month history without a prize.
	copy["elo"]=1225
	assert(L.record(copy,copy,"you",true,32,"10000"))
	copy["day"]=63
	L.close_before(copy,63)
	var unqualified: Dictionary=L.state(copy)["archive"][str(key+1)]["own"]
	assert(unqualified["played"]==1 and unqualified["wins"]==1 and unqualified["rank"]==0 and unqualified["prize"]==0)
	assert(unqualified["elo"]==1225)
	assert(int(copy["pro_career"]["balance"])==before+250)
	# A completely inactive month still closes and remains selectable.
	var next_month:=L.month(63)
	var boundary:=L.Dates.month_bounds(63).y+1
	copy["day"]=boundary
	L.close_before(copy,boundary)
	assert(L.state(copy)["archive"][str(next_month)]["top"].is_empty())
	assert(L.state(copy)["archive"][str(next_month)]["paid"]==0)
	L.close_before(copy,boundary)
	assert(int(copy["pro_career"]["balance"])==before+250)
	# Legacy migration uses actual settled cards, not seeded history or fake wins.
	var legacy:=Data.fresh_career()
	legacy["day"]=30
	legacy["faceit_players"]=[pro.duplicate(true)]
	legacy["monthly_faceit_ladder"]={"months":{},"archive":{},"closed_through":key-1,"income":0}
	legacy["world_prehistory"]={"version":2,"match_count":1,"start_day":1,"end_day":2}
	var board: Array=[{"id":"pro","name":"Pro","elo_after":5000,"team":0}]
	for i in range(9): board.append({"id":"unknown"+str(i),"team":1,"elo_after":650})
	legacy["profile_match_archive"]={"maps":{
		"3":{"day":29,"our_score":11,"enemy_score":13,"scoreboard":board},
		"1":{"day":1,"our_score":13,"enemy_score":9,"scoreboard":board},
		"2":{"day":5,"our_score":13,"enemy_score":9,"scoreboard":board}}}
	var migrated:=L.state(legacy)
	var recovered: Dictionary=migrated["global_months"][str(key)]["pro"]
	assert(recovered["played"]==2 and recovered["wins"]==1 and recovered["serial"]==3)
	assert(migrated["global_partial"][str(key)] and migrated["months"].is_empty())
	assert(not L.record(legacy,legacy["faceit_players"][0],"pro",true,29,"3"))
	assert(L.record(legacy,legacy["faceit_players"][0],"pro",true,30,"4"))
	assert(L.state(legacy)["global_months"][str(key)]["pro"]["played"]==3)
	print("PASS dual monthly ladders, pro and hero parity, qualification, real-result migration, archive, no duplicate awards and $900 OPEN fund")
	quit()
