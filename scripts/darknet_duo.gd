extends RefCounted
# Matchmaking helpers only. No account, rating or money mutation.
const MAX_GAP := 350
static func loan(p: Dictionary) -> bool:
	return not str(p.get("darknet_duo_partner","")).is_empty()
static func pair(players: Array) -> Array:
	var by_id:={}
	for p in players:
		by_id[str(p["id"])]=p
	for p in players:
		var partner:=str(p.get("darknet_duo_partner",""))
		if partner.is_empty(): continue
		var h: Dictionary=by_id.get(partner,{})
		if h.is_empty() or h==p or loan(h) or absi(int(h["elo"])-int(p["elo"]))>MAX_GAP: continue
		return [p,h]
	return []
static func played(result: Dictionary,account: String,helper: String) -> bool:
	if account.is_empty() or helper.is_empty() or account==helper: return false
	var grouped:=false
	for group in result.get("lobby",{}).get("party_groups",[]):
		if account in group and helper in group: grouped=true
	if not grouped: return false
	var a:=-1
	var b:=-2
	for row in result.get("scoreboard",[]):
		if str(row.get("id",""))==account: a=int(row.get("team",-1))
		if str(row.get("id",""))==helper: b=int(row.get("team",-2))
	return a>=0 and a==b
