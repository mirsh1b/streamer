extends SceneTree
const Service=preload("res://scripts/darknet_service.gd")
const Trade=preload("res://scripts/darknet_trade.gd")
const Accounts=preload("res://scripts/faceit_accounts.gd")
const Moderation=preload("res://scripts/faceit_moderation.gd")
const Batch=preload("res://scripts/npc_match_batch.gd")
const Simulator=preload("res://scripts/match_simulator.gd")
func _initialize()->void:
	var c: Dictionary={"day":1,"player_name":"QA","elo":650,"matches":0,"skill":34.0,"pro_career":{"balance":0,"contract":{}},"faceit_players":[],"skin_market":{"npc":{}},"living_world":{"clubs":{"TEST1":{"tier":"T1"},"TEST2":{"tier":"T2"},"TEST3":{"tier":"T3"}}}}
	for i in range(1200,1300):
		var id:="npc_%04d"%i
		c["faceit_players"].append({"id":id,"name":"fictional_%d"%i,"elo":3000+i%100 if i<1250 else 650+i%100,"matches":10,"history":[],"skill":50.0,"career_life":{"club":""}})
		c["skin_market"]["npc"][id]={"balance":500,"reserve":100}
	Accounts.state(c)
	var worker: Dictionary=c["faceit_players"][0]
	var worker_id: String=worker["id"]
	var rates := {}
	for club in ["","TEST1","TEST2","TEST3"]:
		worker["career_life"]["club"]=club
		c["skin_market"]["npc"][worker_id]["balance"]=150
		var count:=0
		for day in range(1,7001,7): count+=int(Service.worker_allowed(c,worker,day))
		rates[club]=count
	assert(rates["TEST1"]==0 and rates["TEST2"]<rates["TEST3"] and rates["TEST3"]<rates[""])
	worker["career_life"]["club"]=""
	c["skin_market"]["npc"][worker_id]["balance"]=500
	# Use an actual generated offer and a worker eligible on that day.
	var jobs:=Service.offers(c)
	assert(not jobs.is_empty())
	var job: Dictionary=jobs[0]
	var client: String=job["client"]
	for p in c["faceit_players"]:
		if p["id"]!=client and int(p["elo"])>=2500 and Service.worker_allowed(c,p,1): worker=p; break
	worker_id=worker["id"]
	assert(Service.worker_allowed(c,worker,1))
	c["pro_career"]["contract"]={"tier":"T1"}
	assert(not Service.accept(c,job["id"]))
	c["pro_career"]["contract"]={}
	worker["career_life"]["club"]="TEST1"
	assert(not Service.accept_npc(c,job,worker_id,1))
	worker["career_life"]["club"]=""
	var before: int=c["skin_market"]["npc"][client]["balance"]
	var worker_before: int=c["skin_market"]["npc"][worker_id]["balance"]
	assert(Service.accept_npc(c,job,worker_id,1))
	var active: Dictionary=Service.state(c)["npc_active"][worker_id]
	var slot: String=active["slot"]
	var uid: String=active["uid"]
	assert(Trade.inventory(c,client).is_empty() and not Trade.eligible(c,client,1))
	assert(Trade.find(c,worker_id,uid)["locked"] and not Trade.publish(c,worker_id,uid,100,1))
	assert(c["skin_market"]["npc"][client]["balance"]==before-int(active["escrow"]))
	assert(int(active["escrow"])<=int(job["price"]))
	assert(not Service.accept(c,job["id"]))
	assert(Accounts.background_profile(c,worker,1,Accounts.aliases_by_owner(c))["id"]==slot)
	# Actual engine input retains the loan flag across the batch snapshot.
	var profile:=Accounts.npc_profile(c,slot)
	var group: Array=[profile]
	for p in c["faceit_players"]:
		if p["id"]!=worker_id and p["id"]!=client and group.size()<10: group.append(p)
	var batch:=Batch.job(group.slice(0,5),group.slice(5,10),"MIRAGE",12345)
	assert(not batch["lobby"]["ours"][0].has("darknet_deboost"))
	var match_result:=Simulator.new().simulate_match({},"MIRAGE",12345,batch["lobby"])
	assert(match_result["scoreboard"].size()==10 and match_result["rounds"].size()>0)
	# Settlement fixture: target reached, real simulation settlement exercised separately.
	var record:=Accounts.alias_record(c,slot)
	record["elo"]=job["target"]
	record["matches"]=int(active["start_matches"])+2
	assert(Service.npc_progress(c,active,1)=="ACTIVE")
	var delta:=int(job["target"])-int(job["start"])
	for i in range(2):
		var step:=int(delta/2) if i==0 else delta-int(delta/2)
		Service.record_npc_match(c,record,"fixture_%d"%i,step,1)
		Service.record_npc_match(c,record,"fixture_%d"%i,step,1)
	assert(int(active["completed_maps"])==2)
	active["risk_seen"]=2
	assert(Service.npc_progress(c,active,1)=="READY")
	assert(Accounts.npc_profile(c,slot).is_empty())
	c=JSON.parse_string(JSON.stringify(c))
	assert(Service.close_npc(c,worker_id,1))
	assert(not Service.close_npc(c,worker_id,1))
	assert(Trade.find(c,client,uid)["data"]["elo"]==job["target"])
	assert(c["skin_market"]["npc"][worker_id]["balance"]==worker_before+int(active["escrow"])-Service.Terms.fee(int(active["escrow"]),int(active.get("tariff_version",1))))
	assert(Service.state(c)["npc_completed"]==1 and Service.rating(Service.state(c),worker_id)>50)
	# New contract then promote executor: no borrowed map after T1 promotion, refund.
	jobs=Service.offers(c)
	assert(not jobs.is_empty())
	job=jobs[0]
	client=job["client"]
	before=int(c["skin_market"]["npc"][client]["balance"])
	assert(Service.accept_npc(c,job,worker_id,1))
	active=Service.state(c)["npc_active"][worker_id]
	Trade.person(c,worker_id)["career_life"]["club"]="TEST1"
	assert(Accounts.npc_profile(c,str(active["slot"])).is_empty())
	assert(Service.npc_progress(c,active,1)=="INELIGIBLE")
	assert(Service.close_npc(c,worker_id,1))
	assert(c["skin_market"]["npc"][client]["balance"]==before)
	assert(Service.state(c)["npc_failed"]==1)
	# A genuine account resale: bought for 100, resold for 150 minus fee.
	var seller: String=c["faceit_players"][90]["id"]
	var buyer: String=c["faceit_players"][91]["id"]
	var next_buyer: String=c["faceit_players"][92]["id"]
	Trade.person(c,seller)["elo"]=1500 # Eligible account under the new price ceiling.
	uid=Trade.slot_uid(c,seller,seller)
	assert(Trade.publish(c,seller,uid,100,1))
	assert(Trade.purchase(c,buyer,uid,1))
	assert(Trade.publish(c,buyer,uid,150,2))
	assert(Trade.purchase(c,next_buyer,uid,2))
	# Commission is rounded down to whole dollars: floor(150*5/100)=7.
	# Assert both the actual money transfer and its historical cost basis.
	assert(Trade.fee(150)==7)
	assert(Trade.state(c)["resale_profit"][buyer]==43)
	var trade_state:=Trade.state(c)
	var last_sale: Dictionary=trade_state["history"][str(trade_state["serial"])]
	assert(int(last_sale["fee"])==7 and int(last_sale["resale_profit"])==43)
	assert(trade_state["cost_basis"][uid]=={"owner":next_buyer,"price":150})
	print("PASS NPC contract escrow/return/reputation, real batch input, T1 promotion/refund, resale margin. Weekly eligibility: ",rates)
	quit()
