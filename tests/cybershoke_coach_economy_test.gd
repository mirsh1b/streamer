extends SceneTree
const Coach = preload("res://scripts/dm_career.gd")
const Market = preload("res://scripts/skin_market.gd")
const Training = preload("res://scripts/npc_training_plan.gd")

func _initialize() -> void:
	var c := {"day":1,"faceit_players":[]}
	for i in range(120):
		c["faceit_players"].append({"id":"npc_coach_test_%d"%i,"elo":1800,"career_life":{"club":""}})
	Market.bootstrap(c,1)
	for day in range(2,121):
		c["day"]=day
		for i in range(120):
			var p: Dictionary=c["faceit_players"][i]
			p["dm_practice"]={"day":day-1,"minutes":60}
			if i<60 and day%2==0:
				# Accepted-match-shaped evidence fixture; actual economy makes purchases.
				Training.observe(p,{"profile_match_id":"%d"%day,"rounds":24,"rating":0.8,"won":false,"kills":12,"deaths":20,"opening_win":1,"opening_loss":4},day-1)
		Market.advance(c,day)
	var buyers := 0
	var active := 0
	var spent := 0
	var followers := 0
	for i in range(120):
		var p: Dictionary=c["faceit_players"][i]
		var f := Market.finance(c,p)
		var paid := int(f.get("dm_coach_spent",0))
		assert(paid%50==0)
		assert(int(f["balance"])>=0)
		var expected := int(f["opening"])+int(f["salary"])+int(f["prizes"])+int(f["other_income"])+int(f["sold_skin"])-int(f["living"])-int(f["goals_spent"])-int(f["spent_skin"])-int(f.get("dm_spent_whole",0))-paid
		assert(int(f["balance"])==expected)
		if i>=60: assert(paid==0)
		if paid>0: buyers+=1
		if Coach.active(f,119*1440): active+=1
		spent+=paid
		if not Coach.npc_drill(c,p,119*1440).is_empty(): followers+=1
	assert(buyers>0 and active>0 and followers>0)
	var training_archive: Dictionary=c["faceit_players"][0].get("adaptive_training",{})
	assert(training_archive.get("matches",[]).size()==60)
	assert(training_archive.get("recent_matches",[]).size()==15)
	var snapshot := JSON.stringify(c)
	Market.advance(c,120)
	assert(JSON.stringify(c)==snapshot)
	print("PASS: NPC coach purchases and shared finance ledger. buyers=%d active=%d spent=%d followers_today=%d"%[buyers,active,spent,followers])
	quit()
