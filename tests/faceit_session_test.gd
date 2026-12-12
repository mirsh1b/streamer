extends SceneTree

const Accounts = preload("res://scripts/faceit_accounts.gd")

var saved: Dictionary = {}

func _persist(c: Dictionary) -> bool:
	saved = JSON.parse_string(JSON.stringify(c))
	return true

func _reject(_c: Dictionary) -> bool:
	return false

func _initialize() -> void:
	var c := {"player_name":"Player", "day":12, "elo":2350, "matches":64, "wins":40, "skill":77.0, "pro_career":{"balance":200, "contract":{"tag":"TEST"}}, "faceit_players":[], "faceit_social":{"friends":["friend_A"],"dm_threads":{"friend_A":[{"text":"private"}]}}, "faceit_season":{"number":1,"own_start":2100}, "legacy_last_match":{"source":"legacy_A"}, "faceit_history":[{"kills":20}]}
	Accounts.state(c)
	var original := JSON.stringify(c)
	assert(Accounts.transition(c,"create","Alt_One","",_reject)=="SAVE_FAILED")
	assert(JSON.stringify(c)==original)
	assert(Accounts.transition(c,"create","Alt_One","",_persist)=="OK")
	assert(c["pro_career"]["balance"]==100 and c["elo"]==650)
	assert(c["faceit_social"]["friends"].is_empty() and c["legacy_last_match"].is_empty())
	assert(Accounts.active_id(saved)=="alt_1")
	c["elo"]=880
	c["matches"]=5
	c["faceit_social"]["friends"]=["friend_B"]
	c["faceit_history"]=[{"kills":5}]
	assert(Accounts.set_local_pin(c,"","1234"))
	assert(Accounts.transition(c,"create","Alt_Two","",_persist)=="OK")
	assert(c["pro_career"]["balance"]==0 and c["elo"]==650)
	assert(Accounts.transition(c,"switch","main","",_persist)=="OK")
	assert(c["elo"]==2350 and c["matches"]==64)
	assert(c["faceit_social"]["friends"]==["friend_A"])
	assert(c["faceit_social"]["dm_threads"]["friend_A"][0]["text"]=="private")
	assert(c["legacy_last_match"]["source"]=="legacy_A")
	assert(c["faceit_season"]["own_start"]==2100)
	assert(c["skill"]==77.0 and c["pro_career"]["contract"]["tag"]=="TEST")
	var five: Dictionary = JSON.parse_string(JSON.stringify(c))
	five.pro_career.balance = 500
	assert(Accounts.LIMIT==5)
	for key in five.faceit_accounts.own: five.faceit_accounts.own[key].erase("picker_slot")
	assert(Accounts.picker_slots(five)==["main","alt_1","alt_2","",""])
	assert(Accounts.transition(five,"create","Occupied","",_persist,2)=="REJECTED")
	assert(Accounts.transition(five,"create","Fifth","",_reject,5)=="SAVE_FAILED")
	assert(Accounts.transition(five,"create","Fifth","",_persist,5)=="OK")
	assert(Accounts.transition(five,"create","Fourth","",_persist,4)=="OK")
	five=JSON.parse_string(JSON.stringify(five))
	assert(Accounts.picker_slots(five)==["main","alt_1","alt_2","alt_4","alt_3"])
	assert(Accounts.transition(five,"create","Sixth","",_persist)=="REJECTED")
	assert(five.pro_career.balance==300)
	assert(Accounts.transition(five,"delete","alt_2","",_persist)=="OK")
	assert(Accounts.transition(five,"create","Reuse","",_persist,3)=="OK")
	assert(Accounts.picker_slots(five)==["main","alt_1","alt_5","alt_4","alt_3"])
	assert(five.pro_career.balance==200 and Accounts.active_id(five)=="alt_5")
	var before := JSON.stringify(c)
	assert(Accounts.transition(c,"switch","alt_1","9999",_persist)=="REJECTED")
	assert(JSON.stringify(c)==before)
	assert(not Accounts.switch(c,"alt_1"))
	assert(Accounts.transition(c,"switch","alt_1","1234",_reject)=="SAVE_FAILED")
	assert(JSON.stringify(c)==before)
	for phase in ["SEARCHING","OFFER","PLAYING"]:
		c["shared_faceit_queue"]={"human":{"phase":phase}}
		assert(Accounts.transition(c,"switch","alt_1","1234",_persist)=="BUSY")
		assert(not Accounts.sign_in(c,"alt_1","1234"))
		Accounts.sign_out(c)
		assert(Accounts.signed_in(c))
	c["shared_faceit_queue"]={}
	assert(Accounts.transition(c,"switch","alt_1","1234",_persist)=="OK")
	assert(c["elo"]==880 and c["matches"]==5 and c["faceit_social"]["friends"]==["friend_B"])
	assert(not Accounts.matches_session(c,{"ours":[{"id":"you","account_id":"main"}]}))
	assert(Accounts.matches_session(c,{"ours":[{"id":"you","account_id":"alt_1"}]}))
	for i in range(100):
		assert(Accounts.transition(c,"switch","main","",_persist)=="OK")
		assert(c["elo"]==2350 and c["faceit_history"][0]["kills"]==20)
		assert(Accounts.transition(c,"switch","alt_2","",_persist)=="OK")
		assert(c["elo"]==650 and c["faceit_history"].is_empty())
		assert(Accounts.transition(c,"switch","alt_1","1234",_persist)=="OK")
		assert(c["elo"]==880 and c["faceit_history"][0]["kills"]==5)
		c=JSON.parse_string(JSON.stringify(saved))
		c["faceit_accounts"].erase("account_schema_v4")
		assert(Accounts.active_id(c)=="alt_1")
	assert(Accounts.transition(c,"logout","","",_persist)=="OK")
	assert(not Accounts.signed_in(c) and not Accounts.signed_in(saved))
	assert(Accounts.transition(c,"switch","alt_1","1234",_persist)=="OK")
	assert(c["pro_career"]["balance"]==0 and c["faceit_accounts"]["paid_registrations"]==2)
	print("PASS: 300 switches, 100 JSON reloads, isolated profile fields, PIN, busy queue, transactional save failure, stale lobby and unchanged career budget")
	quit()
