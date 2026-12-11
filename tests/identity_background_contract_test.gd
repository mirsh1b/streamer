extends SceneTree

# Data-only regression: no match engine, no world generation, no disk saves.
var checks := 0
var failures := 0
func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	var Guard: Script=load("res://scripts/identity_background_contract.gd") if ResourceLoader.exists("res://scripts/identity_background_contract.gd") else null
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--guard-source="):
			var source := GDScript.new()
			source.source_code=FileAccess.get_file_as_string(arg.trim_prefix("--guard-source="))
			if source.reload()!=OK or not source.can_instantiate(): printerr("FAIL: compile candidate"); quit(1); return
			Guard=source
	if Guard==null: printerr("FAIL: helper unavailable"); quit(1); return
	var stamp := {}
	for i in range(10):
		var id := "npc_%04d"%i
		stamp[id]={"operator_id":id,"account_uid":"uid_%d"%i,"slot":id,"owner_id":id}
	var job := {"lobby":{"_identity_at_start":stamp}}
	var c := {"darknet_service":{"npc_active":{},"npc_helpers":{}}}
	var before := c.duplicate(true)
	var snap: Dictionary=Guard.call("freeze",c,job)
	check(c==before and not job.has("_identity_contracts_at_start"),"ordinary match adds no persistent evidence")
	check(Guard.call("verify",c,job,snap)=="","ordinary match unaffected")
	var contract := {"id":"offer-1","kind":"BOOST","uid":"uid_0","slot":"npc_0000","client":"you","executor":"npc_0000","accepted":21,"start_matches":3,"helper":"npc_0001","helper_account":"npc_0001","completed_maps":0}
	stamp["npc_0000"]["owner_id"]="you"
	c["darknet_service"]["npc_active"]["npc_0000"]=contract
	c["darknet_service"]["npc_helpers"]["npc_0001"]="npc_0000"
	check(Guard.call("verify",c,job,snap)=="CONTRACT_CHANGED","new contract cannot affect previously ordinary job")
	snap=Guard.call("freeze",c,job)
	check(snap["valid"] and snap["proof"].size()==2 and snap["refs"].size()==1,"executor and helper share one contract reference")
	check(Guard.call("verify",c,job,snap)=="","same contract accepted")
	contract["completed_maps"]=1
	contract["deadline"]=99
	check(Guard.call("verify",c,job,snap)=="","mutable progress and deadline do not change instance")
	contract["id"]="offer-2"
	check(Guard.call("verify",c,job,snap)=="CONTRACT_CHANGED","in-place contract identity change rejected")
	check(job["_identity_contracts_at_start"]["participants"]["npc_0000"]["identity"]["id"]=="offer-1","original job evidence is detached")
	contract["id"]="offer-1"
	c["darknet_service"]["npc_active"]["npc_0000"]=contract.duplicate(true)
	check(Guard.call("verify",c,job,snap)=="CONTRACT_REPLACED","equal replacement instance rejected")
	c["darknet_service"]["npc_active"]["npc_0000"]=contract
	c["darknet_service"]["npc_helpers"].clear()
	check(Guard.call("verify",c,job,snap)=="CONTRACT_CHANGED","helper removal detected")
	c["darknet_service"]["npc_helpers"]["npc_0001"]="npc_0000"
	contract["helper_account"]="other"
	check(Guard.call("verify",c,job,snap)=="CONTRACT_CHANGED","helper account change detected")
	contract["helper_account"]="npc_0001"
	c["darknet_service"]["npc_active"].clear()
	check(Guard.call("verify",c,job,snap)=="CONTRACT_CHANGED","contract return detected")
	var bad: Dictionary=Guard.call("freeze",c,job)
	check(Guard.call("verify",c,job,bad)=="INVALID_CONTRACT_EVIDENCE","dangling helper fails closed")
	c["darknet_service"]["npc_active"]["npc_0000"]=contract
	snap=Guard.call("freeze",c,job)
	var loaded: Dictionary=JSON.parse_string(JSON.stringify(job))
	check(JSON.stringify(loaded["_identity_contracts_at_start"])==JSON.stringify(JSON.parse_string(JSON.stringify(job["_identity_contracts_at_start"]))),"only scalar evidence survives JSON round trip")
	check(not job["_identity_contracts_at_start"].has("refs"),"transient references not in worker job")
	print("IDENTITY BACKGROUND CONTRACT: ",checks," checks; ",failures," failures")
	quit(0 if failures==0 else 1)
