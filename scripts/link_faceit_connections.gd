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
