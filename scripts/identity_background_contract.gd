extends RefCounted

# Main-thread, same-pass contract evidence. Never give workers mutable
# contract references, and never reconstruct references from a saved result.
const KEY := "_identity_contracts_at_start"
const FIELDS := ["id","kind","uid","slot","client","executor","accepted","start_matches","helper","helper_account"]

static func capture(c: Dictionary, lobby: Dictionary) -> Dictionary:
	var snapshot := {"valid":false,"proof":{},"refs":{}}
	var stamp: Variant=lobby.get("_identity_at_start")
	if not stamp is Dictionary or stamp.size()!=10: return snapshot
	var service: Variant=c.get("darknet_service",{})
	if not service is Dictionary: return snapshot
	var active: Variant=service.get("npc_active",{})
	var helpers: Variant=service.get("npc_helpers",{})
	if not active is Dictionary or not helpers is Dictionary: return snapshot
	for row in stamp.values():
		if not row is Dictionary or not row.get("operator_id") is String or row["operator_id"].is_empty(): return snapshot
		var operator: String=row["operator_id"]
		var direct: bool=active.has(operator)
		var assists: bool=helpers.has(operator)
		if not direct and not assists: continue
		if direct and assists: return snapshot
		var lead: Variant=operator if direct else helpers[operator]
		if not lead is String or lead.is_empty() or lead=="you" or (assists and lead==operator): return snapshot
		var contract: Variant=active.get(lead)
		if not contract is Dictionary or contract.is_empty(): return snapshot
		if contract.get("kind")!="BOOST" or contract.get("executor")!=lead: return snapshot
		if assists and contract.get("helper")!=operator: return snapshot
		if direct and (contract.get("uid")!=row.get("account_uid") or contract.get("slot")!=row.get("slot") or contract.get("client")!=row.get("owner_id")): return snapshot
		if assists and contract.get("helper_account")!=row.get("slot"): return snapshot
		var identity := {}
		for field in FIELDS:
			if not contract.has(field): continue
			var value: Variant=contract[field]
			if not (value is String or value is int or value is float): return snapshot
			identity[field]=value
		snapshot["proof"][operator]={"lead":lead,"role":"executor" if direct else "helper","identity":identity}
		snapshot["refs"][lead]=contract
	snapshot["valid"]=true
	return snapshot

# Keep scalar evidence with the original job for diagnostics, while refs
# stay in the coordinator's local array (not in the career or worker input).
static func freeze(c: Dictionary, job: Dictionary) -> Dictionary:
	var snapshot := capture(c,job["lobby"])
	if not snapshot["proof"].is_empty() or not snapshot["valid"]:
		job[KEY]={"valid":snapshot["valid"],"participants":snapshot["proof"].duplicate(true)}
	return snapshot

static func verify(c: Dictionary, job: Dictionary, before: Dictionary) -> String:
	if not bool(before.get("valid",false)): return "INVALID_CONTRACT_EVIDENCE"
	var current := capture(c,job["lobby"])
	if not current["valid"] or current["proof"]!=before["proof"]: return "CONTRACT_CHANGED"
	for lead in before["refs"]:
		if not current["refs"].has(lead) or not is_same(current["refs"][lead],before["refs"][lead]): return "CONTRACT_REPLACED"
	return ""
