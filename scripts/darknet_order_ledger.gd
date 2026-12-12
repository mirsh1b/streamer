extends RefCounted
# Small transaction primitives shared by the posted-order and duo paths.
static func _whole(value: Variant) -> bool:
	return value is int or (value is float and is_finite(value) and value==floor(value) and absf(value)<9007199254740992.0)

# Missing old reverse indexes are acceptable only if the funded posting is
# unique. Contradictory indexes or duplicate escrow claims stay untouched.
static func posted_valid(s: Dictionary,id: String) -> bool:
	var rows: Variant=s.get("posted",{})
	var clients: Variant=s.get("posted_clients",{})
	var uids: Variant=s.get("posted_uids",{})
	if not rows is Dictionary or not clients is Dictionary or not uids is Dictionary: return false
	var row: Variant=rows.get(id,{})
	if not row is Dictionary or row.is_empty() or row.get("id")!=id: return false
	var client: Variant=row.get("client")
	var uid: Variant=row.get("uid")
	var escrow: Variant=row.get("escrow")
	if not client is String or client.is_empty() or not uid is String or uid.is_empty(): return false
	# Only a funded posting may release money or become a loan. An integral
	# quote must equal its escrow; never invent funding from a damaged save.
	if not row.get("reserved") is bool or not row["reserved"]: return false
	if not _whole(escrow) or escrow<=0: return false
	var price: Variant=row.get("price")
	if not _whole(price) or price!=escrow: return false
	if clients.has(client) and clients[client]!=id: return false
	if uids.has(uid) and uids[uid]!=id: return false
	for key in clients:
		if key!=client and clients[key]==id: return false
	for key in uids:
		if key!=uid and uids[key]==id: return false
	for key in rows:
		if key==id: continue
		var other: Variant=rows[key]
		if not other is Dictionary or other.get("id")==id or other.get("client")==client or other.get("uid")==uid: return false
	return true

# A missing reverse index must not free a posted account for sale. Even a
# disputed posting remains a claim until it can be safely resolved.
static func posted_uid_claimed(s: Variant,uid: String) -> bool:
	if uid.is_empty(): return false
	if not s is Dictionary: return true
	var indexes: Variant=s.get("posted_uids",{})
	var rows: Variant=s.get("posted",{})
	if not indexes is Dictionary or not rows is Dictionary: return true
	if indexes.has(uid): return true
	for row in rows.values():
		if row is Dictionary and row.get("uid")==uid: return true
	return false

static func reserve(s: Dictionary,wallet: Dictionary,row: Dictionary) -> bool:
	if not row.get("id") is String or not row.get("client") is String or not row.get("uid") is String: return false
	var id: String=row["id"]
	var client: String=row["client"]
	var uid: String=row["uid"]
	if not _whole(row.get("escrow")): return false
	var cost:=int(row.get("escrow",0))
	var price: Variant=row.get("price",cost)
	if not _whole(price) or price!=cost: return false
	if id.is_empty() or client.is_empty() or uid.is_empty() or cost<=0 or int(wallet.get("balance",0))<cost: return false
	if s["posted"].has(id) or s["posted_clients"].has(client) or s["posted_uids"].has(uid): return false
	if id in s["posted_clients"].values() or id in s["posted_uids"].values(): return false
	for other in s["posted"].values():
		if not other is Dictionary or other.get("id")==id or other.get("client")==client or other.get("uid")==uid: return false
	wallet["balance"]=int(wallet["balance"])-cost
	wallet["darknet_service_spent"]=int(wallet.get("darknet_service_spent",0))+cost
	var funded:=row.duplicate(true)
	funded["reserved"]=true
	funded["price"]=cost
	s["posted"][id]=funded
	s["posted_clients"][client]=id
	s["posted_uids"][uid]=id
	return true

# Reprice a still-posted order, without touching an accepted contract.
static func resize(s: Dictionary,wallet: Dictionary,id: String,start: int,base: int,cost: int,available: int) -> bool:
	if not posted_valid(s,id): return false
	var row: Dictionary=s["posted"].get(id,{})
	if wallet.is_empty() or row.is_empty() or cost<=0 or base<=0 or not bool(row.get("reserved",false)): return false
	var delta:=cost-int(row["escrow"])
	if delta>0 and (delta>available or delta>int(wallet["balance"])): return false
	wallet["balance"]=int(wallet["balance"])-delta
	wallet["darknet_service_spent"]=int(wallet.get("darknet_service_spent",0))+delta
	row["start"]=start
	row["base_price"]=base
	row["price"]=cost
	row["escrow"]=cost
	row["reprices"]=int(row.get("reprices",0))+1
	return true

