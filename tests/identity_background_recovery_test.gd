extends SceneTree

# Real worker output; no synthetic score is settled. Optional source override
# runs the exact candidate helper on the already published PCK.
var checks := 0
var failures := 0
const KEY := "_identity_at_start"
const RECOVERY := "recovery_background_results"

func check(ok: bool,label: String) -> bool:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
	return ok

func _initialize() -> void: call_deferred("_run")

func _run() -> void:
	var Guard: Script
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--guard-source="):
			var source := GDScript.new()
			source.source_code=FileAccess.get_file_as_string(arg.trim_prefix("--guard-source="))
			if source.reload()!=OK or not source.can_instantiate(): printerr("FAIL: compile candidate"); quit(1); return
			Guard=source
	if Guard==null: Guard=load("res://scripts/identity_background_settlement.gd")
	var Data: Script=load("res://scripts/game_data.gd")
	var Schema: Script=load("res://scripts/save_schema.gd")
	var Accounts: Script=load("res://scripts/faceit_accounts.gd")
	var Batch: Script=load("res://scripts/npc_match_batch.gd")
	var c: Dictionary=Data.call("fresh_career")
	c["day"]=21
	c["faceit_players"]=[]
	for i in range(1200,1210):
		var id := "npc_%04d"%i
		c["faceit_players"].append({"id":id,"name":"qa_%d"%i,"elo":650+i%100,"matches":0,"history":[],"skill":35.0,"career_life":{"club":""}})
	c=Schema.call("normalize",c)
	Accounts.call("state",c)
	var group: Array=c["faceit_players"].duplicate()
	var persons := {}
	for p in group: persons[p["id"]]=p
	var job: Dictionary=Batch.call("job",group.slice(0,5),group.slice(5,10),"MIRAGE",12345,c)
	var batch=Batch.new()
	batch.worker_limit=1
	var results: Array=batch.run([job],false)
	if not check(results.size()==1,"actual compact worker result"): quit(1); return
	var result: Dictionary=results[0]
	var before := c.duplicate(true)
	check(Guard.call("verify",c,job,result,group,persons)=="" and c==before,"valid real result remains accepted read-only")
	var invalid := result.duplicate(true)
	invalid["seed"]={}
	check(Guard.call("verify",c,job,invalid,group,persons)=="JOB_MISMATCH","malformed seed rejected")
	invalid=result.duplicate(true)
	invalid["lobby"][KEY]=[]
	check(Guard.call("verify",c,job,invalid,group,persons)=="STAMP_MISMATCH","malformed worker stamp rejected")
	invalid=result.duplicate(true)
	invalid["scoreboard"][0]["team"]={}
	check(Guard.call("verify",c,job,invalid,group,persons)=="SCOREBOARD_MISMATCH","malformed team rejected")
	invalid=result.duplicate(true)
	invalid["round_count"]=0.5
	check(Guard.call("verify",c,job,invalid,group,persons)=="INVALID_RESULT","fractional rounds rejected")
	invalid=result.duplicate(true)
	invalid["round_count"]+=1
	check(Guard.call("verify",c,job,invalid,group,persons)=="INVALID_RESULT","inconsistent round count rejected")
	var forged := job.duplicate(true)
	invalid=result.duplicate(true)
	forged["lobby"][KEY][group[0]["id"]]["slot"]={}
	invalid["lobby"][KEY]=forged["lobby"][KEY].duplicate(true)
	check(Guard.call("verify",c,forged,invalid,group,persons)=="AMBIGUOUS_IDENTITY","malformed frozen slot rejected")
	Guard.call("preserve",c,job,result,21,"STALE_SESSION")
	if not check(c[RECOVERY].size()==1,"one recovery retained"): quit(1); return
	var row: Dictionary=c[RECOVERY][0]
	check(row.get("recovery_id","").length()==64 and row["recovery_job"]==job and row["scoreboard"]==result["scoreboard"],"stable token and exact original evidence")
	before[RECOVERY]=c[RECOVERY].duplicate(true)
	Guard.call("preserve",c,job,result,21,"STALE_SESSION")
	check(c==before,"repeat has no effect on career or recovery")
	var loaded: Dictionary=Schema.call("normalize",JSON.parse_string(JSON.stringify(c)))
	Guard.call("preserve",loaded,job,result,21,"STALE_SESSION")
	check(loaded[RECOVERY].size()==1,"same actual result deduped after real save normalization")
	loaded[RECOVERY][0].erase("recovery_id")
	Guard.call("preserve",loaded,job,result,21,"STALE_SESSION")
	check(loaded[RECOVERY].size()==1 and not loaded[RECOVERY][0].has("recovery_id"),"legacy recovery deduped without rewriting old row")
	# A different result from the same job is a distinct piece of evidence,
	# not a second settlement. It must not be silently merged or erased.
	var different := result.duplicate(true)
	different["scoreboard"][0]["kills"]+=1
	Guard.call("preserve",loaded,job,different,21,"STALE_SESSION")
	check(loaded[RECOVERY].size()==2 and loaded[RECOVERY][1]["scoreboard"]==different["scoreboard"],"different result from same seed preserved")
	Guard.call("preserve",loaded,job,different,22,"STALE_SESSION")
	check(loaded[RECOVERY].size()==3,"different game day preserved")
	var malformed := {RECOVERY:"damaged old ledger"}
	Guard.call("preserve",malformed,job,result,21,"STALE_SESSION")
	check(malformed[RECOVERY].size()==2 and malformed[RECOVERY][0]["unparsed_recovery"]=="damaged old ledger","old damaged evidence retained")
	print("IDENTITY BACKGROUND RECOVERY: ",checks," checks; ",failures," failures")
	quit(0 if failures==0 else 1)
