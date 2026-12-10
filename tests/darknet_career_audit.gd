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
		if day%7==0:
			for lot in Trade.state(c)["listings"].values():
				var a:=Trade.find(c,str(lot["seller"]),str(lot["uid"]))
				if not a.is_empty() and int(a["data"]["elo"])<=750: low_listings+=1
			low_sales=0
			for deal in Trade.state(c)["history"].values():
				if int(deal["elo"])<=750: low_sales+=1
		if not Service.state(c)["active"].is_empty():
			var p:=Service.progress(c)
			if p["status"] in ["READY","EXPIRED","BANNED"]:
				assert(Service.close(c,p["status"]=="READY"))
		if Service.state(c)["active"].is_empty():
			var jobs:=Service.offers(c)
			var estimate:=Balance.skill_elo(float(c["skill"]))
			jobs.sort_custom(func(a,b):return (estimate-int(a["target"]) if a["kind"]=="BOOST" else int(a["target"])-estimate)>(estimate-int(b["target"]) if b["kind"]=="BOOST" else int(b["target"])-estimate))
			if not jobs.is_empty() and Service.accept(c,str(jobs[0]["id"])):
				accepted+=1
				print("ACCEPT day=",day," ",Service.state(c)["active"]["kind"]," ",c["elo"]," -> ",Service.state(c)["active"]["target"]," escrow=",Service.state(c)["active"]["escrow"])
		# One normal match every other day; fixed seeds for the match engine.
		if day%2==1 and not Service.state(c)["active"].is_empty() and Clock.reason(c,"FACEIT").is_empty():
			var seed_value:=day*7919+71
			var lobby:=World.make_lobby(c,[],"MIRAGE",seed_value,-1)
			if lobby.get("ours",[]).size()==5 and lobby.get("theirs",[]).size()==5 and Clock.begin(c,"FACEIT"):
				Roles.prepare(lobby,str(c.get("preferred_role","ENTRY")),false,"","MIRAGE")
				var result:=Simulator.new().simulate_match(c,"MIRAGE",seed_value,lobby)
				Progress.apply_faceit_result(c,lobby,result)
				played+=1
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
			print("ECONOMY CHECKPOINT ",JSON.stringify({"day":day,"maps":played,"wins":won,"accepted":accepted,"completed":s["completed"],"cancelled":s["cancelled"],"earned":s["earned"],"fees":s["fees"],"balance":c["pro_career"]["balance"],"active":not s["active"].is_empty(),"low_listing_weekly_observations":low_listings,"low_sales":low_sales}))
			await process_frame
	print("ECONOMY COMPLETE days=",days," maps=",played," earned=",Service.state(c)["earned"])
	saver.free()
	quit()
