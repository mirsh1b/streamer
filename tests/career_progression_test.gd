extends SceneTree
const Data = preload("res://scripts/game_data.gd")
const Roster = preload("res://scripts/amateur_roster.gd")
const Rules = preload("res://scripts/faceit_rules.gd")
const Pro = preload("res://scripts/pro_career.gd")
const World = preload("res://scripts/faceit_world.gd")

func _initialize() -> void:
	var c := Data.fresh_career()
	var s := Pro.state(c)
	c["elo"] = 4200
	assert(not Pro.eligible(c,0))
	c["matches"] = 35
	c["skill"] = 85.0
	c.erase("development")
	c["role_skills"] = {}
	for i in range(20):
		c["faceit_history"].append({"rating":1.25,"won":true})
	World.ensure_world(c)
	# Controlled fixture: four explicit consents, not a bypass in production.
	for id in Rules.social(c)["friends"].slice(0,4):
		Roster.draft(c)["members"].append(id)
		Roster.draft(c)["requests"][id] = {"day":1,"status":"ACCEPTED"}
	assert(Pro.create_amateur(c,"Test Mix"))
	assert(Pro.stage(c)==2)
	assert(not Pro.create_amateur(c,"Duplicate"))
	assert(not Pro.amateur_match(c,123),"New teams cannot generate legacy random-opponent cup maps")
	assert(int(c["elo"])==4200)
	s["invitations"] = [{"tag":"POL","expires":10},{"tag":"LBC","expires":10}]
	assert(Pro.start_trial(c,"POL"))
	assert(s["invitations"].size()==1)
	var good := {"player_rating":1.2,"won":true,"opponent":"TEST","map":"MIRAGE","our_score":13,"enemy_score":8}
	for i in range(3):
		Pro.record(c,true,good)
	assert(Pro.offers(c).size()==1)
	var offer: Dictionary = Pro.offers(c)[0]
	var before := int(offer["daily"])
	Pro.negotiate(c,"POL",115,100)
	assert(int(offer["daily"])>=before)
	assert(Pro.sign(c,"POL"))
	assert(not Pro.sign(c,"POL"))
	var balance := int(s["balance"])
	Pro.record(c,false,good)
	assert(int(s["balance"])==balance+int(s["contract"]["win_bonus"]))
	assert(Pro.coach_talk(c,false))
	assert(not Pro.coach_talk(c,false))
	s["bench_since"] = 1
	var options := Pro.loan_options(c)
	assert(not options.is_empty())
	assert(Pro.loan(c,options[0]))
	assert(s["loan"]["parent"]["tag"]=="POL")
	c["day"] = int(s["loan"]["end"])
	Pro.tick(c)
	assert(s["loan"].is_empty() and s["contract"]["tag"]=="POL")
	print("PASS: scouting, amateur cup, offer negotiation, bonus, coach conflict and loan return.")
	quit()
