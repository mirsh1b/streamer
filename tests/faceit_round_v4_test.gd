extends SceneTree

const Sim = preload("res://scripts/match_simulator.gd")
const V4 = preload("res://scripts/faceit_round_model.gd")
const A = preload("res://scripts/player_attributes.gd")
const Form = preload("res://scripts/player_form.gd")
const Roles = preload("res://scripts/role_system.gd")
const Batch = preload("res://scripts/npc_match_batch.gd")
const Live = preload("res://scripts/live_faceit.gd")

func profile(i: int) -> Dictionary:
	var p := {"id":"qa_round_%d"%i,"name":"ordinary_%d"%i,"skill":75.0,"elo":3000,"preferred_role":Roles.ROLES[i%5],"role_skills":{},"role_matches":{}}
	var data := A.ensure(p)
	var caps := {}
	for key in A.MECHANICS+A.MENTAL:
		data["attributes"][key]=75.0
		caps[key]=99.0
	for key in A.MAPS: data["maps"][key]=75.0
	data["talent_class"]="PLAYER"
	data["talent_version"]=A.TALENT_VERSION
	data["attribute_caps"]=caps
	data["potential"]=99.0
	data["consistency"]=75.0
	p["skill"]=75.0
	for key in Roles.ROLES: p["role_skills"][key]=75.0
	p["condition"]={"form":55.0,"fatigue":0.0,"confidence":50.0,"trend":0.0,"steps":0,"strain":0.0,"history":[]}
	return p

func lobby_for(players: Array, seed: int, version: int=V4.VERSION) -> Dictionary:
	var map_name: String=A.MAPS[posmod(seed,A.MAPS.size())]
	var job := Batch.job(players.slice(0,5),players.slice(5,10),map_name,seed)
	var lobby: Dictionary=job["lobby"]
	lobby["map"]=map_name
	lobby["round_balance_model"]=version
	lobby["rating_model_version"]=Sim.RatingV2.CURRENT
	lobby["overtime_rules_version"]=Sim.ScoreRules.CURRENT
	return lobby

