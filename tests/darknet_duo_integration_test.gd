extends SceneTree
const Data=preload("res://scripts/game_data.gd")
const World=preload("res://scripts/faceit_world.gd")
const Accounts=preload("res://scripts/faceit_accounts.gd")
const Trade=preload("res://scripts/darknet_trade.gd")
const Service=preload("res://scripts/darknet_service.gd")
const Finance=preload("res://scripts/skin_market.gd")
const Wallet=preload("res://scripts/faceit_registration.gd")
const Duo=preload("res://scripts/darknet_duo.gd")
const Activity=preload("res://scripts/npc_activity.gd")
const Live=preload("res://scripts/live_faceit.gd")
const Queue=preload("res://scripts/shared_faceit_queue.gd")
const Mod=preload("res://scripts/faceit_moderation.gd")
const Parties=preload("res://scripts/npc_parties.gd")
func _initialize()->void: call_deferred("_run")
func _run()->void:
	var c:=Data.fresh_career()
	c["player_name"]="NPC Duo QA"
	World.ensure_world(c)
	Finance.bootstrap(c,1)
	var client: Dictionary={}
	var workers: Array=[]
	for p in c["faceit_players"]:
		var id:=str(p["id"])
		if not Trade.eligible(c,id,1) or not Accounts.aliases_for(c,id).is_empty() or Wallet.wallet(c,id).is_empty() or not Service.worker_tier(c,p).is_empty(): continue
		Wallet.wallet(c,id)["balance"]=500
		if client.is_empty():
			client=p
			continue
		p["skill"]=85.0
		p["elo"]=2200
		p["condition"]["fatigue"]=0.0
		p.erase("npc_activity")
		workers.append(p)
		if workers.size()>=80: break
	assert(not client.is_empty() and workers.size()>=2)
	var day:=1
	var minute:=1140
	var a: Dictionary={}
	var h: Dictionary={}
	# Fixture chooses an actual pair that can play on the same day and time.
	for d in range(1,15):
		for at in [960,1080,1140,1200,1320]:
			var available:=workers.filter(func(p):return Service.worker_allowed(c,p,d) and Activity.can_play(c,p,d,at))
			if available.size()>=2:
				day=d
				minute=at
				a=available[0]
				h=available[1]
				break
		if not a.is_empty(): break
	assert(not a.is_empty() and not h.is_empty())
	c["day"]=day
	c["calendar"]={"minute":minute}
	var owner:=str(client["id"])
	var lead:=str(a["id"])
	var helper:=str(h["id"])
	Wallet.wallet(c,owner)["balance"]=10000
	client["elo"]=2150
	client["condition"]["fatigue"]=0.0
	a["career_life"]["social_bonds"]={helper:{"status":"FRIEND","trust":95,"tension":0}}
	h["career_life"]["social_bonds"]={lead:{"status":"FRIEND","trust":95,"tension":0}}
	var uid:=Trade.slot_uid(c,owner,owner)
	var offer: Dictionary={"id":"","client":owner,"uid":uid,"start":2150,"target":2350,"price":Service.price(2150,2350),"term":21,"kind":"BOOST"}
	var advertised:=Service.public_worker(c,a,int(a["elo"]))
	var terms:=Service.Policy.contract_terms(Service.order_base(offer),int(advertised["tariff"]),offer,day,false)
	assert(not terms.is_empty())
	var found:=false
	for n in range(1000):
		offer["id"]="duo_qa_"+str(n)
		if Service.choose_helper(c,offer,lead,day,[{"id":helper}],int(terms["quote"]))==helper:
			found=true
			break
	assert(found,"Autonomous selection must be able to find a willing friend")
	var old_cash:=int(Wallet.wallet(c,owner)["balance"])
	var lead_cash:=int(Wallet.wallet(c,lead)["balance"])
	var helper_cash:=int(Wallet.wallet(c,helper)["balance"])
	assert(Service.post(c,offer,day))
	offer=Service.state(c)["posted"][offer["id"]].duplicate(true)
	assert(Service.accept_npc(c,offer,lead,day,helper))
	var contract: Dictionary=Service.state(c)["npc_active"][lead]
	var slot:=str(contract["slot"])
	assert(Service.state(c)["npc_helpers"][helper]==lead)
	assert(contract["helper_uid"]==Service.helper_account(c,helper,str(contract["helper_account"]))["uid"])
	assert(Service._partner_valid(c,contract))
	var full:=Service.duo_payment(contract,Service.Terms.distance(contract),true)
	assert(int(full["lead"])+int(full["helper"])+int(full["fee"])+int(full["refund"])==int(contract["escrow"]))
	var banned:=Service.duo_payment(contract,0,false,true)
	assert(banned["lead"]==0 and banned["helper"]==0 and banned["refund"]==contract["escrow"])
	var partial:=Service.duo_payment(contract,50,false)
	assert(int(partial["lead"])+int(partial["helper"])+int(partial["fee"])+int(partial["refund"])==int(contract["escrow"]))
	assert(not Trade.eligible(c,helper,day))
	assert(Trade.find(c,owner,uid).is_empty())
	assert(Trade.find(c,lead,uid)["locked"])
	assert(int(Wallet.wallet(c,owner)["balance"])==old_cash-int(contract["escrow"]))
	assert(not Service.accept_npc(c,offer,lead,day,helper))
	assert(Accounts.background_profile(c,h,day,Accounts.aliases_by_owner(c))["id"]==helper)
	var record:=Accounts.alias_record(c,slot)
	Service.record_npc_match(c,record,"wrong",25,day,{"scoreboard":[{"id":slot,"team":0},{"id":helper,"team":1}],"lobby":{"party_groups":[[slot,helper]]}})
	assert(contract["completed_maps"]==0)
	# Exercise the same shared queue and LIVE lobby builder as the game.
	var live:=Live.new()
	var game: Dictionary={}
	var bystanders: Array=[]
	for p in c["faceit_players"]:
		var id:=str(p["id"])
		if id in [owner,lead,helper] or Mod.banned(c,id,day) or not Activity.can_play(c,p,day,minute): continue
		if World.potential_account_buyer(p): continue
		bystanders.append(p)
		if bystanders.size()>=48: break
	assert(bystanders.size()>=10)
	var now:=Queue.stamp(day,minute)
	for attempt in range(8):
		var q:=Queue.state(c)
		q["entries"]={}
		q["cooldown"]={}
		q["tick"]=floori(float(now)/Queue.STEP)
		for p in bystanders+[a,h]:
			q["entries"][str(p["id"])]={"since":now,"until":now+40}
		live.state(c)["last_spawn"]=-1
		live.ensure(c,day,floori(float(minute)/60.0),[],minute)
		for item in live.state(c)["active"]:
			for group in item["lobby"].get("party_groups",[]):
				if slot in group and helper in group: game=item
		if not game.is_empty(): break
		# Declined offers are real; retry the test's queue fixture, not Elo.
		live.state(c)["active"].clear()
	assert(not game.is_empty(),"Shared LIVE queue must place both workers in one party")
	var engine:=live.engine(game)
	while not engine.finished: engine.play_round()
	var result: Dictionary=engine.result
	assert(Duo.played(result,slot,helper) and result["rounds"].size()>=13)
	assert(World.settle_live(c,result,day,minute+60))
	assert(int(contract["completed_maps"])==1)
	assert(int(record["matches"])==int(contract["start_matches"])+1)
	assert(int(a["elo"])==2200,"Lead's personal account is untouched")
	var helper_elo:=int(h["elo"])
	var before_close_elo:=int(record["elo"])
	# Skip only the random moderation draw in this deterministic regression.
	contract["risk_seen"]=contract["completed_maps"]
	live.state(c)["active"].clear()
	c=JSON.parse_string(JSON.stringify(c))
	assert(Service.close_npc(c,lead,day,true))
	assert(Trade.find(c,owner,uid)["data"]["elo"]==before_close_elo)
	assert(Trade.find(c,lead,uid).is_empty())
	assert(Trade.person(c,helper)["elo"]==helper_elo)
	assert(Service.state(c)["npc_helpers"].is_empty())
	assert(not Service.close_npc(c,lead,day,true))
	var history: Dictionary=Service.state(c)["npc_history"][0]
	assert(int(history["executor_paid"])+int(history["helper_paid"])+int(history["fee"])+int(history["refund"])==int(contract["escrow"]))
	assert(int(Wallet.wallet(c,owner)["balance"])+int(Wallet.wallet(c,lead)["balance"])+int(Wallet.wallet(c,helper)["balance"])+int(history["fee"])==old_cash+lead_cash+helper_cash)
	print("PASS: autonomous NPC partner, escrow, actual LIVE party and match engine, account isolation, reload/return and conserved settlement")
	quit()
