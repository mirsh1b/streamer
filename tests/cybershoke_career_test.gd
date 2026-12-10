extends SceneTree
const CareerDM = preload("res://scripts/dm_career.gd")

func _initialize() -> void:
	var s := {}
	var a := {"id":"you","name":"Human","weapon":"AK-47","joined_at":1}
	var b := {"id":"npc_test","name":"NPC","weapon":"AWP","joined_at":1}
	for i in range(8):
		CareerDM.record(s,a,"MIRAGE",1,15,[45,30,20],20,55.0)
		CareerDM.record(s,b,"INFERNO",1,15,[45,30,20],20,75.0)
	var ranks := CareerDM.ladder(s,1)
	assert(ranks.size()==2 and ranks[0]["id"]=="npc_test")
	assert(s["career_profiles"]["you"]["sessions"]==1)
	assert(s["career_profiles"]["you"]["total"]==[120,360,240,160])
	CareerDM.record(s,a,"MIRAGE",32,15,[10,20,5],20,55.0)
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
	print("PASS: DM career profiles, monthly ladder, exact purchases and evidence")
	quit()
