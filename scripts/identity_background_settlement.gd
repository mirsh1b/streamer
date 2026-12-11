extends RefCounted

# Main-thread gate for the compact result of one background match. It must
# run before *any* per-match settlement, including social and recycle effects.
const Session = preload("res://scripts/identity_match_session.gd")
const Roster = preload("res://scripts/roster_lookup.gd")
const RECOVERY := "recovery_background_results"

static func _dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}

static func verify(c: Dictionary, job: Dictionary, result: Dictionary, group: Array, persons: Dictionary) -> String:
	var lobby := _dict(job.get("lobby"))
	var stamp := _dict(lobby.get(Session.KEY))
	if stamp.size()!=10 or _dict(result.get("lobby")).get(Session.KEY)!=stamp:
		return "STAMP_MISMATCH"
	if result.get("seed")!=job.get("seed") or result.get("map")!=job.get("map"):
		return "JOB_MISMATCH"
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
			if id.is_empty() or id=="you" or expected.has(id) or _dict(group[side*5+i]).get("id")!=id:
				return "ROSTER_MISMATCH"
			var row := _dict(stamp.get(id))
			var operator := Session._id(row.get("operator_id"))
			var uid := Session._id(row.get("account_uid"))
			if operator.is_empty() or uid.is_empty() or uids.has(uid) or operators.has(operator):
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
		if not expected.has(id) or row.get("team")!=expected[id]:
			return "SCOREBOARD_MISMATCH"
		expected.erase(id)
	return "" if expected.is_empty() else "SCOREBOARD_MISMATCH"

# Keep the compact result and original combat inputs for later reconciliation.
# No replay or settlement occurs here. Never trim away unresolved evidence.
static func preserve(c: Dictionary, job: Dictionary, result: Dictionary, day: int, reason: String) -> void:
	var old: Variant=c.get(RECOVERY,[])
	var rows: Array=old if old is Array else [{"unparsed_recovery":old}]
	var entry := result.duplicate(true)
	entry["recovery_job"]=job.duplicate(true)
	entry["recovery_day"]=day
	entry["recovery_reason"]=reason
	rows.append(entry)
	c[RECOVERY]=rows
