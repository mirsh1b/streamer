extends RefCounted
# Only case openings and actual CYBERSHOKE rewards mint tradeable skins.
# Legacy holdings remain in collections; unproven items cannot re-enter circulation.
const VERSION := 1

static func owner_key(owner: String) -> String:
	return "faceit_you_main" if owner=="you" else owner

static func has(s: Dictionary,owner: String,id: String) -> bool:
	return bool(s.get("earned_skin_owners",{}).get(owner_key(owner),{}).get(id,false))

static func mark(s: Dictionary,owner: String,id: String) -> void:
	if owner.is_empty() or id.is_empty(): return
	if not s.get("earned_skin_owners") is Dictionary: s["earned_skin_owners"]={}
	var key := owner_key(owner)
	if not s["earned_skin_owners"].get(key) is Dictionary: s["earned_skin_owners"][key]={}
	s["earned_skin_owners"][key][id]=true

static func remove(s: Dictionary,owner: String,id: String) -> void:
	var owners: Dictionary=s.get("earned_skin_owners",{})
	var key := owner_key(owner)
	if owners.get(key) is Dictionary:
		owners[key].erase(id)
		if owners[key].is_empty(): owners.erase(key)

static func holdings(s: Dictionary,owner: String) -> Array:
	var key := owner_key(owner)
	if key=="faceit_you_main": return s.get("own",[])
	if s.get("account_items",{}).has(key): return s["account_items"].get(key,[])
	return s.get("npc",{}).get(key,{}).get("ids",[])

static func ensure(s: Dictionary) -> void:
	if int(s.get("earned_supply_version",0))>=VERSION: return
	# Old exchange units mixed seeded and earned copies without instance IDs.
	# Do not assume provenance or replenish catalog stock. Keep private items
	# and all transaction history. Only explicit case evidence unlocks resale.
	s["stock"]={}
	s["flow"]={}
	s["earned_skin_owners"]={}
	var results: Dictionary=s.get("account_case_results",{}) if s.get("account_case_results",{}) is Dictionary else {}
	if not results.has("faceit_you_main"):
		results=results.duplicate()
		results["faceit_you_main"]=s.get("case_last_batch",[])
	for owner in results:
		var rows: Variant=results[owner]
		if not rows is Array: continue
		for row in rows:
			if not row is Dictionary or bool(row.get("duplicate",true)): continue
			var id := str(row.get("id",""))
			# A retained result is not proof of the current copy after a sale
			# and reacquisition; reject when the retained trade log shows a sale.
			if id in holdings(s,str(owner)) and not _later_trade(s,str(owner),id,int(row.get("day",0))):
				mark(s,str(owner),id)
	var listings: Dictionary=s.get("listings",{}) if s.get("listings",{}) is Dictionary else {}
	for owner in listings.keys():
		var row: Variant=listings[owner]
		if row is Dictionary and str(row.get("source",""))=="case":
			var id := str(row.get("id",""))
			if id in holdings(s,str(owner)) and not _later_trade(s,str(owner),id,int(row.get("created",0))):
				mark(s,str(owner),id)
		if not row is Dictionary or not has(s,str(owner),str(row.get("id",""))): listings.erase(owner)
	var personal: Dictionary=s.get("player_listings",{}) if s.get("player_listings",{}) is Dictionary else {}
	for id in personal.keys():
		if not has(s,"you",str(id)): personal.erase(id)
	s["friend_offer"]={}
	s["earned_supply_version"]=VERSION

static func _later_trade(s: Dictionary,owner: String,id: String,day: int) -> bool:
	for field in ["recent","player_history"]:
		for row in s.get(field,[]):
			if not row is Dictionary or int(row.get("day",0))<day or row.has("case"): continue
			if str(row.get("id",""))!=id and str(row.get("swap",""))!=id: continue
			if owner_key(str(row.get("account_uid",row.get("owner",""))))==owner_key(owner) or owner_key(str(row.get("seller","")))==owner_key(owner):
				return true
	return false
