extends RefCounted

# Main-thread gate for the compact result of one background match. It must
# run before *any* per-match settlement, including social and recycle effects.
const Session = preload("res://scripts/identity_match_session.gd")
const Roster = preload("res://scripts/roster_lookup.gd")
const RECOVERY := "recovery_background_results"

static func _dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}

static func _integer(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value)==floorf(float(value)) and absf(float(value))<9007199254740991.0

static func verify(c: Dictionary, job: Dictionary, result: Dictionary, group: Array, persons: Dictionary) -> String:
	var lobby := _dict(job.get("lobby"))
	var stamp := _dict(lobby.get(Session.KEY))
	if stamp.size()!=10 or not _dict(result.get("lobby")).get(Session.KEY) is Dictionary or result["lobby"][Session.KEY]!=stamp:
		return "STAMP_MISMATCH"
	if not _integer(result.get("seed")) or not _integer(job.get("seed")) or result["seed"]!=job["seed"] or not result.get("map") is String or not job.get("map") is String or result["map"]!=job["map"]:
		return "JOB_MISMATCH"
	for field in ["our_score","enemy_score","round_count","elo_delta"]:
		if not _integer(result.get(field)): return "INVALID_RESULT"
	if int(result["our_score"])<0 or int(result["enemy_score"])<0 or int(result["round_count"])<=0 or int(result["our_score"])+int(result["enemy_score"])!=int(result["round_count"]) or not result.get("won") is bool:
		return "INVALID_RESULT"
	var board: Variant=result.get("scoreboard")
	if not board is Array or board.size()!=10 or group.size()!=10:
		return "ROSTER_MISMATCH"
	var roster: Variant=c.get("faceit_players")
	if not roster is Array: return "ROSTER_MISMATCH"
	var expected := {}
	var uids := {}
	var operators := {}
	for side in range(2):
		var team: Variant=lobby.get("ours" if side==0 else "theirs")
		if not team is Array or team.size()!=5: return "ROSTER_MISMATCH"
		for i in range(5):
			var id := Session._id(_dict(team[i]).get("id"))
			if id.is_empty() or id=="you" or expected.has(id) or Session._id(_dict(group[side*5+i]).get("id"))!=id:
				return "ROSTER_MISMATCH"
			var row := _dict(stamp.get(id))
			var operator := Session._id(row.get("operator_id"))
			var uid := Session._id(row.get("account_uid"))
			if operator.is_empty() or uid.is_empty() or uids.has(uid) or operators.has(operator):
				return "AMBIGUOUS_IDENTITY"
			if Session._id(row.get("slot"))!=id or Session._id(row.get("nick")).is_empty() or not row.get("owner_id") is String:
				return "AMBIGUOUS_IDENTITY"
			var person := Roster.active(roster,operator)
			# The old settlement loop still writes through its original person
			# index. Reject stale references even if the replacement has the UID.
			if not is_same(person,persons.get(operator)) or not Session.matches_npc(c,lobby,id,person):
				return "STALE_SESSION"
			expected[id]=side
			uids[uid]=true
			operators[operator]=true
	for raw in board:
		var row := _dict(raw)
		var id := Session._id(row.get("id"))
		if not expected.has(id) or not _integer(row.get("team")) or row["team"]!=expected[id]:
			return "SCOREBOARD_MISMATCH"
		expected.erase(id)
	return "" if expected.is_empty() else "SCOREBOARD_MISMATCH"

# Normalize exactly as SaveManager's JSON round trip does. Both the original
# job and actual result are included: never merge two different outcomes
# merely because they share a seed or account UID.
static func _recovery_key(job: Dictionary, result: Dictionary, day: int) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify([day,job,result]))).sha256_text()

static func _entry_key(entry: Dictionary) -> String:
	if not entry.get("recovery_job") is Dictionary or not _integer(entry.get("recovery_day")): return ""
	var result := entry.duplicate()
	for field in ["recovery_job","recovery_day","recovery_reason","recovery_id"]: result.erase(field)
	return _recovery_key(entry["recovery_job"],result,int(entry["recovery_day"]))

# Keep the compact result and original combat inputs for later reconciliation.
# No replay or settlement occurs here. Never trim away unresolved evidence.
static func preserve(c: Dictionary, job: Dictionary, result: Dictionary, day: int, reason: String) -> void:
	var old: Variant=c.get(RECOVERY,[])
	var rows: Array=old if old is Array else [{"unparsed_recovery":old}]
	var key := _recovery_key(job,result,day)
	for raw in rows:
		if not raw is Dictionary: continue
		# Old rows have no token. Recompute it without rewriting them. For a
		# matching token, validate the actual stored evidence before deduping.
		var stored: Variant=raw.get("recovery_id")
		if stored is String and stored!=key: continue
		if _entry_key(raw)==key: return
	var entry := result.duplicate(true)
	entry["recovery_job"]=job.duplicate(true)
	entry["recovery_day"]=day
	entry["recovery_reason"]=reason
	entry["recovery_id"]=key
	rows.append(entry)
	c[RECOVERY]=rows
