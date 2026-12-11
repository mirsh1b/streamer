extends SceneTree

# Full checkout uses the real normalization hook. Mixed PCK mode compiles
# exact candidate scripts against the published game's unchanged dependencies.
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

func candidate(path: String) -> Script:
	var script := GDScript.new()
	script.source_code=FileAccess.get_file_as_string(path)
	if not check(script.reload()==OK and script.can_instantiate(),"compile exact candidate "+path.get_file()): return null
	return script

func _run() -> void:
	var source_dir := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--identity-overlay="):
			if not check(ProjectSettings.load_resource_pack(arg.trim_prefix("--identity-overlay=")),"load evidence overlay"): quit(1); return
		elif arg.begins_with("--identity-sources="):
			source_dir=arg.trim_prefix("--identity-sources=")
	var Data: Script=load("res://scripts/game_data.gd")
	var Schema: Script=load("res://scripts/save_schema.gd")
	var Accounts: Script=load("res://scripts/faceit_accounts.gd")
	var Batch: Script=load("res://scripts/npc_match_batch.gd")
	var Simulator: Script=load("res://scripts/match_simulator.gd")
	var Archive: Script=load("res://scripts/profile_match_archive.gd")
	var Evidence: Script=load("res://scripts/identity_match_evidence.gd")
	var Audit: Script=load("res://scripts/identity_uid_audit.gd") if source_dir.is_empty() else candidate(source_dir.path_join("identity_uid_audit.gd"))
	var Migration: Script=load("res://scripts/identity_uid_migration.gd") if source_dir.is_empty() else candidate(source_dir.path_join("identity_uid_migration.gd"))
	if Audit==null or Migration==null: quit(1); return
	var c: Dictionary=Data.call("fresh_career")
	c["player_name"]="EvidenceQA"
	c["day"]=21
	c["pro_career"]={"balance":30000}
	c["skin_market"]={"npc":{}}
	c["faceit_players"]=[]
	for i in range(1200,1210):
		var id := "npc_%04d"%i
		c["faceit_players"].append({"id":id,"name":"qa_%d"%i,"elo":650+i%100,"matches":0,"history":[],"skill":35.0,"career_life":{"club":""},"faceit_account_uid":"faceit_primary_"+id})
		c["skin_market"]["npc"][id]={"balance":1000,"reserve":0}
	c=Schema.call("normalize",c)
	Accounts.call("state",c)
	var people: Array=c["faceit_players"]
	people[0]["faceit_account_uid"]="faceit_you_alt_15"
	people[1]["faceit_account_uid"]="npc_alt_1201_9"
	people[2]["faceit_account_uid"]="faceit_registered_npc_1202_7"
	var job: Dictionary=Batch.call("job",people.slice(0,5),people.slice(5,10),"MIRAGE",12345,c)
	if not check(job["lobby"].get(KEY,{}).size()==10,"real stamped batch lobby"): quit(1); return
	var result: Dictionary=Simulator.new().simulate_match({},"MIRAGE",12345,job["lobby"])
	var mid: String=Archive.call("record",c,result,21)
	if not check(not mid.is_empty(),"real match archived"): quit(1); return
	var private_rows: Dictionary=c["profile_match_archive"]["identity_by_match"][mid]
	check(private_rows.size()==10 and not c["profile_match_archive"]["maps"][mid].has(KEY),"private evidence separate from public card")
	# Model a save with old deleted accounts and lost allocation counters. The
	# only surviving evidence is their real archived match, not a trade ledger.
	for i in range(3): people[i]["faceit_account_uid"]="new_account_%d"%i
	var ac: Dictionary=c["faceit_accounts"]
	ac["next_alt_serial"]=1
	ac["next_npc_serial"]={}
	var refs: Dictionary=Evidence.call("scan",c)["refs"]
	check(refs.has("faceit_you_alt_15") and refs.has("npc_alt_1201_9") and refs.has("faceit_registered_npc_1202_7"),"deleted UIDs survive in real archive")
	# Real compacted version-2 archive convention: private attribution is
	# retained by prune even after the live public card is moved.
	var card: Dictionary=c["profile_match_archive"]["maps"][mid]
	c["world_prehistory"]={"version":2,"maps":[card]}
	c["profile_match_archive"]["maps"].erase(mid)
	Archive.call("prune",c)
	check(Evidence.call("scan",c)["refs"].has("faceit_you_alt_15"),"evidence survives compacted card pruning")
	var old: Dictionary=c.duplicate(true)
	Migration.call("repair",c,ac)
	check(ac["next_alt_serial"]==16,"reserve deleted human account serial")
	check(ac["next_npc_serial"]["npc_1201"]==10 and ac["next_npc_serial"]["npc_1202"]==8,"reserve deleted NPC account serials")
	old["faceit_accounts"]["next_alt_serial"]=16
	old["faceit_accounts"]["next_npc_serial"]={"npc_1201":10,"npc_1202":8}
	check(c==old,"only allocation counters changed")
	c=Schema.call("normalize",JSON.parse_string(JSON.stringify(c)))
	ac=c["faceit_accounts"]
	ac["next_alt_serial"]=1
	ac["next_npc_serial"]={}
	if not source_dir.is_empty(): Migration.call("repair",c,ac)
	ac=Accounts.call("state",c)
	check(ac["next_alt_serial"]==16 and ac["next_npc_serial"].get("npc_1201")==10,"reload restores historical counters")
	check(Accounts.call("create",c,"EvidenceAlt") and Accounts.call("active_id",c)=="alt_16","real human registration skips historical serial")
	var rng := RandomNumberGenerator.new()
	rng.seed=1234
	check(Accounts.call("_create_npc",c,c["faceit_players"][1],rng,false) and ac["npc"].has("npc_alt_1201_10"),"real NPC registration skips historical serial")
	# Missing fallback matching historical evidence must not be materialized
	# blindly, whereas an explicit UID with history remains legitimate.
	var f := {"faceit_players":[{"id":"npc_0001","name":"Old","elo":900}],"faceit_accounts":{"account_schema_v5":true,"active":"main","own":{"main":{"account_uid":"faceit_you_main"}},"npc":{}},"profile_match_archive":{"identity_by_match":{"1":{"npc_0001":{"account_uid":"faceit_primary_npc_0001","operator_id":"npc_0001","owner_id":"npc_0001","slot":"npc_0001","nick":"Old"}}}}}
	var before := f.duplicate(true)
	var report: Dictionary=Audit.call("inspect",f)
	check(not report["ready"] and report["review"].size()==1,"historical fallback flagged for review")
	check(not Audit.call("materialize",f)["applied"] and f==before,"ambiguous history leaves entire save unchanged")
	f["faceit_players"][0]["faceit_account_uid"]="faceit_primary_npc_0001"
	check(Audit.call("inspect",f)["ready"],"explicit historical UID valid")
	f["profile_match_archive"]["identity_by_match"]["2"]=null
	check(not Audit.call("inspect",f)["ready"],"damaged archive blocks migration")
	print("IDENTITY MATCH EVIDENCE GAME: ",checks," checks; ",failures," failures")
	quit(0 if failures==0 else 1)