static func consume(s: Dictionary,id: String) -> Dictionary:
	if not posted_valid(s,id): return {}
	var row: Dictionary=s["posted"].get(id,{})
	if row.is_empty(): return {}
	s["posted"].erase(id)
	s["posted_clients"].erase(row["client"])
	s["posted_uids"].erase(row["uid"])
	return row

static func refund(s: Dictionary,wallet: Dictionary,id: String) -> Dictionary:
	if wallet.is_empty(): return {}
	var row:=consume(s,id)
	if row.is_empty(): return {}
	var cost:=int(row["escrow"])
	wallet["balance"]=int(wallet["balance"])+cost
	wallet["darknet_service_spent"]=int(wallet.get("darknet_service_spent",0))-cost
	return row

static func duo_match(result: Dictionary,helper: String) -> bool:
	if helper.is_empty() or not helper in result.get("lobby",{}).get("party_ids",[]): return false
	var human_team:=-1
	var helper_team:=-2
	for member in result.get("scoreboard",[]):
		if str(member.get("id",""))=="you": human_team=int(member.get("team",-1))
		if str(member.get("id",""))==helper: helper_team=int(member.get("team",-2))
	return human_team>=0 and human_team==helper_team

static func share(net: int,duo: bool) -> int:
	return floori(float(maxi(0,net))/2.0) if duo else 0

# Live ownership only: historical match cards, retired accounts and receipts
# intentionally retain the UID and are not another current owner.
# Missing explicit UIDs use the same legacy fallbacks as Trade.inventory.
static func unique_live_uid(c: Dictionary,uid: String,holder: String,slot: String) -> bool:
	if uid.is_empty() or holder.is_empty() or slot.is_empty(): return false
	var ac: Variant=c.get("faceit_accounts",{})
	if not ac is Dictionary: return false
	var own: Variant=ac.get("own",{})
	var aliases: Variant=ac.get("npc",{})
	var players: Variant=c.get("faceit_players",[])
	if not own is Dictionary or not aliases is Dictionary or not players is Array: return false
	var matches:=0
	var expected:=false
	for key in own:
		var row: Variant=own[key]
		if not row is Dictionary: continue
		if str(row.get("account_uid","faceit_you_"+str(key)))!=uid: continue
		matches+=1
		expected=expected or (holder=="you" and str(key)==slot)
	for key in aliases:
		var row: Variant=aliases[key]
		if not row is Dictionary: continue
		if str(row.get("account_uid",str(key)))!=uid: continue
		matches+=1
		expected=expected or (str(row.get("owner",""))==holder and str(key)==slot and str(row.get("id",""))==slot)
	for row in players:
		if not row is Dictionary or bool(row.get("faceit_no_account",false)) or row.has("retired_day"): continue
		var id:=str(row.get("id",""))
		if id.is_empty() or str(row.get("faceit_account_uid","faceit_primary_"+id))!=uid: continue
		matches+=1
		expected=expected or (id==holder and id==slot)
	return matches==1 and expected

