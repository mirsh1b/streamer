extends SceneTree
const Service=preload("res://scripts/darknet_service.gd")
const Trade=preload("res://scripts/darknet_trade.gd")
const Accounts=preload("res://scripts/faceit_accounts.gd")
func _persist(_c: Dictionary)->bool: return true
func _reject(_c: Dictionary)->bool: return false
func fixture()->Dictionary:
	var c: Dictionary={"day":1,"player_name":"QA_customer","elo":650,"matches":0,"skill":35.0,"pro_career":{"balance":200,"contract":{}},"faceit_players":[],"skin_market":{"npc":{}}}
	for i in range(1300,1400):
		var id:="npc_%04d"%i
		c["faceit_players"].append({"id":id,"name":"fictional_%d"%i,"elo":700,"skill":85.0,"matches":0,"history":[],"career_life":{"club":""}})
		c["skin_market"]["npc"][id]={"balance":100,"reserve":0,"style":"GRINDER"}
	Accounts.state(c)
	Service.state(c)
	Trade.state(c)
	return c
func _initialize()->void:
	var c:=fixture()
	var uid:=Trade.slot_uid(c,"you","main")
	var initial:=JSON.stringify(c)
	assert(not Service.customer_action(c,"post",uid,750,_reject))
	assert(JSON.stringify(c)==initial)
	assert(Service.customer_action(c,"post",uid,750,_persist))
	assert(c["pro_career"]["balance"]==197)
	assert(not Service.customer_action(c,"post",uid,750,_persist))
	assert(not Trade.publish(c,"you",uid,500,1,true))
	var offer:=Service.customer_order(c)
	var executor:=""
	for p in c["faceit_players"]:
		if Service.worker_allowed(c,p,1):
			executor=str(p["id"])
			break
	assert(not executor.is_empty())
	assert(Service.accept_npc(c,offer,executor,1))
	assert(c["pro_career"]["balance"]==197)
	assert(not Accounts.has_account(c))
	var active:=Service.customer_order(c)
	var record:=Accounts.alias_record(c,str(active["slot"]))
	assert(record["locked"] and record["account_uid"]==uid)
	for i in range(4):
		record["elo"]+=25
		record["matches"]+=1
		Service.record_npc_match(c,record,"fixture_"+str(i),25,1)
		Service.record_npc_match(c,record,"fixture_"+str(i),25,1)
	active["risk_seen"]=4
	assert(active["completed_maps"]==4 and Service.npc_progress(c,active,1)=="READY")
	c=JSON.parse_string(JSON.stringify(c))
	assert(Service.close_npc(c,executor,1))
	assert(Trade.slot_uid(c,"you","main")==uid and c["elo"]==750 and c["matches"]==4)
	assert(c["skill"]==35.0 and Trade.person(c,executor)["elo"]==700)
	assert(c["skin_market"]["npc"][executor]["balance"]==102)
	assert(c["pro_career"]["balance"]==197 and Service.state(c)["npc_fees"]==1)
	assert(not Service.close_npc(c,executor,1))
	assert(Service.customer_order(c).is_empty())
	# A funded NPC order is not charged twice when the hero accepts it.
	c=fixture()
	var client:="npc_1300"
	var npc_uid:=Trade.slot_uid(c,client,client)
	assert(Service.post(c,{"id":"npc_test","client":client,"uid":npc_uid,"start":700,"target":800,"price":3,"term":21,"kind":"BOOST"},1))
	assert(c["skin_market"]["npc"][client]["balance"]==97)
	assert(Service.offers(c).size()==1)
	assert(Service.action(c,"accept","npc_test",_persist))
	assert(c["skin_market"]["npc"][client]["balance"]==97)
	assert(Service.state(c)["posted"].is_empty())
	assert(Service.action(c,"cancel","",_persist))
	assert(c["skin_market"]["npc"][client]["balance"]==100)
	assert(Trade.slot_uid(c,client,client)==npc_uid)
	c=fixture()
	uid=Trade.slot_uid(c,"you","main")
	assert(Service.customer_action(c,"post",uid,750,_persist))
	assert(Service.customer_action(c,"cancel","",0,_persist))
	assert(c["pro_career"]["balance"]==200)
	assert(Service.customer_order(c).is_empty())
	print("PASS: hero orders, escrow rollback, NPC acceptance, account return to original slot, real settlement hook, no double debit, pending refund")
	quit()
