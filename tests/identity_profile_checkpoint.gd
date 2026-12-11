extends RefCounted
const Evidence = preload("res://scripts/identity_match_evidence.gd")

# Compare the JSON representation one record at a time: raw _read converts
# integers to floats, while the actual saved values must not change. Avoid
# allocating a second copy of the complete archive just for diagnostics.
static func _same_record(a: Variant,b: Variant) -> bool:
	if a==b: return true
	return JSON.stringify(JSON.parse_string(JSON.stringify(a)))==JSON.stringify(JSON.parse_string(JSON.stringify(b)))

static func _same_rows(a: Variant,b: Variant) -> bool:
	if a is Dictionary and b is Dictionary:
		if a.size()!=b.size(): return false
		for key in a:
			if not b.has(key) or not _same_record(a[key],b[key]): return false
		return true
	if a is Array and b is Array:
		if a.size()!=b.size(): return false
		for i in range(a.size()):
			if not _same_record(a[i],b[i]): return false
		return true
	return false

# The newly introduced private person-level state is not account history.
# Missing roots are legitimate on older saves; a present root must survive.
static func _optional_dict(c: Dictionary, restored: Dictionary, field: String) -> bool:
	if c.has(field)!=restored.has(field): return false
	if not c.has(field): return true
	return c[field] is Dictionary and restored[field] is Dictionary and _same_rows(c[field],restored[field])

static func _inbox_equal(c: Dictionary, restored: Dictionary) -> bool:
	const FIELD:="link_private_inbox"
	if c.has(FIELD)!=restored.has(FIELD): return false
	if not c.has(FIELD): return true
	var a: Variant=c[FIELD]
	var b: Variant=restored[FIELD]
	if not a is Dictionary or not b is Dictionary or a.size()!=b.size(): return false
	if not a.get("people") is Dictionary or not b.get("people") is Dictionary: return false
	for key in a:
		if not b.has(key): return false
		if key=="people":
			if not _same_rows(a[key],b[key]): return false
		elif not _same_record(a[key],b[key]): return false
	return true

static func _count(value: Variant) -> int:
	return value.size() if value is Dictionary else 0

# Read-only diagnostic, not normalization or ownership proof. Counts only
# in the result: no private identifiers or evidence in shared workflow logs.
static func inspect(c: Dictionary, restored: Dictionary) -> Dictionary:
	var start:=Time.get_ticks_usec()
	var original:=Evidence.scan(c)
	var audit_us:=Time.get_ticks_usec()-start
	start=Time.get_ticks_usec()
	var reserved:=Evidence.reserved_uids(c)
	var reserve_us:=Time.get_ticks_usec()-start
	var reloaded:=Evidence.scan(restored)
	var archive: Variant=c.get("profile_match_archive",{})
	var loaded_archive: Variant=restored.get("profile_match_archive",{})
	var same: bool=original==reloaded and reserved.size()==original["refs"].size()
	for uid in original["refs"]:
		if not reserved.has(uid): same=false
	var stamps:=0
	var receipts:=0
	if archive is Dictionary and loaded_archive is Dictionary:
		for field in ["identity_by_match","background_settlement_receipts"]:
			var rows: Variant=archive.get(field,{})
			if not rows is Dictionary or not _same_rows(rows,loaded_archive.get(field,{})): same=false
			elif field=="identity_by_match": stamps=rows.size()
			else: receipts=rows.size()
		# Team-only match dialogue is distinct from the public card and stamp.
		if not _optional_dict(archive,loaded_archive,"dialogue_by_match"): same=false
	else: same=false
	var inventory: Variant=c.get("faceit_accounts",{})
	var loaded_inventory: Variant=restored.get("faceit_accounts",{})
	if not inventory is Dictionary or not loaded_inventory is Dictionary: same=false
	else:
		for field in ["next_alt_serial","next_npc_serial"]:
			if inventory.has(field)!=loaded_inventory.has(field) or not _same_record(inventory.get(field),loaded_inventory.get(field)): same=false
	var background: Variant=c.get("background_simulation",{})
	var loaded_background: Variant=restored.get("background_simulation",{})
	if not background is Dictionary or not loaded_background is Dictionary: same=false
	elif background.has("identity_completed_day")!=loaded_background.has("identity_completed_day") or not _same_record(background.get("identity_completed_day"),loaded_background.get("identity_completed_day")): same=false
	var recovery:=0
	for field in ["recovery_background_results","recovery_faceit_results"]:
		var rows: Variant=c.get(field,[])
		if not rows is Array or not _same_rows(rows,restored.get(field,[])): same=false
		else: recovery+=rows.size()
	for field in ["identity_knowledge_v1","identity_account_suspicion_v1","identity_suspicion_last_shared","link_disclosure_pending_v1"]:
		if not _optional_dict(c,restored,field): same=false
	if not _inbox_equal(c,restored): same=false
	var inbox: Variant=c.get("link_private_inbox",{})
	var inbox_people:=_count(inbox.get("people",{})) if inbox is Dictionary else 0
	return {"verified":same,"uids":reserved.size(),"issues":original["issues"].size(),"stamps":stamps,"receipts":receipts,"recovery":recovery,"audit_us":audit_us,"reserve_us":reserve_us,"knowledge_observers":_count(c.get("identity_knowledge_v1",{})),"suspicion_observers":_count(c.get("identity_account_suspicion_v1",{})),"inbox_people":inbox_people}
