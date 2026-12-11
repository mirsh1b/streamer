extends SceneTree

# Uses real game batch/engine and normalization. Source override is test-only,
# for running the exact candidate helper on the already published PCK.
var checks := 0
var failures := 0
const KEY := "_identity_at_start"

func check(ok: bool, label: String) -> bool:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
	return ok

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var Guard: Script
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--guard-source="):
			var source := GDScript.new()
			source.source_code=FileAccess.get_file_as_string(arg.trim_prefix("--guard-source="))
			if not check(source.reload()==OK and source.can_instantiate(),"compile exact candidate"): quit(1); return
			Guard=source
	if Guard==null: Guard=load("res://scripts/identity_background_settlement.gd")
	var Data: Script=load("res://scripts/game_data.gd")
	var Schema: Script=load("res://scripts/save_schema.gd")
	var Accounts: Script=load("res://scripts/faceit_accounts.gd")
	var Batch: Script=load("res://scripts/npc_match_batch.gd")
	var c: Dictionary=Data.call("fresh_career")
	c["player_name"]="BackgroundQA"
	c["day"]=21
	c["pro_career"]={"balance":30000}
	c["skin_market"]={"npc":{}}
	c["faceit_players"]=[]
	for i in range(1200,1210):
		var id := "npc_%04d"%i
		c["faceit_players"].append({"id":id,"name":"qa_%d"%i,"elo":650+i%100,"matches":0,"history":[],"skill":35.0,"career_life":{"club":""}})
		c["skin_market"]["npc"][id]={"balance":1000,"reserve":0}
	c=Schema.call("normalize",c)
	Accounts.call("state",c)
	var people: Array=c["faceit_players"]
	var persons := {}
	for p in people: persons[p["id"]]=p
	var group := people.duplicate()
	var job: Dictionary=Batch.call("job",group.slice(0,5),group.slice(5,10),"MIRAGE",12345,c)
	var batch=Batch.new()
	var results: Array=batch.run([job],false)
	if not check(results.size()==1,"real compact worker result"): quit(1); return
	var result: Dictionary=results[0]
	var original := c.duplicate(true)
	check(Guard.call("verify",c,job,result,group,persons)=="","valid background match accepted")
	check(c==original,"preflight read-only")
	var player: Dictionary=people[0]
	var old_uid: String=job["lobby"][KEY][player["id"]]["account_uid"]
	player["faceit_account_uid"]="replacement_uid"
	var changed := c.duplicate(true)
	check(Guard.call("verify",c,job,result,group,persons)=="STALE_SESSION","reject recycled primary slot")
	check(c==changed,"rejection read-only")
	player["faceit_account_uid"]=old_uid
	check(Guard.call("verify",c,job,result,group,persons)=="","restored UID valid")
	player["name"]="new nickname"
	check(Guard.call("verify",c,job,result,group,persons)=="","rename valid")
	people[0]=player.duplicate(true)
	check(Guard.call("verify",c,job,result,group,persons)=="STALE_SESSION","reject detached original record")
	var claimed := {}
	var detached: Dictionary=people[0]
	var copy_before := c.duplicate(true)
	check(Guard.call("prepare",c,job,result,group,persons,claimed)=="","equivalent detached record recovered in place")
	check(is_same(persons[player["id"]],detached) and not is_same(detached,player),"index rebound to authoritative record")
	check(c==copy_before and is_same(group[0],detached),"reconciliation only rebinds transient index and direct group")
	check(Guard.call("prepare",c,job,result,group,persons,claimed)=="","repeated preflight remains read-only")
	Guard.call("mark_settled",job,claimed)
	check(claimed.size()==20,"receipt tracks ten unique operators and accounts")
	check(Guard.call("prepare",c,job,result,group,persons,claimed)=="DUPLICATE_SETTLEMENT","same job cannot settle twice in one pass")
	claimed.clear()
	check(not Guard.call("completed",c,21),"old save without completed-day fence remains compatible")
	c["background_simulation"]={"identity_completed_day":21}
	check(Guard.call("completed",c,21) and Guard.call("completed",c,20) and not Guard.call("completed",c,22),"completed day cannot be rerun; next day remains open")
	check(Guard.call("completed",JSON.parse_string(JSON.stringify(c)),21),"completed day survives JSON save")
	# A detached record with changed history cannot be silently rebound.
	people[0]=detached.duplicate(true)
	people[0]["matches"]=int(detached["matches"])+1
	check(Guard.call("prepare",c,job,result,group,persons,claimed)=="STALE_SESSION","reject changed detached record")
	check(is_same(persons[player["id"]],detached),"failed rebind leaves index unchanged")
	people[0]=player
	persons[player["id"]]=player
	group[0]=player
	var bad := result.duplicate(true)
	bad["lobby"].erase(KEY)
	check(Guard.call("verify",c,job,bad,group,persons)=="STAMP_MISMATCH","missing worker stamp")
	bad=result.duplicate(true)
	bad["seed"]=6789
	check(Guard.call("verify",c,job,bad,group,persons)=="JOB_MISMATCH","wrong job seed")
	bad=result.duplicate(true)
	bad["map"]="NUKE"
	check(Guard.call("verify",c,job,bad,group,persons)=="JOB_MISMATCH","wrong map")
	bad=result.duplicate(true)
	bad["scoreboard"][0]["team"]=1-int(bad["scoreboard"][0]["team"])
	check(Guard.call("verify",c,job,bad,group,persons)=="SCOREBOARD_MISMATCH","wrong team")
	bad=result.duplicate(true)
	bad["scoreboard"][1]=bad["scoreboard"][0].duplicate(true)
	check(Guard.call("verify",c,job,bad,group,persons)=="SCOREBOARD_MISMATCH","duplicate scoreboard player")
	var reversed := group.duplicate()
	reversed.reverse()
	check(Guard.call("verify",c,job,result,reversed,persons)=="ROSTER_MISMATCH","wrong original group")
	var forged := job.duplicate(true)
	var forged_result := result.duplicate(true)
	forged["lobby"][KEY][people[1]["id"]]["account_uid"]=old_uid
	forged_result["lobby"][KEY]=forged["lobby"][KEY].duplicate(true)
	check(Guard.call("verify",c,forged,forged_result,group,persons)=="AMBIGUOUS_IDENTITY","duplicate UID rejected")
	# Actual alias registration/profile and compact match, not a mock slot.
	var rng := RandomNumberGenerator.new()
	rng.seed=1234
	if not check(Accounts.call("_create_npc",c,player,rng,false),"actual NPC alias registration"): quit(1); return
	var alias_id: String=c["faceit_accounts"]["npc"].keys()[0]
	group[0]=Accounts.call("npc_profile",c,alias_id)
	job=Batch.call("job",group.slice(0,5),group.slice(5,10),"MIRAGE",12345,c)
	results=batch.run([job],false)
	if not check(results.size()==1,"actual alias match"): quit(1); return
	result=results[0]
	check(Guard.call("verify",c,job,result,group,persons)=="","alias session accepted")
	var alias: Dictionary=c["faceit_accounts"]["npc"][alias_id]
	var loan_uid: String=job["lobby"][KEY][alias_id]["account_uid"]
	# Same UID/slot/operator, but a different client: do not credit a changed contract.
	c["darknet_service"]={"npc_active":{player["id"]:{"kind":"BOOST","slot":alias_id,"uid":loan_uid,"client":"npc_1201"}}}
	alias["locked"]=true
	check(Guard.call("verify",c,job,result,group,persons)=="OWNER_CHANGED","same UID with changed owner rejected")
	c["darknet_service"]={}
	check(Guard.call("verify",c,job,result,group,persons)=="OWNER_CHANGED","orphan locked loan rejected")
	alias.erase("locked")
	check(Guard.call("verify",c,job,result,group,persons)=="","original ownership accepted")
	alias["account_uid"]="another_uid"
	check(Guard.call("verify",c,job,result,group,persons)=="STALE_SESSION","reused alias rejected")
	c["faceit_accounts"]["npc"].erase(alias_id)
	check(Guard.call("verify",c,job,result,group,persons)=="STALE_SESSION","deleted alias rejected")
	var snapshot := c.duplicate(true)
	Guard.call("preserve",c,job,result,21,"STALE_SESSION")
	var recovery: Dictionary=c["recovery_background_results"][0]
	check(recovery["recovery_job"]==job and recovery["scoreboard"]==result["scoreboard"] and recovery["recovery_reason"]=="STALE_SESSION","preserve original job and result")
	snapshot["recovery_background_results"]=c["recovery_background_results"]
	check(c==snapshot,"preservation changes only recovery ledger")
	Guard.call("preserve",c,job,result,21,"STALE_SESSION")
	check(c["recovery_background_results"].size()==1,"exact recovery duplicate suppressed")
	var loaded: Dictionary=JSON.parse_string(JSON.stringify(c))
	Guard.call("preserve",loaded,job,result,21,"STALE_SESSION")
	check(loaded["recovery_background_results"].size()==1,"exact duplicate suppressed after JSON reload")
	Guard.call("preserve",loaded,job,result,22,"STALE_SESSION")
	check(loaded["recovery_background_results"].size()==2,"distinct day preserved")
	var other := result.duplicate(true)
	other["scoreboard"][0]["kills"]=int(other["scoreboard"][0]["kills"])+1
	Guard.call("preserve",loaded,job,other,21,"STALE_SESSION")
	check(loaded["recovery_background_results"].size()==3,"different result preserved for review")
	job["seed"]=999
	result["scoreboard"].clear()
	check(recovery["recovery_job"]["seed"]==12345 and recovery["scoreboard"].size()==10,"independent recovery snapshot")
	var restored: Dictionary=Schema.call("normalize",JSON.parse_string(JSON.stringify(c)))
	check(restored["recovery_background_results"][0]["recovery_reason"]=="STALE_SESSION","recovery survives save normalization")
	print("IDENTITY BACKGROUND REBIND: ",checks," checks; ",failures," failures")
	quit(0 if failures==0 else 1)
