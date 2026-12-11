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
	c["identity_knowledge_v1"]={"you":{"_ranked_encounters":["1","2"],"npc_0001":{"link_name":{"old":{"day":3,"value":"Nick"}}}}}
	c["identity_account_suspicion_v1"]={"npc_0001":{"uid":[{"day":3,"changed":true}]}}
	c["link_private_inbox"]={"version":1,"people":{"link:you":{"owner_uid":"link:you","dm_threads":{"npc_0001":[{"text":"hello","at":720}]}}}}
	loaded=JSON.parse_string(JSON.stringify(c))
	report=Checkpoint.inspect(c,loaded)
	check(report["verified"],"private knowledge and inbox survive JSON")
	check(report["knowledge_observers"]==1 and report["suspicion_observers"]==1 and report["inbox_people"]==1,"private ledger counts")
	loaded["identity_knowledge_v1"]["you"]["_ranked_encounters"].pop_back()
	check(not Checkpoint.inspect(c,loaded)["verified"],"lost personal encounter")
	loaded=JSON.parse_string(JSON.stringify(c))
	loaded["identity_knowledge_v1"]["you"]["npc_0001"]["link_name"]["old"]["value"]="Other"
	check(not Checkpoint.inspect(c,loaded)["verified"],"changed private knowledge")
	loaded=JSON.parse_string(JSON.stringify(c))
	loaded["identity_account_suspicion_v1"]["npc_0001"]["uid"][0]["changed"]=false
	check(not Checkpoint.inspect(c,loaded)["verified"],"changed suspicion")
	loaded=JSON.parse_string(JSON.stringify(c))
	loaded["link_private_inbox"]["people"]["link:you"]["dm_threads"]["npc_0001"][0]["text"]="other"
	check(not Checkpoint.inspect(c,loaded)["verified"],"changed private dialogue")
	loaded=JSON.parse_string(JSON.stringify(c))
	loaded["link_private_inbox"]["version"]=2
	check(not Checkpoint.inspect(c,loaded)["verified"],"changed inbox version")
	check(not Checkpoint.inspect({"identity_knowledge_v1":{}},{})["verified"],"lost empty private root")
	check(not Checkpoint.inspect({"identity_account_suspicion_v1":[]},{"identity_account_suspicion_v1":[]})["verified"],"malformed private root")
	check(not Checkpoint.inspect({"link_private_inbox":{"people":[]}},{"link_private_inbox":{"people":[]}})["verified"],"malformed inbox people")
	c["identity_suspicion_last_shared"]={"npc_0001":3}
	loaded=JSON.parse_string(JSON.stringify(c))
	check(Checkpoint.inspect(c,loaded)["verified"],"private rumor cooldown survives reload")
	loaded["identity_suspicion_last_shared"]["npc_0001"]=1
	check(not Checkpoint.inspect(c,loaded)["verified"],"changed rumor cooldown")
	c["profile_match_archive"]["dialogue_by_match"]={"1":[[0,1,3,"CALM"]]}
	c["link_disclosure_pending_v1"]={"notice":{"subject":"you","slot":"main","uid":"uid","recipient":"npc_0001","at":720}}
	loaded=JSON.parse_string(JSON.stringify(c))
	check(Checkpoint.inspect(c,loaded)["verified"],"match dialogue and disclosure queue survive raw reload")
	loaded["profile_match_archive"]["dialogue_by_match"]["1"][0][3]="RUDE"
	check(not Checkpoint.inspect(c,loaded)["verified"],"changed team reply rejected")
	loaded=JSON.parse_string(JSON.stringify(c))
	loaded["link_disclosure_pending_v1"]["notice"]["recipient"]="npc_0002"
	check(not Checkpoint.inspect(c,loaded)["verified"],"changed selective disclosure recipient rejected")
	loaded=JSON.parse_string(JSON.stringify(c))
	loaded.erase("link_disclosure_pending_v1")
	check(not Checkpoint.inspect(c,loaded)["verified"],"lost disclosure queue rejected")
	check(not Checkpoint.inspect({"profile_match_archive":{"dialogue_by_match":[]}},{"profile_match_archive":{"dialogue_by_match":[]}})["verified"],"malformed dialogue archive rejected")
	print("IDENTITY PROFILE CHECKPOINT: ",checks," checks; ",failures," failures")
	quit(0 if failures==0 else 1)
