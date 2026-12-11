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
	print("PASS: DM career profiles, monthly ladder, exact purchases and evidence")
	quit()
