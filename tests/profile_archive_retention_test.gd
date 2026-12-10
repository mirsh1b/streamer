extends SceneTree
const Archive = preload("res://scripts/profile_match_archive.gd")

func _initialize() -> void:
	call_deferred("_run")

func _row(id: int) -> Dictionary:
	return {"profile_match_id":str(id),"id":"npc_0001","team":0,"map":"MIRAGE","score":"13:10","kills":17}

func _card() -> Dictionary:
	var board: Array = []
	for i in range(10):
		board.append({"id":"npc_%04d" % (i+1),"name":"Fixture%d" % i,"team":int(i>=5),"kills":17})
	return {"map":"MIRAGE","our_score":13,"enemy_score":10,"scoreboard":board}

func _run() -> void:
	# Stored-data fixture only: no calendar, match engine, RNG or world generation.
	var cards := {}
	var evidence := {}
	for i in range(3,18): cards[str(i)]=_card()
	for i in range(1,19): evidence[str(i)]={"npc_0001":{"account_uid":"original_%d" % i}}
	var c := {
		"world_prehistory":{"version":2,"maps":[_card(),_card()]},
		"profile_match_archive":{"serial":18,"maps":cards,"identity_by_match":evidence},
		"faceit_history":[_row(3)],"history":[_row(4)],"match_archive":[_row(5)],
		"faceit_players":[{"history":[_row(6)],"faceit_account_payload":{"faceit_history":[_row(7)],"match_archive":[_row(8)]}}],
		"faceit_accounts":{"npc":{"alias":{"history":[_row(9)],"faceit_account_payload":{"history":[_row(10)]}}},"own":{"alt":{"data":{"history":[_row(11)],"faceit_history":[_row(12)]}}}},
		"npc_generations":{"retired":{"old":{"history":[_row(13)],"faceit_account_payload":{"match_archive":[_row(14)]}}},"retired_aliases":{"old_alt":{"faceit_account_payload":{"faceit_history":[_row(15)]},"match_archive":[_row(16)]}}}
	}
	var historical: Dictionary = c["world_prehistory"].duplicate(true)
	Archive.prune(c)
	var missing: Array = []
	for i in range(3,17):
		if not cards.has(str(i)) or Archive.resolve(c,"npc_0001",_row(i)).is_empty(): missing.append(i)
	print("MISSING REFERENCED CARDS: ",missing)
	print("PREHISTORY PRIVATE EVIDENCE RETAINED: ",evidence.has("1") and evidence.has("2"))
	if not missing.is_empty() or not evidence.has("1") or not evidence.has("2"):
		quit(1)
		return
	assert(not cards.has("17") and not evidence.has("17") and not evidence.has("18"))
	assert(c["world_prehistory"]==historical and c["profile_match_archive"]["serial"]==18)
	for i in range(1,17): assert(evidence[str(i)]["npc_0001"]["account_uid"]=="original_%d"%i)
	assert(Archive.resolve(c,"npc_0001",_row(1))==historical["maps"][0])
	assert(not Archive.resolve(c,"npc_0001",_row(1)).has("identity_by_match"))
	var first := c.duplicate(true)
	Archive.prune(c)
	assert(c==first)
	# A legacy archive without indexed version-2 cards must not keep orphans.
	var old := {"world_prehistory":{"version":1,"maps":[_card()]},"profile_match_archive":{"maps":{},"identity_by_match":{"1":{"uid":"orphan"}}}}
	Archive.prune(old)
	assert(old["profile_match_archive"]["identity_by_match"].is_empty())
	print("PASS: transferred and retired history, prehistory attribution, orphan cleanup and idempotence")
	quit()
