extends SceneTree
const Report = preload("res://tests/daily_test_report.gd")
# Focused career economy audit: real wallet income and production contracts,
# match engine and settlement. Not a complete LIVE minute-by-minute playthrough.
const Data=preload("res://scripts/game_data.gd")
const World=preload("res://scripts/faceit_world.gd")
const Accounts=preload("res://scripts/faceit_accounts.gd")
const Trade=preload("res://scripts/darknet_trade.gd")
const Service=preload("res://scripts/darknet_service.gd")
const Duo=preload("res://scripts/darknet_duo.gd")
const Parties=preload("res://scripts/npc_parties.gd")
const Finance=preload("res://scripts/skin_market.gd")
const Pro=preload("res://scripts/pro_career.gd")
const Mod=preload("res://scripts/faceit_moderation.gd")
const Activity=preload("res://scripts/npc_activity.gd")
const Batch=preload("res://scripts/npc_match_batch.gd")
const Save=preload("res://scripts/save_manager.gd")
func _initialize()->void: call_deferred("_run")
func _run()->void:
	var c:=Data.fresh_career()
	c["player_name"]="NPCDarknetQA"
	World.ensure_world(c)
	Pro.state(c)
	Finance.bootstrap(c,1)
	var args:=OS.get_cmdline_user_args()
	var days:=int(args[0]) if not args.is_empty() else 180
	var maps:=0
	var contract_maps:=0
	var duo_maps:=0
	var seen_duos: Dictionary={}
	var outcomes: Dictionary={}
	var seen_closed: Dictionary={}
	var seen_accepted: Dictionary={}
	var worker_bands: Dictionary={}
	var weak_workers:=0
	var inflated_claims:=0
	var settled_paid:=0
	var settled_fees:=0
	var social_maps:=0
	var shift_days:=0
	var unavailable_shift_days:=0
	var closed_pairs: Dictionary={}
	var recurring_pairs:=0
	var saver:=Save.new()
	saver.set("save_path","user://darknet_npc_audit.json")
	for day in range(1,days+1):
		c["day"]=day
		Finance.advance(c,day)
		Accounts.daily(c,day)
		Trade.daily(c,day)
		Mod.review(c,day)
		Service.daily(c,day)
		var state:=Service.state(c)
		for active in state["npc_active"].values():
			var shift: Dictionary=active.get("work_shift",{})
			if int(shift.get("day",0))==day:
				if int(shift.get("start",-1))>=0: shift_days+=1
				else: unavailable_shift_days+=1
			var token:=str(active["id"])
			if not str(active.get("helper","")).is_empty(): seen_duos[token]=true
			if seen_accepted.has(token): continue
			seen_accepted[token]=true
			var worker:=Trade.person(c,str(active["executor"]))
			var elo:=int(worker.get("elo",650))
			var band:=str(500*floori(float(elo)/500.0))
			worker_bands[band]=int(worker_bands.get(band,0))+1
			if elo<1500: weak_workers+=1
			if int(active.get("advertised_elo",elo))>elo+300: inflated_claims+=1
		for row in state["npc_history"]:
			var key:=str(row["id"])+"/"+str(int(row.get("closed",0)))
			if seen_closed.has(key): continue
			seen_closed[key]=true
			var status:=str(row["status"])
			outcomes[status]=int(outcomes.get(status,0))+1
			settled_paid+=int(row.get("paid",0))
			settled_fees+=int(row.get("fee",0))
			assert(int(row.get("paid",0))+int(row.get("fee",0))+int(row.get("refund",0))==int(row.get("escrow",0)))
			if not str(row.get("helper","")).is_empty():
				seen_duos[str(row["id"])]=true
				if status=="COMPLETED":
					var pair: Array=[str(row.get("executor","")),str(row["helper"])]
					pair.sort()
					var pair_key: String="/".join(pair)
					if closed_pairs.has(pair_key): recurring_pairs+=1
					closed_pairs[pair_key]=int(closed_pairs.get(pair_key,0))+1
		# Focused audit samples one real planned window per day; no extra maps.
		var sample_times: Array=[]
		for a in state["npc_active"].values():
			var shift: Dictionary=a.get("work_shift",{})
			if int(shift.get("day",0))==day and int(shift.get("start",-1))>=0: sample_times.append(int(shift["start"]))
		sample_times.sort()
		var at:=1080 if sample_times.is_empty() else int(sample_times[day%sample_times.size()])
		var pool: Array=[]
		var jobs: Array=[]
		var aliases:=Accounts.aliases_by_owner(c)
		for p in c["faceit_players"]:
			if bool(p.get("faceit_no_account",false)) or Mod.banned(c,str(p["id"]),day): continue
			if not Activity.can_play(c,p,day,at,false): continue
			var profile:=Accounts.background_profile(c,p,day,aliases)
			if profile.is_empty(): continue
			pool.append(profile)
			if state["npc_active"].has(str(p["id"])) and state["npc_active"][str(p["id"])]["slot"]==profile["id"]: jobs.append(profile)
		# Bound the focused audit to two lobbies/day, prioritizing the current
		# loan profiles while selecting rating-near opponents from real NPCs.
		var engine_jobs: Array=[]
		var used:= {}
		for j in range(2):
			var available:=jobs.filter(func(p):return not used.has(Accounts.owner_id(str(p["id"]))))
			var free:=pool.filter(func(p):return not used.has(Accounts.owner_id(str(p["id"]))))
			var paid_pair:=Duo.pair(free)
			available=available.filter(func(p):return not Duo.loan(p))
			if paid_pair.is_empty() and available.is_empty(): break
			var center:=int(paid_pair[0]["elo"]) if not paid_pair.is_empty() else int(available[0]["elo"])
			var group: Array=paid_pair.duplicate()
			for p in group: used[Accounts.owner_id(str(p["id"]))]=true
			for p in available:
				if used.has(Accounts.owner_id(str(p["id"]))): continue
				if absi(int(p["elo"])-center)<=400 and group.size()<6:
					group.append(p)
					used[Accounts.owner_id(str(p["id"]))]=true
			pool.sort_custom(func(a,b):return absi(int(a["elo"])-center)<absi(int(b["elo"])-center))
			for p in pool:
				var id:=Accounts.owner_id(str(p["id"]))
				if used.has(id) or Duo.loan(p): continue
				group.append(p)
				used[id]=true
				if group.size()==10: break
			if group.size()!=10: continue
			for p in group:
				if p in jobs: contract_maps+=1
			var members:=Parties.ids(paid_pair)
			if not paid_pair.is_empty():
				var balanced:=Parties.balance(group,members)
				group=balanced[0]+balanced[1]
				duo_maps+=1
			else:
				var rng:=RandomNumberGenerator.new()
				rng.seed=day*7919+j*53
				for i in range(9,0,-1):
					var n:=rng.randi_range(0,i)
					var tmp: Dictionary=group[i]
					group[i]=group[n]
					group[n]=tmp
			var job:=Batch.job(group.slice(0,5),group.slice(5,10),"MIRAGE",day*7919+j*53)
			job["lobby"]["party_groups"]=[] if members.is_empty() else [members]
			engine_jobs.append(job)
		# Add ordinary social matches, not synthetic friendships, so the
		# focused economy run actually develops future collaboration partners.
		var free_players:=pool.filter(func(p):return not used.has(Accounts.owner_id(str(p["id"]))) and not Duo.loan(p))
		var rng_social:=RandomNumberGenerator.new()
		rng_social.seed=day*4099
		var proposals:=Parties.form(free_players,day,at,c)
		var social_party:=Parties.take(proposals,free_players,3,rng_social)
		if social_party.size()>=2:
			var group: Array=social_party.duplicate()
			var center:=int(group[0]["elo"])
			free_players.sort_custom(func(a,b):return absi(int(a["elo"])-center)<absi(int(b["elo"])-center))
			for p in free_players:
				if p in group: continue
				group.append(p)
				if group.size()==10: break
			if group.size()==10:
				var members:=Parties.ids(social_party)
				var balanced:=Parties.balance(group,members)
				var social_job:=Batch.job(balanced[0],balanced[1],"MIRAGE",day*4099)
				social_job["lobby"]["party_groups"]=[members]
				engine_jobs.append(social_job)
				social_maps+=1
		var batch:=Batch.new()
		if not engine_jobs.is_empty():
			var results:=batch.run(engine_jobs,true,true)
			assert(results.size()==engine_jobs.size())
			for result in results:
				assert(World.settle_live(c,result,day,mini(1439,at+60)))
				maps+=1
		assert(int(state["npc_accepted"])==int(state["npc_completed"])+int(state["npc_failed"])+state["npc_active"].size())
		assert(state["npc_active"].size()==state["npc_clients"].size())
		assert(seen_accepted.size()==int(state["npc_accepted"]))
		assert(settled_paid==int(state["npc_paid"]) and settled_fees==int(state["npc_fees"]))
		for helper in state["npc_helpers"]:
			var lead: String=str(state["npc_helpers"][helper])
			assert(state["npc_active"][lead]["helper"]==helper and not state["npc_active"].has(helper))
		for executor in state["npc_active"]:
			var a: Dictionary=state["npc_active"][executor]
			assert(a["tier"]!="T1")
			assert(Trade.find(c,str(executor),str(a["uid"]))["locked"])
			assert(Trade.find(c,str(a["client"]),str(a["uid"])).is_empty())
		Report.day(day,days,{"maps":maps,"contract_maps":contract_maps,"duo_maps":duo_maps,"accepted":state["npc_accepted"],"completed":state["npc_completed"],"failed":state["npc_failed"],"active":state["npc_active"].size(),"paid":state["npc_paid"]})
		if day%30==0 or day==days:
			var tiers: Dictionary={}
			for row in state["npc_history"]+state["npc_active"].values():
				var tier:=str(row.get("tier","UNASSIGNED"))
				tiers[tier]=int(tiers.get(tier,0))+1
			var low_sales:=0
			var resales:=0
			var profits:=0
			for row in Trade.state(c)["history"].values():
				if int(row["elo"])<=750: low_sales+=1
				if row.has("resale_profit"):
					resales+=1
					profits+=int(row["resale_profit"])
			var repeats:=0
			var loyal:=0
			for memory in state.get("customer_memory",{}).values():
				repeats+=int(memory.get("repeated",0))
				loyal+=int(memory.get("repeat_worker",0))
			print("NPC CHECKPOINT ",JSON.stringify({"repeat_successes":repeats,"same_worker_successes":loyal,"recurring_duo_successes":recurring_pairs,"shift_days":shift_days,"unavailable_shift_days":unavailable_shift_days,"day":day,"maps":maps,"contract_maps":contract_maps,"duo_maps":duo_maps,"duo_contracts":seen_duos.size(),"social_maps":social_maps,"outcomes":outcomes,"diagnostics":state.get("outcome_diagnostics",{}),"worker_elo_bands":worker_bands,"low_elo_workers":weak_workers,"inflated_claims":inflated_claims,"accepted":state["npc_accepted"],"completed":state["npc_completed"],"failed":state["npc_failed"],"active":state["npc_active"].size(),"paid":state["npc_paid"],"fees":state["npc_fees"],"tiers":tiers,"low_sales":low_sales,"resales":resales,"resale_profit":profits}))
			var saved: Variant=JSON.parse_string(JSON.stringify(state))
			assert(saver.call("save_career",c))
			var restored: Dictionary=saver.call("load_career")
			assert(JSON.stringify(restored["darknet_service"])==JSON.stringify(saved))
			c=restored
			await process_frame
	print("NPC ECONOMY COMPLETE days=",days," maps=",maps," contract_maps=",contract_maps)
	saver.free()
	quit()
