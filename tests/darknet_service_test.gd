extends SceneTree
const Service=preload("res://scripts/darknet_service.gd")
const Trade=preload("res://scripts/darknet_trade.gd")
const Accounts=preload("res://scripts/faceit_accounts.gd")
const Clock=preload("res://scripts/career_calendar.gd")
func _persist(_c: Dictionary)->bool: return true
func _reject(_c: Dictionary)->bool: return false
func _initialize()->void:
	var c: Dictionary={"day":1,"player_name":"QA","elo":650,"matches":0,"wins":0,"losses":0,"pro_career":{"balance":0},"faceit_players":[],"skin_market":{"npc":{}}}
	for i in range(1200,1300):
		var id:="npc_%04d"%i
		c["faceit_players"].append({"id":id,"name":"fictional_%d"%i,"elo":650+i%100,"matches":0,"history":[],"skill":35.0,"career_life":{"club":""}})
		c["skin_market"]["npc"][id]={"balance":500,"reserve":100}
	Accounts.state(c)
	var jobs:=Service.offers(c)
	assert(not jobs.is_empty())
	for kind in ["BOOST","DEBOOST"]:
		jobs=Service.offers(c).filter(func(j):return j["kind"]==kind)
		assert(not jobs.is_empty())
		var job: Dictionary=jobs[0]
		var client: String=job["client"]
		var uid: String=job["uid"]
		var cash: int=c["skin_market"]["npc"][client]["balance"]
		var before:=JSON.stringify(c)
		assert(not Service.action(c,"accept",job["id"],_reject))
		assert(JSON.stringify(c)==before)
		assert(Service.action(c,"accept",job["id"],_persist))
		assert(c["skin_market"]["npc"][client]["balance"]==cash-int(job["price"]))
		assert(Trade.inventory(c,client).is_empty())
		assert(Trade.find(c,"you",uid)["locked"])
		assert(not Trade.publish(c,"you",uid,1,1,true))
		assert(not Service.action(c,"claim","",_persist))
		assert(not Service.action(c,"accept",job["id"],_persist))
		assert(not Accounts.set_local_pin(c,"","1234"))
		assert(not Accounts.set_avatar(c,0))
		# Changing raw Elo without a settled ranked result cannot earn money.
		var delta:=int(job["target"])-int(job["start"])
		var initial_maps:=int(c["matches"])
		c["elo"]=job["target"]
		c["matches"]=initial_maps+3
		assert(Service.progress(c)["status"]=="ACTIVE")
		c["elo"]=job["start"]
		c["matches"]=initial_maps
		# Explicit settlement fixtures, real games are covered by career audit.
		for i in range(3):
			var step:=int(delta/3) if i<2 else delta-2*int(delta/3)
			c["elo"]+=step
			c["matches"]+=1
			Service.record_match(c,{"profile_match_id":str(i+1),"elo_delta":step})
			Service.record_match(c,{"profile_match_id":str(i+1),"elo_delta":step})
		c=JSON.parse_string(JSON.stringify(c))
		assert(Service.progress(c)["status"]=="READY")
		assert(Service.progress(c)["maps"]==3)
		assert(not Clock.reason(c,"FACEIT").is_empty())
		var balance:=int(c["pro_career"]["balance"])
		assert(not Service.action(c,"claim","",_reject))
		assert(Service.action(c,"claim","",_persist))
		assert(c["pro_career"]["balance"]==balance+int(job["price"])-Trade.fee(int(job["price"])))
		assert(Trade.find(c,client,uid)["data"]["elo"]==job["target"])
		assert(Accounts.active_id(c)=="main" and c["elo"]==650)
		assert(not Service.action(c,"claim","",_persist))
	jobs=Service.offers(c)
	assert(not jobs.is_empty())
	var job: Dictionary=jobs[0]
	var client: String=job["client"]
	var cash: int=c["skin_market"]["npc"][client]["balance"]
	assert(Service.action(c,"accept",job["id"],_persist))
	c["day"]=int(Service.state(c)["active"]["deadline"])+1
	assert(Service.progress(c)["status"]=="EXPIRED")
	assert(not Clock.reason(c,"FACEIT").is_empty())
	assert(Service.action(c,"cancel","",_persist))
	assert(c["skin_market"]["npc"][client]["balance"]==cash)
	assert(Service.state(c)["completed"]==2 and Service.state(c)["cancelled"]==1)
	# Expired but completed before deadline: do not lose earned payout.
	jobs=Service.offers(c)
	assert(not jobs.is_empty())
	job=jobs[0]
	assert(Service.action(c,"accept",job["id"],_persist))
	var active: Dictionary=Service.state(c)["active"]
	var delta:=int(job["target"])-int(job["start"])
	for i in range(3):
		var step:=int(delta/3) if i<2 else delta-2*int(delta/3)
		c["elo"]+=step
		c["matches"]+=1
		Service.record_match(c,{"profile_match_id":"late_"+str(i),"elo_delta":step})
	c["day"]=int(active["deadline"])+1
	assert(Service.progress(c)["status"]=="READY")
	assert(Service.action(c,"claim","",_persist))
	print("PASS: boost/deboost escrow, no double claim, account return, lock, expired refund, save/reload and failed-save rollback")
	quit()
