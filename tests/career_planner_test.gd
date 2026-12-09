extends SceneTree

const Data = preload("res://scripts/game_data.gd")
const Planner = preload("res://scripts/career_planner.gd")
const Calendar = preload("res://scripts/career_calendar.gd")
const World = preload("res://scripts/faceit_world.gd")
const Attributes = preload("res://scripts/player_attributes.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")

func _advance(c: Dictionary, minutes: int, occupied: bool, excluded: Array) -> void:
	Calendar.advance(c,minutes,occupied,excluded)

func _initialize() -> void:
	var c := Data.fresh_career()
	World.ensure_world(c)
	var advance := func(minutes: int, occupied: bool, excluded: Array): _advance(c,minutes,occupied,excluded)
	Planner.set_plan(c,1,{"training":["AIM","UTILITY"],"matches":1,"map":"MIRAGE"},true)
	assert(Planner.plan(c,8)["training"]==["AIM","UTILITY"])
	Planner.set_plan(c,8,{"training":["MOVEMENT"],"matches":0,"map":"AUTO"},false)
	assert(Planner.plan(c,8)["training"]==["MOVEMENT"])
	assert(Planner.plan(c,15)["training"]==["AIM","UTILITY"])
	Planner.clear_date(c,8)
	assert(Planner.plan(c,8)["matches"]==1)
	assert(Planner.clean_plan({"training":["BAD","AIM","UTILITY","MOVEMENT","AIM"],"matches":999})["training"].size()==3)
	assert(Planner.clean_plan({"training":["CLUTCH","TEAM PLAY"],"matches":0})["training"]==["CLUTCH","TEAM PLAY"])
	assert(Planner.clean_plan({"matches":INF})["matches"]==0)
	assert(Planner.clean_plan({"matches":1e30})["matches"]==Calendar.MAX_MATCHES)
	var before := Planner.snapshot(c)
	var old_aim := float(Attributes.ensure(c)["attributes"]["aim"])
	assert(Planner.step(c,advance)=="TRAINING")
	assert(Planner.step(c,advance)=="TRAINING")
	assert(float(c["development"]["attributes"]["aim"])>old_aim)
	var loops := 0
	while int(c["day"])==1 and loops<50:
		var old := Calendar.stamp(c)
		Planner.step(c,advance)
		assert(Calendar.stamp(c)!=old)
		loops+=1
	assert(c["day"]==2 and Calendar.state(c)["minute"]==Calendar.MORNING)
	assert(c["matches"]==1 and c["last_match"]["rounds"].size()>0)
	assert(c["last_match"]["scoreboard"].size()==10)
	assert(Calendar.state(c)["energy"]==100)
	var result := Planner.report(c,before,1,false)
	assert(result["training"]==2 and result["matches"]==1 and result["days"]==1)
	var restored: Dictionary = JSON.parse_string(JSON.stringify(c))
	assert(Planner.plan(restored,8)==Planner.plan(c,8))
	assert(Planner.state(restored)["last_run"]==result)
	print("PASS: recurring plans, overrides, bounds, real match settlement, training, daily rollover and save persistence.")
	quit()
