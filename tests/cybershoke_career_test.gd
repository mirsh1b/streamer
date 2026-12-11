extends SceneTree
const CareerDM = preload("res://scripts/dm_career.gd")

func _initialize() -> void:
	var s := {}
	var a := {"id":"you","name":"Human","weapon":"AK-47","joined_at":1}
	var b := {"id":"npc_test","name":"NPC","weapon":"AWP","joined_at":1}
	# Same observed K/D, but the NPC exceeded its actual expectation by more.
	for day in range(1,8):
		for i in range(3):
			CareerDM.record(s,a,"MIRAGE",day,15,[45,30,20],20,55.0,[40.0,74.0])
			CareerDM.record(s,b,"INFERNO",day,15,[45,30,20],20,75.0,[35.0,74.0])
		if day<7: assert(CareerDM.ladder(s,1).is_empty())
	var ranks := CareerDM.ladder(s,1)
	assert(ranks.size()==2 and ranks[0]["id"]=="npc_test")
	assert(int(ranks[0]["rank_days"])==7)
	assert(s["career_profiles"]["you"]["sessions"]==1)
	assert(s["career_profiles"]["you"]["total"]==[315,945,630,420])
	CareerDM.record(s,a,"MIRAGE",32,15,[10,20,5],20,55.0,[15.0,30.0])
	assert(CareerDM.ladder(s,32).is_empty() and CareerDM.ladder(s,1).size()==2)
	var f := {"balance":100}
	assert(CareerDM.buy(f,100,50) and int(f["balance"])==50)
	assert(not CareerDM.buy(f,101) and CareerDM.active(f,100))
	assert(not CareerDM.active(f,100+CareerDM.TERM))
	assert(CareerDM.buy(f,100+CareerDM.TERM) and int(f["balance"])==0)
	assert(not CareerDM.buy({"balance":49},0))
	var person := {}
	assert(CareerDM.report(person,s,"you",1)["reason"]=="INSUFFICIENT")
	for i in range(5): CareerDM.observe(person,{"rating":0.8,"won":false,"opening_win":1,"opening_loss":4},1)
	assert(CareerDM.report(person,s,"you",1)["reason"]=="OPENING")
	CareerDM.observe(person,{"profile_match_id":"unique","rating":1.0,"won":true},1)
	CareerDM.observe(person,{"profile_match_id":"unique","rating":1.0,"won":true},1)
	assert(person["dm_coach_matches"].size()==6)
	var saved: Dictionary=JSON.parse_string(JSON.stringify(s))
	assert(CareerDM.ladder(saved,1)[0]["id"]=="npc_test")
	var banned := {"day":7,"faceit_moderation":{"bans":{"npc_test":10}}}
	assert(CareerDM.ladder(saved,1,banned).size()==1)
	assert(CareerDM.points({"total":[300,580,420,0],"expected":580.0,"exposure":974.4})==1000)
	assert(CareerDM.points({"total":[300,250,750,0],"expected":250.0,"exposure":750.0})==1000)
	var legacy := {"career_seasons":{"1":{"you":{"name":"Human","total":[120,300,200,0],"weighted_k":300.0,"weighted_d":200.0}}}}
	CareerDM.migrate_rankings(legacy,12)
	assert(CareerDM.ladder(legacy,1).is_empty())
	assert(CareerDM.legacy_snapshot(legacy,1)["rows"].size()==1)
	assert(int(legacy["ranking_started_day"])==12)
	CareerDM.migrate_rankings(legacy,13)
	assert(int(legacy["ranking_started_day"])==12)
	# Expired provisional legacy data must never generate a fresh payout.
	var legacy_c := {"day":32,"pro_career":{"balance":0}}
	CareerDM.sync_awards(legacy_c,legacy,32)
	assert(int(legacy_c["pro_career"]["balance"])==0)
	assert(legacy["season_awards"]["archive"]["1"]["awards"].is_empty())
	# Month-end uses the same filtered standings as the live view.
	var payout_c := {"day":32,"pro_career":{"balance":0},"faceit_moderation":{"bans":{"npc_test":40}}}
	CareerDM.sync_awards(payout_c,saved,32)
	var final: Dictionary=saved["season_awards"]["archive"]["1"]
	assert(final["rows"].size()==1 and final["rows"][0]["id"]=="you")
	assert(final["awards"]=={"you":200} and final["paid_days"].has("you"))
	assert(int(payout_c["pro_career"]["balance"])==200)
	var restored: Dictionary=JSON.parse_string(JSON.stringify(saved))
	CareerDM.sync_awards(payout_c,restored,33)
	assert(int(payout_c["pro_career"]["balance"])==200)
	assert(int(restored["season_awards"]["earned"]["you"])==200)
	# Optional ranking accounting must not affect a single combat result.
	_check_kernel_accounting()
	print("PASS: DM career profiles, monthly ladder, exact purchases and evidence")
	quit()

func _check_kernel_accounting() -> void:
	var kernel := preload("res://scripts/dm_combat_kernel.gd")
	var rows: Array=[]
	var powers := {}
	var prefix: Array[float]=[]
	var weights: Array[float]=[]
	var counts := {}
	var offsets := {"AK-47":0.0,"AWP":1.5,"Glock-18":-6.5}
	for i in range(6):
		var id := "npc_%d"%i
		var weapon: String=["AK-47","AWP","Glock-18"][i%3]
		rows.append({"id":id,"weapon":weapon,"hs_rate":0.2})
		powers[id]=65.0+float(offsets[weapon])
		prefix.append(float(i+1))
		weights.append(1.0)
		counts[id]=[0,0,0]
	var other_rows := rows.duplicate(true)
	var other_counts := counts.duplicate(true)
	var rng := RandomNumberGenerator.new()
	var other_rng := RandomNumberGenerator.new()
	rng.seed=1234
	other_rng.seed=1234
	var rank := {}
	kernel.roll(rows,powers,prefix,weights,6.0,120,rng,counts,false,{},{})
	kernel.roll(other_rows,powers,prefix,weights,6.0,120,other_rng,other_counts,false,{},{},rank,offsets)
	assert(counts==other_counts and rows==other_rows and rng.state==other_rng.state)
	var sum := 0.0
	for id in rank:
		var contacts := int(counts[id][0])+int(counts[id][1])
		assert(float(rank[id][0])>=0.0 and float(rank[id][0])<=float(contacts)+0.00001)
		assert(float(rank[id][1])>=0.0 and float(rank[id][1])<=float(contacts)+0.00001)
		sum+=float(rank[id][0])
	assert(is_equal_approx(sum,120.0))
