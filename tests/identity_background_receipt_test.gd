extends SceneTree

# Small deterministic data-only checks. No match engine or career simulation.
var checks := 0
var failures := 0
func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	var helper: Script
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--receipt-source="):
			var source := GDScript.new()
			source.source_code=FileAccess.get_file_as_string(arg.trim_prefix("--receipt-source="))
			if source.reload()!=OK or not source.can_instantiate(): printerr("FAIL: compile candidate"); quit(1); return
			helper=source
	if helper==null: helper=load("res://scripts/identity_background_receipt.gd")
	var guard: Script=load("res://scripts/identity_background_settlement.gd")
	var stamp := {}
	for i in range(10):
		var id := "npc_%04d"%i
		stamp[id]={"account_uid":"uid_%d"%i,"operator_id":id,"owner_id":id,"slot":id,"nick":id}
	var job := {"seed":123,"map":"MIRAGE","lobby":{"_identity_at_start":stamp}}
	var result := {"seed":123,"map":"MIRAGE","lobby":{"_identity_at_start":stamp.duplicate(true)},"our_score":13,"enemy_score":8}
	var c := {"profile_match_archive":{"maps":{"1":{"day":21}}}}
	var before := c.duplicate(true)
	var receipt: Dictionary=helper.call("prepare",job,result,21)
	check(receipt.size()==3 and c==before,"receipt is read-only")
	check(helper.call("conflict",c,receipt)=="","new job not blocked")
	guard.call("preserve",c,job,result,21,"STALE_SESSION")
	var entry: Dictionary=c["recovery_background_results"][0]
	check(helper.call("inspect",c,entry)=="UNPROVEN","missing receipt does not authorize replay")
	check(not helper.call("record",c,receipt,"missing"),"no receipt for absent archive card")
	check(helper.call("record",c,receipt,"1"),"completion can be recorded")
	check(helper.call("conflict",c,receipt)=="ALREADY_SETTLED","exact duplicate detected")
	check(helper.call("inspect",c,entry)=="ALREADY_SETTLED","recovery recognizes completion")
	before=c.duplicate(true)
	check(not helper.call("record",c,receipt,"1") and c==before,"duplicate cannot overwrite receipt")
	var changed := result.duplicate(true)
	changed["enemy_score"]=9
	var other: Dictionary=helper.call("prepare",job,changed,21)
	check(other["job_id"]==receipt["job_id"] and other["result_id"]!=receipt["result_id"],"different outcome same logical job")
	check(helper.call("conflict",c,other)=="SETTLEMENT_CONFLICT","different outcome quarantined")
	guard.call("preserve",c,job,changed,21,"SETTLEMENT_CONFLICT")
	check(helper.call("inspect",c,c["recovery_background_results"][1])=="SETTLEMENT_CONFLICT","conflicting recovery retained")
	var loaded: Dictionary=JSON.parse_string(JSON.stringify(c))
	var loaded_job: Dictionary=JSON.parse_string(JSON.stringify(job))
	var loaded_result: Dictionary=JSON.parse_string(JSON.stringify(result))
	var loaded_receipt: Dictionary=helper.call("prepare",loaded_job,loaded_result,21)
	check(loaded_receipt==receipt and helper.call("inspect",loaded,loaded["recovery_background_results"][0])=="ALREADY_SETTLED","save JSON round trip")
	loaded["recovery_background_results"][0]["recovery_id"]="tampered"
	check(helper.call("inspect",loaded,loaded["recovery_background_results"][0])=="INVALID_RECOVERY","damaged token rejected")
	loaded["profile_match_archive"]["background_settlement_receipts"][receipt["job_id"]]="damaged"
	check(helper.call("conflict",loaded,receipt)=="INVALID_SETTLEMENT_RECEIPT","damaged receipt fails closed")
	loaded["profile_match_archive"]["background_settlement_receipts"]=[]
	check(helper.call("conflict",loaded,receipt)=="INVALID_RECEIPT_LEDGER","damaged ledger fails closed")
	var compacted := c.duplicate(true)
	compacted["world_prehistory"]={"version":2,"maps":[compacted["profile_match_archive"]["maps"]["1"]]}
	compacted["profile_match_archive"]["maps"]={}
	helper.call("prune",compacted["profile_match_archive"],compacted["world_prehistory"])
	check(helper.call("inspect",compacted,entry)=="ALREADY_SETTLED","compacted archive retains receipt")
	compacted.erase("world_prehistory")
	check(helper.call("conflict",compacted,receipt)=="INVALID_SETTLEMENT_RECEIPT","missing card cannot prove settlement")
	compacted["profile_match_archive"]["background_settlement_receipts"]["damaged"]="old malformed evidence"
	helper.call("prune",compacted["profile_match_archive"],{})
	check(helper.call("inspect",compacted,entry)=="UNPROVEN" and compacted["profile_match_archive"]["background_settlement_receipts"].has("damaged"),"prune removes obsolete receipt but preserves damaged evidence")
	check(helper.call("prepare",job,result,0).is_empty(),"prehistory path unchanged")
	check(helper.call("conflict",c,helper.call("prepare",job,result,22))=="","different day remains independent")
	print("IDENTITY BACKGROUND RECEIPT: ",checks," checks; ",failures," failures")
	quit(0 if failures==0 else 1)
