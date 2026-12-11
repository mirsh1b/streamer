extends SceneTree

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
	var Data: Script=load("res://scripts/game_data.gd")
	var Schema: Script=load("res://scripts/save_schema.gd")
	var Accounts: Script=load("res://scripts/faceit_accounts.gd")
	var Batch: Script=load("res://scripts/npc_match_batch.gd")
	var Archive: Script=load("res://scripts/profile_match_archive.gd")
	var c: Dictionary=Data.call("fresh_career")
	c["day"]=21
	c["faceit_players"]=[]
	for i in range(1200,1210):
		var id := "npc_%04d"%i
		c["faceit_players"].append({"id":id,"name":"qa_%d"%i,"elo":650+i%100,"matches":0,"history":[],"skill":35.0,"career_life":{"club":""}})
	c=Schema.call("normalize",c)
	Accounts.call("state",c)
	var group: Array=c["faceit_players"]
	var job: Dictionary=Batch.call("job",group.slice(0,5),group.slice(5,10),"MIRAGE",12345,c)
	var batch=Batch.new()
	batch.worker_limit=1
	var results: Array=batch.run([job],false)
	if results.size()!=1: printerr("FAIL: worker result"); quit(1); return
	var result: Dictionary=results[0]
	var before := c.duplicate(true)
	var receipt: Dictionary=helper.call("prepare",job,result,21)
	check(receipt.size()==4 and c==before,"receipt is read-only")
	if receipt.is_empty(): quit(1); return
	check(helper.call("conflict",c,receipt)=="","new job not blocked")
	guard.call("preserve",c,job,result,21,"STALE_SESSION")
	var entry: Dictionary=c["recovery_background_results"][0]
	check(helper.call("inspect",c,entry)=="UNPROVEN","missing receipt does not authorize replay")
	check(not helper.call("record",c,receipt,"missing"),"no receipt for absent archive card")
	var mid: String=Archive.call("record",c,result,21)
	var archive: Dictionary=c["profile_match_archive"]
	var card: Dictionary=archive["maps"][mid]
	var proof: Dictionary=archive["identity_by_match"][mid]
	card["our_score"]+=1
	check(not helper.call("record",c,receipt,mid),"wrong archived score rejected")
	card["our_score"]-=1
	var uid: String=proof[group[0]["id"]]["account_uid"]
	proof[group[0]["id"]]["account_uid"]="other_uid"
	check(not helper.call("record",c,receipt,mid),"wrong archived UID rejected")
	proof[group[0]["id"]]["account_uid"]=uid
	Archive.call("record_elo",c,mid,{"id":group[0]["id"],"elo_before":650,"elo_after":670,"elo_delta_actual":20})
	check(helper.call("record",c,receipt,mid),"real archive links after normal Elo fields added")
	check(helper.call("conflict",c,receipt)=="ALREADY_SETTLED","exact duplicate detected")
	check(helper.call("inspect",c,entry)=="ALREADY_SETTLED","recovery recognizes completion")
	before=c.duplicate(true)
	check(not helper.call("record",c,receipt,mid) and c==before,"duplicate cannot overwrite receipt")
	var changed := result.duplicate(true)
	changed["scoreboard"][0]["kills"]+=1
	var other: Dictionary=helper.call("prepare",job,changed,21)
	check(other["job_id"]==receipt["job_id"] and other["result_id"]!=receipt["result_id"],"different outcome same logical job")
	check(helper.call("conflict",c,other)=="SETTLEMENT_CONFLICT","different outcome quarantined")
	var renamed := job.duplicate(true)
	var renamed_result := result.duplicate(true)
	var id: String=group[0]["id"]
	renamed["lobby"]["_identity_at_start"][id]["nick"]="renamed"
	renamed_result["lobby"]["_identity_at_start"][id]["nick"]="renamed"
	other=helper.call("prepare",renamed,renamed_result,21)
	check(other["job_id"]==receipt["job_id"] and helper.call("conflict",c,other)=="SETTLEMENT_CONFLICT","rename cannot bypass prior settlement")
	renamed["lobby"]["_identity_at_start"][id]["owner_id"]="other_owner"
	renamed_result["lobby"]["_identity_at_start"][id]["owner_id"]="other_owner"
	other=helper.call("prepare",renamed,renamed_result,21)
	check(other["job_id"]==receipt["job_id"] and helper.call("conflict",c,other)=="SETTLEMENT_CONFLICT","owner presentation cannot bypass prior settlement")
	var loaded: Dictionary=Schema.call("normalize",JSON.parse_string(JSON.stringify(c)))
	check(helper.call("inspect",loaded,loaded["recovery_background_results"][0])=="ALREADY_SETTLED","actual schema JSON round trip")
	loaded["profile_match_archive"]["maps"][mid]["scoreboard"][0]["kills"]+=1
	check(helper.call("conflict",loaded,receipt)=="INVALID_SETTLEMENT_RECEIPT","tampered card fails closed")
	loaded=c.duplicate(true)
	loaded["recovery_background_results"][0]["recovery_id"]="tampered"
	check(helper.call("inspect",loaded,loaded["recovery_background_results"][0])=="INVALID_RECOVERY","damaged token rejected")
	loaded["profile_match_archive"]["background_settlement_receipts"][receipt["job_id"]]="damaged"
	check(helper.call("conflict",loaded,receipt)=="INVALID_SETTLEMENT_RECEIPT","damaged receipt fails closed")
	loaded["profile_match_archive"]["background_settlement_receipts"]=[]
	check(helper.call("conflict",loaded,receipt)=="INVALID_RECEIPT_LEDGER","damaged ledger fails closed")
	var compacted := c.duplicate(true)
	compacted["world_prehistory"]={"version":2,"maps":[compacted["profile_match_archive"]["maps"][mid]]}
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