# Conflicting active contracts must not compete for the same borrowed UID.
# Missing legacy reverse indexes are tolerated; a conflicting index is not.
static func unique_loan(s: Dictionary,contract: Dictionary,executor: String) -> bool:
	var uid:=str(contract.get("uid",""))
	var client:=str(contract.get("client",""))
	var helper:=str(contract.get("helper",""))
	if uid.is_empty() or client.is_empty() or executor.is_empty() or client==executor: return false
	if not helper.is_empty() and helper in [client,executor]: return false
	var count:=0
	var active: Variant=s.get("active",{})
	if not active is Dictionary: return false
	var parties := [executor,client]
	if not helper.is_empty(): parties.append(helper)
	if not active.is_empty():
		if executor=="you" and active==contract:
			count+=1
		elif str(active.get("uid",""))==uid or "you" in parties or str(active.get("client","")) in parties or str(active.get("helper","")) in parties:
			return false
	var rows: Variant=s.get("npc_active",{})
	if not rows is Dictionary: return false
	for key in rows:
		var row: Variant=rows[key]
		if not row is Dictionary: return false
		if str(key)==executor and row==contract:
			count+=1
		elif str(row.get("uid",""))==uid or str(key) in parties or str(row.get("client","")) in parties or str(row.get("helper","")) in parties:
			return false
	if count!=1: return false
	if executor!="you":
		var clients: Variant=s.get("npc_clients",{})
		if not clients is Dictionary or (clients.has(client) and str(clients[client])!=executor): return false
	var helpers: Variant=s.get("npc_helpers",{})
	if not helpers is Dictionary: return false
	if not helper.is_empty() and helpers.has(helper) and str(helpers[helper])!=executor: return false
	return true

# A durable completion key survives history retention and JSON round trips.
# The serial distinguishes two legitimate acceptances of the same offer.
static func settlement_key(contract: Dictionary,executor: String) -> String:
	var id:=str(contract.get("id",""))
	var uid:=str(contract.get("uid",""))
	var client:=str(contract.get("client",""))
	if not _whole(contract.get("accepted")) or not _whole(contract.get("settlement_serial",0)): return ""
	if int(contract.get("settlement_serial",0))<0: return ""
	var accepted:=int(contract.get("accepted",0))
	if id.is_empty() or uid.is_empty() or client.is_empty() or executor.is_empty() or accepted<1: return ""
	return JSON.stringify([id,uid,client,executor,accepted,int(contract.get("settlement_serial",0))]).sha256_text()

static func begin_contract(s: Dictionary,contract: Dictionary) -> void:
	var serial:=maxi(0,int(s.get("settlement_serial",0)))
	# Preserve known allocated serials when loading an older counter.
	for row in [s.get("active",{})]+s.get("npc_active",{}).values()+s.get("history",[])+s.get("npc_history",[]):
		if row is Dictionary: serial=maxi(serial,int(row.get("settlement_serial",0)))
	serial+=1
	s["settlement_serial"]=serial
	contract["settlement_serial"]=serial

static func already_settled(s: Dictionary,contract: Dictionary,executor: String) -> bool:
	var key:=settlement_key(contract,executor)
	if key.is_empty(): return true
	var receipts: Variant=s.get("settlement_receipts",{})
	if not receipts is Dictionary: return true
	if receipts.has(key): return true
	# Legacy history is evidence only when the exact original contract key
	# matches a closed record. Missing/pruned history is not proof of replay.
	var history: Variant=s.get("history" if executor=="you" else "npc_history",[])
	if not history is Array: return true
	for row in history:
		if not row is Dictionary or not row.has("closed") or row.get("status","")=="UNASSIGNED": continue
		if executor!="you" and str(row.get("executor",""))!=executor: continue
		if settlement_key(row,executor)==key: return true
	return false

static func mark_settled(s: Dictionary,contract: Dictionary,executor: String) -> void:
	var key:=settlement_key(contract,executor)
	if key.is_empty(): return
	if not s.has("settlement_receipts"): s["settlement_receipts"]={}
	if not s["settlement_receipts"] is Dictionary: return
	s["settlement_receipts"][key]=true

# A stamped match must belong to this borrowed account and this operator.
# Old, genuinely unstamped matches retain the existing compatibility path.
# Never infer a historical owner from the current inventory.
static func match_belongs_to_loan(result: Dictionary,contract: Dictionary,executor: String) -> bool:
	var lobby: Variant=result.get("lobby",{})
	if not lobby is Dictionary: return false
	if not lobby.has("_identity_at_start"): return true
	var stamp: Variant=lobby["_identity_at_start"]
	if not stamp is Dictionary: return false
	var slot:=str(contract.get("slot",""))
	var participant:= "you" if executor=="you" else slot
	var row: Variant=stamp.get(participant,{})
	if not row is Dictionary or row.is_empty(): return false
	return row.get("account_uid")==contract.get("uid") and row.get("slot")==slot and row.get("operator_id")==executor and row.get("owner_id")==contract.get("client")
