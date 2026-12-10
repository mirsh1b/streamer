extends RefCounted
# Offline fictional account service. A contract loans a real account and escrows
# existing NPC cash; ordinary ranked matches are the only source of progress.
const Trade = preload("res://scripts/darknet_trade.gd")
const Terms = preload("res://scripts/darknet_service_terms.gd")
const Accounts = preload("res://scripts/faceit_accounts.gd")
const Market = preload("res://scripts/faceit_account_market.gd")
const Wallet = preload("res://scripts/faceit_registration.gd")
const Moderation = preload("res://scripts/faceit_moderation.gd")
const TERM := 21
const MIN_MAPS := 3
const MAX_OFFERS := 20

static func state(c: Dictionary) -> Dictionary:
	var s: Dictionary = c.get("darknet_service", {}) if c.get("darknet_service", {}) is Dictionary else {}
	if not s.get("active") is Dictionary: s["active"] = {}
	if not s.get("history") is Array: s["history"] = []
	for key in ["earned", "fees", "completed", "cancelled"]:
		if not s.has(key): s[key] = 0
	c["darknet_service"] = s
	return s

static func price(start: int, target: int) -> int:
	return Terms.quote(start,target)

static func offers(c: Dictionary) -> Array:
	var result: Array = []
	var day := int(c.get("day", 1))
	var week := floori(float(day-1)/7.0)
	var history: Array = state(c)["history"]
	var recent := {}
	for h in history:
		if day-int(h.get("closed", 0)) < 28: recent[str(h.get("client", ""))] = true
	for p in c.get("faceit_players", []):
		var id := str(p.get("id", ""))
		var roll := posmod(hash(id+"/service/"+str(week)), 1000)
		if roll >= 95 or recent.has(id) or bool(p.get("faceit_no_account", false)): continue
		if not Trade.eligible(c,id,day) or Trade.busy(c,id) or not Accounts.aliases_for(c,id).is_empty(): continue
		var uid := Trade.slot_uid(c,id,id)
		if uid.is_empty() or Trade.state(c)["listings"].has(uid): continue
		var a := Trade.find(c,id,uid)
		if a.is_empty() or a["locked"]: continue
		var start := int(a["data"].get("elo",650))
		if start < 450 or start > 2400: continue
		var down := roll % 3 == 0 and start >= 550
		var target := maxi(400,start-75) if down else start+75
		var cost := price(start,target)
		if int(Market.funds(c,id)["available"]) < cost: continue
		var token := ("service/%s/%s/%d/%d/%d/%d" % [id,uid,week,start,target,cost]).sha256_text().substr(0,20)
		result.append({"id":token,"client":id,"uid":uid,"start":start,"target":target,"price":cost,"kind":"DEBOOST" if down else "BOOST"})
	# Prefer jobs close to the player's current competitive ability, not just roster order.
	var current := int(Accounts.primary(c,"elo",650))
	result.sort_custom(func(a,b): return absi(int(a["start"])-current)<absi(int(b["start"])-current) if absi(int(a["start"])-current)!=absi(int(b["start"])-current) else str(a["id"])<str(b["id"]))
	return result.slice(0,MAX_OFFERS)

static func accept(c: Dictionary, token: String) -> bool:
	var s := state(c)
	var ac := Accounts.state(c)
	if not s["active"].is_empty() or Accounts.session_busy(c) or Moderation.banned(c,"you") or ac["own"].is_empty() or ac["own"].size()>=Accounts.LIMIT: return false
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
	active.merge({"slot":slot,"previous":previous,"previous_signed":signed,"accepted":day,"deadline":day+TERM,"start_matches":int(a["data"].get("matches",0)),"start_known":int(a["data"].get("wins",0))+int(a["data"].get("losses",0)),"escrow":int(offer["price"]),"net_match_delta":0,"completed_maps":0,"ready_day":0,"settled_matches":[]})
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
	if Moderation.banned(c,"you"): status="BANNED"
	elif int(active.get("ready_day",0))>0: status="READY"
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
	record.merge({"closed":int(c.get("day",1)),"final_elo":p["elo"],"maps":p["maps"],"paid":earned,"fee":fee,"refund":returned,"status":"COMPLETED" if completed else "CANCELLED"})
	s["history"].push_front(record)
	if s["history"].size()>100: s["history"].pop_back()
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
