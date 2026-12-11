extends RefCounted

const Identity = preload("res://scripts/identity_link.gd")

# A public connection belongs to a specific FACEIT account, not its holder.
static func primary_uid(person: Dictionary) -> String:
	return str(person.get("faceit_account_uid","faceit_primary_"+str(person.get("id",""))))

# Stable simulated adoption without consuming gameplay randomness.
static func initialize_npc(person: Dictionary) -> void:
	Identity.initialize_npc(person)
	var id := str(person.get("id",""))
	if id.is_empty() or id=="you" or id.begins_with("npc_alt_") or bool(person.get("is_alias",false)): return
	if person.has("link_faceit_public_uid"): return
	if bool(person.get("locked",false)) or bool(person.get("darknet_contract",false)): return
	if bool(person.get("faceit_no_account",false)) or bool(person.get("account_buyer",false)): return
	var uid := primary_uid(person)
	if uid.is_empty(): return
	var chance := 85 if int(person.get("elo",0))>=2000 else 65
	person["link_faceit_public_uid"]=uid if posmod((id+"/link-public-v1").hash(),100)<chance else ""

static func npc_connected(person: Dictionary) -> bool:
	var id := str(person.get("id",""))
	if id.is_empty() or id=="you" or id.begins_with("npc_alt_") or bool(person.get("is_alias",false)): return false
	if bool(person.get("faceit_no_account",false)) or bool(person.get("account_buyer",false)) or bool(person.get("locked",false)) or bool(person.get("darknet_contract",false)): return false
	var uid := primary_uid(person)
	return not uid.is_empty() and person.get("link_faceit_public_uid","")==uid

static func own_public(account: Dictionary) -> bool:
	if bool(account.get("locked",false)) or bool(account.get("darknet_contract",false)): return false
	var uid := str(account.get("account_uid",""))
	return not uid.is_empty() and account.get("link_private_uid","")==uid and account.get("link_public_uid","")==uid


# Read-only permission boundary for current account ownership. The caller must
# normalize the career first. Never infer ownership from a nickname or friendship.
const Foundation = preload("res://scripts/identity_foundation.gd")

static func eligible(c: Dictionary, person_id: String, slot: String, uid: String) -> bool:
	if uid.is_empty() or uid!=uid.strip_edges() or person_id.is_empty() or slot.is_empty(): return false
	# The foundation snapshot tolerates malformed containers for diagnostics.
	# Verification must instead fail closed on uncertain loan evidence.
	var service: Variant=c.get("darknet_service",{})
	if not service is Dictionary: return false
	var active: Variant=service.get("active",{})
	var workers: Variant=service.get("npc_active",{})
	if not active is Dictionary or not workers is Dictionary: return false
	for contract in workers.values():
		if not contract is Dictionary: return false
	var snapshot := Foundation.snapshot(c)
	if not snapshot["issues"].is_empty() or snapshot["conflicts"].has(uid): return false
	var entry: Dictionary=snapshot["accounts"].get(uid,{})
	if entry.get("owner_id")!=person_id or entry.get("holder_id")!=person_id or entry.get("slot")!=slot or bool(entry.get("loan",false)): return false
	var inventory: Dictionary=c.get("faceit_accounts",{})
	if person_id=="you":
		var account: Variant=inventory.get("own",{}).get(slot)
		return account is Dictionary and account.get("account_uid")==uid and account.get("owner")=="you" and not bool(account.get("locked",false)) and not bool(account.get("darknet_contract",false))
	if slot!=person_id: return false
	for raw in c.get("faceit_players",[]):
		if not raw is Dictionary or raw.get("id")!=person_id: continue
		return not raw.has("retired_day") and not bool(raw.get("retired",false)) and not bool(raw.get("locked",false)) and not bool(raw.get("darknet_contract",false)) and not bool(raw.get("faceit_no_account",false)) and primary_uid(raw)==uid and not Identity.npc_identity(raw).is_empty()
	return false

static func own_connected(c: Dictionary, slot: String) -> bool:
	var account: Variant=c.get("faceit_accounts",{}).get("own",{}).get(slot)
	if not account is Dictionary: return false
	var uid: Variant=account.get("account_uid")
	return uid is String and account.get("link_private_uid")==uid and not Identity.player_author(c.get("link_channels",{})).is_empty() and eligible(c,"you",slot,uid)

static func public_npc(c: Dictionary, person: Dictionary) -> bool:
	var id := str(person.get("id",""))
	return npc_connected(person) and eligible(c,id,id,primary_uid(person))

static func change_own(c: Dictionary, slot: String, uid: String, action: String) -> bool:
	var state: Dictionary=c.get("faceit_accounts",{})
	var account: Variant=state.get("own",{}).get(slot)
	if not account is Dictionary or uid.is_empty() or account.get("account_uid")!=uid or account.get("owner")!="you": return false
	# Revocation remains possible for an inactive, locked or unregistered account.
	if action=="DISCONNECT":
		account.erase("link_private_uid")
		account.erase("link_public_uid")
		return true
	if action=="HIDE":
		account.erase("link_public_uid")
		return true
	if action not in ["CONNECT","PUBLISH"] or state.get("active")!=slot or not bool(state.get("signed_in",false)) or Identity.player_author(c.get("link_channels",{})).is_empty() or not eligible(c,"you",slot,uid): return false
	if action=="CONNECT":
		account["link_private_uid"]=uid
		# Connecting never implicitly publishes an old or malformed marker.
		account.erase("link_public_uid")
		return true
	if account.get("link_private_uid")!=uid: return false
	account["link_public_uid"]=uid
	return true

# A viewer can see a public link, not the account's private verification.
# This is a disclosure of one current account, not other aliases or owner history.
static func visible(c: Dictionary, profile: Dictionary, viewer: String="you") -> bool:
	var id := str(profile.get("id",""))
	if id=="you":
		var state: Dictionary=c.get("faceit_accounts",{})
		var slot := str(state.get("active",""))
		var account: Variant=state.get("own",{}).get(slot)
		if not account is Dictionary or not own_connected(c,slot): return false
		return viewer=="you" or own_public(account)
	return public_npc(c,profile)
