extends SceneTree
# Focused six-month economy audit: real matches, actual NPC wallets, daily
# account market. Does not advance the full LIVE/social/club world minute by minute.
const Data=preload("res://scripts/game_data.gd")
const World=preload("res://scripts/faceit_world.gd")
const Accounts=preload("res://scripts/faceit_accounts.gd")
const Trade=preload("res://scripts/darknet_trade.gd")
const Service=preload("res://scripts/darknet_service.gd")
const Clock=preload("res://scripts/career_calendar.gd")
const SkinFinance=preload("res://scripts/skin_market.gd")
const Simulator=preload("res://scripts/match_simulator.gd")
const Roles=preload("res://scripts/role_system.gd")
const Progress=preload("res://scripts/career_progress.gd")
const Balance=preload("res://scripts/elo_balance.gd")
const Pro=preload("res://scripts/pro_career.gd")
const Moderation=preload("res://scripts/faceit_moderation.gd")
const Save=preload("res://scripts/save_manager.gd")
const Rules=preload("res://scripts/faceit_rules.gd")
const Activity=preload("res://scripts/npc_activity.gd")
const Batch=preload("res://scripts/npc_match_batch.gd")
const Parties=preload("res://scripts/npc_parties.gd")
const Duo=preload("res://scripts/darknet_duo.gd")
func _initialize()->void: call_deferred("_run")
func _persist(_c: Dictionary)->bool: return true
func _run()->void:
	var c:=Data.fresh_career()
	c["player_name"]="DarknetCareerQA"
	World.ensure_world(c)
	Pro.state(c)
	SkinFinance.bootstrap(c,1)
	Accounts.sign_in(c,"main")
	var days:=180
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty(): days=int(args[0])
	var played:=0
	var won:=0
	var accepted:=0
	var duo_maps:=0
	var customer_maps:=0
	var purchased:=0
	var customer_closed:=0
	var purchase_attempts:=0
	var duo_attempts:=0
	var initial_uid:=Trade.slot_uid(c,"you","main")
	var low_listings:=0
	var low_sales:=0
	var saver:=Save.new()
	saver.set("save_path","user://darknet_180_audit.json")
	for day in range(1,days+1):
		# Accelerated economy clock; normal intra-day energy and match gates.
		c["day"]=day
		var clock:=Clock.state(c)
		clock["minute"]=Clock.MORNING
		clock["training"]=0
		clock["matches"]=0
		clock["aim"]=0
		Clock.complete_sleep(c,480)
		SkinFinance.advance(c,day)
		Accounts.daily(c,day)
		Moderation.review(c,day)
		Trade.daily(c,day)
		Service.daily(c,day)
		var order:=Service.customer_order(c)
		if not order.is_empty() and not str(order.get("executor","")).is_empty():
			if _customer_map(c,order,day): customer_maps+=1
		elif order.is_empty() and purchased>customer_closed:
			customer_closed=purchased
			if Accounts.has_account(c): Accounts.sign_in(c,Accounts.active_id(c))
		if day%7==0:
			for lot in Trade.state(c)["listings"].values():
				var a:=Trade.find(c,str(lot["seller"]),str(lot["uid"]))
				if not a.is_empty() and int(a["data"]["elo"])<=750: low_listings+=1
			low_sales=0
			for deal in Trade.state(c)["history"].values():
				if int(deal["elo"])<=750: low_sales+=1
		if not Service.state(c)["active"].is_empty():
			var p:=Service.progress(c)
			if p["status"] in ["READY","EXPIRED","BANNED","INELIGIBLE"]:
				assert(Service.close(c,p["status"]=="READY"))
		if Service.state(c)["active"].is_empty() and Service.customer_order(c).is_empty() and customer_maps==0 and purchased==customer_closed and purchased<3 and int(c["pro_career"]["balance"])>=Service.price(int(c["elo"]),mini(5000,int(c["elo"])+75)):
			purchase_attempts+=1
			if Service.customer_action(c,"post",initial_uid,mini(5000,int(c["elo"])+75),_persist):
				purchased+=1
				print("CUSTOMER POST day=",day," balance=",c["pro_career"]["balance"])
		if Service.state(c)["active"].is_empty() and Service.customer_order(c).is_empty():
			var jobs:=Service.offers(c)
			var estimate:=Balance.skill_elo(float(c["skill"]))
			# Test boost before deboost so both sides of the feature are exercised.
			jobs.sort_custom(func(a,b):
				if a["kind"]!=b["kind"]: return a["kind"]=="BOOST"
				return (estimate-int(a["target"]) if a["kind"]=="BOOST" else int(a["target"])-estimate)>(estimate-int(b["target"]) if b["kind"]=="BOOST" else int(b["target"])-estimate))
			for job in jobs:
				if not Service.accept(c,str(job["id"])): continue
				accepted+=1
				print("ACCEPT day=",day," ",Service.state(c)["active"]["kind"]," ",c["elo"]," -> ",Service.state(c)["active"]["target"]," escrow=",Service.state(c)["active"]["escrow"])
				break
		# One normal match every other day; fixed seeds for the match engine.
		if day%2==1 and not Service.state(c)["active"].is_empty() and Clock.reason(c,"FACEIT").is_empty():
			clock["minute"]=1140
			var active: Dictionary=Service.state(c)["active"]
			var party: Array=[]
			if active["kind"]=="BOOST" and int(active["completed_maps"])==0 and str(active.get("helper","")).is_empty():
				for raw in Rules.social(c)["friends"].duplicate():
					var friend:=str(raw)
					if not Rules.available(c,friend,day,1140): continue
					duo_attempts+=1
					if Rules.request_party(c,friend,true,Trade.busy(c,Accounts.owner_id(friend)),false)=="PARTY INVITATION ACCEPTED" and Service.add_helper(c,friend):
						party=[friend]
						break
				if str(active.get("helper","")).is_empty():
					for candidate in Service.helper_candidates(c):
						duo_attempts+=1
						if Service.invite_helper(c,str(candidate)):
							party=[str(candidate)]
							break
			var helper:=str(active.get("helper_account",""))
			var party_ready:=helper.is_empty()
			if not helper.is_empty():
				# A teammate just invited above is already in the party; do not
				# immediately repeat the invitation and trigger its cooldown.
				if helper in party or (Rules.available(c,helper,day,1140) and Rules.request_party(c,helper,true,Trade.busy(c,Accounts.owner_id(helper)),false)=="PARTY INVITATION ACCEPTED"):
					party=[helper]
					party_ready=true
			var seed_value:=day*7919+71
			var lobby: Dictionary=World.make_lobby(c,party,"MIRAGE",seed_value,-1) if party_ready else {}
			if lobby.get("ours",[]).size()==5 and lobby.get("theirs",[]).size()==5 and Clock.begin(c,"FACEIT"):
				Roles.prepare(lobby,str(c.get("preferred_role","ENTRY")),false,"","MIRAGE")
				var result:=Simulator.new().simulate_match(c,"MIRAGE",seed_value,lobby)
				Progress.apply_faceit_result(c,lobby,result)
				played+=1
				if not party.is_empty(): duo_maps+=1
				won+=int(result["won"])
				var p:=Service.progress(c)
				if p["status"]=="READY":
					assert(Service.close(c,true))
					print("PAID day=",day," ",Service.state(c)["history"][0]["kind"]," $",Service.state(c)["history"][0]["paid"]," maps=",Service.state(c)["history"][0]["maps"])
		if day%30==0 or day==days:
			var s:=Service.state(c)
			var before: Dictionary=JSON.parse_string(JSON.stringify(s))
			assert(saver.call("save_career",c))
			var restored: Dictionary=saver.call("load_career")
			assert(not restored.is_empty())
			assert(JSON.stringify(restored["darknet_service"])==JSON.stringify(before), "Service save roundtrip mismatch")
			c=restored
			print("ECONOMY CHECKPOINT ",JSON.stringify({"day":day,"maps":played,"duo_maps":duo_maps,"duo_attempts":duo_attempts,"customer_orders":purchased,"customer_attempts":purchase_attempts,"customer_maps":customer_maps,"customer_closed":customer_closed,"wins":won,"accepted":accepted,"completed":s["completed"],"cancelled":s["cancelled"],"earned":s["earned"],"fees":s["fees"],"balance":c["pro_career"]["balance"],"active":not s["active"].is_empty(),"low_listing_weekly_observations":low_listings,"low_sales":low_sales}))
			await process_frame
	print("ECONOMY COMPLETE days=",days," maps=",played," earned=",Service.state(c)["earned"])
	saver.free()
	quit()

