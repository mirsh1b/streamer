extends SceneTree
const Membership = preload("res://scripts/dm_membership.gd")
const DM = preload("res://scripts/cybershoke.gd")
const Market = preload("res://scripts/skin_market.gd")
const Calendar = preload("res://scripts/career_calendar.gd")
const Data = preload("res://scripts/game_data.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var f := {"balance":30}
	assert(Membership.purchase(f,"PREMIUM",0,10))
	assert(Membership.wallet_cents(f)==2301 and int(f["dm_spent_cents"])==699)
	assert(Membership.paid(f,0)=="PREMIUM")
	assert(not Membership.purchase(f,"ELITE",1))
	assert(Membership.paid(f,Membership.TERM)=="FREE")
	assert(Membership.purchase(f,"ELITE",Membership.TERM))
	assert(Membership.wallet_cents(f)==802 and int(f["dm_spent_cents"])==2198)
	assert(int(f["balance"])+int(f["dm_spent_whole"])==30)
	assert(not Membership.purchase({"balance":6},"PREMIUM",0))
	assert(not Membership.purchase({"balance":100},"ELITE",0,90))
	var c := Data.fresh_career()
	c["day"]=5
	Calendar.state(c)["minute"]=600
	var deal := {"tag":"TEST","tier":"T1","start":5,"end":10}
	c["pro_career"]={"contract":deal,"balance":0}
	var s := DM.state(c)
	s["servers"][0]["rows"].resize(18)
	assert(DM.status(c)=="PRO" and DM.tier(c)=="FREE")
	assert(DM.can_join(c,0))
	s["servers"][0]["rows"].resize(20)
	assert(not DM.can_join(c,0))
	s["servers"][0]["rows"].resize(18)
	deal["tier"]="T2"
	assert(DM.status(c)=="FREE" and not DM.can_join(c,0))
	deal["tier"]="T1"
	c["day"]=10
	assert(DM.status(c)=="FREE" and not DM.can_join(c,0))
	# Daily integration: real wallets, recently observed DM minutes, no quota.
	var world := {"day":1,"faceit_players":[]}
	for i in range(120):
		world["faceit_players"].append({"id":"npc_dm_membership_%d"%i,"elo":1800,"career_life":{"club":""}})
	Market.bootstrap(world,1)
	var paid_count := 0
	var free_count := 0
	var elite_count := 0
	for day in range(2,121):
		world["day"]=day
		for npc in world["faceit_players"]:
			npc["dm_practice"]={"day":day-1,"minutes":60}
		Market.advance(world,day)
	for npc in world["faceit_players"]:
		var wallet := Market.finance(world,npc)
		var total := int(wallet.get("dm_spent_cents",0))
		assert(total==int(wallet.get("dm_spent_whole",0))*100-int(wallet.get("dm_credit_cents",0)))
		assert(int(wallet["balance"])>=0)
		if int(wallet.get("dm_purchases",0))>0: paid_count+=1
		var status := DM.npc_status(world,npc,(120-1)*1440)
		if status=="FREE": free_count+=1
		elif status=="ELITE": elite_count+=1
		assert(DM.npc_pass(world,npc,(120-1)*1440)==(status!="FREE"))
	assert(paid_count>0 and free_count>0 and elite_count>0)
	var copy: Dictionary=JSON.parse_string(JSON.stringify(world))
	assert(JSON.stringify(copy)==JSON.stringify(JSON.parse_string(JSON.stringify(world))))
	var snapshot := JSON.stringify(copy)
	Market.advance(copy,120)
	assert(JSON.stringify(copy)==snapshot)
	print("PASS: paid NPC memberships, exact cents, expiry, reserve and verified Tier 1. buyers=%d free=%d elite=%d"%[paid_count,free_count,elite_count])
	quit()
