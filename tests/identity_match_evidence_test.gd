extends SceneTree

const Evidence = preload("res://scripts/identity_match_evidence.gd")
var checks := 0
var failures := 0

func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)

func stamp(uid: String, operator: String = "npc_0001", owner: String = "npc_0001") -> Dictionary:
	return {operator:{"account_uid":uid,"operator_id":operator,"owner_id":owner,"slot":operator,"nick":"old nickname"}}

func result(uid: String) -> Dictionary:
	return {"lobby":{Evidence.KEY:stamp(uid)}}

func _initialize() -> void:
	var c := {"profile_match_archive":{"identity_by_match":{"1":stamp("faceit_you_alt_15"),"2":stamp("npc_alt_0001_9"),"3":stamp("faceit_registered_npc_0002_7")}},"live_faceit":{"active":[result("active")],"recent":[result("recent")],"recovery_rooms":[result("abandoned")]},"recovery_faceit_results":[result("failed_human")],"recovery_background_results":[result("failed_npc")],"last_match":result("latest"),"legacy_last_match":result("legacy"),"faceit_accounts":{"own":{"main":{"data":{"last_match":result("inactive")}}},"npc":{"npc_alt_0001_1":{"faceit_account_payload":{"last_match":result("alias")}}}},"faceit_players":[{"faceit_account_payload":{"legacy_last_match":result("primary")}}],"npc_generations":{"retired":{"npc_0003":{"faceit_account_payload":{"last_match":result("retired")}}},"retired_aliases":{"old":{"history":[],"last_match":result("retired_alias")}}},"world_prehistory":{"version":2,"maps":[{"scoreboard":[{"id":"npc_0009","name":"not evidence"}]}]}}
	var before := c.duplicate(true)
	var scan := Evidence.scan(c)
	var refs: Dictionary=scan["refs"]
	check(c==before,"read-only evidence inventory")
	check(scan["issues"].is_empty(),"well formed sources")
	check(refs.size()==15,"all fifteen explicit historical UIDs")
	check(refs["faceit_you_alt_15"].has("profile_match_archive/identity_by_match"),"private archive without current public card")
	check(refs.has("npc_alt_0001_9") and refs.has("faceit_registered_npc_0002_7"),"NPC serial evidence")
	check(refs["active"].has("live_faceit/active"),"in-flight match")
	check(refs["recent"].has("live_faceit/recent"),"recent live match")
	check(refs["abandoned"].has("live_faceit/recovery_rooms"),"recovery room")
	check(refs.has("failed_human") and refs.has("failed_npc"),"both recovery ledgers")
	check(refs.has("latest") and refs.has("legacy"),"active account last matches")
	check(refs.has("inactive") and refs.has("alias"),"inactive and alias payloads")
	check(refs.has("primary") and refs.has("retired") and refs.has("retired_alias"),"primary and archived account payloads")
	check(not refs.has("faceit_primary_npc_0009"),"no inference from prehistory")
	check(Evidence.scan(JSON.parse_string(JSON.stringify(c)))==scan,"JSON round trip")
	var d := {"profile_match_archive":{"identity_by_match":{"1":stamp("uid","npc_0001",""),"2":stamp("uid","npc_0002","npc_0003")}},"last_match":result("uid")}
	scan=Evidence.scan(d)
	check(scan["issues"].is_empty() and scan["refs"]["uid"].size()==2,"same account across matches and owners is valid")
	check(Evidence.scan({"last_match":{"lobby":{"ours":[{"id":"you"}]}},"world_prehistory":{"maps":[]}})["refs"].is_empty(),"legacy not reconstructed")
	d={"profile_match_archive":{"identity_by_match":null}}
	check(Evidence.scan(d)["issues"].size()==1,"malformed archive detected")
	d={"live_faceit":{"active":[{"lobby":{Evidence.KEY:null}},null,{"lobby":{Evidence.KEY:[]}}]}}
	check(Evidence.scan(d)["issues"].size()==1,"malformed active evidence diagnosed once")
	d={"last_match":{"lobby":{Evidence.KEY:{"you":{"account_uid":"survives"}}}}}
	scan=Evidence.scan(d)
	check(scan["refs"].has("survives") and scan["issues"].size()==1,"reserve valid UID in damaged row")
	d={"last_match":{"lobby":{Evidence.KEY:{"a":{"account_uid":"same","operator_id":"npc_0001","owner_id":"","slot":"a","nick":"A"},"b":{"account_uid":"same","operator_id":"npc_0002","owner_id":"","slot":"b","nick":"B"}}}}}
	check(Evidence.scan(d)["issues"].size()==1,"duplicate UID in one stamp diagnosed")
	d["last_match"]["lobby"][Evidence.KEY]["b"]["account_uid"]="other"
	d["last_match"]["lobby"][Evidence.KEY]["b"]["operator_id"]="npc_0001"
	check(Evidence.scan(d)["issues"].size()==1,"duplicate operator in one stamp diagnosed")
	check(Evidence.scan({"last_match":result("x")},{"own":{"alt":{"data":{"last_match":result("y")}}}})["refs"].has("y"),"normalization inventory override")
	d={"recovery_background_results":[{"lobby":{},"recovery_job":result("original_job_uid")}]}
	scan=Evidence.scan(d)
	check(scan["refs"]["original_job_uid"].has("recovery_background_results/job"),"preserve UID from original job when result lost stamp")
	d["recovery_background_results"].append({"recovery_job":null})
	check(Evidence.scan(d)["issues"].size()==1,"malformed recovery job diagnosed")
	d["recovery_background_results"].append({"unparsed_recovery":"legacy corruption"})
	check(Evidence.scan(d)["issues"].size()==2,"unparsed recovery ledger diagnosed")
	print("IDENTITY MATCH EVIDENCE: ",checks," checks; ",failures," failures")
	quit(0 if failures==0 else 1)
