extends SceneTree
const Checkpoint = preload("res://tests/identity_profile_checkpoint.gd")
var checks:=0
var failures:=0
func check(ok: bool, message: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",message)
func _initialize() -> void:
	var c: Dictionary={"profile_match_archive":{"identity_by_match":{"1":{"you":{"account_uid":"uid","operator_id":"you","owner_id":"you","nick":"Hero","slot":"you"}}},"background_settlement_receipts":{"proof":{"day":3,"match_id":"1"}}},"recovery_background_results":[{"day":3,"rounds":[1,2]}]}
	var loaded: Dictionary=JSON.parse_string(JSON.stringify(c))
	var before:=c.duplicate(true)
	var restored_before:=loaded.duplicate(true)
	var report:=Checkpoint.inspect(c,loaded)
	check(report["verified"],"raw JSON numeric type change accepted")
	check(report["uids"]==1 and report["stamps"]==1 and report["receipts"]==1 and report["recovery"]==1,"private ledger counts")
	check(c==before and loaded==restored_before,"read only")
	loaded["profile_match_archive"]["identity_by_match"]["1"]["you"]["nick"]="Different"
	check(not Checkpoint.inspect(c,loaded)["verified"],"changed stamp with same UID rejected")
	loaded=JSON.parse_string(JSON.stringify(c))
	loaded["profile_match_archive"]["background_settlement_receipts"]["proof"]["day"]=4
	check(not Checkpoint.inspect(c,loaded)["verified"],"changed receipt rejected")
	loaded=JSON.parse_string(JSON.stringify(c))
	loaded["recovery_background_results"].clear()
	check(not Checkpoint.inspect(c,loaded)["verified"],"missing recovery rejected")
	loaded=JSON.parse_string(JSON.stringify(c))
	loaded["recovery_background_results"][0]["rounds"][0]=99
	check(not Checkpoint.inspect(c,loaded)["verified"],"changed recovery content rejected")
	check(not Checkpoint.inspect({"profile_match_archive":null},{"profile_match_archive":null})["verified"],"malformed archive rejected")
	check(not Checkpoint.inspect({"recovery_faceit_results":{}},{"recovery_faceit_results":{}})["verified"],"malformed recovery rejected")
	check(Checkpoint.inspect({}, {})["verified"],"legacy empty evidence accepted")
	c["faceit_accounts"]={"next_alt_serial":7,"next_npc_serial":{"npc_0001":9}}
	c["background_simulation"]={"identity_completed_day":3}
	loaded=JSON.parse_string(JSON.stringify(c))
	check(Checkpoint.inspect(c,loaded)["verified"],"allocator counters and completed day survive raw reload")
	loaded["faceit_accounts"]["next_npc_serial"]["npc_0001"]=1
	check(not Checkpoint.inspect(c,loaded)["verified"],"counter regression rejected")
	loaded=JSON.parse_string(JSON.stringify(c))
	loaded["background_simulation"].erase("identity_completed_day")
	check(not Checkpoint.inspect(c,loaded)["verified"],"lost completed-day fence rejected")
	print("IDENTITY PROFILE CHECKPOINT: ",checks," checks; ",failures," failures")
	quit(0 if failures==0 else 1)
