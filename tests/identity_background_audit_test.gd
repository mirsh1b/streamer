extends SceneTree

# Synthetic historical evidence; actual archive methods, no match simulation.
var checks := 0
var failures := 0
const KEY := "_identity_at_start"
const RECOVERY := "recovery_background_results"
const RECEIPTS := "background_settlement_receipts"
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func _initialize() -> void: call_deferred("_run")
func entry(job: Dictionary,result: Dictionary,day: int=21) -> Dictionary:
	var row := result.duplicate(true)
	row["recovery_job"]=job.duplicate(true)
	row["recovery_day"]=day
	return row
func _run() -> void:
	var Receipt: Script
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--receipt-source="):
			var source := GDScript.new()
			source.source_code=FileAccess.get_file_as_string(arg.trim_prefix("--receipt-source="))
			if source.reload()!=OK or not source.can_instantiate(): printerr("FAIL: compile candidate"); quit(1); return
			Receipt=source
	if Receipt==null: Receipt=load("res://scripts/identity_background_receipt.gd")
	var Guard: Script=load("res://scripts/identity_background_settlement.gd")
	var Archive: Script=load("res://scripts/profile_match_archive.gd")
	var stamp := {}
	var ours := []
	var theirs := []
	var board := []
	for i in range(10):
		var id := "npc_%04d"%i
		stamp[id]={"account_uid":"uid_%d"%i,"operator_id":id,"owner_id":id,"slot":id,"nick":id}
		(ours if i<5 else theirs).append({"id":id})
		board.append({"id":id,"name":id,"team":0 if i<5 else 1,"kills":15,"deaths":10})
	var job := {"seed":123,"map":"MIRAGE","lobby":{"ours":ours,"theirs":theirs,KEY:stamp}}
	var result := {"seed":123,"map":"MIRAGE","our_score":13,"enemy_score":8,"round_order":"AAAAAAAAAAAAABBBBBBBB","scoreboard":board,"lobby":{KEY:stamp.duplicate(true)}}
	var c := {}
	var receipt: Dictionary=Receipt.call("prepare",job,result,21)
	if not check_receipt(receipt): quit(1); return
	var stored := entry(job,result)
	check(Receipt.call("inspect",c,stored)=="UNPROVEN","missing receipt is not settlement proof")
	var altered := result.duplicate(true)
	altered["scoreboard"][0]["kills"]=16
	var different := entry(job,altered)
	var wrong := entry(job,result,22)
	c[RECOVERY]=[stored,stored.duplicate(true),different,wrong]
	var before := c.duplicate(true)
	var audit: Dictionary=Receipt.call("audit_recovery",c)
	check(c==before,"audit is read-only")
	check(audit["ledger_valid"] and audit["rows"].size()==4 and audit["counts"]=={"UNPROVEN":4},"unproven evidence classified")
	check(audit["duplicate_rows"]==1 and audit["rows"][1]["duplicate_of"]==0,"exact duplicate annotated, not erased")
	check(audit["multiple_evidence_jobs"]==1 and audit["rows"][0]["multiple_evidence"] and audit["rows"][2]["multiple_evidence"] and not audit["rows"][3]["multiple_evidence"],"distinct full evidence for one logical job only")
	var match_id: String=Archive.call("record",c,result,21)
	check(not match_id.is_empty() and Receipt.call("record",c,receipt,match_id),"actual archive and private stamp linked")
	check(Receipt.call("inspect",c,stored)=="ALREADY_SETTLED","exact proven completion")
	check(Receipt.call("inspect",c,different)=="SETTLEMENT_CONFLICT","different evidence cannot settle again")
	Guard.call("preserve",c,job,result,21,"REPEAT")
	check(c[RECOVERY].size()==4,"legacy duplicate not rewritten by preserve")
	audit=Receipt.call("audit_recovery",c)
	check(audit["counts"]=={"ALREADY_SETTLED":2,"SETTLEMENT_CONFLICT":1,"UNPROVEN":1},"receipt-backed statuses distinct from unproven")
	var loaded: Dictionary=JSON.parse_string(JSON.stringify(c))
	check(Receipt.call("audit_recovery",loaded)==audit,"stable report after JSON round trip")
	var malformed := entry(job,result)
	malformed["lobby"][KEY]=[]
	check(Receipt.call("inspect",c,malformed)=="UNPROVEN","malformed result stamp safe")
	malformed=entry(job,result)
	malformed["recovery_id"]={}
	check(Receipt.call("inspect",c,malformed)=="INVALID_RECOVERY","malformed recovery token safe")
	malformed["recovery_id"]="0".repeat(64)
	check(Receipt.call("inspect",c,malformed)=="INVALID_RECOVERY","wrong digest safe")
	malformed=entry(job,result)
	malformed["map"]={}
	check(Receipt.call("inspect",c,malformed)=="UNPROVEN","malformed map safe")
	malformed=entry(job,result)
	malformed["recovery_job"]["lobby"][KEY]["npc_0000"]["slot"]={}
	malformed["lobby"][KEY]["npc_0000"]["slot"]={}
	check(Receipt.call("inspect",c,malformed)=="UNPROVEN","malformed slot safe")
	malformed=entry(job,result)
	malformed["recovery_day"]={}
	check(Receipt.call("inspect",c,malformed)=="INVALID_RECOVERY","malformed day safe")
	check(Receipt.call("conflict",c,{"job_id":[]})=="INVALID_RECEIPT_INPUT","malformed direct receipt safe")
	var damaged := c.duplicate(true)
	damaged["profile_match_archive"]["maps"][match_id]["day"]={}
	check(Receipt.call("inspect",damaged,stored)=="INVALID_SETTLEMENT_RECEIPT","malformed archive day cannot prove completion")
	damaged=c.duplicate(true)
	damaged["profile_match_archive"]["maps"]={}
	damaged["world_prehistory"]={"version":{},"maps":[]}
	check(Receipt.call("inspect",damaged,stored)=="INVALID_SETTLEMENT_RECEIPT","malformed prehistory version safe")
	damaged=c.duplicate(true)
	damaged["world_prehistory"]={"version":2,"maps":[damaged["profile_match_archive"]["maps"][match_id]]}
	damaged["profile_match_archive"]["maps"]={}
	check(Receipt.call("inspect",damaged,stored)=="ALREADY_SETTLED","compacted archive still proves exact evidence")
	damaged.erase("world_prehistory")
	Receipt.call("prune",damaged["profile_match_archive"],{})
	check(Receipt.call("inspect",damaged,stored)=="UNPROVEN","pruned proof never permits replay")
	damaged=c.duplicate(true)
	damaged[RECOVERY]=["broken",{},malformed,malformed.duplicate(true)]
	audit=Receipt.call("audit_recovery",damaged)
	check(audit["counts"]=={"INVALID_RECOVERY":4} and audit["duplicate_rows"]==0,"malformed rows counted but not merged")
	damaged[RECOVERY]={"broken":true}
	audit=Receipt.call("audit_recovery",damaged)
	check(not audit["ledger_valid"] and audit["rows"].is_empty(),"malformed ledger reported, not overwritten")
	check(Receipt.call("audit_recovery",{})["ledger_valid"],"missing ledger valid empty legacy state")
	print("IDENTITY BACKGROUND AUDIT: ",checks," checks; ",failures," failures")
	quit(0 if failures==0 else 1)
func check_receipt(receipt: Dictionary) -> bool:
	check(receipt.size()==4,"synthetic complete match evidence accepted")
	return receipt.size()==4
