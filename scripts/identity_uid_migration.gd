extends RefCounted
const MatchEvidence = preload("res://scripts/identity_match_evidence.gd")

# Repair existing allocation counters from surviving evidence. A slot is not
# an account UID; a sold or borrowed UID can live under a different holder.
# Call only on the slow account-normalization path, never per simulation tick.
static func _dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}

static func _serial(raw: String) -> int:
	# Reject signs, noncanonical leading zeros and unsafe JSON integers.
	if not raw.is_valid_int(): return 0
	var n := int(raw)
	return n if n>0 and n<9007199254740991 and str(n)==raw else 0

static func _counter(value: Variant) -> int:
	if not (value is int or value is float) or not is_finite(float(value)):
		return 1
	return maxi(1,int(value))

static func _observe(uid: Variant, marks: Dictionary) -> void:
	if not uid is String: return
	var value: String=uid
	if value.begins_with("faceit_you_alt_"):
		var n := _serial(value.trim_prefix("faceit_you_alt_"))
		if n>0: marks["you"]=maxi(int(marks["you"]),n+1)
		return
	var rest := ""
	if value.begins_with("npc_alt_"):
		rest=value.trim_prefix("npc_alt_")
	elif value.begins_with("faceit_registered_npc_"):
		rest=value.trim_prefix("faceit_registered_npc_")
	else: return
	var split := rest.rfind("_")
	if split<=0: return
	var n := _serial(rest.substr(split+1))
	if n==0: return
	var owner := "npc_"+rest.left(split)
	var npc: Dictionary=marks["npc"]
	npc[owner]=maxi(int(npc.get(owner,1)),n+1)

static func _rows(value: Variant) -> Array:
	if value is Dictionary: return value.values()
	if value is Array: return value
	return []

static func _history(value: Variant, marks: Dictionary) -> void:
	for raw in _rows(value):
		var row := _dict(raw)
		_observe(row.get("uid"),marks)
		_observe(row.get("account_uid"),marks)

static func repair(c: Dictionary, accounts: Dictionary) -> void:
	var marks := {"you":1,"npc":{}}
	var own := _dict(accounts.get("own"))
	for slot in own:
		if slot is String and slot.begins_with("alt_"):
			_observe("faceit_you_"+slot,marks)
		_observe(_dict(own[slot]).get("account_uid"),marks)
	var aliases := _dict(accounts.get("npc"))
	var generations := _dict(c.get("npc_generations"))
	for rows in [aliases,_dict(generations.get("retired_aliases"))]:
		for slot in rows:
			_observe(slot,marks)
			_observe(_dict(rows[slot]).get("account_uid"),marks)
	for rows in [c.get("faceit_players",[]),generations.get("retired",{})]:
		for raw in _rows(rows):
			_observe(_dict(raw).get("faceit_account_uid"),marks)
	var trade := _dict(c.get("darknet_market"))
	for key in ["listings","cost_basis"]:
		for uid in _dict(trade.get(key)):
			_observe(uid,marks)
	_history(trade.get("history"),marks)
	var service := _dict(c.get("darknet_service"))
	_history([service.get("active")],marks)
	for key in ["npc_active","history","npc_history","posted"]:
		_history(service.get(key),marks)
	for uid in _dict(service.get("posted_uids")):
		_observe(uid,marks)
	_history(_dict(c.get("faceit_moderation")).get("loss_ledger"),marks)
	# Match evidence reserves the UID even after the last account is deleted.
	var historical := MatchEvidence.reserved_uids(c,accounts)
	for uid in historical: _observe(uid,marks)
	# Counters are monotonic; do not lower an existing valid high-water mark.
	accounts["next_alt_serial"]=maxi(_counter(accounts.get("next_alt_serial",1)),int(marks["you"]))
	var serials := _dict(accounts.get("next_npc_serial"))
	for owner in marks["npc"]:
		serials[owner]=maxi(_counter(serials.get(owner,1)),int(marks["npc"][owner]))
	accounts["next_npc_serial"]=serials
