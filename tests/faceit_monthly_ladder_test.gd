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
	var pro: Dictionary={"id":"pro","name":"Pro","career_life":{"club":"T3 CLUB"}}
	assert(not L.record(c,pro,"pro",true,31,"9000"))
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
	var before:=int(L.Contract.state(c)["balance"])
	c["day"]=32
	L.close_before(c,32)
	assert(int(c["pro_career"]["balance"])==before+250)
	assert(int(c["faceit_players"][10]["career_chronicle"]["prizes"])==180)
	assert(L.state(c)["archive"][str(key)]["ranking"]=="elo")
	assert(int(c["elo"])==1200)
	assert(L.state(c)["archive"][str(key)]["paid"]==900)
	assert(L.standings(c,key+1,32).is_empty())
	var copy: Dictionary=JSON.parse_string(JSON.stringify(c))
	L.close_before(copy,32)
	assert(int(copy["pro_career"]["balance"])==before+250)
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
	print("PASS monthly boundary, real result scoring, eligibility, no duplicate awards, $900 prize fund and save roundtrip")
	quit()
