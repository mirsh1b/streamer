extends RefCounted
# Offline fictional account service. A contract loans a real account and escrows
# existing NPC cash; ordinary ranked matches are the only source of progress.
const Trade = preload("res://scripts/darknet_trade.gd")
const Terms = preload("res://scripts/darknet_service_terms.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Market = preload("res://scripts/faceit_account_market.gd")
const Wallet = preload("res://scripts/faceit_registration.gd")
const Moderation = preload("res://scripts/faceit_moderation.gd")
const Anti = preload("res://scripts/faceit_anticheat.gd")
const Balance = preload("res://scripts/elo_balance.gd")
const TERM := 21
const NPC_CAP := 12
const MIN_MAPS := 3
const MAX_OFFERS := 20

static func state(c: Dictionary) -> Dictionary:
	var s: Dictionary = c.get("darknet_service", {}) if c.get("darknet_service", {}) is Dictionary else {}
	if not s.get("active") is Dictionary: s["active"] = {}
	if not s.get("history") is Array: s["history"] = []
	for key in ["npc_active", "npc_clients", "reputation"]:
		if not s.get(key) is Dictionary: s[key] = {}
	if not s.get("npc_history") is Array: s["npc_history"] = []
	for key in ["npc_paid", "npc_fees", "npc_completed", "npc_failed", "npc_accepted"]:
		if not s.has(key): s[key] = 0
	for key in ["earned", "fees", "completed", "cancelled"]:
		if not s.has(key): s[key] = 0
	c["darknet_service"] = s
	return s

static func price(start: int, target: int) -> int:
	return Terms.quote(start,target)

static func offers(c: Dictionary, limit: int = MAX_OFFERS, at_day: int = -1) -> Array:
	var result: Array = []
	var day := int(c.get("day", 1)) if at_day<0 else at_day
	var week := floori(float(day-1)/7.0)
	var s := state(c)
	var history: Array = s["history"] + s["npc_history"]
	var recent := {}
	for h in history:
		if day-int(h.get("closed", 0)) < 28: recent[str(h.get("client", ""))] = true
	for p in c.get("faceit_players", []):
		var id := str(p.get("id", ""))
		var roll := posmod(hash(id+"/service/"+str(week)), 1000)
		if roll >= 95 or recent.has(id) or s["npc_clients"].has(id) or s["npc_active"].has(id) or bool(p.get("faceit_no_account", false)): continue
		if not Trade.eligible(c,id,day) or Trade.busy(c,id) or not Accounts.aliases_for(c,id).is_empty(): continue
		var uid := Trade.slot_uid(c,id,id)
		if uid.is_empty() or Trade.state(c)["listings"].has(uid): continue
		var a := Trade.find(c,id,uid)
		if a.is_empty() or a["locked"]: continue
		var start := int(a["data"].get("elo",650))
		if start < 450 or start > 2400: continue
		var down := roll % 3 == 0 and start >= 550
		var size := int([50,75,125,200][posmod(hash(id+"/size/"+str(week)),4)])
		var target := maxi(400,start-size) if down else start+size
		var term := 14 if size<=75 else (21 if size<=125 else 28)
		var cost := price(start,target)
		if int(Market.funds(c,id)["available"]) < cost: continue
		var token := ("service/%s/%s/%d/%d/%d/%d" % [id,uid,week,start,target,cost]).sha256_text().substr(0,20)
		result.append({"id":token,"client":id,"uid":uid,"start":start,"target":target,"price":cost,"term":term,"kind":"DEBOOST" if down else "BOOST"})
	# Prefer jobs close to the player's current competitive ability, not just roster order.
	var current := int(Accounts.primary(c,"elo",650))
	if at_day<0:
		result.sort_custom(func(a,b): return absi(int(a["start"])-current)<absi(int(b["start"])-current) if absi(int(a["start"])-current)!=absi(int(b["start"])-current) else str(a["id"])<str(b["id"]))
	else:
		result.sort_custom(func(a,b):return hash(str(a["id"])+str(day))<hash(str(b["id"])+str(day)))
	return result.slice(0,limit)

static func accept(c: Dictionary, token: String) -> bool:
	var s := state(c)
	var ac := Accounts.state(c)
	if player_tier(c)=="T1" or not s["active"].is_empty() or Accounts.session_busy(c) or Moderation.banned(c,"you") or ac["own"].is_empty() or ac["own"].size()>=Accounts.LIMIT: return false
	var offer := {}
	for row in offers(c):
		if row["id"]==token: offer=row; break
	if offer.is_empty(): return false
	var client := str(offer["client"])
	var a := Trade.find(c,client,str(offer["uid"]))
	var debit := Wallet.wallet(c,client)
	if a.is_empty() or debit.is_empty() or Wallet.wallet(c,"you").is_empty(): return false
	var previous := Accounts.active_id(c)
	var signed := Accounts.signed_in(c)
	var day := int(c.get("day",1))
	Trade._take(c,client,a,day)
	Trade._give(c,"you",a)
	var loan := Trade.find(c,"you",str(offer["uid"]))
	var slot := str(loan["slot"])
	ac["own"][slot]["locked"] = true
	Accounts.sign_in(c,slot)
	debit["balance"] = int(debit["balance"])-int(offer["price"])
	debit["darknet_service_spent"] = int(debit.get("darknet_service_spent",0))+int(offer["price"])
	var active := offer.duplicate(true)
	active.merge({"slot":slot,"previous":previous,"previous_signed":signed,"accepted":day,"deadline":day+int(offer.get("term",TERM)),"start_matches":int(a["data"].get("matches",0)),"start_known":int(a["data"].get("wins",0))+int(a["data"].get("losses",0)),"escrow":int(offer["price"]),"net_match_delta":0,"completed_maps":0,"ready_day":0,"settled_matches":[]})
	s["active"]=active
	return true

static func progress(c: Dictionary) -> Dictionary:
	var active: Dictionary = state(c)["active"]
	if active.is_empty(): return {}
	var a := Trade.find(c,"you",str(active["uid"]))
	if a.is_empty(): return {"status":"MISSING"}
	var elo := int(a["data"].get("elo",650))
	var observed_maps := maxi(0,int(a["data"].get("matches",0))-int(active["start_matches"]))
	var maps := mini(observed_maps,int(active.get("completed_maps",observed_maps)))
	var done := Terms.achieved(active,elo,maps)
	var reached := Terms.distance(active)>0 and done>=Terms.distance(active) and maps>=MIN_MAPS
	var status := "ACTIVE"
	if Moderation.banned(c,"you") or Moderation.banned(c,str(active["client"])): status="BANNED"
	elif int(active.get("ready_day",0))>0: status="READY"
	elif player_tier(c)=="T1": status="INELIGIBLE"
	elif int(c.get("day",1))>int(active["deadline"]): status="EXPIRED"
	elif reached: status="READY"
	var settlement := Terms.settlement(active,done,status=="READY",status=="BANNED")
	return {"status":status,"elo":elo,"maps":maps,"achieved":done,"payable":settlement["paid"],"refund":settlement["refund"]}

# Called only by normal ranked settlement, after the account's match delta
# and statistics are committed. Account switching never calls this hook.
static func record_match(c: Dictionary,result: Dictionary) -> void:
	var active: Dictionary=state(c)["active"]
	if active.is_empty() or not Accounts.has_account(c): return
	var slot:=Accounts.active_id(c)
	if slot!=str(active.get("slot","")) or str(Accounts.state(c)["own"][slot].get("account_uid",""))!=str(active.get("uid","")): return
	if Moderation.banned(c,"you"): return
	# Preserve existing loans, their original escrow and already played maps.
	if not active.has("completed_maps"):
		active["completed_maps"]=maxi(0,int(c.get("matches",0))-int(active.get("start_matches",0))-1)
		active["net_match_delta"]=int(c.get("elo",650))-int(active["start"])-int(result.get("elo_delta",0))
	Terms.record(active,str(result.get("profile_match_id","")),int(result.get("elo_delta",0)),int(c.get("elo",650)),int(c.get("day",1)),MIN_MAPS)

static func close(c: Dictionary, claim: bool) -> bool:
	var s := state(c)
	var active: Dictionary = s["active"]
	if active.is_empty() or Accounts.session_busy(c): return false
	if risk(c,active,"you",int(c.get("day",1))) or Moderation.banned(c,"you") or Moderation.banned(c,str(active["client"])): claim=false
	var p := progress(c)
	if p.get("status")=="MISSING" or (claim and p.get("status")!="READY"): return false
	var client := str(active["client"])
	if Trade.busy(c,client): return false
	var a := Trade.find(c,"you",str(active["uid"]))
	var customer := Trade.person(c,client)
	var refund := Wallet.wallet(c,client)
	var player := Wallet.wallet(c,"you")
	if a.is_empty() or customer.is_empty() or refund.is_empty() or player.is_empty(): return false
	var was_active := Accounts.active_id(c)==str(a["slot"])
	Trade._take(c,"you",a,int(c.get("day",1)))
	Trade._give(c,client,a)
	if was_active and Accounts.state(c)["own"].has(str(active["previous"])):
		Accounts._activate(c,str(active["previous"]))
		Accounts.state(c)["signed_in"]=bool(active["previous_signed"])
	var completed: bool=p["status"]=="READY"
	var settlement:=Terms.settlement(active,int(p.get("achieved",0)),completed,p["status"]=="BANNED")
	var fee:=int(settlement["fee"])
	var earned:=int(settlement["paid"])
	var returned:=int(settlement["refund"])
	player["balance"]=int(player["balance"])+earned
	player["darknet_service_earned"]=int(player.get("darknet_service_earned",0))+earned
	refund["balance"]=int(refund["balance"])+returned
	refund["darknet_service_spent"]=int(refund.get("darknet_service_spent",0))-returned
	s["earned"]=int(s["earned"])+earned
	s["fees"]=int(s["fees"])+fee
	var counter:="completed" if completed else "cancelled"
	s[counter]=int(s[counter])+1
	var record := active.duplicate(true)
	record.merge({"closed":int(c.get("day",1)),"final_elo":p["elo"],"maps":p["maps"],"paid":earned,"fee":fee,"refund":returned,"status":"COMPLETED" if completed else (str(p.get("status")) if p.get("status") in ["BANNED","EXPIRED","INELIGIBLE"] else "CANCELLED")})
	s["history"].push_front(record)
	if s["history"].size()>100: s["history"].pop_back()
	_reputation(s,"you",completed,earned)
	s["active"]={}
	return true

static func action(c: Dictionary, kind: String, token: String, persist: Callable) -> bool:
	if not persist.is_valid() or Accounts.session_busy(c): return false
	var staged := c.duplicate(true)
	var ok := accept(staged,token) if kind=="accept" else close(staged,kind=="claim") if kind in ["claim","cancel"] else false
	if not ok or not bool(persist.call(staged)): return false
	c.clear()
	c.merge(staged)
	return true

# Tiers come from actual current contracts, not Elo or nickname.
static func player_tier(c: Dictionary) -> String:
	return str(c.get("pro_career",{}).get("contract",{}).get("tier",""))

static func worker_tier(c: Dictionary,p: Dictionary) -> String:
	var tag := str(p.get("career_life",{}).get("club",""))
	if tag.is_empty(): return ""
	var value: Variant = c.get("club_market",{}).get("clubs",{}).get(tag,{}).get("tier",-1)
	if value is int or value is float:
		if int(value)>=0 and int(value)<=2: return str(["T3","T2","T1"][int(value)])
	var tier := str(c.get("living_world",{}).get("clubs",{}).get(tag,{}).get("tier",""))
	# Unknown club classification is conservative: no job until resolved.
	return tier if tier in ["T3","T2","T1"] else "T1"

static func worker_allowed(c: Dictionary,p: Dictionary,day: int) -> bool:
	var id := str(p.get("id",""))
	if not id.begins_with("npc_") or not id.trim_prefix("npc_").is_valid_int() or Anti.protected_identity(p) or p.has("retired_day") or bool(p.get("faceit_no_account",false)) or Moderation.banned(c,id,day): return false
	var tier := worker_tier(c,p)
	if tier=="T1": return false
	var roll := posmod(hash(id+"/darknet-work/"+str(floori(float(day-1)/7.0))),1000)
	# Fictional contracted players are exceptional; well-paid ones never bother.
	var available := int(Market.funds(c,id)["available"])
	if tier=="T2": return available<100 and roll<2
	if tier=="T3": return available<200 and roll<12
	return roll < (260 if available<250 else 90)

static func _reputation(s: Dictionary,id: String,success: bool,paid: int) -> void:
	var row: Dictionary=s["reputation"].get(id,{"done":0,"failed":0,"earned":0})
	var key := "done" if success else "failed"
	row[key]=int(row[key])+1
	row["earned"]=int(row["earned"])+paid
	s["reputation"][id]=row

static func rating(s: Dictionary,id: String) -> int:
	var r: Dictionary=s["reputation"].get(id,{})
	return roundi(100.0*(2.0+float(r.get("done",0)))/(4.0+float(r.get("done",0))+float(r.get("failed",0))))

# Fictional platform sanction: only actual maps played under a contract count.
# Deterministic per contract/map, so save reload cannot reroll the outcome.
static func risk(c: Dictionary,contract: Dictionary,executor: String,day: int) -> bool:
	var a := Trade.find(c,executor,str(contract["uid"]))
	if a.is_empty(): return false
	var observed := maxi(0,int(a["data"].get("matches",0))-int(contract["start_matches"]))
	var maps := mini(observed,int(contract.get("completed_maps",observed)))
	var seen := int(contract.get("risk_seen",0))
	contract["risk_seen"]=maxi(seen,maps)
	for n in range(seen+1,maps+1):
		if posmod(hash(str(contract["id"])+"/moderation/"+str(n)),10000) >= (65 if contract["kind"]=="DEBOOST" else 30): continue
		var m := Moderation.state(c)
		for id in [executor,str(contract["client"])]:
			if not Moderation.banned(c,id,day): m["total_bans"]=int(m["total_bans"])+1
			m["bans"][id]=maxi(int(m["bans"].get(id,0)),day+7)
		m["serial"]=int(m["serial"])+1
		var entry := {"number":m["serial"],"target":Moderation.account_key(c,executor),"reason":"DARKNET CONTRACT","status":"BANNED","opened":day,"due":day,"closed":day,"reports":[],"ban_days":7,"account_uid":contract["uid"],"automatic":true}
		m["log"].push_front(entry)
		if executor=="you": m["personal_log"].push_front(entry.duplicate(true))
		while m["log"].size()>Moderation.MAX_LOG: m["log"].pop_back()
		while m["personal_log"].size()>256: m["personal_log"].pop_back()
		return true
	return false

static func accept_npc(c: Dictionary,offer: Dictionary,executor: String,day: int) -> bool:
	var s := state(c)
	var client := str(offer["client"])
	var person := Trade.person(c,executor)
	if executor==client or s["npc_active"].size()>=NPC_CAP or s["npc_active"].has(executor) or s["npc_clients"].has(executor) or not worker_allowed(c,person,day): return false
	if s["npc_clients"].has(client) or s["npc_active"].has(client) or not Trade.eligible(c,client,day) or Trade.busy(c,client) or Trade.busy(c,executor): return false
	if Trade.inventory(c,executor).size()>=Accounts.LIMIT or not Accounts.aliases_for(c,client).is_empty(): return false
	var uid := str(offer["uid"])
	var a := Trade.find(c,client,uid)
	var debit := Wallet.wallet(c,client)
	var credit := Wallet.wallet(c,executor)
	var cost := int(offer["price"])
	if a.is_empty() or a["locked"] or Trade.state(c)["listings"].has(uid) or debit.is_empty() or credit.is_empty() or cost<=0 or int(Market.funds(c,client)["available"])<cost: return false
	if int(a["data"]["elo"])!=int(offer["start"]) or cost!=price(int(offer["start"]),int(offer["target"])): return false
	Trade._take(c,client,a,day)
	Trade._give(c,executor,a)
	var loan := Trade.find(c,executor,uid)
	var slot := str(loan["slot"])
	var record := Accounts.alias_record(c,slot)
	record["locked"]=true
	record["darknet_contract"]=true
	debit["balance"]=int(debit["balance"])-cost
	debit["darknet_service_spent"]=int(debit.get("darknet_service_spent",0))+cost
	var active := offer.duplicate(true)
	active.merge({"executor":executor,"tier":worker_tier(c,person),"slot":slot,"accepted":day,"deadline":day+int(offer.get("term",TERM)),"start_matches":int(a["data"].get("matches",0)),"escrow":cost,"net_match_delta":0,"completed_maps":0,"ready_day":0,"settled_matches":[]})
	s["npc_active"][executor]=active
	s["npc_clients"][client]=executor
	s["npc_accepted"]=int(s["npc_accepted"])+1
	return true

static func npc_progress(c: Dictionary,active: Dictionary,day: int) -> String:
	var executor := str(active["executor"])
	var a := Trade.find(c,executor,str(active["uid"]))
	if a.is_empty(): return "MISSING"
	if Moderation.banned(c,executor,day) or Moderation.banned(c,str(active["client"]),day): return "BANNED"
	if int(active.get("ready_day",0))>0: return "READY"
	if worker_tier(c,Trade.person(c,executor))=="T1": return "INELIGIBLE"
	if day>int(active["deadline"]): return "EXPIRED"
	var elo := int(a["data"]["elo"])
	var maps := mini(maxi(0,int(a["data"]["matches"])-int(active["start_matches"])),int(active.get("completed_maps",0)))
	return "READY" if maps>=MIN_MAPS and Terms.achieved(active,elo,maps)>=Terms.distance(active) else "ACTIVE"

# Called after actual match settlement for human lobbies, background and LIVE.
static func record_npc_match(c: Dictionary,record: Dictionary,match_id: String,delta: int,day: int) -> void:
	if not bool(record.get("darknet_contract",false)): return
	var executor := str(record.get("owner",""))
	var active: Dictionary=state(c)["npc_active"].get(executor,{})
	if active.is_empty() or active["slot"]!=record["id"] or active["uid"]!=record.get("account_uid"): return
	if Moderation.banned(c,executor,day) or worker_tier(c,Trade.person(c,executor))=="T1": return
	Terms.record(active,match_id,delta,int(record["elo"]),day,MIN_MAPS)

static func close_npc(c: Dictionary,executor: String,day: int) -> bool:
	var s := state(c)
	var active: Dictionary=s["npc_active"].get(executor,{})
	if active.is_empty(): return false
	var client := str(active["client"])
	if Trade.busy(c,executor) or Trade.busy(c,client): return false
	risk(c,active,executor,day)
	var status := npc_progress(c,active,day)
	if status in ["ACTIVE","MISSING"]: return false
	var a := Trade.find(c,executor,str(active["uid"]))
	var debit := Wallet.wallet(c,client)
	var credit := Wallet.wallet(c,executor)
	if a.is_empty() or Trade.person(c,client).is_empty() or debit.is_empty() or credit.is_empty(): return false
	Trade._take(c,executor,a,day)
	Trade._give(c,client,a)
	var success := status=="READY"
	var maps := mini(maxi(0,int(a["data"]["matches"])-int(active["start_matches"])),int(active.get("completed_maps",0)))
	var settlement := Terms.settlement(active,Terms.achieved(active,int(a["data"]["elo"]),maps),success,status=="BANNED")
	var fee := int(settlement["fee"])
	var paid := int(settlement["paid"])
	var returned := int(settlement["refund"])
	credit["balance"]=int(credit["balance"])+paid
	credit["darknet_service_earned"]=int(credit.get("darknet_service_earned",0))+paid
	debit["balance"]=int(debit["balance"])+returned
	debit["darknet_service_spent"]=int(debit.get("darknet_service_spent",0))-returned
	var counter := "npc_completed" if success else "npc_failed"
	s[counter]=int(s[counter])+1
	s["npc_paid"]=int(s["npc_paid"])+paid
	s["npc_fees"]=int(s["npc_fees"])+fee
	var row := active.duplicate(true)
	row.merge({"closed":day,"status":"COMPLETED" if success else status,"paid":paid,"fee":fee,"refund":returned,"final_elo":a["data"]["elo"],"maps":maps})
	s["npc_history"].push_front(row)
	if s["npc_history"].size()>200: s["npc_history"].pop_back()
	_reputation(s,executor,success,paid)
	s["npc_active"].erase(executor)
	s["npc_clients"].erase(client)
	return true

# Daily market clearing, bounded independently of frame speed and UI visits.
# Matches are not generated here: the existing NPC ranked queue uses the loan.
static func daily(c: Dictionary,day: int,excluded: Array=[]) -> void:
	var s := state(c)
	if day<=int(s.get("last_day",0)): return
	s["last_day"]=day
	var occupied := {}
	for id in excluded: occupied[Accounts.owner_id(str(id))]=true
	for executor in s["npc_active"].keys():
		var a: Dictionary=s["npc_active"][executor]
		if occupied.has(executor) or occupied.has(a["client"]): continue
		close_npc(c,str(executor),day)
	var human: Dictionary=s["active"]
	if not human.is_empty():
		risk(c,human,"you",day)
		# Human settlement is performed through the saved UI transaction, except
		# terminal expiry/ban handled by the planner. No automatic payout.
	if s["npc_active"].size()>=NPC_CAP: return
	var jobs := offers(c,MAX_OFFERS,day)
	if jobs.is_empty(): return
	var workers: Array=[]
	for p in c.get("faceit_players",[]):
		var id := str(p.get("id",""))
		if occupied.has(id) or s["npc_active"].has(id) or s["npc_clients"].has(id) or not worker_allowed(c,p,day): continue
		if id==str(human.get("client","")) or Trade.busy(c,id) or Trade.inventory(c,id).size()>=Accounts.LIMIT: continue
		workers.append({"id":id,"ability":Balance.skill_elo(float(p.get("skill",34.0))),"rating":rating(s,id),"tier":worker_tier(c,p)})
	# At most two assignments per day. Competition consumes the same offers
	# that the human could accept; capacity and price never depend on the UI.
	var assigned := 0
	for job in jobs:
		if assigned>=2 or workers.is_empty(): break
		if occupied.has(job["client"]): continue
		workers.sort_custom(func(a,b):
			var av := _bid(a,job)
			var bv := _bid(b,job)
			return av>bv if av!=bv else str(a["id"])<str(b["id"]))
		for worker in workers.duplicate():
			if _bid(worker,job)<0: break
			if accept_npc(c,job,str(worker["id"]),day):
				workers.erase(worker)
				assigned+=1
				break

static func _bid(worker: Dictionary,job: Dictionary) -> float:
	var margin := int(worker["ability"])-int(job["target"])
	if job["kind"]=="BOOST" and margin<100: return -1.0
	if job["kind"]=="DEBOOST": margin=400-absi(margin)
	return maxf(0.0,100.0+float(margin)*0.1+float(worker["rating"])*2.0-(0.0 if worker["tier"]=="" else 150.0))
