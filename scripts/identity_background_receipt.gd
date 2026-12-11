extends RefCounted

# Private completion evidence, not a replay queue. Keep it with the existing
# match archive; a missing receipt (old/pruned history) never proves absence.
const Guard = preload("res://scripts/identity_background_settlement.gd")
const Session = preload("res://scripts/identity_match_session.gd")
const FIELD := "background_settlement_receipts"

static func prepare(job: Dictionary, result: Dictionary, day: int) -> Dictionary:
	# Prehistory generation keeps its existing path and memory footprint.
	if day<=0: return {}
	var stamp := Guard._dict(Guard._dict(job.get("lobby")).get(Session.KEY))
	if stamp.size()!=10 or Guard._dict(result.get("lobby")).get(Session.KEY)!=stamp: return {}
	if not Guard._integer(job.get("seed")) or not Guard._integer(result.get("seed")) or job["seed"]!=result["seed"]: return {}
	if not job.get("map") is String or job["map"].is_empty() or result.get("map")!=job["map"]: return {}
	# A different outcome for the same day/seed/map/participants is a conflict,
	# not another award. The full canonical recovery key distinguishes evidence.
	var job_id := JSON.stringify([day,int(job["seed"]),job["map"],stamp]).sha256_text()
	return {"job_id":job_id,"result_id":Guard._recovery_key(job,result,day),"day":day}

static func _valid(row: Variant) -> bool:
	return row is Dictionary and row.get("result_id") is String and row["result_id"].length()==64 and row["result_id"].is_valid_hex_number(false) and row.get("match_id") is String and not row["match_id"].is_empty() and Guard._integer(row.get("day")) and row["day"]>0

static func _card(archive: Dictionary, prehistory: Variant, id: String) -> Dictionary:
	var card := Guard._dict(Guard._dict(archive.get("maps")).get(id))
	if not card.is_empty(): return card
	if not prehistory is Dictionary or prehistory.get("version")!=2 or not prehistory.get("maps") is Array or not id.is_valid_int(): return {}
	var serial := int(id)
	if serial<1 or serial>prehistory["maps"].size() or str(serial)!=id: return {}
	return Guard._dict(prehistory["maps"][serial-1])

static func conflict(c: Dictionary, receipt: Dictionary) -> String:
	if receipt.is_empty(): return ""
	var archive: Variant=c.get("profile_match_archive",{})
	if not archive is Dictionary: return "INVALID_RECEIPT_LEDGER"
	var rows: Variant=archive.get(FIELD,{})
	if not rows is Dictionary: return "INVALID_RECEIPT_LEDGER"
	var key: String=receipt["job_id"]
	if not rows.has(key): return ""
	var old: Variant=rows[key]
	if not _valid(old) or old["day"]!=receipt["day"] or _card(archive,c.get("world_prehistory"),old["match_id"]).get("day")!=receipt["day"]:
		return "INVALID_SETTLEMENT_RECEIPT"
	return "ALREADY_SETTLED" if old["result_id"]==receipt["result_id"] else "SETTLEMENT_CONFLICT"

# Called only after all normal per-match effects, with no yield in between.
# This records completion in the career, not an independent disk transaction.
static func record(c: Dictionary, receipt: Dictionary, match_id: String) -> bool:
	if receipt.is_empty(): return true
	if match_id.is_empty() or not conflict(c,receipt).is_empty(): return false
	var archive := Guard._dict(c.get("profile_match_archive"))
	if Guard._dict(Guard._dict(archive.get("maps")).get(match_id)).get("day")!=receipt["day"]: return false
	if not archive.has(FIELD): archive[FIELD]={}
	archive[FIELD][receipt["job_id"]]={"result_id":receipt["result_id"],"match_id":match_id,"day":receipt["day"]}
	return true

# Read-only reconciliation of retained recovery evidence. UNPROVEN is never
# permission to settle, even if a current account still has the same UID.
static func inspect(c: Dictionary, entry: Dictionary) -> String:
	if not entry.get("recovery_job") is Dictionary or not Guard._integer(entry.get("recovery_day")): return "INVALID_RECOVERY"
	var result := entry.duplicate()
	for field in ["recovery_job","recovery_day","recovery_reason","recovery_id"]: result.erase(field)
	var receipt := prepare(entry["recovery_job"],result,int(entry["recovery_day"]))
	if receipt.is_empty(): return "UNPROVEN"
	if entry.has("recovery_id") and entry["recovery_id"]!=receipt["result_id"]: return "INVALID_RECOVERY"
	var reason := conflict(c,receipt)
	return "UNPROVEN" if reason.is_empty() else reason

# Called with the existing archive prune, not on every tick. Malformed rows
# are retained for review; a pruned receipt is explicitly unproven history.
static func prune(archive: Dictionary, prehistory: Variant) -> void:
	var rows: Variant=archive.get(FIELD)
	if not rows is Dictionary: return
	for key in rows.keys():
		var row: Variant=rows[key]
		if _valid(row) and _card(archive,prehistory,row["match_id"]).is_empty(): rows.erase(key)
