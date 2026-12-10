extends RefCounted
# Small transaction primitives shared by the posted-order and duo paths.
static func reserve(s: Dictionary,wallet: Dictionary,row: Dictionary) -> bool:
	var id:=str(row.get("id",""))
	var client:=str(row.get("client",""))
	var uid:=str(row.get("uid",""))
	var cost:=int(row.get("escrow",0))
	if id.is_empty() or client.is_empty() or uid.is_empty() or cost<=0 or int(wallet.get("balance",0))<cost: return false
	if s["posted"].has(id) or s["posted_clients"].has(client) or s["posted_uids"].has(uid): return false
	wallet["balance"]=int(wallet["balance"])-cost
	wallet["darknet_service_spent"]=int(wallet.get("darknet_service_spent",0))+cost
	s["posted"][id]=row.duplicate(true)
	s["posted_clients"][client]=id
	s["posted_uids"][uid]=id
	return true

static func consume(s: Dictionary,id: String) -> Dictionary:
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