# Run the customer's rented account through the shipping NPC batch engine.
# No fabricated Elo, wallets, results, skill or social relationships.
func _customer_map(c: Dictionary,order: Dictionary,day: int) -> bool:
	var aliases:=Accounts.aliases_by_owner(c)
	var pool: Array=[]
	var lead: Dictionary={}
	for p in c["faceit_players"]:
		var id:=str(p["id"])
		if bool(p.get("faceit_no_account",false)) or Moderation.banned(c,id,day) or not Activity.can_play(c,p,day,1080,true): continue
		var view:=Accounts.background_profile(c,p,day,aliases)
		if view.is_empty(): continue
		if str(view["id"])==str(order["slot"]): lead=view
		pool.append(view)
	if lead.is_empty(): return false
	var group: Array=[lead]
	var helper:=str(order.get("helper_account",order.get("helper","")))
	if not helper.is_empty():
		var pair:=Duo.pair(pool.filter(func(p):return str(p["id"]) in [str(order["slot"]),helper]))
		if pair.is_empty(): return false
		group=pair
	var center:=int(lead["elo"])
	pool.sort_custom(func(a,b):return absi(int(a["elo"])-center)<absi(int(b["elo"])-center))
	for p in pool:
		if p in group or Duo.loan(p): continue
		group.append(p)
		if group.size()==10: break
	if group.size()!=10: return false
	var members: Array=Parties.ids(group.slice(0,2)) if not helper.is_empty() else []
	var sides: Array=Parties.balance(group,members) if not members.is_empty() else [group.slice(0,5),group.slice(5,10)]
	var job:=Batch.job(sides[0],sides[1],"MIRAGE",day*7919+193)
	job["lobby"]["party_groups"]=[] if members.is_empty() else [members]
	var results:=Batch.new().run([job],true,true)
	return results.size()==1 and World.settle_live(c,results[0],day,1140)
