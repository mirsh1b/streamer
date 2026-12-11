extends RefCounted
const Ledger = preload("res://scripts/darknet_order_ledger.gd")
const INDEXES := ["posted_clients","posted_uids","npc_clients","npc_helpers"]

# Only reconstruct absent derived entries. Never overwrite a contradictory
# index, create a contract, change a wallet or move account/history data.
static func _can_index(index: Dictionary,key: String,value: String) -> bool:
	if key.is_empty() or value.is_empty(): return false
	if index.has(key) and index[key]!=value: return false
	for old in index:
		if old!=key and index[old]==value: return false
	return true

static func _add(plan: Dictionary,s: Dictionary,index: String,key: String,value: String) -> void:
	if not s.get(index,{}).has(key):
		if not plan.has(index): plan[index]={}
		plan[index][key]=value

static func _overlap(row: Dictionary,executor: String,post: Dictionary) -> bool:
	return row.get("uid")==post.get("uid") or post.get("client") in [executor,row.get("client"),row.get("helper")]

static func plan(c: Dictionary) -> Dictionary:
	var s: Variant=c.get("darknet_service",{})
	if not s is Dictionary: return {}
	for key in INDEXES+["posted","active","npc_active"]:
		if not s.get(key,{}) is Dictionary: return {}
	var posted: Dictionary=s.get("posted",{})
	var active: Dictionary=s.get("active",{})
	var loans: Dictionary=s.get("npc_active",{})
	for raw in posted.values()+loans.values():
		if not raw is Dictionary: return {}
	var patch := {}
	for id in posted:
		var row: Dictionary=posted[id]
		if not bool(row.get("reserved",false)) or not Ledger.posted_valid(s,str(id)): continue
		var conflict := not active.is_empty() and _overlap(active,"you",row)
		for executor in loans:
			if _overlap(loans[executor],str(executor),row): conflict=true
		if conflict: continue
		var client: String=row["client"]
		var uid: String=row["uid"]
		if not _can_index(s.get("posted_clients",{}),client,str(id)) or not _can_index(s.get("posted_uids",{}),uid,str(id)): continue
		_add(patch,s,"posted_clients",client,str(id))
		_add(patch,s,"posted_uids",uid,str(id))
	var accounts: Variant=c.get("faceit_accounts",{})
	if not accounts is Dictionary or not accounts.get("npc",{}) is Dictionary: return patch
	var aliases: Dictionary=accounts.get("npc",{})
	for executor in loans:
		var row: Dictionary=loans[executor]
		var lead := str(executor)
		if lead=="you" or row.get("executor")!=lead: continue
		if not Ledger.unique_loan(s,row,lead) or Ledger.already_settled(s,row,lead): continue
		var uid := str(row.get("uid",""))
		var slot := str(row.get("slot",""))
		var account: Variant=aliases.get(slot,{})
		if not account is Dictionary or not bool(account.get("locked",false)): continue
		if not Ledger.unique_live_uid(c,uid,lead,slot): continue
		var conflict := false
		for post in posted.values():
			if _overlap(row,lead,post): conflict=true
		if conflict: continue
		var client := str(row.get("client",""))
		var helper := str(row.get("helper",""))
		if not _can_index(s.get("npc_clients",{}),client,lead): continue
		if not helper.is_empty() and not _can_index(s.get("npc_helpers",{}),helper,lead): continue
		_add(patch,s,"npc_clients",client,lead)
		if not helper.is_empty(): _add(patch,s,"npc_helpers",helper,lead)
	return patch

static func apply(c: Dictionary) -> int:
	var patch := plan(c)
	if patch.is_empty(): return 0
	var s: Dictionary=c["darknet_service"]
	var count := 0
	for index in patch:
		if not s.has(index): s[index]={}
		for key in patch[index]:
			s[index][key]=patch[index][key]
			count+=1
	return count
