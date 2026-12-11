extends RefCounted

# Private completion evidence, not a replay queue. Missing/pruned history
# never authorizes replay. No receipt is created for generated prehistory.
const Guard = preload("res://scripts/identity_background_settlement.gd")
const Session = preload("res://scripts/identity_match_session.gd")
const Snapshot = preload("res://scripts/news_event_snapshot.gd")
const FIELD := "background_settlement_receipts"

static func _digest(value: Variant) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(value))).sha256_text()

# Public card settlement adds actual Elo fields and multi; those are not
# combat evidence. All other projected card fields must still match.
static func _card_hash(card: Dictionary, stamp: Dictionary) -> String:
	if card.is_empty() or stamp.size()!=10: return ""
	var projection := Snapshot.match_card(card)
	if projection.is_empty(): return ""
	for row in projection["scoreboard"]:
		for key in ["elo_before","elo_after","elo_delta_actual"]: row.erase(key)
	var order := Snapshot.round_order(card)
	return _digest([projection,order,stamp])

static func prepare(job: Dictionary, result: Dictionary, day: int) -> Dictionary:
	if day<=0: return {}
	var lobby := Guard._dict(job.get("lobby"))
	var stamp := Guard._dict(lobby.get(Session.KEY))
	if stamp.size()!=10 or Guard._dict(result.get("lobby")).get(Session.KEY)!=stamp: return {}
	if not Guard._integer(job.get("seed")) or not Guard._integer(result.get("seed")) or job["seed"]!=result["seed"]: return {}
	if not job.get("map") is String or job["map"].is_empty() or result.get("map")!=job["map"]: return {}
	var card := Snapshot.match_card(result)
	if card.is_empty(): return {}
	card["round_order"]=Snapshot.round_order(result)
	var teams := [[],[]]
	var uids := {}
	var operators := {}
	var sides := {}
	for row in card["scoreboard"]: sides[row["id"]]=row["team"]
	for side in range(2):
		var members: Variant=lobby.get("ours" if side==0 else "theirs")
		if not members is Array or members.size()!=5: return {}
		for member in members:
			var id := Session._id(Guard._dict(member).get("id"))
			var row := Guard._dict(stamp.get(id))
			var uid := Session._id(row.get("account_uid"))
			var operator := Session._id(row.get("operator_id"))
			if id.is_empty() or id=="you" or uid.is_empty() or operator.is_empty() or uids.has(uid) or operators.has(operator) or sides.get(id)!=side: return {}
			if row.get("slot")!=id or Session._id(row.get("nick")).is_empty() or Session._id(row.get("owner_id")).is_empty(): return {}
			uids[uid]=true
			operators[operator]=true
			teams[side].append(JSON.stringify([uid,operator]))
		teams[side].sort()
	# Presentation changes cannot create a new logical job. Full evidence
	# still differentiates conflicting outcomes for the same logical job.
	var job_id := _digest([day,int(job["seed"]),job["map"],teams])
	var proof := _card_hash(card,stamp)
	if proof.is_empty(): return {}
	return {"job_id":job_id,"result_id":Guard._recovery_key(job,result,day),"day":day,"card_hash":proof}

static func _hex(value: Variant) -> bool:
	return value is String and value.length()==64 and value.is_valid_hex_number(false)

static func _valid(row: Variant) -> bool:
	return row is Dictionary and _hex(row.get("result_id")) and _hex(row.get("card_hash")) and row.get("match_id") is String and not row["match_id"].is_empty() and Guard._integer(row.get("day")) and row["day"]>0

static func _card(archive: Dictionary, prehistory: Variant, id: String) -> Dictionary:
	var card := Guard._dict(Guard._dict(archive.get("maps")).get(id))
	if not card.is_empty(): return card
	if not prehistory is Dictionary or prehistory.get("version")!=2 or not prehistory.get("maps") is Array or not id.is_valid_int(): return {}
	var serial := int(id)
	if serial<1 or serial>prehistory["maps"].size() or str(serial)!=id: return {}
	return Guard._dict(prehistory["maps"][serial-1])

static func _linked(c: Dictionary, archive: Dictionary, row: Dictionary) -> bool:
	var id: String=row["match_id"]
	var card := _card(archive,c.get("world_prehistory"),id)
	var stamp := Guard._dict(Guard._dict(archive.get("identity_by_match")).get(id))
	return card.get("day")==row["day"] and _card_hash(card,stamp)==row["card_hash"]

static func conflict(c: Dictionary, receipt: Dictionary) -> String:
	if receipt.is_empty(): return ""
	var archive: Variant=c.get("profile_match_archive",{})
	if not archive is Dictionary: return "INVALID_RECEIPT_LEDGER"
	var rows: Variant=archive.get(FIELD,{})
	if not rows is Dictionary: return "INVALID_RECEIPT_LEDGER"
	var key: String=receipt["job_id"]
	if not rows.has(key): return ""
	var old: Variant=rows[key]
	if not _valid(old) or old["day"]!=receipt["day"] or not _linked(c,archive,old): return "INVALID_SETTLEMENT_RECEIPT"
	return "ALREADY_SETTLED" if old["result_id"]==receipt["result_id"] and old["card_hash"]==receipt["card_hash"] else "SETTLEMENT_CONFLICT"

# Only after all synchronous per-match effects, before yielding.
static func record(c: Dictionary, receipt: Dictionary, match_id: String) -> bool:
	if receipt.is_empty(): return true
	if match_id.is_empty() or not conflict(c,receipt).is_empty(): return false
	var archive := Guard._dict(c.get("profile_match_archive"))
	var row := {"result_id":receipt["result_id"],"match_id":match_id,"day":receipt["day"],"card_hash":receipt["card_hash"]}
	if not _linked(c,archive,row): return false
	if not archive.has(FIELD): archive[FIELD]={}
	archive[FIELD][receipt["job_id"]]=row
	return true

static func inspect(c: Dictionary, entry: Dictionary) -> String:
	if not entry.get("recovery_job") is Dictionary or not Guard._integer(entry.get("recovery_day")): return "INVALID_RECOVERY"
	var result := entry.duplicate()
	for field in ["recovery_job","recovery_day","recovery_reason","recovery_id"]: result.erase(field)
	var receipt := prepare(entry["recovery_job"],result,int(entry["recovery_day"]))
	if entry.has("recovery_id") and entry["recovery_id"]!=Guard._recovery_key(entry["recovery_job"],result,int(entry["recovery_day"])): return "INVALID_RECOVERY"
	if receipt.is_empty(): return "UNPROVEN"
	var reason := conflict(c,receipt)
	return "UNPROVEN" if reason.is_empty() else reason

static func prune(archive: Dictionary, prehistory: Variant) -> void:
	var rows: Variant=archive.get(FIELD)
	if not rows is Dictionary: return
	for key in rows.keys():
		var row: Variant=rows[key]
		if _valid(row) and _card(archive,prehistory,row["match_id"]).is_empty(): rows.erase(key)
