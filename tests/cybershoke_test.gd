extends SceneTree
const RulesForTest = preload("res://scripts/faceit_rules.gd")
const Data = preload("res://scripts/game_data.gd")
const World = preload("res://scripts/faceit_world.gd")
const DM = preload("res://scripts/cybershoke.gd")
const Attr = preload("res://scripts/player_attributes.gd")
const Calendar = preload("res://scripts/career_calendar.gd")
const Form = preload("res://scripts/player_form.gd")
const Activity = preload("res://scripts/npc_activity.gd")
const Contracts = preload("res://scripts/career_contract_data.gd")
const Schema = preload("res://scripts/save_schema.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var c := Data.fresh_career()
	World.ensure_world(c)
	c["day"] = 2
	Calendar.state(c)["minute"] = 20*60
	var s := DM.state(c)
	DM.sync(c,DM.stamp(c))
	var sizes := []
	var seen := {}
	for server in s["servers"]:
		assert(server["rows"].size()<=20)
		sizes.append(server["rows"].size())
		for p in server["rows"]:
			assert(not seen.has(p["id"]))
			seen[p["id"]] = true
			assert(Activity.dm_busy(c,str(p["id"]),int(c["day"]),int(Calendar.state(c)["minute"])))
			assert(not Activity.can_play(c,World.profile(c,str(p["id"])),int(c["day"]),int(Calendar.state(c)["minute"])))
	print("Evening rosters: ",sizes)
	assert(seen.size()>6)
	# Check capacity boundaries and actual charging; no ELO requirement.
	var backup: Array = s["servers"][0]["rows"].duplicate(true)
	s["servers"][0]["rows"].resize(18)
	assert(not DM.can_join(c,0))
	assert(not DM.buy(c,"LITE"))
	Contracts.state(c)["balance"] = 30
	assert(DM.buy(c,"LITE") and Contracts.state(c)["balance"]==25)
	assert(DM.can_join(c,0))
	s["servers"][0]["rows"].resize(20)
	assert(not DM.can_join(c,0))
	assert(DM.buy(c,"PREMIUM") and Contracts.state(c)["balance"]==18)
	assert(not DM.buy(c,"LITE"))
	s["servers"][0]["rows"] = backup
	assert(DM.can_join(c,0) or DM.can_join(c,1) or DM.can_join(c,2))
	var index := 0
	while not DM.can_join(c,index):
		index += 1
	var before := int(c["elo"])
	var old_matches := int(c["matches"])
	var initial := Attr.remaining_practice(c)
	assert(DM.join(c,index,"AK-47","SPRAY"))
	assert(not DM.join(c,index,"AK-47","SPRAY"))
	assert(not DM.change_loadout(c,"AWP","SPRAY"))
	var total_before := float(Attr.ensure(c)["attributes"]["spray"])
	for i in range(10):
		assert(DM.train_step(c))
		var stamp := DM.stamp(c)
		DM.advance(c,stamp,3)
		Calendar.state(c)["minute"] += 3
		for server in s["servers"]:
			assert(server["rows"].size()<=20)
	var result := DM.finish(c)
	assert(result["minutes"]==30 and result["energy"]==10)
	assert(int(Calendar.state(c)["energy"])==90)
	assert(float(Form.ensure(c)["fatigue"])>=8.0-0.01)
	assert(int(c["elo"])==before and int(c["matches"])==old_matches)
	assert(Attr.remaining_practice(c)<initial)
	assert(float(Attr.ensure(c)["attributes"]["spray"])>total_before)
	assert(s["session"].is_empty() and not s["history"].is_empty())
	assert(DM.records(c).size()>0)
	assert(DM.finish(c).is_empty() and s["history"].size()==1)
	var restored := Schema.normalize(JSON.parse_string(JSON.stringify(c)))
	DM.recover(restored)
	assert(DM.tier(restored)=="PREMIUM" and DM.records(restored).size()==DM.records(c).size())
	assert(DM.state(restored)["history"].size()==1)
	Calendar.state(restored)["energy"] = 0
	assert(DM.reason(restored)=="ENERGY")
	Calendar.state(restored)["energy"] = 100
	Form.ensure(restored)["fatigue"] = 60.0
	assert(DM.reason(restored)=="FATIGUE")
	# DM uses the shared practice cap. No learning after the daily budget.
	var limit := Attr.progress_state(Attr.ensure(c))
	limit["used"] = Attr.DAILY_PRACTICE_LIMIT
	var old_attr := float(Attr.ensure(c)["attributes"]["aim"])
	assert(Attr.practice_dm(c,["aim"],1.0).is_empty())
	assert(is_equal_approx(float(Attr.ensure(c)["attributes"]["aim"]),old_attr))
	var rng := RandomNumberGenerator.new()
	rng.seed = 123
	var wins := 0
	for i in range(10000):
		wins += int(rng.randf()<DM.hit_chance(85.0,35.0))
	assert(wins>8800 and wins<9500)
	var peak := 0
	var night := 0
	for i in range(3):
		peak += DM.target_load(i,20*60)
		night += DM.target_load(i,4*60)
	assert(peak>night)
	# Independent windows: a weaker recent AWP result must not disappear behind
	# an old absolute rifle PB. A player appears only once per filtered board.
	var probe := Data.fresh_career()
	probe["day"] = 40
	var sample := {"id":"probe","name":"Probe","elo":650,"weapon":"AK-47","sample_k":100,"sample_d":20,"sample_hs":60}
	DM._score(probe,sample,0,10*1440-1)
	sample["weapon"] = "AWP"
	sample["sample_k"] = 60
	DM._score(probe,sample,1,39*1440+15)
	assert(DM.records(probe).size()==1 and DM.records(probe)[0]["k"]==100)
	assert(DM.records(probe,"INFERNO","AWP",7,RulesForTest.level(650)).size()==1)
	assert(DM.records(probe,"INFERNO","AWP",7)[0]["k"]==60)
	assert(DM.records(probe,"MIRAGE","AK-47",7).is_empty())
	var roundtrip := Schema.normalize(JSON.parse_string(JSON.stringify(probe)))
	assert(DM.records(roundtrip,"INFERNO","AWP",7).size()==1)
	print("PASS: scoped and recent records")
	var npc: Dictionary = c["faceit_players"][0]
	var before_fatigue := float(Form.ensure(npc)["fatigue"])
	var practice_before := DM.npc_minutes(npc,int(c["day"]))
	DM._npc_load(npc,"AK-47","SPRAY",int(c["day"]),15,10)
	assert(float(Form.ensure(npc)["fatigue"])>=before_fatigue)
	assert(DM.npc_minutes(npc,int(c["day"]))==mini(DM.NPC_DM_LIMIT,practice_before+15))
	assert(DM.personal(c)["sessions"]==1 and DM.personal(c)["minutes"]==30)
	assert(DM.personal(restored)["sessions"]==1)
	var npc_probe := {"id":"dm_test_npc","name":"DM Test","skill":35.0,"elo":650}
	var data := Attr.ensure(npc_probe)
	for key in Attr.MECHANICS:
		data["attributes"][key] = 25.0
	var old_spray := float(data["attributes"]["spray"])
	DM._npc_load(npc_probe,"AK-47","SPRAY",2,15,10)
	assert(float(data["attributes"]["spray"])>old_spray)
	assert(float(data["attributes"]["movement"])==25.0)
	DM._npc_load(npc_probe,"AK-47","SPRAY",2,90,10)
	var capped := float(data["attributes"]["spray"])
	DM._npc_load(npc_probe,"AK-47","SPRAY",2,15,10)
	assert(is_equal_approx(float(data["attributes"]["spray"]),capped))
	assert(DM.npc_minutes(npc_probe,2)==DM.NPC_DM_LIMIT and DM.npc_minutes(npc_probe,3)==0)
	print("PASS: NPC load and persistent personal totals")
	print("PASS: cap=20, unique NPCs, shared presence, reserve slots, balance, 30 min K/D=",result["k"],"/",result["d"],", energy=90, gain=",result["gain"],", records=",DM.records(c).size(),", 85 vs 35 OVR duel wins=",wins,"/10000; evening/night target=",peak,"/",night)
	quit()