func _initialize() -> void:
	var p:=profile(0)
	var other:=p.duplicate(true)
	other["id"]="you"
	p["day"]=2
	p["calendar"]={"minute":600}
	other["day"]=2
	other["calendar"]={"minute":600}
	var stamp:=Form.dm_clock(p)
	Form.record_dm_warmup(other,15,15)
	for elapsed in [10,5,0]: Form.record_dm_warmup_at(p,stamp-elapsed,5,5)
	assert(p["condition"]["dm_warmup"]==other["condition"]["dm_warmup"])
	assert(Form.dm_warmup_bonus(p)==2.0 and Form.dm_warmup_bonus(p)==Form.dm_warmup_bonus(other))
	assert(V4.warmup_bonus(p["condition"],stamp,2)==0.75)
	assert(V4.warmup_bonus(p["condition"],stamp,1)==3.5)
	assert(is_equal_approx(V4.warmup_bonus(p["condition"],stamp+90),0.2))
	assert(V4.warmup_bonus(p["condition"],stamp+100)==0.0)
	assert(V4.warmup_bonus(p["condition"],stamp-1)==0.0)
	assert(V4.warmup_bonus(p["condition"],stamp+45,2)==0.0)
	assert(is_equal_approx(V4.warmup_bonus(p["condition"],stamp+15,2),0.5))
	assert(is_equal_approx(V4.warmup_bonus(p["condition"],stamp+15),1.7))
	assert(is_equal_approx(V4.warmup_bonus(p["condition"],stamp+50),1.0))
	var midnight: Dictionary=p["condition"].duplicate(true)
	midnight["dm_warmup"]=V4.warmup_record({},1435,15,15)
	assert(is_equal_approx(V4.warmup_bonus(midnight,1445),1.8))
	assert(V4.warmup_bonus(midnight,1445,2)==0.0)
	assert(is_equal_approx(V4.warmup_bonus(p["condition"],stamp+45,1),1.75))
	# Fifteen minutes of actual DM adds 4 fatigue and 0.4 strain.
	var trained: Dictionary=p["condition"].duplicate(true)
	trained["fatigue"]=4.0
	trained["strain"]=0.4
	assert(Form.modifier(trained)+V4.warmup_bonus(trained,stamp)<=Form.modifier(p["condition"])+1.00001)
	trained["fatigue"]=25.0
	assert(is_equal_approx(V4.warmup_bonus(trained,stamp),1.0))
	var duplicate: Dictionary=p["condition"]["dm_warmup"].duplicate()
	Form.record_dm_warmup_at(p,stamp,5,5)
	assert(p["condition"]["dm_warmup"]==duplicate)
	var fatigued: Dictionary=p["condition"].duplicate()
	fatigued["fatigue"]=35.0
	assert(V4.warmup_bonus(fatigued,stamp)==0.0)
	Form.record_dm_warmup_at(p,stamp+20,20,20)
	assert(V4.warmup_bonus(p["condition"],stamp+20)==0.0)
	Form.update(p,"MATCH",2,1.0,true,24,true)
	assert(not p["condition"].has("dm_warmup"))
	assert(V4.choose_tactic(0.95,false,1,5,2,0.5,"DEFAULT")=="FAST")
	assert(V4.choose_tactic(0.2,false,1,5,2,0.5,"DEFAULT")=="DEFAULT")
	assert(V4.choose_tactic(0.95,true,5,5,8,0.5,"FAST")=="DEFAULT")
	var a: Dictionary=other["development"]["attributes"]
	assert(V4.awp_bonus(a,"RIFLE",0,true)==0.0)
	assert(V4.awp_bonus(a,"AWP",0,true)>V4.awp_bonus(a,"AWP",4,true))
	assert(V4.trade_exposure(a,"AWP")<V4.trade_exposure(a,"RIFLE"))

	var base: Array=[]
	for i in range(10): base.append(profile(i))
	var spread: Array=base.duplicate(true)
	for i in range(5): spread[i]["elo"]=[4500,4000,3000,2000,1500][i]
	var rounds:=0
	var ct_wins:=0
	var plants:=0
	for seed in range(93000,93100):
		var lobby:=lobby_for(base,seed)
		var sim:=Sim.new()
		var result:=sim.simulate_match({},str(lobby["map"]),seed,lobby)
		var wide:=lobby_for(spread,seed)
		var mixed:=Sim.new()
		var changed:=mixed.simulate_match({},str(wide["map"]),seed,wide)
		assert(sim.cohesion==mixed.cohesion and result["rounds"]==changed["rounds"],"Elo spread changed the actual combat ledger")
		var uncached:=Sim.new()
		uncached.power_cache_enabled=false
		uncached.match_constants_enabled=false
		uncached.round_terms_enabled=false
		assert(result==uncached.simulate_match({},str(lobby["map"]),seed,lobby))
		for r in result["rounds"]:
			rounds+=1
			ct_wins+=int((r["side"]=="CT")==(r["winner"]=="YOU"))
			assert(r["tactic"] in Sim.TACTICS and r["enemy_tactic"] in Sim.TACTICS)
			var planted:=false
			var deaths:=0
			for e in r["events"]:
				if e["type"]=="kill": deaths+=1
				if e["type"]=="plant":
					assert(not planted and deaths>=3 and int(r["plant_step"])>=3)
					planted=true
					plants+=1
				if e["type"] in ["defuse","explode"]: assert(planted)
	var heated: Array=base.duplicate(true)
	heated[0]["condition"]["dm_warmup"]=V4.warmup_record({},stamp,15,15)
	var heated_lobby:=lobby_for(heated,93201)
	heated_lobby["match_start"]=stamp+15
	var warm_engine:=Sim.new()
	var warm_result:=warm_engine.start_match({},str(heated_lobby["map"]),93201,heated_lobby)
	assert(is_equal_approx(float(warm_result["scoreboard"][0]["dm_warmup"]),3.5*75.0/90.0))
	assert(float(warm_result["scoreboard"][1]["dm_warmup"])==0.0)
	var modern:=heated_lobby.duplicate(true)
	modern["warmup_policy"]=2
	var modern_result:=Sim.new().start_match({},str(modern["map"]),93201,modern)
	assert(is_equal_approx(float(modern_result["scoreboard"][0]["dm_warmup"]),0.5))
	modern["warmup_policy"]=3
	var current_result:=Sim.new().start_match({},str(modern["map"]),93201,modern)
	assert(is_equal_approx(float(current_result["scoreboard"][0]["dm_warmup"]),1.7))
	assert(float(current_result["scoreboard"][1]["dm_warmup"])==0.0)
	warm_engine.play_round("FAST")
	assert(warm_result["rounds"][0]["tactic"]=="FAST","Manual command must remain authoritative")
	for version in [1,2,3,V4.VERSION]:
		var lobby:=lobby_for(base,94000+version,version)
		var original:=Sim.new()
		original.start_match({},str(lobby["map"]),94000+version,lobby)
		for i in range(8): original.play_round()
		var saved: Dictionary=JSON.parse_string(JSON.stringify({"id":"qa","lobby":lobby,"seed":94000+version,"rounds":8}))
		var restored:=Live.new().engine(saved)
		assert(restored.round_balance_model==version)
		assert(original.result["rounds"]==restored.result["rounds"])
	assert(plants>0 and ct_wins>rounds*0.35 and ct_wins<rounds*0.60)
	print("PASS: fair warm-up, Elo-independent cohesion and ledger, captain calls, AWP conditions, bomb phases, caches, legacy LIVE. ",rounds," rounds; CT ",float(ct_wins)/rounds)
	quit()
