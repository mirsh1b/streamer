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
		# Fixture for target settlement; real maps are covered in the career audit.
		c["elo"]=job["target"]
		c["matches"]=3
		c=JSON.parse_string(JSON.stringify(c))
		assert(Service.progress(c)["status"]=="READY")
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
	c["day"]=23
	assert(Service.progress(c)["status"]=="EXPIRED")
	assert(not Clock.reason(c,"FACEIT").is_empty())
	assert(Service.action(c,"cancel","",_persist))
	assert(c["skin_market"]["npc"][client]["balance"]==cash)
	assert(Service.state(c)["completed"]==2 and Service.state(c)["cancelled"]==1)
	print("PASS: boost/deboost escrow, no double claim, account return, lock, expired refund, save/reload and failed-save rollback")
	quit()
